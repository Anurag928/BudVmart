// BudvMart push relay (Cloudflare Worker, free plan).
// The app asks this worker to push a notification to a topic; the worker checks the caller is signed in to
// the BudvMart Firebase project, then sends it through Firebase Cloud Messaging with a service account that
// lives only here as a secret. Nothing secret ships inside the app.
//
// Secrets / variables (Worker > Settings > Variables and Secrets):
//   FIREBASE_SERVICE_ACCOUNT  (secret)  the whole service-account JSON file
//   FIREBASE_PROJECT_ID       (text)    budvmart-b20ee

const JWKS_URL = 'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com';
const TOPIC_RE = /^[A-Za-z0-9_.~%-]{1,100}$/;
let cachedToken = null; // { value, exp }

const b64urlToBytes = (s) => {
  s = s.replace(/-/g, '+').replace(/_/g, '/');
  while (s.length % 4) s += '=';
  const bin = atob(s);
  return Uint8Array.from(bin, (c) => c.charCodeAt(0));
};
const bytesToB64url = (buf) =>
  btoa(String.fromCharCode(...new Uint8Array(buf))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
const textToB64url = (t) => bytesToB64url(new TextEncoder().encode(t));
const json = (obj, status = 200) =>
  new Response(JSON.stringify(obj), { status, headers: { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' } });

async function verifyIdToken(token, projectId) {
  const parts = token.split('.');
  if (parts.length !== 3) throw new Error('bad token');
  const header = JSON.parse(new TextDecoder().decode(b64urlToBytes(parts[0])));
  const payload = JSON.parse(new TextDecoder().decode(b64urlToBytes(parts[1])));
  const jwks = await (await fetch(JWKS_URL, { cf: { cacheTtl: 3600, cacheEverything: true } })).json();
  const jwk = jwks.keys.find((k) => k.kid === header.kid);
  if (!jwk || header.alg !== 'RS256') throw new Error('unknown key');
  const key = await crypto.subtle.importKey('jwk', jwk, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify']);
  const ok = await crypto.subtle.verify('RSASSA-PKCS1-v1_5', key, b64urlToBytes(parts[2]), new TextEncoder().encode(parts[0] + '.' + parts[1]));
  const now = Math.floor(Date.now() / 1000);
  if (!ok || payload.aud !== projectId || payload.iss !== 'https://securetoken.google.com/' + projectId || payload.exp < now || !payload.sub) {
    throw new Error('invalid token');
  }
  return payload;
}

async function accessToken(env) {
  const now = Math.floor(Date.now() / 1000);
  if (cachedToken && cachedToken.exp - 60 > now) return cachedToken.value;
  const sa = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT);
  const claim = {
    iss: sa.client_email, scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token', iat: now, exp: now + 3600,
  };
  const unsigned = textToB64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' })) + '.' + textToB64url(JSON.stringify(claim));
  const pem = sa.private_key.replace(/-----[^-]+-----/g, '').replace(/\s+/g, '');
  const key = await crypto.subtle.importKey('pkcs8', Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['sign']);
  const sig = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, new TextEncoder().encode(unsigned));
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: 'grant_type=' + encodeURIComponent('urn:ietf:params:oauth:grant-type:jwt-bearer') + '&assertion=' + unsigned + '.' + bytesToB64url(sig),
  });
  const data = await res.json();
  if (!data.access_token) throw new Error('token exchange failed');
  cachedToken = { value: data.access_token, exp: now + (data.expires_in || 3600) };
  return cachedToken.value;
}

export default {
  async fetch(req, env) {
    if (req.method === 'OPTIONS') {
      return new Response(null, { headers: { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'Authorization, Content-Type' } });
    }
    if (req.method !== 'POST') return json({ ok: true, service: 'BudvMart push relay' });
    try {
      const projectId = env.FIREBASE_PROJECT_ID;
      const bearer = (req.headers.get('Authorization') || '').replace(/^Bearer\s+/i, '');
      await verifyIdToken(bearer, projectId);

      const { topic, title, body } = await req.json();
      if (!TOPIC_RE.test(topic || '')) return json({ error: 'bad topic' }, 400);
      if (!title || String(title).length > 120 || String(body || '').length > 400) return json({ error: 'bad message' }, 400);

      const res = await fetch(`https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`, {
        method: 'POST',
        headers: { Authorization: 'Bearer ' + (await accessToken(env)), 'Content-Type': 'application/json' },
        body: JSON.stringify({
          message: {
            topic,
            notification: { title: String(title), body: String(body || '') },
            android: { priority: 'HIGH', notification: { channel_id: 'budvmart_updates' } },
          },
        }),
      });
      return json({ ok: res.ok, status: res.status }, res.ok ? 200 : 502);
    } catch (e) {
      return json({ error: String(e.message || e) }, 401);
    }
  },
};
