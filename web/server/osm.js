// Free restaurant data from OpenStreetMap (no key, no card).
// Overpass finds places, Nominatim turns a typed place into a spot on the map.
// Data © OpenStreetMap contributors, ODbL. The app shows that credit on every card.

// the main Overpass server is often busy (502/504/429), so fall back to public mirrors
// also runs in the browser (fallback when our server is blocked by the map servers)
import { priceList } from '../src/prices.js';

const browser = typeof window !== 'undefined';
const env = (typeof process !== 'undefined' && process.env) || {};
const SERVERS = env.OSM_OVERPASS_URL ? [env.OSM_OVERPASS_URL] : [
  'https://overpass-api.de/api/interpreter',          // blocks many cloud servers (Dec 2026)
  'https://maps.mail.ru/osm/tools/overpass/api/interpreter', // answered from Vercel, a bit slow
  'https://overpass.kumi.systems/api/interpreter',
];
// from phones, mail.ru answers most reliably; overpass-api.de often refuses browsers
// mail.ru sometimes answers 504 when busy; a second try a moment later usually works
const OVERPASS = browser ? [SERVERS[1], SERVERS[1], SERVERS[0], SERVERS[2]].filter(Boolean) : [SERVERS[0], SERVERS[1], SERVERS[1], SERVERS[2]].filter(Boolean);
const NOMINATIM = env.OSM_NOMINATIM_URL || 'https://nominatim.openstreetmap.org';
// Overpass and Nominatim refuse requests whose User-Agent doesn't name the app, a version and a contact (406)
const UA = 'GoosePick/1.0 (+https://goosepick.vercel.app)';
const RADIUS = { walk: 1600, 'short drive': 8000, anywhere: 20000 };

// OpenStreetMap cuisine words -> GoosePick chips
const CUISINE = {
  mexican: 'mexican', tex_mex: 'mexican', taco: 'mexican', burrito: 'mexican', latin_american: 'mexican',
  pizza: 'pizza',
  ice_cream: 'dessert', dessert: 'dessert', donut: 'dessert', frozen_yogurt: 'dessert', cake: 'dessert', bubble_tea: 'dessert', crepe: 'dessert',
  burger: 'fast food', chicken: 'fast food', fried_chicken: 'fast food', hot_dog: 'fast food', wings: 'fast food', fries: 'fast food',
  american: 'american', sandwich: 'american', bbq: 'american', barbecue: 'american', steak_house: 'american', diner: 'breakfast', regional: 'american',
  italian: 'italian', pasta: 'italian',
  indian: 'indian', nepalese: 'indian', pakistani: 'indian',
  mediterranean: 'mediterranean', greek: 'mediterranean', lebanese: 'mediterranean', turkish: 'mediterranean', kebab: 'mediterranean',
  falafel: 'mediterranean', middle_eastern: 'mediterranean', persian: 'mediterranean',
  breakfast: 'breakfast', pancake: 'breakfast', brunch: 'breakfast', bagel: 'breakfast',
  chinese: 'asian', japanese: 'asian', sushi: 'asian', ramen: 'asian', korean: 'asian', thai: 'asian', vietnamese: 'asian',
  asian: 'asian', noodle: 'asian', pho: 'asian', dumpling: 'asian', filipino: 'asian', malaysian: 'asian', poke: 'asian',
};
const nice = w => w.replace(/_/g, ' ');

