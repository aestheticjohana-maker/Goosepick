// Friends, saved groups and in-app invites (real accounts only).
// Everything goes through the functions in supabase/friends.sql, which check
// that you only ever touch your own friends, groups and invites.
import { db } from './live.js';

const oops = e => {
  const m = String(e?.message || '').toLowerCase();
  if (m.includes('fetch') || m.includes('network')) return "couldn't reach GoosePick. check your internet.";
  if (m.includes('could not find the function') || e?.code === 'PGRST202') return "friends aren't set up yet. run friends.sql in Supabase.";
  for (const ok of ['only add friends', 'group names', 'add at least one', 'too many', "lot of groups", 'only the person', 'make your profile']) if (m.includes(ok)) return e.message;
  return 'something went wrong. try again.';
};
async function call(fn, args) {
  const { data, error } = await db().rpc(fn, args);
  if (error) throw new Error(oops(error));
  return data;
}

const person = r => ({ id: r.id, first: r.first_name, user: r.username, status: r.status });

export const listFriends = async () => (await call('my_friends') || []).map(person);
// sent | friends | already | pending | self | not_found | slow_down
export const addFriend = username => call('add_friend', { name: username });
export const answer = (id, yes) => call('answer_friend', { other: id, yes });
export const remove = id => call('remove_friend', { other: id });
export const block = id => call('block_user', { other: id });
export const unblock = id => call('unblock_user', { other: id });

export const listGroups = async () => (await call('my_groups') || []).map(g => ({ id: g.id, name: g.name, members: g.members || [] }));
export const saveGroup = (id, name, members) => call('save_group', { gid: id || null, gname: name, members });
export const deleteGroup = id => call('delete_group', { gid: id });

export const invite = (pick, ids) => ids.length ? call('invite_friends', { p: pick, who: ids }) : 0;
export const listInvites = async () => (await call('my_invites') || []).map(i => ({ pick: i.pick_id, from: { id: i.from_id, first: i.from_first, user: i.from_username }, at: new Date(i.created_at) }));
export const dismiss = pick => call('dismiss_invite', { p: pick });

// a ping when a friend invites you (the list itself always comes from listInvites)
export function watchInvites(me, onPing) {
  const ch = db().channel('invites-' + me)
    .on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'pick_invites', filter: 'to_user=eq.' + me }, () => onPing())
    .subscribe();
  return () => db().removeChannel(ch);
}
