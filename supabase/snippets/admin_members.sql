-- 운영자 추가 (SQL Editor 에서 실행). 먼저 그 사람이 CMS 로그인 화면에서 한 번 로그인해야 auth.users 에 생긴다.
-- 첫 owner 를 넣은 뒤에는 CMS 의 "관리자·권한" 화면에서 추가한다.
insert into public.admin_members (user_id, email, role)
select id, email, 'owner'
  from auth.users
 where email = 'someone@example.com'
on conflict (user_id) do update set role = excluded.role;