const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const miles = (a, b) => {
  const R = 3958.8, r = x => x * Math.PI / 180;
  const h = Math.sin(r(b.lat - a.lat) / 2) ** 2 + Math.cos(r(a.lat)) * Math.cos(r(b.lat)) * Math.sin(r(b.lng - a.lng) / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
};
// one card color per cuisine (6 palette fills, see PHOTO_FILLS in app.js), so a deck reads at a glance
const CUISINE_FILL = { 'fast food': 0, pizza: 1, mexican: 2, asian: 3, dessert: 4, italian: 1, indian: 2, mediterranean: 5, breakfast: 4, american: 0 };
const hue = s => { let h = 0; for (const c of s) h = (h * 31 + c.charCodeAt(0)) % 997; return h / 997; };

function cuisineOf(t) {
  const words = (t.cuisine || '').toLowerCase().split(/[;,]/).map(w => w.trim()).filter(Boolean);
  for (const w of words) if (CUISINE[w]) return { chip: CUISINE[w], word: w };
  if (t.amenity === 'ice_cream') return { chip: 'dessert', word: 'ice cream' };
  if (t.amenity === 'fast_food') return { chip: 'fast food', word: words[0] || '' };
  return { chip: '', word: words[0] || '' };
}
function kindOf(t, c) {
  const base = { restaurant: 'restaurant', fast_food: 'fast food', ice_cream: 'ice cream shop', cafe: 'cafe' }[t.amenity] || 'spot';
  if (!c.word || nice(c.word) === 'ice cream') return base;
  return nice(c.word) + ' ' + (t.amenity === 'fast_food' ? 'spot' : t.amenity === 'cafe' ? 'cafe' : base);
}
function hoursOf(t) {
  const oh = (t.opening_hours || '').trim();
  if (!oh) return { hours: '', week: [] };
  if (oh === '24/7') return { hours: 'open 24 hours', week: [] };
  return { hours: '', week: oh.split(';').map(s => s.trim()).filter(Boolean).slice(0, 8) };
}
const DIETS = { vegetarian: 'diet:vegetarian', vegan: 'diet:vegan', halal: 'diet:halal', 'gluten-free': 'diet:gluten_free' };
// diet tags on the map: "yes"/"only" = they serve it, "limited" = a few options (still counts)
function dietOf(t) {
  const words = ((t.cuisine || '') + ';' + (t.name || '')).toLowerCase();
  const out = Object.entries(DIETS).filter(([, k]) => ['yes', 'only', 'limited'].includes(t[k])).map(([d]) => d);
  if (/vegan/.test(words)) out.push('vegan', 'vegetarian');
  if (/vegetarian/.test(words)) out.push('vegetarian');
  if (/halal/.test(words)) out.push('halal');
  if (/gluten.?free/.test(words)) out.push('gluten-free');
  if (t['diet:vegan'] === 'only') out.push('vegetarian');
  return [...new Set(out)];
}

export function toCard(el, origin) {
  const t = el.tags || {};
  const at = { lat: el.lat ?? el.center?.lat, lng: el.lon ?? el.center?.lon };
  const c = cuisineOf(t);
  const { hours, week } = hoursOf(t);
  const street = t['addr:street'] ? (t['addr:housenumber'] ? t['addr:housenumber'] + ' ' : '') + t['addr:street'] : '';
  const where = [t.name, street, t['addr:city']].filter(Boolean).join(', ');
  const id = 'o:' + el.type[0] + el.id;
  return {
    id, real: true, src: 'osm',
    name: t.name,
    cuisine: c.chip || 'restaurant',
    kind: kindOf(t, c),
    // the map has no prices, but fast food and ice cream are safe to call $
    price: ['fast_food', 'ice_cream'].includes(t.amenity) ? 1 : 0, rating: null, reviews: 0,
    miles: origin && isFinite(at.lat) ? Math.round(miles(origin, at) * 10) / 10 : null,
    hours, soon: false, open: true,
    diet: dietOf(t),
    phone: '',
    maps: 'https://www.google.com/maps/search/?api=1&query=' + encodeURIComponent(street ? where : `${t.name} ${at.lat},${at.lng}`),
    about: [street ? 'on ' + t['addr:street'] : '', t.takeaway === 'yes' ? 'does takeout' : '', t.outdoor_seating === 'yes' ? 'outdoor seating' : '']
      .filter(Boolean).join(' · '),
    says: [], weekHours: week, photoRefs: [], photoBy: [],
    photos: [c.chip in CUISINE_FILL ? (CUISINE_FILL[c.chip] + .5) / 6 : hue(id)],
    // how much the map knows about it: used to put the better-known spots first
    plainCafe: t.amenity === 'cafe' && !c.chip,
    score: ['cuisine', 'opening_hours', 'website', 'phone', 'addr:street', 'brand', 'wikidata'].filter(k => t[k]).length,
  };
}

async function overpass(q) {
  let last = 'overpass'; const tried = [];
  for (const [i, url] of OVERPASS.entries()) {
    if (i && url === OVERPASS[i - 1]) await new Promise(r => setTimeout(r, 1500));
    try {
      const res = await fetch(url, {
        method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded', ...(browser ? {} : { 'User-Agent': UA }) },
        body: 'data=' + encodeURIComponent(q), signal: AbortSignal.timeout(25000),
      });
      if (res.ok) return (await res.json()).elements || [];
      last = 'overpass ' + res.status + ' ' + new URL(url).host; tried.push(last);
    } catch (err) { last = 'overpass ' + (err.name || 'error') + ' ' + new URL(url).host; tried.push(last); }
  }
  const e = new Error(tried.join(' | ') || last); e.status = 502; throw e;
}
async function geocode(text) {
  const u = `${NOMINATIM}/search?format=jsonv2&limit=1&q=${encodeURIComponent(text)}`;
  const res = await fetch(u, { headers: browser ? {} : { 'User-Agent': UA, 'Accept-Language': 'en' } });
  if (!res.ok) { const e = new Error('nominatim ' + res.status); e.status = 502; throw e; }
  const [hit] = await res.json();
  if (!hit) { const e = new Error("couldn't find that place. try a city or address."); e.status = 404; e.show = true; throw e; }
  return { lat: +hit.lat, lng: +hit.lon };
}

const shuffle = a => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };

