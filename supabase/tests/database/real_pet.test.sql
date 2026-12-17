-- 함께 사는 반려동물 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(6);

insert into auth.users (id, email, aud, role, instance_id) values
  ('cccccccc-1111-1111-1111-111111111111', 'm@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"cccccccc-1111-1111-1111-111111111111","role":"authenticated"}', true);

select lives_ok($$select public.set_real_pet('dog', '  보리 ')$$, '종류와 이름을 남긴다');
select is((select (real_pet_kind, real_pet_name)::text from public.users), '(dog,보리)', '이름 앞뒤 공백은 지운다');

select lives_ok($$select public.set_real_pet('none', '보리')$$, '나중에 바꿀 수 있다');
select is((select real_pet_name from public.users), null, '없다고 하면 이름도 지운다');

select throws_ok($$select public.set_real_pet('hamster')$$, '22023', 'invalid_pet_kind', '정한 종류만 받는다');
select throws_ok(
  $$select public.set_real_pet('cat', '이름이아주아주아주아주아주아주긴고양이랍니다')$$,
  '23514', null, '이름은 20자까지');

select * from finish();
rollback;
