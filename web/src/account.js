// Real accounts: sign in with a 6-digit code (email now, phone when it's turned on),
// then a profile with a unique username. Uses Supabase Auth.
import { db, online } from './live.js';

export const accounts = online;
export const phoneOn = import.meta.env.VITE_PHONE_SIGNIN === 'on';

// US numbers can be typed any way; everything else needs a + and country code
export function toPhone(v) {
  const d = String(v).replace(/[^\d+]/g, '');
  if (d.startsWith('+')) return d.length >= 9 ? d : null;
  if (d.length === 10) return '+1' + d;
  if (d.length === 11 && d[0] === '1') return '+' + d;
  return null;
}
export const okEmail = v => /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(String(v).trim());

const friendly = e => {
  const m = (e && (e.message || e.msg || '')).toLowerCase();
  if (e?.status === 429 || m.includes('rate') || m.includes('security purposes')) return 'too many codes asked for. wait a minute and try again.';
  if (m.includes('expired') || m.includes('invalid') || m.includes('token')) return "that code didn't work. check it or get a new one.";
  if (m.includes('phone') && m.includes('provider')) return "phone sign in isn't turned on yet. use email for now.";
  if (m.includes('fetch') || m.includes('network')) return "couldn't reach GoosePick. check your internet.";
  return 'something went wrong. try again.';
};

export async function session() {
  const { data } = await db().auth.getSession();
  return data.session;
}
export async function sendCode(by, contact) {
  const who = by === 'phone' ? { phone: toPhone(contact) } : { email: contact.trim().toLowerCase() };
  // the email may hold a sign-in link instead of a code (Supabase's built-in email
  // can't be changed without your own sender); the link brings people back here
  const back = location.origin + location.pathname + location.search;
  const { error } = await db().auth.signInWithOtp({ ...who, options: { shouldCreateUser: true, emailRedirectTo: back } });
  if (error) throw new Error(friendly(error));
}
export async function verifyCode(by, contact, code) {
  const who = by === 'phone' ? { phone: toPhone(contact), type: 'sms' } : { email: contact.trim().toLowerCase(), type: 'email' };
  const { data, error } = await db().auth.verifyOtp({ ...who, token: code });
  if (error) throw new Error(friendly(error));
  return data.session;
}
// no email or phone: an account that lives on this device only (Supabase anonymous sign-in)
export async function quickStart() {
  const { data, error } = await db().auth.signInAnonymously();
  if (error) throw new Error(friendly(error));
  return data.session;
}
export const isQuick = ses => !!ses?.user?.is_anonymous;
export async function signOut() { try { await db().auth.signOut(); } catch (e) { /* already out */ } }

export async function loadProfile(id) {
  const { data, error } = await db().from('profiles').select('id, username, first_name').eq('id', id).maybeSingle();
  if (error) throw new Error(friendly(error));
  return data && { id: data.id, first: data.first_name, user: data.username };
}
export async function usernameFree(username, myId) {
  const { data, error } = await db().from('profiles').select('id').eq('username', username).maybeSingle();
  if (error) return true; // the save will catch it
  return !data || data.id === myId;
}
export async function saveProfile(id, first, username) {
  const { error } = await db().from('profiles').upsert({ id, first_name: first, username, age_ok: true, updated_at: new Date().toISOString() });
  if (error) {
    if (error.code === '23505') throw new Error('that username is taken. try another.');
    if (error.code === '23514') throw new Error('usernames are 3 to 20 letters, numbers, dots or underscores.');
    throw new Error(friendly(error));
  }
  return { id, first, user: username };
}
export async function deleteAccount() {
  const { error } = await db().rpc('delete_my_account');
  if (error) throw new Error(friendly(error));
  await signOut();
}
// the sign-in pass that the restaurant search needs
export async function bearer() {
  if (!online) return {};
  const s = await session();
  return s ? { Authorization: 'Bearer ' + s.access_token } : {};
}
