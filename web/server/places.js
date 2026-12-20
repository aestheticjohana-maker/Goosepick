// Finds real restaurants with Google Places (New) and turns them into
// GoosePick cards. Runs on the server (Vercel function), so the Google key
// stays secret and the host's exact location never reaches anyone else:
// friends only ever see "0.4 mi" style distances.

import { priceList } from '../src/prices.js';

const GOOGLE = process.env.GOOGLE_PLACES_BASE || 'https://places.googleapis.com/v1'; // override only for local tests

// GoosePick cuisine chips -> Google place types
export const CUISINE_TYPES = {
  'fast food': ['fast_food_restaurant', 'hamburger_restaurant'],
  asian: ['chinese_restaurant', 'japanese_restaurant', 'korean_restaurant', 'thai_restaurant', 'vietnamese_restaurant', 'asian_restaurant', 'ramen_restaurant', 'sushi_restaurant'],
  mexican: ['mexican_restaurant'],
  pizza: ['pizza_restaurant'],
  dessert: ['dessert_shop', 'ice_cream_shop', 'donut_shop', 'dessert_restaurant', 'bakery'],
  american: ['american_restaurant', 'hamburger_restaurant', 'sandwich_shop'],
  italian: ['italian_restaurant'],
  indian: ['indian_restaurant'],
  mediterranean: ['mediterranean_restaurant', 'greek_restaurant', 'middle_eastern_restaurant', 'lebanese_restaurant', 'turkish_restaurant'],
  breakfast: ['breakfast_restaurant', 'brunch_restaurant', 'diner'],
};
const TYPE_TO_CUISINE = Object.fromEntries(Object.entries(CUISINE_TYPES).flatMap(([c, ts]) => ts.map(t => [t, c])));
const PRICE = { PRICE_LEVEL_FREE: 1, PRICE_LEVEL_INEXPENSIVE: 1, PRICE_LEVEL_MODERATE: 2, PRICE_LEVEL_EXPENSIVE: 3, PRICE_LEVEL_VERY_EXPENSIVE: 4 };
const RADIUS = { walk: 1600, 'short drive': 8000, anywhere: 25000 };

const FIELDS = [
  'id', 'displayName', 'primaryType', 'primaryTypeDisplayName', 'types', 'location', 'rating', 'userRatingCount', 'priceLevel',
  'currentOpeningHours.openNow', 'currentOpeningHours.nextCloseTime', 'regularOpeningHours.weekdayDescriptions',
  'photos', 'googleMapsUri', 'nationalPhoneNumber', 'editorialSummary', 'servesVegetarianFood', 'reviews',
].map(f => 'places.' + f).join(',');

const miles = (a, b) => {
  const R = 3958.8, r = x => x * Math.PI / 180;
  const dLat = r(b.latitude - a.latitude), dLng = r(b.longitude - a.longitude);
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(r(a.latitude)) * Math.cos(r(b.latitude)) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
};
const timeText = iso => new Date(iso).toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit', timeZone: TZ }).toLowerCase().replace(':00', '');
let TZ = 'UTC';

function cuisineOf(p) {
  for (const t of [p.primaryType, ...(p.types || [])]) if (TYPE_TO_CUISINE[t]) return TYPE_TO_CUISINE[t];
  return 'american';
}
function hoursOf(p) {
  const c = p.currentOpeningHours;
  if (!c) return { hours: 'hours not listed', soon: false };
  if (c.openNow === false) return { hours: 'closed right now', soon: false };
  if (c.nextCloseTime) {
    const left = (Date.parse(c.nextCloseTime) - Date.now()) / 60000;
    if (left > 20 * 60) return { hours: 'open 24 hours', soon: false };
    return { hours: 'open till ' + timeText(c.nextCloseTime), soon: left < 60 };
  }
  return { hours: c.openNow ? 'open now' : 'hours not listed', soon: false };
}
// short bits of reviews for "what people say", with the reviewer's name (Google requires it)
function quotes(p) {
  return (p.reviews || []).map(r => ({ text: (r.originalText?.text || r.text?.text || '').replace(/\s+/g, ' ').trim(), by: r.authorAttribution?.displayName || 'a Google user', uri: r.authorAttribution?.uri || '' }))
    .filter(q => q.text.length > 20).slice(0, 3)
    .map(q => ({ ...q, text: q.text.length > 160 ? q.text.slice(0, 157).replace(/\s+\S*$/, '') + '...' : q.text }));
}

