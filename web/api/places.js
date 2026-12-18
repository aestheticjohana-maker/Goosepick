// POST /api/places -> a deck of real restaurants.
// Free OpenStreetMap by default. If GOOGLE_PLACES_KEY is set, Google Places
// is used instead (photos, ratings, reviews; needs billing). See server/.
import { findPlaces, signedIn } from '../server/places.js';
import { findPlacesOSM } from '../server/osm.js';

const json = (data, status = 200) => new Response(JSON.stringify(data), { status, headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' } });

export async function POST(request) {
  const key = process.env.GOOGLE_PLACES_KEY;
  if (new URL(request.url).searchParams.has('probe')) return json({ ok: true });
  if (!(await signedIn(request))) return json({ error: 'sign_in' }, 401);
  let body;
  try { body = await request.json(); } catch { return json({ error: 'bad_request' }, 400); }
  try {
    return json({ places: key ? await findPlaces(body || {}, key) : await findPlacesOSM(body || {}) });
  } catch (e) {
    console.error('places', e.status, e.message);
    if (e.show) return json({ error: 'message', message: e.message }, 404);
    return json({ error: e.status === 400 ? 'bad_request' : 'upstream' }, e.status === 400 ? 400 : 502);
  }
}
