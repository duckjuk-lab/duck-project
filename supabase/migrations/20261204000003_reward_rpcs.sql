-- 보상 지급·교환 RPC
-- 클라이언트가 보낸 금액·시간은 믿지 않는다. 지급액·날짜·중복 여부는 서버가 정한다.

-- ── 원장 기록 (내부 전용) ───────────────────────────────
-- 하나의 트랜잭션에서 잔액 조건부 갱신 + 원장 추가. 같은 idempotency_key 는 같은 결과를 돌려준다.
create or replace function private.post_ledger(
  p_user_id uuid,
  p_currency public.currency,
  p_delta bigint,
  p_source text,
  p_source_ref text,
  p_idempotency_key text
)
returns public.wallet_ledger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.wallet_ledger;
  v_balance bigint;
begin
  select * into v_row from public.wallet_ledger where idempotency_key = p_idempotency_key;
  if found then
    return v_row;
  end if;

  begin
    insert into public.wallets (user_id, currency)
      values (p_user_id, p_currency)
      on conflict do nothing;

    -- 행 잠금 + 음수 잔액 방지
    update public.wallets
       set balance = balance + p_delta
     where user_id = p_user_id
       and currency = p_currency
       and balance + p_delta >= 0
    returning balance into v_balance;

    if not found then
      raise exception 'insufficient_balance' using errcode = 'P0001';
    end if;

    insert into public.wallet_ledger
      (user_id, currency, delta, balance_after, source, source_ref, idempotency_key)
    values
      (p_user_id, p_currency, p_delta, v_balance, p_source, p_source_ref, p_idempotency_key)
    returning * into v_row;
  exception when unique_violation then
    -- 동시에 같은 키가 들어온 경우: 이 블록의 잔액 변경은 취소되고 먼저 기록된 결과를 돌려준다.
    select * into v_row from public.wallet_ledger where idempotency_key = p_idempotency_key;
  end;

  return v_row;
end;
$$;
revoke execute on function private.post_ledger(uuid, public.currency, bigint, text, text, text) from public;

create or replace function private.flag_enabled(p_key text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select enabled from public.feature_flags where key = p_key), false)
$$;
revoke execute on function private.flag_enabled(text) from public;

