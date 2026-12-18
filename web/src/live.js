// Live group picks.
// Every pick is a list of small events (someone joined, voted, left...).
// Each phone keeps the full list and works out the same state from it,
// so nobody's phone is "in charge" and a refresh can always catch up.
//
// Two ways to share events:
//  - Supabase (real phones, needs VITE_SUPABASE_URL + VITE_SUPABASE_ANON_KEY)
//  - this browser only (tabs talk through BroadcastChannel), used when
//    Supabase isn't set up yet, so the app still works as a demo.

import { createClient } from '@supabase/supabase-js';

const SB_URL = import.meta.env.VITE_SUPABASE_URL;
const SB_KEY = import.meta.env.VITE_SUPABASE_ANON_KEY;
export const online = !!(SB_URL && SB_KEY);

let sb = null;
export const db = () => (sb ||= createClient(SB_URL, SB_KEY, { auth: { persistSession: true, autoRefreshToken: true, storageKey: 'gp-auth' } }));

const ABC = 'abcdefghjkmnpqrstuvwxyz23456789';
export const newCode = (n = 8) => {
  const r = crypto.getRandomValues(new Uint8Array(n));
  return Array.from(r, x => ABC[x % ABC.length]).join('');
};

/* ---------- transports ---------- */
const supabaseTransport = {
  async createPick(p) {
    const { error } = await db().from('picks').insert({ id: p.id, host: p.host, settings: p.settings });
    if (error) throw error;
  },
  async getPick(id) {
    // joining with the code is what lets you see a pick (see open_pick in schema.sql)
    const { data, error } = await db().rpc('open_pick', { code: id });
    if (error) throw error;
    return (data && data[0]) || null;
  },
  async post(id, ev) {
    const { error } = await db().from('pick_events').insert({ pick_id: id, actor: ev.actor, kind: ev.kind, data: ev.data || {} });
    if (error) throw error;
  },
  subscribe(id, onRows) {
    let last = 0, stopped = false, busy = false, first = false, again = false;
    const catchUp = async () => {
      if (stopped) return;
      if (busy) { again = true; return; }
      busy = true;
      try {
        const { data } = await db().from('pick_events').select('*').eq('pick_id', id).gt('id', last).order('id');
        if (data && (data.length || !first)) { first = true; if (data.length) last = data[data.length - 1].id; onRows(data); }
      } catch (e) { /* offline for a moment; the next catch up gets it */ }
      busy = false;
      if (again) { again = false; catchUp(); }
    };
    const ch = db().channel('pick-' + id)
      .on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'pick_events', filter: 'pick_id=eq.' + id },
        () => catchUp()) // the poke; rows always come from catchUp, in order
      .subscribe(status => { if (status === 'SUBSCRIBED') catchUp(); });
    // safety net: phones drop sockets when the screen locks
    const t = setInterval(catchUp, 5000);
    const vis = () => document.visibilityState === 'visible' && catchUp();
    document.addEventListener('visibilitychange', vis);
    catchUp();
    return () => { stopped = true; clearInterval(t); document.removeEventListener('visibilitychange', vis); db().removeChannel(ch); };
  },
};

const localTransport = {
  async createPick(p) { localStorage.setItem('gp-pick:' + p.id, JSON.stringify({ ...p, created_at: new Date().toISOString() })); },
  async getPick(id) { const v = localStorage.getItem('gp-pick:' + id); return v ? JSON.parse(v) : null; },
  async post(id, ev) {
    const key = 'gp-ev:' + id, list = JSON.parse(localStorage.getItem(key) || '[]');
    const row = { id: (list.length ? list[list.length - 1].id : 0) + 1, pick_id: id, actor: ev.actor, kind: ev.kind, data: ev.data || {}, created_at: new Date().toISOString() };
    list.push(row);
    localStorage.setItem(key, JSON.stringify(list));
    new BroadcastChannel('gp-' + id).postMessage(row);
    localHandlers.get(id)?.forEach(h => h([row]));
  },
  subscribe(id, onRows) {
    const bc = new BroadcastChannel('gp-' + id);
    bc.onmessage = e => onRows([e.data]);
    if (!localHandlers.has(id)) localHandlers.set(id, new Set());
    localHandlers.get(id).add(onRows);
    setTimeout(() => onRows(JSON.parse(localStorage.getItem('gp-ev:' + id) || '[]')), 0);
    return () => { bc.close(); localHandlers.get(id)?.delete(onRows); };
  },
};
const localHandlers = new Map();

export const transport = online ? supabaseTransport : localTransport;

/* ---------- a connection to one pick ---------- */
// Keeps the event list in order, adds my own events right away (so swiping
// never waits on the network) and swaps them for the real ones when they land.
export function connect(id, onChange) {
  const byId = new Map();
  let pending = [], seq = 0, loaded = false;
  const list = () => [...[...byId.values()].sort((a, b) => a.id - b.id), ...pending];
  const unsub = transport.subscribe(id, rows => {
    let changed = false;
    for (const r of rows) {
      if (byId.has(r.id)) continue;
      byId.set(r.id, r); changed = true;
      if (r.data && r.data.n) pending = pending.filter(p => p.data.n !== r.data.n);
    }
    if (changed || !loaded) { loaded = true; onChange(list()); }
  });
  return {
    events: list,
    post(actor, kind, data = {}) {
      const n = Date.now().toString(36) + (seq++).toString(36) + Math.random().toString(36).slice(2, 6);
      const ev = { id: Infinity, actor, kind, data: { ...data, n }, mine: true };
      pending.push(ev);
      onChange(list());
      const tryPost = (left) => transport.post(id, { actor, kind, data: ev.data }).catch(err => {
        if (left > 0) setTimeout(() => tryPost(left - 1), 1500);
        else { pending = pending.filter(p => p !== ev); onChange(list(), err); }
      });
      tryPost(3);
    },
    close() { unsub(); },
  };
}

