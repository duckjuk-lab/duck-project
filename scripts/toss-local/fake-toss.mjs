// 로컬 검증용 가짜 토스 파트너 API. code "ok-<userKey>" 만 성공, "used" 는 invalid_grant
import http from 'node:http';
const log = [];
http.createServer((req, res) => {
  let body = '';
  req.on('data', (c) => (body += c));
  req.on('end', () => {
    log.push(`${req.method} ${req.url}`);
    const send = (status, obj) => { res.writeHead(status, { 'content-type': 'application/json' }); res.end(JSON.stringify(obj)); };
    if (req.url === '/__log') return send(200, log);
    if (req.method === 'POST' && req.url.endsWith('/oauth2/generate-token')) {
      const { authorizationCode, referrer } = JSON.parse(body || '{}');
      if (!['DEFAULT', 'SANDBOX'].includes(referrer)) return send(400, { resultType: 'FAIL', error: { errorCode: 'BAD_REFERRER', reason: 'referrer' } });
      const m = /^ok-(\d+)$/.exec(authorizationCode ?? '');
      if (!m) return send(400, { error: 'invalid_grant' });
      return send(200, { resultType: 'SUCCESS', success: { accessToken: `at-${m[1]}`, refreshToken: 'rt', tokenType: 'Bearer', expiresIn: 3599, scope: 'user_key' } });
    }
    if (req.method === 'GET' && req.url.endsWith('/oauth2/login-me')) {
      const m = /^Bearer at-(\d+)$/.exec(req.headers.authorization ?? '');
      if (!m) return send(401, { resultType: 'FAIL', error: { errorCode: 'INVALID_TOKEN', reason: 'token' } });
      return send(200, { resultType: 'SUCCESS', success: { userKey: Number(m[1]), scope: 'user_key', agreedTerms: [] } });
    }
    send(404, { error: 'not_found' });
  });
}).listen(54399, '0.0.0.0', () => console.log('fake toss on 54399'));
