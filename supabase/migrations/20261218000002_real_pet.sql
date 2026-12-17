-- 함께 사는 반려동물 (기획서 3-1 "실제 반려동물 정보"). 맞춤 정렬(펫보험·사료 미션 먼저)에 쓴다.
-- 종류는 온보딩의 "지금 함께 사는 반려동물이 있나요?" 답, 이름은 선택.
alter table public.users
  add column real_pet_kind text check (real_pet_kind in ('dog', 'cat', 'other', 'none')),
  add column real_pet_name text check (real_pet_name is null or char_length(btrim(real_pet_name)) between 1 and 20);

-- 앱은 users 를 직접 고칠 수 없어서 이 함수로만 바꾼다. 나중에 바꿔도 된다.
create or replace function public.set_real_pet(p_kind text, p_name text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  v_name text := nullif(btrim(p_name), '');
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if p_kind is null or p_kind not in ('dog', 'cat', 'other', 'none') then
    raise exception 'invalid_pet_kind' using errcode = '22023';
  end if;
  update public.users
     set real_pet_kind = p_kind,
         real_pet_name = case when p_kind = 'none' then null else v_name end
   where id = uid;
end;
$$;
revoke execute on function public.set_real_pet(text, text) from public, anon;
grant execute on function public.set_real_pet(text, text) to authenticated;
