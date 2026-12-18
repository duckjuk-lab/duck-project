// toss-login → 세션 → 다시 로그인 → 연결 끊기 → refresh 실패 까지 실제 로컬 스택으로 확인.
// 사용법은 scripts/toss-local/README.md
const base = 'http://127.0.0.1:54321';
const anon = process.argv[2];
const basic = process.argv[3];
const results = [];
const check = (name, ok, extra = '') => results.push(`${ok ? 'PASS' : 'FAIL'} ${name}${extra ? ' — ' + extra : ''}`);
const fn = (name, init = {}) => fetch(`${base}/functions/v1/${name}`, init).then(async (r) => ({ status: r.status, body: await r.json().catch(() => null) }));
const login = (code, referrer = 'SANDBOX') => fn('toss-login', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ authorizationCode: code, referrer }) });
const me = (token) => fetch(`${base}/auth/v1/user`, { headers: { apikey: anon, authorization: `Bearer ${token}` } }).then(async (r) => ({ status: r.status, body: await r.json() }));
const refresh = (rt) => fetch(`${base}/auth/v1/token?grant_type=refresh_token`, { method: 'POST', headers: { apikey: anon, 'content-type': 'application/json' }, body: JSON.stringify({ refresh_token: rt }) }).then((r) => r.status);
const rpc = (token, name, args = {}) => fetch(`${base}/rest/v1/rpc/${name}`, { method: 'POST', headers: { apikey: anon, authorization: `Bearer ${token}`, 'content-type': 'application/json' }, body: JSON.stringify(args) }).then(async (r) => ({ status: r.status, body: await r.text() }));

const userKey = String(Date.now()).slice(-9);
const a = await login(`ok-${userKey}`);
check('첫 로그인 200 + 토큰', a.status === 200 && !!a.body?.access_token && !!a.body?.refresh_token, `${a.status} ${JSON.stringify(a.body).slice(0, 120)}`);
const u1 = await me(a.body.access_token);
check('세션으로 사용자 조회', u1.status === 200 && u1.body.email === `toss-${userKey}@toss.invalid`, u1.body.email);
const w = await fetch(`${base}/rest/v1/wallets?select=currency,balance`, { headers: { apikey: anon, authorization: `Bearer ${a.body.access_token}` } }).then((r) => r.status);
check('세션으로 지갑 읽기(RLS)', w === 200, String(w));
const pet = await rpc(a.body.access_token, 'choose_pet', { p_species: 'dog' });
check('세션으로 RPC 호출(choose_pet)', pet.status === 200, `${pet.status} ${pet.body.slice(0, 100)}`);
const b = await login(`ok-${userKey}`, 'DEFAULT');
const u2 = b.status === 200 ? await me(b.body.access_token) : { body: {} };
check('다시 로그인해도 같은 회원', b.status === 200 && u2.body.id === u1.body.id);
const used = await login('used');
check('쓴 인가 코드 → 401 toss_login_expired', used.status === 401 && used.body?.error === 'toss_login_expired', `${used.status} ${JSON.stringify(used.body)}`);
const bad = await fn('toss-login', { method: 'POST', headers: { 'content-type': 'application/json' }, body: '{"x":1}' });
check('잘못된 본문 → 400', bad.status === 400, String(bad.status));
const get = await fn('toss-login');
check('GET → 405', get.status === 405, String(get.status));

const noAuth = await fn(`toss-unlink?userKey=${userKey}&referrer=UNLINK`);
check('연결 끊기 인증 없음 → 401', noAuth.status === 401, String(noAuth.status));
const wrong = await fn(`toss-unlink?userKey=${userKey}&referrer=UNLINK`, { headers: { authorization: 'Basic d3Jvbmc=' } });
check('연결 끊기 틀린 Basic → 401', wrong.status === 401, String(wrong.status));
const un = await fn(`toss-unlink?userKey=${userKey}&referrer=UNLINK`, { headers: { authorization: `Basic ${basic}` } });
check('연결 끊기(GET) → 세션 2개 지움', un.status === 200 && un.body?.ended === 2, `${un.status} ${JSON.stringify(un.body)}`);
check('연결 끊은 뒤 refresh 실패', (await refresh(a.body.refresh_token)) >= 400 && (await refresh(b.body.refresh_token)) >= 400);
const c = await login(`ok-${userKey}`);
const u3 = c.status === 200 ? await me(c.body.access_token) : { body: {} };
check('연결 끊은 뒤 다시 로그인 → 같은 회원', u3.body.id === u1.body.id);
const unPost = await fn('toss-unlink', { method: 'POST', headers: { authorization: `Basic ${basic}`, 'content-type': 'application/json' }, body: JSON.stringify({ userKey: Number(userKey), referrer: 'WITHDRAWAL_TOSS' }) });
check('연결 끊기(POST JSON, 숫자 userKey) → 1개 지움', unPost.status === 200 && unPost.body?.ended === 1, `${unPost.status} ${JSON.stringify(unPost.body)}`);
const badRef = await fn(`toss-unlink?userKey=${userKey}&referrer=NOPE`, { headers: { authorization: `Basic ${basic}` } });
check('모르는 referrer → 400', badRef.status === 400, String(badRef.status));
console.log(results.join('\n'));
if (results.some((r) => r.startsWith('FAIL'))) process.exitCode = 1;
console.log(`USER ${u1.body.id} KEY ${userKey}`);
