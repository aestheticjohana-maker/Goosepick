// Asks our server for real restaurants. Falls back to sample spots when
// Google isn't set up yet, so the app always works.
import { bearer } from './account.js';
import { openNow } from './hours.js';
import { priceList } from './prices.js';
// for a pick happening now, spots we know are closed go to the back of the deck
const openFirst = (list, st) => st.later ? list : [...list].sort((a, b) => (openNow(a.weekHours) === false) - (openNow(b.weekHours) === false));

let available = null; // null = don't know yet

export async function findReal(st, exclude) {
  if (available === null) {
    // is Google set up on the server? ask before asking for location
    try { const r = await fetch('/api/places?probe=1', { method: 'POST' }); available = r.ok; } catch (e) { available = null; }
  }
  if (available === false) return null;
  let where = null;
  if (st.where === 'else') {
    if (!st.somewhere.trim()) throw new Error('type a place to search near.');
    where = { where: st.somewhere.trim() };
  } else {
    where = await here();
  }
  let res;
  try {
    res = await fetch('/api/places', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', ...(await bearer()) },
      body: JSON.stringify({ ...where, distance: st.distance, prices: priceList(st), cuisines: st.cuisines, dietary: st.dietary,
        now: !st.later, exclude: [...exclude], size: st.deckSize, tz: Intl.DateTimeFormat().resolvedOptions().timeZone }),
    });
  } catch (e) { throw new Error("couldn't reach GoosePick. check your internet."); }
  if (res.status === 501 || res.status === 404) { available = false; return null; }
  const json = await res.json().catch(() => ({}));
  if (res.status === 401) throw new Error('sign in again to find spots.');
  if (json.error === 'message') throw new Error(json.message);
  if (res.status === 502) {
    // the free map servers sometimes block our server: ask them straight from this phone
    try {
      const { findPlacesOSM } = await import('../server/osm.js');
      available = true;
      return openFirst(await findPlacesOSM({ ...where, distance: st.distance, prices: priceList(st), cuisines: st.cuisines, dietary: st.dietary, exclude: [...exclude], size: st.deckSize }), st);
    } catch (e) { if (e.show) throw new Error(e.message); }
  }
  if (!res.ok) throw new Error("couldn't load spots right now. try again in a bit.");
  available = true;
  return openFirst(json.places || [], st);
}

// your spot, rounded to about a block. only sent to our server to search, never to friends.
export function here() {
  return new Promise((ok, no) => {
    if (!navigator.geolocation) return no(new Error('this browser can\'t share location. pick "somewhere else" and type a place.'));
    navigator.geolocation.getCurrentPosition(
      p => ok({ lat: Math.round(p.coords.latitude * 1000) / 1000, lng: Math.round(p.coords.longitude * 1000) / 1000 }),
      e => no(new Error(e.code === 1 ? 'location is off for GoosePick. turn it on, or pick "somewhere else" and type a place.' : "couldn't find where you are. try again or type a place.")),
      { enableHighAccuracy: false, timeout: 12000, maximumAge: 5 * 60000 });
  });
}
export const photoSrc = (ref, w = 800) => '/api/photo?name=' + encodeURIComponent(ref) + '&w=' + w;
