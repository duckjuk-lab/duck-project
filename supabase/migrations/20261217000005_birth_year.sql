-- 출생연도 (확정안 #11 청소년 보호). 만 14~18세에게 금융·성인 미션을 숨기는 데 쓴다.
-- 개인정보 최소 수집: 생년월일이 아니라 연도만. 본인이 고른 값이라 본인 확인은 아니다.
-- 연도만으로는 생일 전후를 몰라서, 나이는 늘 어린 쪽(올해 - 출생연도 - 1)으로 본다.
alter table public.users
  add column birth_year smallint check (birth_year between 1900 and 2100);

-- 출생연도는 한 번만 정한다 (나중에 고쳐서 성인 미션을 열지 못하게). 바꿀 일은 고객센터로.
-- 만 14세 미만일 수 있는 연도는 받지 않는다 (법정대리인 동의 없이 아이 정보를 받지 않게).
create or replace function public.set_birth_year(p_year int)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  this_year int := extract(year from now() at time zone 'Asia/Seoul');
  uid uuid := private.current_user_id();
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if p_year is null or p_year < 1900 or p_year > this_year then
    raise exception 'invalid_birth_year' using errcode = '22023';
  end if;
  if this_year - p_year - 1 < 14 then
    raise exception 'under_14' using errcode = 'P0001';
  end if;
  update public.users set birth_year = p_year where id = uid and birth_year is null;
  if not found then
    raise exception 'birth_year_already_set' using errcode = 'P0001';
  end if;
end;
$$;
revoke execute on function public.set_birth_year(int) from public, anon;
grant execute on function public.set_birth_year(int) to authenticated;
