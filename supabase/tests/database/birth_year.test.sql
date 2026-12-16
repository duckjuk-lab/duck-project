-- 출생연도 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(7);

insert into auth.users (id, email, aud, role, instance_id) values
  ('aaaaaaaa-1111-1111-1111-111111111111', 'j@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"aaaaaaaa-1111-1111-1111-111111111111","role":"authenticated"}', true);

select is((select birth_year from public.users), null::smallint, '처음에는 출생연도가 없다');

select throws_ok(
  format('select public.set_birth_year(%s)', extract(year from now() at time zone 'Asia/Seoul')::int - 14),
  'P0001', 'under_14', '만 14세 미만일 수 있는 연도는 받지 않는다');

select throws_ok(
  'select public.set_birth_year(1800)',
  '22023', 'invalid_birth_year', '말이 안 되는 연도는 받지 않는다');

select lives_ok('select public.set_birth_year(2009)', '출생연도를 정한다');
select is((select birth_year from public.users), 2009::smallint, '자기 출생연도가 보인다');

select throws_ok(
  'select public.set_birth_year(1990)',
  'P0001', 'birth_year_already_set', '한 번 정하면 앱에서 바꿀 수 없다');

select throws_ok(
  $$update public.users set birth_year = 1990$$,
  '42501', null, '테이블을 직접 고칠 수 없다');

select * from finish();
rollback;
