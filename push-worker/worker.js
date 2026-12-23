// BudvMart push relay (Cloudflare Worker, free plan).
// The app asks this worker to push a notification to a topic; the worker checks the caller is signed in to
// the BudvMart Firebase project, then sends it through Firebase Cloud Messaging with a service account that
// lives only here as a secret. Nothing secret ships inside the app.
//
// Secrets / variables (Worker > Settings > Variables and Secrets):
//   FIREBASE_SERVICE_ACCOUNT  (secret)  the whole service-account JSON file
//   FIREBASE_PROJECT_ID       (text)    your Firebase project id, e.g. budvmart-9116a
//
// Online payments (Razorpay). The Key SECRET lives only here, never in the app:
//   RAZORPAY_KEY_ID           (text)    rzp_test_... or rzp_live_...  (public)
//   RAZORPAY_KEY_SECRET       (secret)  the Razorpay Key Secret
// Routes:  POST /pay/order   creates a Razorpay order for the signed-in customer
//          POST /pay/verify  checks Razorpay's signature and returns the amount really paid
//          POST /            push relay (unchanged)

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


// ---------- Razorpay ----------
const hex = (buf) => [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, '0')).join('');
const rzpAuth = (env) => 'Basic ' + btoa(env.RAZORPAY_KEY_ID + ':' + env.RAZORPAY_KEY_SECRET);
async function hmacHex(secret, message) {
  const key = await crypto.subtle.importKey('raw', new TextEncoder().encode(secret), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  return hex(await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(message)));
}
const sameText = (a, b) => {
  if (a.length !== b.length) return false;
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
};

async function createPayOrder(req, env, user) {
  if (!env.RAZORPAY_KEY_ID || !env.RAZORPAY_KEY_SECRET) return json({ error: 'payments not configured' }, 503);
  const { amount } = await req.json();
  const rupees = Number(amount);
  if (!Number.isInteger(rupees) || rupees < 1 || rupees > 100000) return json({ error: 'bad amount' }, 400);
  const res = await fetch('https://api.razorpay.com/v1/orders', {
    method: 'POST',
    headers: { Authorization: rzpAuth(env), 'Content-Type': 'application/json' },
    body: JSON.stringify({ amount: rupees * 100, currency: 'INR', receipt: 'bm_' + Date.now(), notes: { uid: user.sub } }),
  });
  const order = await res.json();
  if (!res.ok || !order.id) return json({ error: 'could not create order' }, 502);
  return json({ ok: true, order_id: order.id, amount: rupees, key: env.RAZORPAY_KEY_ID });
}

async function verifyPayment(req, env, user) {
  if (!env.RAZORPAY_KEY_ID || !env.RAZORPAY_KEY_SECRET) return json({ error: 'payments not configured' }, 503);
  const { order_id, payment_id, signature } = await req.json();
  if (!/^order_\w+$/.test(order_id || '') || !/^pay_\w+$/.test(payment_id || '') || !/^[0-9a-f]{64}$/.test(signature || '')) {
    return json({ ok: false, error: 'bad request' }, 400);
  }
  // 1. the signature proves Razorpay (not the phone) says this payment belongs to this order
  const expected = await hmacHex(env.RAZORPAY_KEY_SECRET, order_id + '|' + payment_id);
  if (!sameText(expected, signature)) return json({ ok: false, error: 'signature mismatch' }, 400);
  // 2. ask Razorpay what was actually paid, and make sure the order belongs to this customer
  const res = await fetch('https://api.razorpay.com/v1/orders/' + order_id, { headers: { Authorization: rzpAuth(env) } });
  const order = await res.json();
  if (!res.ok || order.status !== 'paid' || !order.notes || order.notes.uid !== user.sub) {
    return json({ ok: false, error: 'order not paid' }, 400);
  }
  return json({ ok: true, amount: Math.round(order.amount_paid / 100), payment_id });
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
      const user = await verifyIdToken(bearer, projectId);

      const path = new URL(req.url).pathname.replace(/\/+$/, '');
      if (path === '/pay/order') return await createPayOrder(req, env, user);
      if (path === '/pay/verify') return await verifyPayment(req, env, user);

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