-- ── 미션 보상 ───────────────────────────────────────────
create or replace function public.claim_mission(p_mission_id text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := private.current_user_id();
  v_mission public.missions;
  v_period text;
  v_ledger public.wallet_ledger;
  v_claim_id bigint;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not private.flag_enabled('rewards') then
    raise exception 'rewards_disabled' using errcode = 'P0001';
  end if;

  select * into v_mission
    from public.missions
   where id = p_mission_id and enabled and client_claimable;
  if not found then
    raise exception 'mission_not_available' using errcode = 'P0001';
  end if;

  -- 일일 미션 날짜 경계는 KST
  v_period := case v_mission.period
    when 'daily' then to_char(now() at time zone 'Asia/Seoul', 'YYYY-MM-DD')
    else 'once'
  end;

  if exists (
    select 1 from public.mission_claims
     where user_id = v_user_id and mission_id = v_mission.id and period_key = v_period
  ) then
    return jsonb_build_object('status', 'already_claimed', 'period_key', v_period);
  end if;

  v_ledger := private.post_ledger(
    v_user_id,
    v_mission.reward_currency,
    v_mission.reward_amount,
    'mission',
    v_mission.id || ':' || v_period,
    'mission:' || v_user_id || ':' || v_mission.id || ':' || v_period
  );

  insert into public.mission_claims (mission_id, user_id, period_key, reward_snapshot, ledger_id)
  values (
    v_mission.id, v_user_id, v_period,
    jsonb_build_object('currency', v_mission.reward_currency, 'amount', v_mission.reward_amount),
    v_ledger.id
  )
  on conflict (user_id, mission_id, period_key) do nothing
  returning id into v_claim_id;

  if v_claim_id is null then
    return jsonb_build_object('status', 'already_claimed', 'period_key', v_period);
  end if;

  return jsonb_build_object(
    'status', 'claimed',
    'period_key', v_period,
    'currency', v_mission.reward_currency,
    'amount', v_mission.reward_amount,
    'balance', v_ledger.balance_after
  );
end;
$$;
revoke execute on function public.claim_mission(text) from public, anon;
grant execute on function public.claim_mission(text) to authenticated;

-- ── 교환 요청: 포인트 예약(차감) ────────────────────────
-- 실제 공급사 호출은 Edge Function(service_role)이 reserved 건을 처리한다.
create or replace function public.request_redemption(
  p_product_id uuid,
  p_idempotency_key text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := private.current_user_id();
  v_product public.reward_products;
  v_redemption public.redemptions;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not private.flag_enabled('redemption') then
    raise exception 'redemption_disabled' using errcode = 'P0001';
  end if;
  if p_idempotency_key is null or char_length(p_idempotency_key) not between 16 and 100 then
    raise exception 'invalid_idempotency_key' using errcode = '22023';
  end if;

  -- 같은 요청 재전송이면 기존 결과 반환
  select * into v_redemption from public.redemptions where idempotency_key = p_idempotency_key;
  if found then
    if v_redemption.user_id <> v_user_id then
      raise exception 'invalid_idempotency_key' using errcode = '22023';
    end if;
    return jsonb_build_object('redemption_id', v_redemption.id, 'status', v_redemption.status);
  end if;

  select * into v_product from public.reward_products where id = p_product_id and enabled;
  if not found then
    raise exception 'product_not_available' using errcode = 'P0001';
  end if;

  if v_product.stock is not null then
    update public.reward_products set stock = stock - 1 where id = v_product.id and stock > 0;
    if not found then
      raise exception 'out_of_stock' using errcode = 'P0001';
    end if;
  end if;

  insert into public.redemptions (user_id, product_id, cost, idempotency_key)
  values (v_user_id, v_product.id, v_product.point_cost, p_idempotency_key)
  returning * into v_redemption;

  -- 잔액 부족이면 예외 → 재고·교환 행까지 모두 롤백
  perform private.post_ledger(
    v_user_id, 'point', -v_product.point_cost,
    'redemption', v_redemption.id::text, 'redemption:' || v_redemption.id
  );

  return jsonb_build_object('redemption_id', v_redemption.id, 'status', v_redemption.status);
end;
$$;
revoke execute on function public.request_redemption(uuid, text) from public, anon;
grant execute on function public.request_redemption(uuid, text) to authenticated;

-- ── 교환 결과 확정 (service_role 전용) ──────────────────
-- 실패 시 보상 거래로 포인트를 돌려준다. 결과 불명은 unknown 으로 두고 정산 후 다시 호출한다.
create or replace function public.settle_redemption(
  p_redemption_id uuid,
  p_status text,
  p_provider_ref text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_redemption public.redemptions;
begin
  if p_status not in ('requested', 'succeeded', 'failed', 'unknown') then
    raise exception 'invalid_status' using errcode = '22023';
  end if;

  select * into v_redemption from public.redemptions where id = p_redemption_id for update;
  if not found then
    raise exception 'redemption_not_found' using errcode = 'P0001';
  end if;
  if v_redemption.status in ('succeeded', 'failed') then
    -- 이미 확정된 건은 바꾸지 않는다 (중복 발급·중복 환원 방지)
    return jsonb_build_object('redemption_id', v_redemption.id, 'status', v_redemption.status);
  end if;

  update public.redemptions
     set status = p_status,
         provider_ref = coalesce(p_provider_ref, provider_ref)
   where id = v_redemption.id;

  if p_status = 'failed' then
    perform private.post_ledger(
      v_redemption.user_id, 'point', v_redemption.cost,
      'redemption_refund', v_redemption.id::text, 'redemption_refund:' || v_redemption.id
    );
  end if;

  return jsonb_build_object('redemption_id', v_redemption.id, 'status', p_status);
end;
$$;
revoke execute on function public.settle_redemption(uuid, text, text) from public, anon, authenticated;
grant execute on function public.settle_redemption(uuid, text, text) to service_role;
