-- 탈퇴하면 키우던 펫·도감·퀴즈 기록도 지운다 (다른 게임 기록과 같이)

create or replace function public.withdraw(p_reason text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  auth_uid uuid := (select auth.uid());
begin
  if uid is null or auth_uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if p_reason is not null and p_reason not in ('few_points', 'hard_exchange', 'too_many_ads', 'boring_pet', 'other_app', 'etc') then
    raise exception 'invalid_reason' using errcode = '22023';
  end if;

  insert into public.withdrawal_reasons (reason) values (p_reason);

  update public.users
     set status = 'withdrawn', withdrawn_at = now(), birth_year = null,
         real_pet_kind = null, real_pet_name = null
   where id = uid;
  delete from public.inbox_items where user_id = uid;
  delete from public.pet_affection where user_id = uid;
  delete from public.quiz_series_progress where user_id = uid;
  delete from public.attendance_status where user_id = uid;
  delete from public.decor_inventory where user_id = uid;
  delete from public.game_pets where user_id = uid;
  delete from public.pet_dex where user_id = uid;
  delete from public.quiz_answers where user_id = uid;
  delete from public.feature_waitlist where user_id = uid;
  delete from public.auth_links where user_id = uid;
  delete from auth.users where id = auth_uid;
end;
$$;