export function toCard(p, origin) {
  const { hours, soon } = hoursOf(p);
  const cuisine = cuisineOf(p);
  const photos = (p.photos || []).slice(0, 4);
  return {
    id: 'g:' + p.id,
    real: true,
    name: p.displayName?.text || 'a spot',
    cuisine,
    kind: p.primaryTypeDisplayName?.text || '',
    price: PRICE[p.priceLevel] || 0,
    rating: p.rating || 0,
    reviews: p.userRatingCount || 0,
    miles: origin && p.location ? Math.round(miles(origin, p.location) * 10) / 10 : null,
    hours, soon,
    open: p.currentOpeningHours?.openNow !== false,
    diet: p.servesVegetarianFood ? ['vegetarian'] : [],
    phone: p.nationalPhoneNumber || '',
    maps: p.googleMapsUri || '',
    about: p.editorialSummary?.text || '',
    says: quotes(p),
    weekHours: p.regularOpeningHours?.weekdayDescriptions || [],
    photoRefs: photos.map(ph => ph.name),
    photoBy: photos.map(ph => (ph.authorAttributions || []).map(a => ({ name: a.displayName, uri: a.uri }))),
    photos: photos.length ? photos.map((_, i) => ((p.id.charCodeAt(i) || 7) % 97) / 97) : [((p.id.charCodeAt(0) || 7) % 97) / 97],
  };
}

async function google(path, key, body) {
  const res = await fetch(GOOGLE + path, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'X-Goog-Api-Key': key, 'X-Goog-FieldMask': FIELDS },
    body: JSON.stringify(body),
  });
  const json = await res.json().catch(() => ({}));
  if (!res.ok) { const e = new Error(json.error?.message || 'google ' + res.status); e.status = res.status; throw e; }
  return json.places || [];
}

const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const round = v => Math.round(v * 1000) / 1000; // ~100 m; we never need more than that

export const DIETS = ['vegetarian', 'vegan', 'halal', 'gluten-free'];

