-- 공지·룰렛 확률 설정 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(9);

insert into auth.users (id, email, aud, role, instance_id) values
  ('77777777-7777-7777-7777-777777777777', 'g@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

-- ── 운영자(postgres) ───────────────────────────────────
insert into public.notices (kind, title, body, published_at)
values ('event', '예약 공지', '내일 보여요', now() + interval '1 day');

select throws_ok(
  $$insert into public.roulette_odds_schedule (effective_from, odds)
    values (now() + interval '1 day', '[{"points":1,"percent":100}]')$$,
  'P0001', 'odds_change_needs_3_days_notice', '확률 변경은 3일 뒤부터만 예약한다');

select throws_ok(
  $$insert into public.roulette_odds_schedule (effective_from, odds)
    values (now() + interval '4 days', '[{"points":1,"percent":90}]')$$,
  '23514', null, '확률 합이 100이 아니면 막는다');

select lives_ok(
  $$insert into public.roulette_odds_schedule (effective_from, odds)
    values (now() + interval '4 days', '[{"points":1,"percent":70},{"points":2,"percent":30}]')$$,
  '3일 뒤 변경을 예약한다');

select throws_ok(
  $$update public.roulette_odds_schedule set odds = '[{"points":9,"percent":100}]'
     where effective_from <= now()$$,
  'P0001', 'odds_already_effective', '이미 적용된 확률은 고칠 수 없다');

select throws_ok(
  $$delete from public.roulette_odds_schedule where effective_from <= now()$$,
  'P0001', 'odds_already_effective', '이미 적용된 확률은 지울 수 없다');

-- ── 회원 ───────────────────────────────────────────────
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"77777777-7777-7777-7777-777777777777","role":"authenticated"}', true);

select is((select count(*) from public.notices), 2::bigint, '올린 시각이 지난 공지만 보인다');
select is((select count(*) from public.roulette_odds_schedule), 2::bigint, '지금 확률과 예약된 변경을 읽는다');

select throws_ok(
  $$insert into public.notices (kind, title, body) values ('info', '앱이 쓴 공지', '안 됨')$$,
  '42501', null, '앱은 공지를 쓸 수 없다');

select throws_ok(
  $$insert into public.roulette_odds_schedule (effective_from, odds)
    values (now() + interval '5 days', '[{"points":50,"percent":100}]')$$,
  '42501', null, '앱은 확률을 바꿀 수 없다');

select * from finish();
rollback;
