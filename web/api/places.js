// POST /api/places -> a deck of real restaurants (see server/places.js)
import { findPlaces, signedIn } from '../server/places.js';

const json = (data, status = 200) => new Response(JSON.stringify(data), { status, headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' } });

export async function POST(request) {
  const key = process.env.GOOGLE_PLACES_KEY;
  if (!key) return json({ error: 'not_configured' }, 501);
  if (new URL(request.url).searchParams.has('probe')) return json({ ok: true });
  if (!(await signedIn(request))) return json({ error: 'sign_in' }, 401);
  let body;
  try { body = await request.json(); } catch { return json({ error: 'bad_request' }, 400); }
  try {
    return json({ places: await findPlaces(body || {}, key) });
  } catch (e) {
    console.error('places', e.status, e.message);
    return json({ error: e.status === 400 ? 'bad_request' : 'google' }, e.status === 400 ? 400 : 502);
  }
}
