// GET /api/photo?name=places/.../photos/...&w=800 -> sends the browser to the photo
// The redirect is cached for an hour so friends in the same pick share one lookup.
import { photoUrl } from '../server/places.js';

export async function GET(request) {
  const key = process.env.GOOGLE_PLACES_KEY;
  if (!key) return new Response('not configured', { status: 501 });
  const u = new URL(request.url);
  try {
    const to = await photoUrl(u.searchParams.get('name') || '', key, u.searchParams.get('w'));
    return new Response(null, { status: 302, headers: { Location: to, 'Cache-Control': 'public, max-age=3600, s-maxage=3600' } });
  } catch (e) {
    return new Response('no photo', { status: e.status || 502, headers: { 'Cache-Control': 'public, s-maxage=300' } });
  }
}