// body: {lat, lng} or {where}, plus {distance, prices, cuisines, dietary, now, exclude, size, tz}
export async function findPlaces(body, key) {
  TZ = typeof body.tz === 'string' && body.tz.length < 60 ? body.tz : 'UTC';
  try { new Date().toLocaleString('en-US', { timeZone: TZ }); } catch { TZ = 'UTC'; }
  const radius = RADIUS[body.distance] || RADIUS['short drive'];
  const cuisines = (Array.isArray(body.cuisines) ? body.cuisines : []).filter(c => CUISINE_TYPES[c]);
  const size = clamp(+body.size || 20, 5, 20);
  const prices = priceList(body);
  const diets = (Array.isArray(body.dietary) ? body.dietary : []).filter(d => DIETS.includes(d));
  // Google has no "halal" or "gluten-free" field, so diet picks are a text search ("halal vegan pizza near ...")
  const what = (diets.length ? diets.join(' ') + ' ' : '') + (cuisines.length === 1 ? cuisines[0] + ' food' : 'restaurants');
  const exclude = new Set(Array.isArray(body.exclude) ? body.exclude.slice(0, 200) : []);
  let raw, origin = null;

  if (typeof body.where === 'string' && body.where.trim()) {
    const q = body.where.trim().slice(0, 120);
    raw = await google('/places:searchText', key, {
      textQuery: `${what} near ${q}`, pageSize: 20, ...(body.now ? { openNow: true } : {}),
    });
    // distance from the middle of the results, since there's no "you" here
    const pts = raw.map(p => p.location).filter(Boolean);
    if (pts.length) origin = { latitude: pts.reduce((a, p) => a + p.latitude, 0) / pts.length, longitude: pts.reduce((a, p) => a + p.longitude, 0) / pts.length };
  } else {
    const lat = +body.lat, lng = +body.lng;
    if (!isFinite(lat) || !isFinite(lng) || Math.abs(lat) > 90 || Math.abs(lng) > 180) { const e = new Error('need a location'); e.status = 400; throw e; }
    origin = { latitude: round(lat), longitude: round(lng) };
  }
  if (!raw && diets.length) {
    const dLat = radius / 111320, dLng = radius / (111320 * Math.max(0.2, Math.cos(origin.latitude * Math.PI / 180)));
    raw = await google('/places:searchText', key, {
      textQuery: what, pageSize: 20, ...(body.now ? { openNow: true } : {}),
      locationRestriction: { rectangle: { low: { latitude: origin.latitude - dLat, longitude: origin.longitude - dLng }, high: { latitude: origin.latitude + dLat, longitude: origin.longitude + dLng } } },
    });
  } else if (!raw) {
    const types = cuisines.length ? cuisines.flatMap(c => CUISINE_TYPES[c]) : ['restaurant', 'fast_food_restaurant', 'cafe', 'dessert_shop', 'bakery'];
    const ask = rank => google('/places:searchNearby', key, {
      includedTypes: [...new Set(types)].slice(0, 50), maxResultCount: 20, rankPreference: rank,
      locationRestriction: { circle: { center: origin, radius } },
    });
    raw = await ask(exclude.size ? 'DISTANCE' : 'POPULARITY');
    if (exclude.size && raw.every(p => exclude.has('g:' + p.id))) raw = await ask('POPULARITY');
  }

  let cards = raw.map(p => toCard(p, origin))
    .filter(c => !prices.length || !c.price || prices.includes(c.price)) // unknown price stays in
    .filter(c => !body.now || c.open);
  // the text search already matched the diet words, so the card says so
  if (diets.length) cards.forEach(c => { c.diet = [...new Set([...c.diet, ...diets])]; });
  const fresh = cards.filter(c => !exclude.has(c.id));
  if (fresh.length) cards = fresh;
  return cards.slice(0, size);
}

// is this a real photo name from Google? (only these get passed on)
export const PHOTO_NAME = /^places\/[A-Za-z0-9_-]{5,300}\/photos\/[A-Za-z0-9_-]{5,1000}$/;

export async function photoUrl(name, key, width = 800) {
  if (!PHOTO_NAME.test(name)) { const e = new Error('bad photo'); e.status = 400; throw e; }
  const res = await fetch(`${GOOGLE}/${name}/media?maxWidthPx=${clamp(+width || 800, 100, 1600)}&skipHttpRedirect=true`, { headers: { 'X-Goog-Api-Key': key } });
  const json = await res.json().catch(() => ({}));
  if (!res.ok || !json.photoUri) { const e = new Error('no photo'); e.status = res.status === 404 ? 404 : 502; throw e; }
  return json.photoUri;
}

// only signed-in GoosePick people can spend the Google quota
export async function signedIn(req) {
  const url = process.env.SUPABASE_URL || process.env.VITE_SUPABASE_URL;
  const anon = process.env.SUPABASE_ANON_KEY || process.env.VITE_SUPABASE_ANON_KEY;
  if (!url || !anon) return true; // no accounts set up yet (demo)
  const auth = req.headers.get('authorization') || '';
  if (!auth.startsWith('Bearer ')) return false;
  const res = await fetch(url.replace(/\/$/, '') + '/auth/v1/user', { headers: { apikey: anon, Authorization: auth } });
  return res.ok;
}