// body: {lat, lng} or {where}, plus {distance, prices, cuisines, dietary, exclude, size}
export async function findPlacesOSM(body) {
  let origin;
  if (typeof body.where === 'string' && body.where.trim()) origin = await geocode(body.where.trim().slice(0, 120));
  else {
    const lat = +body.lat, lng = +body.lng;
    if (!isFinite(lat) || !isFinite(lng) || Math.abs(lat) > 90 || Math.abs(lng) > 180) { const e = new Error('need a location'); e.status = 400; throw e; }
    origin = { lat: Math.round(lat * 1000) / 1000, lng: Math.round(lng * 1000) / 1000 };
  }
  const radius = RADIUS[body.distance] || RADIUS['short drive'];
  const size = clamp(+body.size || 20, 5, 20);
  const cuisines = Array.isArray(body.cuisines) ? body.cuisines : [];
  const dietary = (Array.isArray(body.dietary) ? body.dietary : []).filter(d => DIETS[d]);
  const exclude = new Set(Array.isArray(body.exclude) ? body.exclude.slice(0, 300) : []);
  const prices = priceList(body);

  // a box is much quicker for Overpass than a circle; the circle is applied below
  const dLat = radius / 111320, dLng = radius / (111320 * Math.max(0.2, Math.cos(origin.lat * Math.PI / 180)));
  const box = [origin.lat - dLat, origin.lng - dLng, origin.lat + dLat, origin.lng + dLng].map(n => n.toFixed(4)).join(',');
  const els = await overpass(`[out:json][timeout:25][bbox:${box}];
(node["amenity"~"^(restaurant|fast_food|ice_cream|cafe)$"]["name"];way["amenity"~"^(restaurant|fast_food|ice_cream|cafe)$"]["name"];);
out center tags 500;`);

  const maxMiles = radius / 1609.34;
  let cards = els.map(el => toCard(el, origin))
    .filter(c => c.miles == null || c.miles <= maxMiles)
    .filter(c => c.name && !c.plainCafe) // plain coffee shops aren't meals
    .filter(c => !cuisines.length || cuisines.includes(c.cuisine))
    .filter(c => dietary.every(d => c.diet.includes(d)))
    .filter(c => !prices.length || !c.price || prices.includes(c.price)); // unknown price stays in
  // one card per name (chains), the closest one
  const seen = new Map();
  for (const c of cards.sort((a, b) => (a.miles ?? 0) - (b.miles ?? 0))) if (!seen.has(c.name.toLowerCase())) seen.set(c.name.toLowerCase(), c);
  cards = [...seen.values()];
  const fresh = cards.filter(c => !exclude.has(c.id));
  if (fresh.length) cards = fresh;
  // a mix: mostly well-known spots, a few surprises
  const known = shuffle(cards.filter(c => c.score >= 2)), rest = shuffle(cards.filter(c => c.score < 2));
  return [...known, ...rest].slice(0, size).map(({ score, plainCafe, ...c }) => c);
}
