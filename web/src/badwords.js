// A small first-pass filter for usernames and names. Not perfect: add words as they come up.
// Stored lightly scrambled (reversed) so the source isn't a wall of slurs.
const LIST = ['kcuf','tihs','hctib','reggin','aggin','kcips','koohc','yknik','dratsab','erohw','tuls','sinep','anigav','nrop','tsipar','izan','reltih','tegaf'].map(w => [...w].reverse().join(''));
// short words only count as a whole piece of the name ("ass" in "classic" is fine)
const SHORT = ['ass','cum','tit','hoe','dick','cunt','cock','fag','sex','piss','kkk'];
export function rude(text) {
  const t = String(text || '').toLowerCase().replace(/[0@]/g, 'o').replace(/[1!|]/g, 'i').replace(/3/g, 'e').replace(/[4]/g, 'a').replace(/[5$]/g, 's').replace(/7/g, 't');
  const flat = t.replace(/[^a-z]/g, '');
  if (LIST.some(w => flat.includes(w))) return true;
  return t.split(/[^a-z]+/).some(piece => SHORT.includes(piece));
}
