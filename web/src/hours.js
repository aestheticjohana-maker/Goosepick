// Reads simple OpenStreetMap opening_hours like "Mo-Fr 11:00-22:00; Sa,Su 10:00-23:30"
// and says if a place is open right now on this phone's clock. Anything fancier -> null (unknown).
const DAYS = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];
const mins = t => { const [h, m] = t.split(':').map(Number); return h * 60 + m; };
function days(spec) {
  const out = new Set();
  for (const part of spec.split(',')) {
    const [a, b] = part.trim().split('-').map(d => DAYS.indexOf(d.trim()));
    if (a < 0 || (b !== undefined && b < 0)) return null;
    if (b === undefined) out.add(a); else for (let d = a; ; d = (d + 1) % 7) { out.add(d); if (d === b) break; }
  }
  return out;
}
export function openNow(rules, now = new Date()) {
  if (!rules || !rules.length) return null;
  if (rules.length === 1 && rules[0] === '24/7') return true;
  const day = now.getDay(), t = now.getHours() * 60 + now.getMinutes();
  let known = false, open = false;
  for (const r of rules) {
    const m = r.match(/^((?:Mo|Tu|We|Th|Fr|Sa|Su)(?:\s*[-,]\s*(?:Mo|Tu|We|Th|Fr|Sa|Su))*)?\s*(off|closed|(?:\d{1,2}:\d{2}-\d{1,2}:\d{2}\+?(?:\s*,\s*\d{1,2}:\d{2}-\d{1,2}:\d{2}\+?)*))$/i);
    if (!m) return null;
    const ds = m[1] ? days(m[1].replace(/\s/g, '')) : new Set([0, 1, 2, 3, 4, 5, 6]);
    if (!ds) return null;
    const ranges = /off|closed/i.test(m[2]) ? [] : m[2].split(',').map(x => x.trim().replace('+', '').split('-').map(mins));
    // today's ranges, plus yesterday's that run past midnight
    if (ds.has(day)) { known = true; open = ranges.some(([a, b]) => b > a ? t >= a && t < b : t >= a); if (!ranges.length) open = false; }
    if (ds.has((day + 6) % 7) && ranges.some(([a, b]) => b <= a && t < b)) { known = true; open = true; }
  }
  return known ? open : false;
}