/* ---------- turning events into the state of a pick ---------- */
// pick = the row made by the host: {id, host, settings:{st, deck, deckId}}
export function derive(pick, events) {
  const S = {
    host: pick.host, st: pick.settings.st, deck: pick.settings.deck, deckId: pick.settings.deckId,
    places: Object.fromEntries((pick.settings.places || []).map(p => [p.id, p])),
    phase: 'lobby', parts: [], endsAt: null, votes: {}, closed: false, tie: null, rematch: {},
    cancelled: false, nudgedAt: 0, round: 0,
  };
  const part = a => S.parts.find(p => p.id === a);
  const active = a => { const p = part(a); return p && !p.left; };
  for (const ev of events) {
    const d = ev.data || {}, a = ev.actor;
    switch (ev.kind) {
      case 'join':
        if (S.phase === 'lobby' && !part(a) && !S.cancelled) S.parts.push({ id: a, first: d.first || 'friend', user: d.user || '', bot: !!d.bot, left: false });
        break;
      case 'unjoin':
        if (S.phase === 'lobby') S.parts = S.parts.filter(p => p.id !== (d.who || a));
        break;
      case 'leave': {
        const p = part(d.who || a); if (!p) break;
        if (S.phase === 'swiping' && (S.closed || S.parts.filter(x => !x.left).every(x => Object.keys(S.votes[x.id] || {}).length >= S.deck.length))) break; // results are in, too late to change them
        if (S.phase === 'lobby') { S.parts = S.parts.filter(x => x !== p); if (p.id === S.host) S.cancelled = true; }
        else p.left = true;
        break;
      }
      case 'cancel': if (a === S.host && S.phase === 'lobby') S.cancelled = true; break;
      case 'start':
        if (a === S.host && S.phase === 'lobby' && !S.cancelled) { S.phase = 'swiping'; S.endsAt = d.endsAt; }
        break;
      case 'vote':
        if (S.phase === 'swiping' && !S.closed && d.deckId === S.deckId && active(a) && S.deck.includes(d.place)) {
          const mine = (S.votes[a] ||= {});
          // votes go in deck order, one card at a time
          if (!(d.place in mine) && S.deck.indexOf(d.place) === Object.keys(mine).length) mine[d.place] = d.vote === 'goose' ? 'goose' : 'duck';
        }
        break;
      case 'unvote':
        if (S.phase === 'swiping' && !S.closed && d.deckId === S.deckId && S.votes[a]) {
          const keys = Object.keys(S.votes[a]);
          if (keys[keys.length - 1] === d.place) delete S.votes[a][d.place];
        }
        break;
      case 'close': if (S.phase === 'swiping' && d.deckId === S.deckId) S.closed = true; break;
      case 'nudge': S.nudgedAt = Date.parse(ev.created_at || '') || Date.now(); break;
      case 'tie': if (!S.tie && d.deckId === S.deckId && active(a)) S.tie = { mode: d.mode, winner: d.winner }; break;
      case 'rmvote':
        if (S.tie && S.tie.mode === 'rematch' && d.deckId === S.deckId && active(a) && !S.rematch[a]) S.rematch[a] = d.place;
        break;
      case 'redeal':
        if (d.from === S.deckId && active(a) && Array.isArray(d.deck) && d.deck.length) {
          S.deck = d.deck; S.deckId = d.deckId; (d.places || []).forEach(p => { S.places[p.id] = p; }); S.st = d.st || S.st; S.votes = {}; S.closed = false;
          S.tie = null; S.rematch = {}; S.endsAt = d.endsAt; S.round++;
        }
        break;
    }
  }
  S.active = S.parts.filter(p => !p.left);
  S.done = p => Object.keys(S.votes[p.id] || {}).length >= S.deck.length;
  if (S.phase === 'swiping' && (S.closed || (S.active.length && S.active.every(S.done)))) S.phase = 'results';
  return S;
}

// Same answer on every phone: most yes votes, then higher rating, then name.
export function rank(S, lookup) {
  const voters = S.active.filter(p => Object.keys(S.votes[p.id] || {}).length);
  const ranked = S.deck.map(lookup).filter(Boolean).map(pl => {
    const likers = voters.filter(v => S.votes[v.id][pl.id] === 'goose');
    return { p: pl, yes: likers.length, likerIds: likers.map(v => v.id) };
  }).filter(r => r.yes > 0).sort((a, b) => b.yes - a.yes || (b.p.rating || 0) - (a.p.rating || 0) || a.p.name.localeCompare(b.p.name));
  const tied = ranked.filter(r => ranked.length && r.yes === ranked[0].yes);
  return { voters: voters.length, ranked, tied };
}
