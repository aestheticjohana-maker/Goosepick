import { GOOSE } from './goose.js';
import { online, transport, connect, derive, rank, newCode } from './live.js';
import * as acct from './account.js';
import { findReal, photoSrc } from './realplaces.js';
import { openNow } from './hours.js';
import { rude } from './badwords.js';
import * as fr from './friends.js';

{
const $ = s => document.querySelector(s);
const esc = s => String(s).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const rnd = (a, b) => a + Math.random() * (b - a);
const pick = a => a[Math.floor(Math.random() * a.length)];
const shuffle = a => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;

/* ---------- data (mirrors SampleRestaurants.swift + MockPickBackend.swift) ---------- */
const EMOJI = {'fast food':'🍔',asian:'🍜',mexican:'🌮',pizza:'🍕',dessert:'🍦',american:'🥪',italian:'🍝',indian:'🍛',mediterranean:'🥙',breakfast:'🥞'};
const CUISINES = Object.keys(EMOJI);
const DIETS = ['vegetarian','vegan','halal','gluten-free'];
const RAW = [
['Tacos El Gordito','mexican',1,4.7,.4,'open till 2am',0,['vegetarian']],
['Noodle Bar 88','asian',2,4.5,.7,'open till 11',0,['vegetarian','vegan']],
['Slice Society','pizza',1,4.3,.3,'open till midnight',0,['vegetarian']],
['Sundae Service','dessert',1,4.8,.9,'open till 10',1,['vegetarian','gluten-free']],
['Big Bun Burgers','fast food',1,4.1,.5,'open till 1am',0,[]],
['Curry Up','indian',2,4.6,1.8,'open till 10:30',0,['vegetarian','vegan','halal']],
['Pita Pit Stop','mediterranean',1,4.4,.6,'open till 11',0,['vegetarian','vegan','halal']],
["Mama Rosa's",'italian',3,4.6,2.4,'open till 10',0,['vegetarian']],
['Short Stack Diner','breakfast',1,4.2,1.1,'open 24 hours',0,['vegetarian']],
['Seoul Bowl','asian',2,4.7,1.4,'open till 11',0,['gluten-free']],
['Burrito Barn','mexican',1,4.0,2.9,'open till midnight',0,['vegetarian','vegan']],
['Crust Fund','pizza',2,4.5,1.6,'open till 11',0,['vegetarian','gluten-free']],
['The Melt Down','american',1,4.3,.8,'open till 10',1,['vegetarian']],
['Pho Real','asian',1,4.6,2.2,'open till 10:30',0,['gluten-free']],
['Halal Cart Co.','mediterranean',1,4.5,.2,'open till 3am',0,['halal']],
['Dough Bros Donuts','dessert',1,4.4,1.3,'open till 9',0,['vegetarian']],
['Wing Theory','fast food',2,4.2,3.4,'open till 1am',0,['gluten-free']],
['Tandoori Nights','indian',2,4.4,4.1,'open till 11',0,['vegetarian','halal']],
['Green Fork','american',2,4.5,1.9,'open till 9',0,['vegetarian','vegan','gluten-free']],
['Sushi Go Round','asian',3,4.7,3.1,'open till 10',0,['gluten-free']],
['Waffle Wagon','breakfast',1,4.3,2.6,'open till 3',0,['vegetarian']],
["Nonna's Kitchen",'italian',2,4.5,4.6,'open till 10',0,['vegetarian']],
['Quesadilla Queen','mexican',1,4.4,1.0,'open till 11',0,['vegetarian','gluten-free']],
['Boba & Bao','asian',1,4.6,.5,'open till midnight',0,['vegetarian']],
['The Gilded Fig','mediterranean',4,4.8,6.5,'open till 11',0,['vegetarian','vegan','gluten-free']],
['Fry Day','fast food',1,3.9,.9,'open till 2am',0,['vegetarian','vegan']]];
const PLACES = RAW.map(([name,cuisine,price,rating,miles,hours,soon,diet]) => {
  let seed = 0; for (const ch of name) seed = (seed * 31 + ch.codePointAt(0)) % 997;
  const h = seed / 997;
  return {id:name.toLowerCase().replace(/ /g,'-'),name,cuisine,price,rating,miles,hours,soon:!!soon,diet,
    reviews:Math.floor(rating*180)+name.length*7,phone:'555-01'+String(name.length).padStart(2,'0'),
    photos:[0,1,2,3].map(i => (h + i*.07) % 1)};
});
const ABOUT = {"Tacos El Gordito": ["Street tacos on fresh corn tortillas, griddled to order. Late-night counter with a salsa bar.", ["al pastor tacos", "birria quesadilla with consommé", "elote cup"]], "Noodle Bar 88": ["Hand-pulled noodles in rich broths, plus small plates to share.", ["spicy beef noodle soup", "dan dan noodles", "cucumber salad"]], "Slice Society": ["New York style pizza by the slice or the whole pie. Quick, cheap, big slices.", ["pepperoni slice", "hot honey square", "garlic knots"]], "Sundae Service": ["Small-batch ice cream and soft serve with lots of toppings.", ["matcha soft serve", "brown butter sundae", "affogato"]], "Big Bun Burgers": ["Smash burgers, crinkle fries and thick shakes.", ["double smash burger", "animal-style fries", "cookie shake"]], "Curry Up": ["North Indian curries, fresh naan and rice bowls. Lots of vegan options.", ["butter chicken", "chana masala", "garlic naan"]], "Pita Pit Stop": ["Pitas, bowls and plates with house-made hummus and sauces.", ["chicken shawarma pita", "falafel bowl", "loaded fries with garlic sauce"]], "Mama Rosa's": ["Sit-down Italian with fresh pasta and wood-fired dishes. Good for birthdays.", ["vodka rigatoni", "chicken parm", "tiramisu"]], "Short Stack Diner": ["Classic diner breakfast all day, open 24 hours.", ["buttermilk pancakes", "chicken and waffles", "breakfast burrito"]], "Seoul Bowl": ["Korean rice bowls, fried chicken and stews.", ["bibimbap", "Korean fried chicken", "kimchi jjigae"]], "Burrito Barn": ["Big burritos and bowls built your way, cheap and filling.", ["carne asada burrito", "veggie bowl", "chips and guac"]], "Crust Fund": ["Sourdough pizza with creative toppings and gluten-free crust.", ["margherita", "mushroom truffle pie", "burrata salad"]], "The Melt Down": ["Grilled cheese sandwiches and tomato soup, done many ways.", ["classic grilled cheese and tomato soup", "mac and cheese melt", "pesto melt"]], "Pho Real": ["Vietnamese pho, banh mi and fresh rolls.", ["rare beef pho", "lemongrass chicken banh mi", "spring rolls"]], "Halal Cart Co.": ["Halal cart classics over rice with white and red sauce. Open till 3am.", ["chicken over rice", "lamb gyro", "falafel platter"]], "Dough Bros Donuts": ["Fresh yeast and cake donuts, plus coffee.", ["glazed raised donut", "maple bacon bar", "cold brew"]], "Wing Theory": ["Wings in a dozen sauces, from mild to very hot.", ["lemon pepper wings", "honey chipotle wings", "waffle fries"]], "Tandoori Nights": ["Tandoor-cooked dishes and curries, family style.", ["tandoori chicken", "lamb rogan josh", "mango lassi"]], "Green Fork": ["Salads, grain bowls and wraps with mostly plant-based options.", ["harvest bowl", "crispy tofu wrap", "lemon tahini salad"]], "Sushi Go Round": ["Conveyor-belt sushi and hand rolls. Plates priced by color.", ["salmon nigiri", "spicy tuna hand roll", "miso soup"]], "Waffle Wagon": ["Liège waffles, sweet or savory, from a counter that closes mid-afternoon.", ["strawberry nutella waffle", "fried chicken waffle", "biscoff waffle"]], "Nonna's Kitchen": ["Homestyle Italian, big portions to share.", ["lasagna", "chicken marsala", "cannoli"]], "Quesadilla Queen": ["Quesadillas of every kind, plus aguas frescas.", ["birria quesadilla", "mushroom and poblano quesadilla", "horchata"]], "Boba & Bao": ["Bubble tea and steamed bao buns.", ["brown sugar boba milk", "pork belly bao", "taro slush"]], "The Gilded Fig": ["Dressy Mediterranean small plates and wood-grilled mains.", ["whipped feta with honey", "grilled branzino", "lamb kofta"]], "Fry Day": ["Fries and loaded fry baskets with lots of dips.", ["truffle fries", "loaded cheese fries", "sweet potato fries"]]};
PLACES.forEach(p => { const a = ABOUT[p.name]; p.about = a[0]; p.popular = a[1]; });
const openTag = p => { if (p.src !== 'osm' || A.s?.st?.later) return ''; const o = p.hours === 'open 24 hours' ? true : openNow(p.weekHours); return o === true ? 'open now' : o === false ? 'closed now' : ''; };
const info = p => [p.rating ? p.rating.toFixed(1)+' ★' : p.src === 'osm' ? openTag(p) : 'new', p.kind && p.real ? p.kind.toLowerCase() : p.cuisine, p.price ? '$'.repeat(p.price) : '', p.miles == null ? '' : p.miles<.2?'right here':p.miles.toFixed(1)+' mi'].filter(Boolean).join(' · ');
// every place this phone knows: the sample ones plus real ones from picks
const KNOWN = new Map(PLACES.map(p => [p.id, p]));
const remember = p => { if (p && p.id) KNOWN.set(p.id, p); return p; };
const placeById = id => KNOWN.get(id);
const stubPlace = n => ({id:'n:'+n, name:n, cuisine:'american', price:0, rating:0, miles:null, hours:'', soon:false, diet:[], reviews:0, photos:[(n.length%13)/13], about:'', popular:[], says:[]});
const PHOTO_FILLS = ['--mint','--creamsicle','--butter','--blush','--lav','--skyp'];
const photoBg = hue => `var(${PHOTO_FILLS[Math.floor(((hue%1)+1)%1*6)%6]})`;
const realImg = (p, i, w) => p.real && p.photoRefs && p.photoRefs[i] ? `<img class="pimg" src="${esc(photoSrc(p.photoRefs[i], w))}" alt="" loading="lazy" onerror="this.remove()">` : '';
const photo = (p, i=0) => `<div class="photo" style="background:${photoBg(p.photos[i]||p.photos[0])}"><span>${EMOJI[p.cuisine]||'🍽️'}</span>${realImg(p, i, 900)}</div>`;
const thumb = (p, s, r) => `<div class="thumb" style="width:${s}px;height:${s}px;border-radius:${r}px;background:${photoBg(p.photos[0])}"><span style="font-size:${s*.5}px">${EMOJI[p.cuisine]||'🍽️'}</span>${s >= 40 ? realImg(p, 0, 200) : ''}</div>`;

const ME = {id:'me',first:'you',user:'you'};
const FRIENDS = [['f-maya','Maya','mayaeats'],['f-jake','Jake','jakeb'],['f-priya','Priya','priyap'],['f-leo','Leo','leo.k'],
  ['f-sam','Sam','samwich'],['f-ava','Ava','ava_r'],['f-noah','Noah','noahhh'],['f-zoe','Zoe','zoe.z']].map(([id,first,user])=>({id,first,user}));
const TASTES = {'f-maya':['mexican','asian','dessert'],'f-jake':['fast food','pizza','american'],'f-priya':['indian','asian','mediterranean'],
  'f-leo':['pizza','italian','mexican'],'f-sam':['american','breakfast','fast food'],'f-ava':['dessert','asian','italian'],
  'f-noah':['mexican','mediterranean','pizza'],'f-zoe':['asian','breakfast','dessert']};
const friend = id => id === 'me' ? ME : FRIENDS.find(f => f.id === id) || A.friends.find(f => f.id === id) || A.people[id] || {id, first:'friend', user:''};
// people you can invite and put in groups: your real friends, or the sample friends in the demo
const myFriends = () => DEMO ? FRIENDS : A.friends.filter(f => f.status === 'friends');
const requests = () => DEMO ? [] : A.friends.filter(f => f.status === 'incoming');
// who this phone is. made once, kept forever (real accounts come later)
// who this person is: their account id when accounts are on, otherwise an id made once for this phone
let MY_ID = online ? null : (() => { try { let v = localStorage.getItem('gp-id'); if (!v) { v = 'u-' + newCode(12); localStorage.setItem('gp-id', v); } return v; } catch (e) { return 'u-' + newCode(12); } })();

/* ---------- app state ---------- */
// sample friends, groups and history only in the no-accounts demo; real users start fresh
const DEMO = !acct.accounts;
const A = {people:{}, installSeen:false, installEvt:null, cal:null, snaps:[], screen:'welcome', user:null, auth:null, history:[], groups:!DEMO?[]:[{id:'g-roomies',name:'roommates',members:['f-maya','f-priya','f-ava'],streak:4},{id:'g-lunch',name:'lunch crew',members:['f-jake','f-leo','f-sam','f-noah'],streak:2}],
  outfit:'none', earned:new Set(DEMO?['first','streak','snap']:[]), top:DEMO?['Seoul Bowl','Boba & Bao','Slice Society','Crust Fund','Halal Cart Co.']:[], pending:DEMO?{place:'Pho Real', who:'roommates'}:null, rank:null, wrap:0, cheered:false,
  lastPrice:2, s:null, sheet:null, forceTie:false, menu:false,
  friends:[], invites:[], fr:{name:'', msg:null, busy:false}, gdraft:null};
let timers = [];
const later = (fn, ms) => { const t = setTimeout(fn, ms); timers.push(t); return t; };
const clearTimers = () => { timers.forEach(clearTimeout); timers = []; };

const defaults = () => ({later:false, laterAt:'', where:'near', somewhere:'', distance:'short drive', maxPrice:A.lastPrice, minutes:10,
  cuisines:[], dietary:[], showWho:false, deckSize:20, speed:false, more:false});

/* ---------- small views ---------- */
function avatar(f, size, progress, extraCls='') {
  if (!f) return `<div class="av empty ${extraCls}" style="width:${size}px;height:${size}px"></div>`;
  let ring = '';
  if (progress != null) {
    const r = 50, c = 2*Math.PI*r, p = Math.max(0, Math.min(1, progress));
    ring = `<svg viewBox="-5 -5 110 110"><circle cx="50" cy="50" r="${r}" stroke="color-mix(in srgb,var(--hl) 60%,transparent)"/><circle cx="50" cy="50" r="${r}" stroke="var(--beak)" stroke-linecap="round" stroke-dasharray="${c}" stroke-dashoffset="${c*(1-p)}" style="transition:stroke-dashoffset .35s"/></svg>`;
  }
  const pal = ['var(--creamsicle)','var(--mint)','var(--skyp)','var(--blush)','var(--butter)','var(--lav)'];
  let hsh = 0; for (const ch of f.first) hsh = (hsh*7 + ch.charCodeAt(0)) % 997;
  return `<div class="av ${extraCls}" style="width:${size}px;height:${size}px;font-size:${size*.42}px;background:${pal[hsh % pal.length]}">${esc(f.first[0].toUpperCase())}${ring}</div>`;
}
function stack(people, size, progress, deck) {
  const shown = people.slice(0, 5), extra = people.length - shown.length;
  return `<div class="stack ${progress?'':'ov'}" style="gap:${progress?Math.round(size*.35):0}px">${shown.map((p,i)=>`<div style="margin-left:${!progress&&i?-size*.3:0}px">${avatar(p.f||p, size, progress ? (p.finished ? 1 : p.swiped/Math.max(deck,1)) : null)}</div>`).join('')}${extra>0?`<div class="av" style="width:${size}px;height:${size}px;font-size:${size*.36}px;background:var(--cream);margin-left:${progress?0:-size*.3}px">+${extra}</div>`:''}</div>`;
}
const chip = (label, on, act) => `<button class="chip ${on?'on':''}" data-a="${act}" aria-pressed="${on}">${esc(label)}</button>`;
const xBtn = (act, ph) => `<button class="x ${ph?'ph':''}" data-a="${act}" aria-label="close"><svg width="14" height="14" viewBox="0 0 14 14"><path d="M2 2l10 10M12 2L2 12" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/></svg></button>`;
const dotsBtn = (ph) => `<button data-a="menu" aria-label="more" style="width:36px;height:32px;display:flex;align-items:center;justify-content:center;color:${ph?'#fff':'var(--crayon)'}"><svg width="20" height="5" viewBox="0 0 20 5" fill="currentColor"><circle cx="2.5" cy="2.5" r="2.3"/><circle cx="10" cy="2.5" r="2.3"/><circle cx="17.5" cy="2.5" r="2.3"/></svg></button>`;
let gid = 0;
const gooseImg = (size, cls='', walk='', id='') => `<span class="gz ${cls}" ${id?`id="${id}"`:''} data-a="goose" role="button" aria-label="goose, tap to honk" style="width:${size}px;height:${size}px"><span class="bub"></span><span class="gzw ${walk}" style="display:block"><span class="gzh" style="display:block"><span class="gzin" style="display:block;animation-delay:${-(gid++%5)*2.1}s"><img src="${GOOSE}" alt="">${A.outfit!=='none'?`<svg class="fit" viewBox="0 0 320 320">${OUTFITS[A.outfit].svg}</svg>`:''}<i class="lid" style="animation-delay:${-(gid%4)*1.1}s"></i></span></span></span></span>`;
const HONKS = ['honk!','HONK','honk honk','hi!','hungry?'];
const OL = 'stroke="#2A211B" stroke-width="7" stroke-linejoin="round"';
const OUTFITS = {
  none:{name:'none', need:0, svg:''},
  scarf:{name:'scarf', need:1, svg:`<path d="M124 92 Q162 112 206 96 L210 118 Q164 136 122 114 Z" fill="#FDB467" ${OL}/><path d="M186 112 L196 158 L176 160 L170 116 Z" fill="#FDB467" ${OL}/><path d="M140 103 L146 121 M164 108 L168 127" stroke="#F9E46F" stroke-width="6" stroke-linecap="round"/>`},
  chef:{name:'chef hat', need:3, svg:`<path d="M126 26 C104 18 108 -12 132 -8 C136 -30 172 -30 176 -10 C200 -14 204 18 184 24 Z" fill="#FFFFFF" ${OL}/><path d="M126 22 L184 20 L186 34 Q156 40 126 36 Z" fill="#FFFFFF" ${OL}/>`},
  beanie:{name:'beanie', need:5, svg:`<path d="M118 34 C116 -6 192 -10 194 30 Z" fill="#D6E499" ${OL}/><rect x="112" y="24" width="88" height="18" rx="9" fill="#F9E46F" ${OL}/><circle cx="156" cy="-6" r="11" fill="#FDB467" ${OL}/>`},
  bow:{name:'bow', need:7, svg:`<g transform="translate(156 10) scale(1.45) translate(-156 -10)"><path d="M156 10 L128 -6 L130 28 Z M156 10 L184 -6 L182 28 Z" fill="#F9D5DA" stroke="#2A211B" stroke-width="5" stroke-linejoin="round"/><circle cx="156" cy="10" r="8" fill="#FDB467" stroke="#2A211B" stroke-width="4.5"/></g>`},
};
const STICKERS = [
  {id:'first', icon:'🥚', name:'first pick', how:'finish your first pick', bg:'--butter'},
  {id:'streak', icon:'🔥', name:'4 week streak', how:'eat with a group 4 weeks in a row', bg:'--creamsicle'},
  {id:'snap', icon:'📸', name:'food diary', how:'snap 5 meals on your calendar', bg:'--skyp'},
  {id:'speed', icon:'⚡', name:'speed demon', how:'finish a speed pick', bg:'--butter'},
  {id:'rank', icon:'⭐', name:'taste maker', how:'rank a spot on your top list', bg:'--mint'},
  {id:'wrapped', icon:'🎁', name:'wrapped 2026', how:'open your 2026 wrapped', bg:'--blush'},
  {id:'explorer', icon:'🧭', name:'explorer', how:'try 10 new spots (7 of 10)', bg:'--mint'},
  {id:'night', icon:'🌙', name:'night owl', how:'pick after 10pm', bg:'--lav'},
];
const FEED = [
  {who:'f-maya', text:"Maya's group picked Sushi Go Round", when:'2h'},
  {who:'f-leo', text:'Leo earned the speed demon sticker', when:'5h'},
  {who:'f-zoe', text:'Zoe went to Waffle Wagon with 3 friends', when:'yesterday'},
];
function earn(id) { if (A.earned.has(id)) return; A.earned.add(id); const st = STICKERS.find(x=>x.id===id); later(() => toast(`new sticker: ${st.icon} ${st.name}`), 500); }
const P_ = n => [...KNOWN.values()].find(p => p.name === n) || stubPlace(n);
function gooseDo(el, kind, text) {
  if (typeof el === 'string') el = $(el); if (!el) return;
  el.classList.remove('honk','yum','meh'); void el.offsetWidth; el.classList.add(kind);
  const b = el.querySelector('.bub'); if (text) { b.textContent = text; b.classList.add('on'); clearTimeout(el.bt); el.bt = setTimeout(() => b.classList.remove('on'), 900); }
  setTimeout(() => el.classList.remove(kind), 750);
}
function mealTime() { const h = new Date().getHours(); return h>=7&&h<=9?'breakfast':h>=11&&h<=13?'lunch':h>=17&&h<=20?'dinner':(h>=22||h<=1)?'late night snack':null; }
function toast(msg) { const o = $('#phone'); o.querySelector('.toast')?.remove(); const t = document.createElement('div'); t.className='toast'; t.textContent = msg; o.appendChild(t); setTimeout(()=>t.remove(), 2600); }
function fmtCd(s) { if (!s || !s.endsAt) return ''; const left = Math.max(0, Math.ceil((s.endsAt - Date.now())/1000)); return `${Math.floor(left/60)}:${String(left%60).padStart(2,'0')}`; }
function relDate(d) { const m = Math.round((Date.now()-d)/60000); return m < 1 ? 'just now' : m < 60 ? `${m} min ago` : 'today'; }

/* ---------- screens ---------- */
const V = {};
/* ---------- welcome + sign up / log in ---------- */
const isDark = () => { const r = document.documentElement; return r.dataset.theme ? r.dataset.theme === 'dark' : matchMedia('(prefers-color-scheme: dark)').matches; };
const themeBtn = () => `<button class="theme" data-a="theme" aria-label="switch to ${isDark()?'light':'dark'} mode">${isDark()
  ? '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><circle cx="12" cy="12" r="4.5"/><path d="M12 2v2.5M12 19.5V22M2 12h2.5M19.5 12H22M4.9 4.9l1.8 1.8M17.3 17.3l1.8 1.8M4.9 19.1l1.8-1.8M17.3 6.7l1.8-1.8"/></svg>light mode'
  : '<svg width="15" height="15" viewBox="0 0 24 24" fill="currentColor"><path d="M20.5 14.5A8.5 8.5 0 019.5 3.5a8.5 8.5 0 1011 11z"/></svg>dark mode'}</button>`;
const cloud = (x, y, w, o) => `<g opacity="${o}"><rect x="${x}" y="${y}" width="${w}" height="${w*.22}" rx="${w*.11}"/><circle cx="${x+w*.32}" cy="${y+w*.02}" r="${w*.17}"/><circle cx="${x+w*.58}" cy="${y-w*.02}" r="${w*.22}"/><circle cx="${x+w*.8}" cy="${y+w*.07}" r="${w*.13}"/></g>`;
const scene = () => sceneWide() + sceneTall();
const sceneTall = () => { const d = isDark(); return `<svg class="scene tall" viewBox="0 0 390 844" preserveAspectRatio="xMidYMax slice" aria-hidden="true">
  <rect width="390" height="844" fill="var(--sky1)"/>
  ${d?`<circle cx="300" cy="250" r="34" fill="#F3EEE8" opacity=".92"/><circle cx="314" cy="240" r="30" fill="var(--sky1)" opacity=".9"/>`+[[40,120],[90,210],[200,150],[350,120],[250,330],[30,330],[150,290],[330,420],[70,450]].map(([x,y])=>`<circle cx="${x}" cy="${y}" r="1.6" fill="#F3EEE8" opacity=".8"/>`).join(''):''}
  <g fill="var(--cloud)">${cloud(230,268,150,d?.35:1)}${cloud(-40,300,170,d?.3:.95)}${cloud(260,420,150,d?.3:.95)}${cloud(-30,520,210,d?.25:.9)}</g>
  <path d="M-10 590 Q110 520 250 560 T400 540 V844 H-10Z" fill="var(--h3)"/>
  <path d="M-10 650 Q90 596 210 636 T400 610 V844 H-10Z" fill="var(--h2)"/>
  <path d="M-10 712 Q150 640 270 690 T400 676 V844 H-10Z" fill="var(--h1)"/>
  <g stroke-width="2.6" stroke-linecap="round" fill="none">${[[34,744,1],[96,768,2],[300,738,1],[352,778,2],[190,792,1],[250,822,2],[60,818,1],[140,720,2],[330,710,1],[230,600,2],[90,630,2],[320,580,2]].map(([x,y,c])=>`<path stroke="var(--${c===1?'tuft':'tuft2'})" d="M${x-5} ${y} L${x-2} ${y-9} M${x} ${y} L${x} ${y-12} M${x+5} ${y} L${x+2} ${y-9}"/>`).join('')}</g>
  ${[[70,790],[318,756],[205,822],[150,760]].map(([x,y])=>`<g opacity="${d?.55:1}"><circle cx="${x}" cy="${y}" r="5.5" fill="#fff"/><circle cx="${x}" cy="${y}" r="2.2" fill="#F5C542"/></g>`).join('')}
</svg>`; };
const sceneWide = () => { const d = isDark(); const R = (n, f) => Array.from({length:n}, (_, i) => f(i));
  const tufts = [[80,790,1],[200,840,2],[330,760,2],[470,820,1],[610,870,2],[760,780,1],[900,850,2],[1040,800,1],[1180,860,2],[1320,780,1],[1400,840,2],[140,720,2],[560,740,2],[980,730,2],[1260,700,2]];
  return `<svg class="scene wide" viewBox="0 0 1440 900" preserveAspectRatio="xMidYMax slice" aria-hidden="true">
  <rect width="1440" height="900" fill="var(--sky1)"/>
  ${d?`<circle cx="1180" cy="150" r="40" fill="#F3EEE8" opacity=".92"/><circle cx="1198" cy="138" r="35" fill="var(--sky1)" opacity=".9"/>`+[[80,90],[220,200],[400,120],[560,60],[760,140],[900,70],[1040,220],[1300,90],[1380,260],[120,330],[620,300],[1240,380],[330,420],[860,380]].map(([x,y])=>`<circle cx="${x}" cy="${y}" r="2" fill="#F3EEE8" opacity=".8"/>`).join(''):''}
  <g fill="var(--cloud)">${cloud(90,170,230,d?.35:1)}${cloud(470,90,170,d?.3:.95)}${cloud(1000,250,240,d?.3:1)}${cloud(1260,120,150,d?.3:.9)}${cloud(-60,420,260,d?.25:.9)}${cloud(1180,460,230,d?.25:.9)}</g>
  <path d="M-10 640 Q300 560 640 610 T1450 580 V900 H-10Z" fill="var(--h3)"/>
  <path d="M-10 700 Q260 640 560 690 T1450 660 V900 H-10Z" fill="var(--h2)"/>
  <path d="M-10 770 Q400 690 760 740 T1450 730 V900 H-10Z" fill="var(--h1)"/>
  <g stroke-width="3" stroke-linecap="round" fill="none">${tufts.map(([x,y,c])=>`<path stroke="var(--${c===1?'tuft':'tuft2'})" d="M${x-6} ${y} L${x-2} ${y-11} M${x} ${y} L${x} ${y-14} M${x+6} ${y} L${x+2} ${y-11}"/>`).join('')}</g>
  ${[[150,850],[420,880],[700,810],[980,870],[1240,830],[1360,880]].map(([x,y])=>`<g opacity="${d?.55:1}"><circle cx="${x}" cy="${y}" r="7" fill="#fff"/><circle cx="${x}" cy="${y}" r="2.8" fill="#F5C542"/></g>`).join('')}
</svg>`; };
V.welcome = () => `<div class="scr" style="animation:none">${scene()}
  <div style="position:absolute;top:44px;right:18px;z-index:2">${themeBtn()}</div>
  <div class="wel" style="position:relative;flex:1;display:flex;flex-direction:column;align-items:center;text-align:center;padding:90px 24px 28px">
    <div class="wel-top" style="flex:1"></div>
    <div class="wel-goose" style="margin:0 auto 6px">${gooseImg(150,'wob','stroll')}</div>
    <h1 class="logo">GoosePick</h1>
    <div class="wel-tag" style="margin-top:12px;color:var(--crayon);opacity:.78;max-width:260px">swipe on food spots with friends. only the ones everyone likes win.</div>
    <div class="wel-mid" style="flex:1.3"></div>
    <div class="wel-btns" style="width:100%;display:flex;flex-direction:column;gap:12px">
      ${A.joinCode?`<div class="bold" style="background:var(--feather);border-radius:16px;padding:12px 14px">a friend invited you to a pick! ${acct.accounts?'sign up or log in':'make a quick profile'} to join.</div>`:''}
      ${acct.accounts ? `<button class="btn beak" data-a="auth:signup">sign up</button>
      <button class="btn" style="background:var(--feather)" data-a="auth:login">log in</button>`
      : `<button class="btn beak" data-a="auth:signup">${A.joinCode?'join the pick':'get started'}</button>`}
    </div>
  </div></div>`;
V.splash = () => `<div class="scr" style="align-items:center;justify-content:center;animation:none">${gooseImg(120,'wob')}</div>`;
V.auth = () => {
  const au = A.auth, su = au.mode !== 'login';
  const back = `<button class="x" data-a="authBack" aria-label="back"><svg width="10" height="16" viewBox="0 0 10 16" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M8 2L2 8l6 6"/></svg></button>`;
  const err = au.err ? `<div class="small" role="alert" style="color:var(--deep);font-weight:700">${esc(au.err)}</div>` : '';
  let body;
  if (au.step === 'contact') {
    body = `<h1 class="big">${su?'make an account':'welcome back'}</h1>
      <div class="small" style="font-size:15px">${au.by==='phone'?"we'll text you a 6-digit code.":"we'll email you a sign-in link."} no passwords.${su?' or skip email: your account then lives on this phone only.':''}</div>
      ${acct.phoneOn?`<div class="chips">${chip('phone',au.by==='phone','by:phone')}${chip('email',au.by==='email','by:email')}</div>`:''}
      <input class="field" id="contact" ${au.by==='phone'?'type="tel" inputmode="tel" autocomplete="tel" placeholder="(555) 555-0123"':'type="email" inputmode="email" autocomplete="email" placeholder="you@school.edu"'} value="${esc(au.contact)}" autocapitalize="none">
      ${err}<div style="flex:1"></div>
      <button class="btn beak" data-a="sendCode" ${contactOk(au)&&!au.busy?'':'disabled'}>${au.busy?'sending...':`send ${au.by==='email'?'email':'code'}`}</button>
      ${su?`<button class="btn out" data-a="quickStart" ${au.busy?'disabled':''}>no email? just pick a username</button>`:''}
      <button class="small" data-a="auth:${su?'login':'signup'}" style="padding:6px">${su?'already have an account? <b style="color:var(--deep)">log in</b>':'new here? <b style="color:var(--deep)">sign up</b>'}</button>`;
  } else if (au.step === 'code') {
    const wait = Math.max(0, 60 - Math.floor((Date.now() - au.sentAt)/1000));
    body = `<h1 class="big">${au.by==='email'?'check your email':'enter the code'}</h1>
      <div class="small" style="font-size:15px">${au.by==='email'?`we emailed ${esc(au.contact)}. tap the sign-in link in it, or type the code if there is one. check spam too.`:`we sent 6 digits to ${esc(au.contact)}.`}</div>
      <input class="field code" id="code" inputmode="numeric" maxlength="6" placeholder="······" value="${esc(au.code)}" autocomplete="one-time-code">
      ${err}
      <button class="small" data-a="resend" ${wait?'disabled':''} style="padding:6px;align-self:flex-start" data-wait>${wait?`new code in ${wait}s`:'<b style="color:var(--deep)">send a new code</b>'}</button>
      <div style="flex:1"></div>
      <button class="btn beak" data-a="verify" ${au.code.length===6&&!au.busy?'':'disabled'}>${au.busy?'checking...':'next'}</button>`;
  } else {
    const ok = au.name.trim() && /^[a-z0-9._]{3,20}$/.test(au.user) && au.age && !au.busy;
    const edit = au.mode === 'edit';
    body = `<h1 class="big">${edit?'edit your profile':'what should friends call you?'}</h1>
    <div style="display:flex;align-items:center;gap:14px">${avatar({first:au.name.trim()||'?'},64)}<div class="small">photo is optional. your initial shows until you add one.</div></div>
    <input class="field" id="pname" placeholder="first name" value="${esc(au.name)}" autocomplete="given-name" maxlength="24">
    <div style="position:relative"><span style="position:absolute;left:14px;top:14px;color:var(--gray)">@</span><input class="field" id="puser" placeholder="username" style="padding-left:30px" value="${esc(au.user)}" autocomplete="off" autocapitalize="none" maxlength="20"></div>
    <div class="small">3 to 20 letters, numbers, dots or underscores. friends find you by it. you can change it later.</div>
    ${edit?'':`<button class="check" data-a="age"><i class="${au.age?'on':''}">${au.age?'✓':''}</i>I'm 13 or older</button>`}
    ${err}<div style="flex:1"></div>
    <button class="btn beak" data-a="finishSignup" ${ok?'':'disabled'}>${au.busy?'saving...':edit?'save':"let's eat"}</button>`;
  }
  return `<div class="scr pad" style="padding-top:44px;padding-bottom:24px;gap:16px">
    <div style="display:flex;justify-content:space-between;align-items:center">${back}${themeBtn()}</div>${body}</div>`;
};
const contactOk = au => au.by === 'phone' ? !!acct.toPhone(au.contact) : acct.okEmail(au.contact);


/* ---------- food calendar ---------- */
const dayKey = d => `${d.getFullYear()}-${d.getMonth()+1}-${d.getDate()}`;
const MONTHS = ['January','February','March','April','May','June','July','August','September','October','November','December'];
const tabBar = on => `<nav class="tabbar" aria-label="tabs">
  <button class="${on==='home'?'on':''}" data-a="tab:home"><svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><path d="M7 2v8a2 2 0 002 2h0a2 2 0 002-2V2M9 12v10M17 22V2c-2.5 1-4 3.5-4 7v4h4"/></svg>pick</button>
  <button class="${on==='calendar'?'on':''}" data-a="tab:calendar"><svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><rect x="3" y="4.5" width="18" height="17" rx="4"/><path d="M3 10h18M8 2.5v4M16 2.5v4"/></svg>calendar</button>
  <button class="${on==='friends'?'on':''}" data-a="tab:friends" style="position:relative"><svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><circle cx="9" cy="8" r="3.6"/><path d="M2.5 20.5c.6-3.6 3.2-5.6 6.5-5.6s5.9 2 6.5 5.6"/><path d="M15.5 4.6a3.4 3.4 0 010 6.6M18 15.2c2 .7 3.2 2.5 3.5 5.3"/></svg>friends${requests().length?`<span class="badge" aria-label="${requests().length} friend requests">${requests().length}</span>`:''}</button></nav>`;
function seedSnaps() {
  const at = (off, h, m) => { const d = new Date(); d.setDate(d.getDate()+off); d.setHours(h, m, 0, 0); return d; };
  const P = n => PLACES.find(p => p.name === n);
  return [
    [-1,19,40,'me','tacos','Tacos El Gordito',['f-maya','f-jake']],
    [-1,19,52,'f-maya','tacos','Tacos El Gordito',['me','f-jake']],
    [-2,15,10,'me','soft serve','Sundae Service',[]],
    [-2,16,5,'f-zoe','taro boba','Boba & Bao',['f-ava']],
    [-3,13,20,'f-jake','double cheeseburger','Big Bun Burgers',[]],
    [-4,18,30,'me','pho','Pho Real',['f-priya']],
    [-5,20,0,'f-priya','paneer curry','Curry Up',['f-noah']],
    [-6,12,15,'me','pepperoni slice','Slice Society',['f-jake','f-leo','f-sam','f-noah']],
    [-8,10,0,'me','pancakes','Short Stack Diner',[]],
    [-11,17,45,'me','boba + bao','Boba & Bao',['f-ava','f-zoe']],
    [-13,21,30,'me','falafel wrap','Halal Cart Co.',['f-maya']],
  ].map(([o,h,m,by,what,place,withIds],i) => { const p = P(place); return {id:'s'+i, at:at(o,h,m), by, what, place, with:withIds, photo:null, emoji:EMOJI[p.cuisine], hue:p.photos[0]}; });
}
const snapThumb = (sn, size, r) => sn.photo
  ? `<div class="thumb" style="width:${size}px;height:${size}px;border-radius:${r}px"><img class="snapimg" src="${sn.photo}" alt=""></div>`
  : `<div class="thumb" style="width:${size}px;height:${size}px;border-radius:${r}px;background:${photoBg(sn.hue)}"><span style="font-size:${size*.5}px">${sn.emoji}</span></div>`;
const timeText = d => d.toLocaleTimeString('en-US',{hour:'numeric',minute:'2-digit'}).toLowerCase();
const shortDate = d => d.toLocaleDateString('en-US',{month:'short',day:'numeric'});
const nameList = ids => { const n = ids.filter(i=>i!=='me').map(i=>friend(i).first); if (ids.includes('me')) n.unshift('you');
  return n.length<=2 ? n.join(' and ') : `${n[0]}, ${n[1]} and ${n.length-2} other${n.length-2===1?'':'s'}`; };
V.calendar = () => {
  const c = A.cal, mine = c.view === 'me';
  const list = A.snaps.filter(sn => mine ? sn.by === 'me' : sn.by !== 'me').sort((a,b) => b.at - a.at);
  const byDay = {}; list.forEach(sn => (byDay[dayKey(sn.at)] ||= []).push(sn));
  const first = new Date(c.y, c.m, 1), days = new Date(c.y, c.m+1, 0).getDate(), today = new Date(); today.setHours(0,0,0,0);
  let cells = Array.from({length:first.getDay()}, () => '<div></div>').join('');
  for (let d = 1; d <= days; d++) {
    const date = new Date(c.y, c.m, d), k = dayKey(date), sns = byDay[k] || [], fut = date > today;
    const top = sns[0];
    cells += `<button class="day ${+date===+today?'today':''} ${c.sel===k?'sel':''} ${fut?'future':''}" data-a="${fut?'':'day:'+k}" aria-label="${MONTHS[c.m]} ${d}${sns.length?`, ${sns.length} snap${sns.length>1?'s':''}`:''}">
      ${top ? (top.photo ? `<img src="${top.photo}" alt="">` : `<div style="position:absolute;inset:0;background:${photoBg(top.hue)};display:flex;align-items:center;justify-content:center;font-size:24px">${top.emoji}</div>`) : d}
      ${sns.length > 1 ? `<span class="n">${sns.length}</span>` : ''}</button>`;
  }
  const shown = list.filter(sn => (!c.sel || dayKey(sn.at) === c.sel) && sn.at.getMonth() === c.m && sn.at.getFullYear() === c.y);
  let lastDay = '', rows = '';
  shown.forEach(sn => {
    const dk = shortDate(sn.at); if (dk !== lastDay) { rows += `<div class="small" style="padding-top:${lastDay?14:0}px">${dk}</div>`; lastDay = dk; }
    const who = mine ? (sn.with.length ? 'with ' + nameList(sn.with) : 'just you') : (sn.with.length ? 'with ' + nameList(sn.with) : 'solo');
    rows += `<div style="display:flex;align-items:center;gap:12px">${snapThumb(sn,52,14)}<div style="flex:1">
      <div>${mine?'':`<b>${esc(friend(sn.by).first)}</b> · `}${esc(sn.what)}${sn.place?` <span style="color:var(--gray)">at ${esc(sn.place)}</span>`:''}</div>
      <div class="small">${timeText(sn.at)} · ${esc(who)}</div></div>${mine?'':avatar(friend(sn.by),32)}</div>`;
  });
  return `<div class="scr wide" style="animation:none"><div class="scroll"><div class="pad" style="display:flex;flex-direction:column;gap:18px;padding-top:48px;padding-bottom:110px">
    <div class="cgrid"><div class="hcol" style="gap:18px">
    <div style="display:flex;align-items:center;justify-content:space-between">
      <button class="x" data-a="month:-1" aria-label="previous month"><svg width="9" height="15" viewBox="0 0 10 16" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M8 2L2 8l6 6"/></svg></button>
      <h1 class="title" style="font-size:28px">${MONTHS[c.m].toLowerCase()}${c.y!==today.getFullYear()?' '+c.y:''}</h1>
      <button class="x" data-a="month:1" aria-label="next month"><svg width="9" height="15" viewBox="0 0 10 16" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M2 2l6 6-6 6"/></svg></button>
    </div>
    <div class="chips" style="justify-content:center">${chip('me',mine,'calview:me')}${chip('friends',!mine,'calview:friends')}</div>
    <div class="cal">${['S','M','T','W','T','F','S'].map(d=>`<div class="small" style="text-align:center">${d}</div>`).join('')}${cells}</div>
    </div>
    <div class="card" style="padding:16px;display:flex;flex-direction:column;gap:10px">
      ${c.sel?`<div style="display:flex;justify-content:space-between"><span class="bold">${esc(shortDate(new Date(...c.sel.split('-').map((v,i)=>i===1?v-1:+v))))}</span><button class="small" data-a="clearSel" style="color:var(--deep);font-weight:700">show all</button></div>`:''}
      ${rows || `<div style="color:var(--gray);text-align:center;padding:10px 0">${mine?'no snaps yet. tap + after you eat.':'no snaps from friends this month.'}</div>`}
    </div></div>
  </div></div>
  <button class="fab" data-a="snap" aria-label="snap your food"><svg width="22" height="22" viewBox="0 0 22 22" stroke="currentColor" stroke-width="2.8" stroke-linecap="round"><path d="M11 3v16M3 11h16"/></svg></button>
  ${tabBar('calendar')}</div>`;
};

/* ---------- pick screen backdrop: flat pastel swirls, lotus, lily pads, vines ---------- */
const spiral = (cx, cy, r, turns, color, w) => { let d = ''; const n = 60*turns;
  for (let i = 0; i <= n; i++) { const t = i/n, a = t*turns*2*Math.PI, rr = r*t; d += (i?'L':'M') + (cx + rr*Math.cos(a)).toFixed(1) + ' ' + (cy + rr*Math.sin(a)).toFixed(1); }
  return `<path d="${d}" fill="none" stroke="${color}" stroke-width="${w}" stroke-linecap="round"/>`; };
const lotus = (x, y, k) => `<g transform="translate(${x} ${y}) scale(${k})">
  ${[-62,-31,0,31,62].map(a=>`<ellipse cx="0" cy="-32" rx="14" ry="33" fill="var(--pink2)" transform="rotate(${a})"/>`).join('')}
  ${[-30,0,30].map(a=>`<ellipse cx="0" cy="-26" rx="10" ry="25" fill="var(--blush)" transform="rotate(${a})"/>`).join('')}
  <ellipse cx="0" cy="-6" rx="16" ry="7" fill="var(--butter)"/></g>`;
const pad = (cx, cy, r, rot) => `<g transform="rotate(${rot} ${cx} ${cy})"><circle cx="${cx}" cy="${cy}" r="${r}" fill="var(--leaf)"/>
  <path d="M${cx} ${cy} L${cx + r + 2} ${cy - r*.28} L${cx + r + 2} ${cy + r*.04} Z" fill="var(--feather)"/>
  ${[150,195,240,285,330].map(a=>{const t=a*Math.PI/180;return `<path d="M${cx} ${cy} L${(cx+Math.cos(t)*r*.78).toFixed(1)} ${(cy+Math.sin(t)*r*.78).toFixed(1)}" stroke="var(--mint)" stroke-width="3" stroke-linecap="round"/>`}).join('')}</g>`;
const headerDeco = () => `<svg class="backdrop" viewBox="0 0 390 290" preserveAspectRatio="xMaxYMin slice" aria-hidden="true">
  ${spiral(232, 60, 18, 3, 'var(--pink2)', 4.5)}${lotus(296, 112, .42)}
  <circle cx="190" cy="40" r="4" fill="var(--lav)"/><circle cx="268" cy="30" r="3" fill="var(--feather)"/><circle cx="330" cy="120" r="4" fill="var(--leaf)"/></svg>`;
const pod = (x, y, r) => `<circle cx="${x}" cy="${y}" r="${r}" fill="var(--leaf)"/><path d="M${x-r*.7} ${y} Q${x} ${y-r*.6} ${x+r*.7} ${y}" stroke="var(--mint)" stroke-width="2" fill="none" stroke-linecap="round"/>`;
const backdrop = () => `<svg class="backdrop" viewBox="0 0 390 844" preserveAspectRatio="xMidYMin slice" aria-hidden="true">
  <path d="M410 300 C320 340 420 470 350 540 S250 760 340 880" fill="none" stroke="var(--vine)" stroke-width="9" stroke-linecap="round"/>
  <ellipse cx="368" cy="470" rx="9" ry="20" fill="var(--leaf)" transform="rotate(40 368 470)"/>
  <ellipse cx="300" cy="650" rx="9" ry="20" fill="var(--leaf)" transform="rotate(-35 300 650)"/>
  ${lotus(330, 395, .95)}
  ${pod(370, 300, 9)}${pod(388, 330, 7)}
  ${pad(20, 720, 82, 15)}
  ${lotus(95, 790, .62)}
  ${spiral(320, 760, 30, 3, 'var(--leaf)', 5)}
  ${pod(30, 560, 8)}${pod(52, 590, 6)}
  <circle cx="200" cy="690" r="4" fill="var(--lav)"/><circle cx="250" cy="820" r="6" fill="var(--butter)"/><circle cx="150" cy="560" r="3" fill="var(--pink2)"/>
</svg>`;
const headSky = () => { const d = isDark(); return `<svg aria-hidden="true" viewBox="0 0 1200 300" preserveAspectRatio="xMidYMid slice" style="position:absolute;inset:0;width:100%;height:100%">
  ${d?[[80,60],[260,40],[420,90],[640,50],[820,80],[1000,40],[1130,100],[180,150],[960,170]].map(([x,y])=>`<circle cx="${x}" cy="${y}" r="2" fill="#F3EEE8" opacity=".8"/>`).join('')+`<circle cx="1130" cy="140" r="26" fill="#F3EEE8" opacity=".92"/><circle cx="1141" cy="132" r="23" fill="var(--sky1)"/>`:''}
  <g fill="var(--cloud)">${cloud(40,110,170,d?.35:1)}${cloud(300,30,110,d?.3:.9)}${cloud(900,80,150,d?.3:1)}${cloud(1040,220,130,d?.3:.9)}${cloud(-40,250,160,d?.25:.85)}</g>
</svg>`; };
V.home = () => {
  const meal = mealTime();
  return `<div class="scr wide" style="background:var(--feather)"><div class="scroll" style="position:relative;overflow-x:hidden"><div class="pad" style="display:flex;flex-direction:column;gap:28px;padding-bottom:110px">
    <div class="hhead" style="position:relative;overflow:hidden;background:var(--sky1);margin:0 -20px;padding:44px 20px 34px;border-radius:0 0 28px 28px;display:flex;flex-direction:column;gap:20px">
    ${headSky()}
    <div style="position:relative;display:flex;justify-content:space-between;align-items:center">${themeBtn()}<button data-a="profile" aria-label="your profile">${avatar(A.user||ME,36)}</button></div>
    <div style="position:relative;display:flex;flex-direction:column;align-items:center;text-align:center;gap:16px">
      ${meal?`<div class="small" style="color:var(--crayon)">${meal} time?</div>`:''}
      <h1 class="big">where are we eating?</h1>
      <div class="btnrow" style="display:flex;gap:12px;width:100%;max-width:520px"><button class="btn beak" data-a="openStart">start a pick</button><button class="btn out" style="width:130px;flex:none" data-a="speed">speed pick</button></div>
      <button class="small" data-a="codeOpen" style="padding:2px 0;font-size:14px;color:var(--crayon)">got a code from a friend? <b style="color:var(--deep)">join with a code</b></button>
    </div></div>
    <div class="hgrid"><div class="hcol">
    ${!standalone() && !A.installSeen?`<div class="card" style="display:flex;align-items:center;gap:12px;padding:12px 14px;background:var(--mist);border:1.5px solid var(--hl)"><img src="/icons/icon-192.png" alt="" style="width:40px;height:40px;border-radius:10px"><button data-a="install" style="flex:1;text-align:left"><span class="bold" style="display:block">put GoosePick on your home screen</span><span class="small">opens like a real app. takes 5 seconds.</span></button><button data-a="installHide" aria-label="hide" style="padding:6px;color:var(--gray)">✕</button></div>`:''}
    ${DEMO || A.history.length >= 3 ? `<button class="wrapc" data-a="wrapped"><span style="font-size:30px">🎁</span><span style="flex:1"><span class="bold" style="display:block">your 2026 GoosePick wrapped</span><span style="font-size:13px;opacity:.75">top spots, top cuisine, your eating buddy</span></span><span style="font-size:20px">›</span></button>` : ''}
    ${A.pending?`<div class="card" style="padding:14px;display:flex;flex-direction:column;gap:12px;background:var(--mist);border:1.5px solid var(--hl)"><div style="display:flex;align-items:center;gap:12px">${thumb(P_(A.pending.place),44,10)}<div style="flex:1"><div class="bold">did you go to ${esc(A.pending.place)}?</div><div class="small">picked with ${esc(A.pending.who)}</div></div></div><div class="yn"><button class="btn beak" data-a="went:yes">yes, we went</button><button class="btn out" data-a="went:no">not yet</button></div></div>`:''}
    ${inviteCards()}
    <div class="sec" style="gap:12px"><div class="bold" style="font-size:17px">your groups</div>
      ${A.groups.length ? '' : `<div style="padding:16px;border-radius:16px;border:1.5px dashed var(--hl);color:var(--gray)">${myFriends().length ? 'no groups yet. save your roommates or lunch crew and start a pick in one tap.' : 'add your friends first, then save them as groups like "roommates" or "lunch crew".'}</div>`}
      <div style="display:grid;grid-template-columns:1fr 1fr;gap:12px">
      ${A.groups.map((g,i)=>{const ms=groupPeople(g);return `<div style="position:relative"><button class="gcard" style="background:var(${i%2?'--creamsicle':'--skyp'});width:100%" data-a="group:${g.id}" aria-label="start a pick with ${esc(g.name)}">${ms.length?stack(ms,40):'<span style="font-size:30px">🪿</span>'}<div style="flex:1"></div><div style="display:flex;align-items:center;justify-content:space-between;gap:6px;width:100%"><span class="bold" style="font-size:17px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${esc(g.name)}</span>${g.streak?`<span class="streak" aria-label="${g.streak} week streak">🔥 ${g.streak}</span>`:''}</div><div class="small" style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis;width:100%">${ms.length?esc(ms.map(f=>f.first).join(', ')):'nobody left. tap ✎ to add friends'}</div></button><button class="gedit" data-a="editGroup:${g.id}" aria-label="edit ${esc(g.name)}">✎</button></div>`}).join('')}
      </div>
      <button class="newg" data-a="newGroup">+ new group</button>
    </div>
    </div><div class="hcol">
    <div class="sec" style="gap:12px"><div class="bold" style="font-size:17px">recent picks</div>
      ${A.history.length?`<div class="card" style="padding:6px 14px;background:var(--mist)">`+A.history.slice(0,3).map((h,i)=>`<button style="display:flex;align-items:center;gap:12px;text-align:left;width:100%;padding:10px 0;${i?'border-top:1px solid var(--hl)':''}" data-a="info:${h.winner.id}">${thumb(h.winner,44,10)}<div style="flex:1;min-width:0"><div>${esc(h.winner.name)}</div><div class="small" style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${esc(h.people.filter(p=>p.id!=='me').map(p=>p.first).join(', '))}</div></div><span class="small">${h.date.toLocaleDateString('en-US',{month:'short',day:'numeric'})}</span></button>`).join('')+`</div>`
      :`<div style="padding:16px;border-radius:16px;border:1.5px dashed var(--hl);color:var(--gray)">your picks will show up here.</div>`}
    </div>
    ${DEMO?`<div class="sec" style="gap:4px"><div class="bold" style="font-size:17px">friends lately</div>
      ${FEED.map(f=>`<div class="feed">${avatar(friend(f.who),36)}<div style="flex:1;font-size:15px">${esc(f.text)}</div><span class="small">${f.when}</span></div>`).join('')}
    </div>`:''}
    </div></div>
    <div style="align-self:center;margin-top:8px">${gooseImg(80,'','','homeGoose')}</div>
  </div></div>${tabBar('home')}</div>`;
};

const WRAP_BG = ['#F9E46F','#D6E499','#FFE0C3','#FDB467','#F8FCE1','#FDB467'];
function bestStreak() {
  const wk = d => Math.floor((+d - 4*864e5) / 6048e5); // week number
  const weeks = [...new Set(A.history.map(h => wk(h.date)))].sort((a,b) => a-b);
  let best = 0, run = 0, prev = null;
  for (const w of weeks) { run = prev !== null && w === prev + 1 ? run + 1 : 1; best = Math.max(best, run); prev = w; }
  return best;
}
const mostOf = list => { const c = {}; list.forEach(x => c[x] = (c[x]||0) + 1); return Object.entries(c).sort((a,b) => b[1]-a[1])[0] || [null, 0]; };
function wrapReal() {
  const n = A.history.length, yr = new Date().getFullYear();
  const [cui, cuiN] = mostOf(A.history.map(h => h.winner.cuisine).filter(Boolean));
  const [topId, topN] = mostOf(A.history.map(h => h.winner.id)), top = A.history.find(h => h.winner.id === topId)?.winner;
  const [bud, budN] = mostOf(A.history.flatMap(h => h.people.filter(p => p.id !== 'me' && p.id !== MY_ID).map(p => p.first)));
  return [
    `<div class="bold" style="font-size:15px;letter-spacing:2px">GOOSEPICK</div><div class="huge">${yr}<br>wrapped</div><div>${gooseImg(120)}</div><div style="font-size:15px">tap to see your year in food</div>`,
    `<div style="font-size:17px">this year you went on</div><div class="huge">${n}</div><div class="title">picks</div><div style="font-size:15px">that's about ${n*4} minutes of swiping. worth it.</div>`,
    cui ? `<div style="font-size:17px">your top cuisine</div><div style="font-size:96px;line-height:1">${EMOJI[cui]||'🍽️'}</div><div class="huge" style="font-size:52px">${esc(cui)}</div><div style="font-size:15px">${cuiN} pick${cuiN>1?'s':''}. the goose noticed.</div>` : null,
    top ? `<div style="font-size:17px">your most picked spot</div>${thumb(top,110,26)}<div class="title" style="font-size:32px">${esc(top.name)}</div><div style="font-size:15px">picked ${topN} time${topN>1?'s':''}.</div>` : null,
    bud ? `<div style="font-size:17px">your eating buddy</div><div class="huge" style="font-size:52px">${esc(bud)}</div><div style="font-size:15px">${budN} pick${budN>1?'s':''} together.</div>` : null,
    `<div style="font-size:17px">best streak</div><div class="huge">${bestStreak()}</div><div class="title">week${bestStreak()===1?'':'s'} in a row</div><div style="font-size:15px">see you at the next pick.</div>`,
  ].filter(Boolean);
}
function wrapData() {
  if (!DEMO) return wrapReal();
  const n = 41 + A.history.length, top = A.top[0] || 'Seoul Bowl';
  return [
    `<div class="bold" style="font-size:15px;letter-spacing:2px">GOOSEPICK</div><div class="huge">2026<br>wrapped</div><div>${gooseImg(120)}</div><div style="font-size:15px">tap to see your year in food</div>`,
    `<div style="font-size:17px">this year you went on</div><div class="huge">${n}</div><div class="title">picks</div><div style="font-size:15px">that's ${Math.round(n*23)} minutes of swiping. worth it.</div>`,
    `<div style="font-size:17px">your top cuisine</div><div style="font-size:96px;line-height:1">🍜</div><div class="huge" style="font-size:52px">asian</div><div style="font-size:15px">14 picks. noodles are a personality.</div>`,
    `<div style="font-size:17px">your most picked spot</div>${thumb(P_(top),110,26)}<div class="title" style="font-size:32px">${esc(top)}</div><div style="font-size:15px">6 visits. they should know your order.</div>`,
    `<div style="font-size:17px">your eating buddy</div>${avatar(friend('f-maya'),110)}<div class="title" style="font-size:32px">Maya</div><div style="font-size:15px">19 meals together. 4 week streak with roommates.</div>`,
    `<div class="story" style="background:#FFF8CE;width:240px;height:400px;gap:10px;justify-content:center"><div class="logo" style="font-size:30px;-webkit-text-stroke:5px #3A2A20;text-shadow:0 3px 0 #3A2A20">GoosePick</div><div class="bold" style="font-size:13px;letter-spacing:1.5px">MY 2026 WRAPPED</div>${gooseImg(84)}<div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;width:100%;text-align:left;font-size:12px"><div>picks<div class="bold" style="font-size:20px">${n}</div></div><div>cuisine<div class="bold" style="font-size:20px">asian</div></div><div>top spot<div class="bold" style="font-size:15px">${esc(top)}</div></div><div>buddy<div class="bold" style="font-size:15px">Maya</div></div></div></div><button class="btn" data-a="shareStory:wrapped" style="width:240px;background:#3A2A20;color:#FFFDF2">share to stories</button>`,
  ];
}
V.wrapped = () => {
  const d = wrapData(), i = A.wrap;
  return `<div class="scr" style="background:${WRAP_BG[i]};animation:none">
    <div class="wrapbar">${d.map((_,k)=>`<i class="${k<=i?'on':''}"></i>`).join('')}</div>
    <div style="position:absolute;top:64px;right:16px;z-index:4">${xBtn('wrapClose',true)}</div>
    <button aria-label="back" data-a="wrapStep:-1" style="position:absolute;left:0;top:110px;bottom:0;width:30%;z-index:2"></button>
    ${i<d.length-1?`<button aria-label="next" data-a="wrapStep:1" style="position:absolute;right:0;top:110px;bottom:0;width:70%;z-index:2"></button>`:''}
    <div class="slide pop" style="${i===d.length-1?'z-index:3;padding-bottom:60px':''}">${d[i]}</div></div>`;
};

const SNIFF = ['sniffing out tacos...','asking the pigeons...','checking every noodle shop...','counting pizza slices...','peeking into kitchens...','waddling around the block...','reading menus very carefully...','almost there, honk...'];
V.loading = () => `<div class="scr pad" style="padding-top:56px;padding-bottom:20px;gap:16px">
  <div>${xBtn('close')}</div><div class="card" style="flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:18px;overflow:hidden">${gooseImg(110,'','pace')}<div class="bold" id="sniff" aria-live="polite" style="font-size:17px">${SNIFF[0]}</div><div class="small">real spots can take a few seconds to find</div></div></div>`;

V.failed = () => `<div class="scr pad" style="padding-top:56px;padding-bottom:24px;align-items:center;gap:20px">
  <div style="align-self:flex-start">${xBtn('close')}</div><div style="flex:1"></div>${gooseImg(96)}
  <h2 class="title" style="text-align:center">${esc(A.s.failMsg)}</h2><div style="flex:1"></div><button class="btn beak" data-a="close">change settings</button></div>`;

const shareCard = () => `<div class="card" style="padding:16px;display:flex;flex-direction:column;gap:12px;background:var(--mist);border:1.5px solid var(--hl)">
  <div><div class="bold">send this link to your friends</div><div class="small">they open it, tap join, and swipe with you.</div></div>
  <div style="display:flex;align-items:center;justify-content:space-between;gap:10px;padding:10px 14px;border-radius:12px;background:var(--feather)"><span class="small">or they tap <b>join with a code</b> and type</span><span class="bold" style="font-size:22px;letter-spacing:3px;font-family:ui-monospace,Menlo,monospace" aria-label="pick code ${esc(A.s.code.split('').join(' '))}">${esc(A.s.code.toUpperCase())}</span></div>
  <button data-a="copyLink" style="text-align:left;padding:12px 14px;border-radius:12px;background:var(--feather);font-size:14px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis" aria-label="copy link">${esc(A.s.link.replace(/^https?:\/\//,''))}</button>
  <div style="display:flex;gap:10px"><button class="btn beak" style="height:46px" data-a="shareLink">share link</button><button class="btn out" style="height:46px;width:100px;flex:none" data-a="copyLink">copy</button></div></div>`;
V.invite = () => {
  const s = A.s, others = others_(s), joined = others, waiting = [...s.invited].filter(id => !others.some(p=>p.id===id)).length, slots = 5;
  const circles = Array.from({length:slots},(_,i)=> joined.length > slots && i === slots-1
    ? `<div class="av" style="width:56px;height:56px;background:var(--cream)">+${joined.length-(slots-1)}</div>`
    : `<div class="${i<joined.length?'pop':''}" data-k="c${i}${i<joined.length?joined[i].f.id:''}">${avatar(i<joined.length?joined[i].f:null,56)}</div>`).join('');
  const line = joined.length===0&&waiting===0 ? 'nobody yet. send the link!' : (joined.length>slots?`${joined.length+1} people in`:`${joined.length} joined`) + (waiting>0?` · ${waiting} on the way`:'');
  const can = joined.length > 0;
  const PRACTICE = [{id:'g-practice-1',name:'practice crew',members:['f-maya','f-priya','f-ava']},{id:'g-practice-2',name:'big group',members:['f-jake','f-leo','f-sam','f-noah']}];
  const saved = A.groups.filter(g => g.members.every(m => FRIENDS.some(f=>f.id===m)));
  const botGroups = saved.length ? saved : PRACTICE;
  return `<div class="scr">
   <div class="pad" style="display:flex;align-items:center;justify-content:space-between;padding-top:52px">${xBtn('close')}<span class="small">${s.st.speed?`speed pick · ${s.st.minutes} min`:esc(whereLabel(s.st))}${s.st.later&&s.st.laterAt?' · '+esc(laterLabel(s.st.laterAt)):''}</span></div>
   <div class="scroll"><div class="pad" style="display:flex;flex-direction:column;gap:26px;padding-bottom:24px">
     <h1 class="big" style="padding-top:12px">who's eating?</h1>
     <div class="sec" style="gap:12px"><div style="display:flex;gap:10px">${circles}</div><div class="small" style="font-variant-numeric:tabular-nums">${line}</div></div>
     ${shareCard()}
     ${DEMO?`<div class="sec" style="gap:4px"><div class="small">no one around? practice with sample friends. they swipe on their own.</div>
     ${botGroups.length?`<div class="chips" style="padding:6px 0">${botGroups.map(g=>chip(g.name,g.members.every(m=>s.invited.has(m)||others.some(o=>o.id===m)),'invgroup:'+g.id)).join('')}</div>`:''}
     ${FRIENDS.map(f=>{const p=others.find(o=>o.id===f.id); const st=p?'in':s.invited.has(f.id)?'inv':'no';
       return `<button style="display:flex;align-items:center;gap:12px;padding:8px 0;text-align:left" data-a="toggle:${f.id}">${avatar(f,40)}<div style="flex:1"><div>${f.first}</div><div class="small">@${f.user} · sample</div></div>
       ${st==='no'?'<span class="bold" style="color:var(--deep)">add</span>':st==='inv'?'<span class="small">joining...</span>':'<span style="font-size:13px;background:var(--creamsicle);padding:5px 10px;border-radius:99px" class="pop">✓ in</span>'}</button>`}).join('')}
     </div>`:inviteFriendsBox(s)}</div></div>
   <div class="pad" style="padding-top:12px;padding-bottom:20px;display:flex;flex-direction:column;gap:8px;align-items:center">
     <button class="btn beak" data-a="startSwiping" ${can?'':'disabled'}>start swiping</button>
     <div class="small">${can?`the ${s.st.minutes} min timer starts when you tap. no one can join after.`:'unlocks once a friend joins'}</div></div>
  </div>`;
};
V.lobby = () => {
  const s = A.s, S = s.S, host = S && S.parts.find(p => p.id === S.host), people = s.parts.filter(p=>!p.left).map(p=>p.f);
  return `<div class="scr pad" style="background:var(--mint);padding-top:52px;padding-bottom:24px;align-items:center;gap:22px;text-align:center">
   <div style="align-self:stretch;display:flex;justify-content:space-between;align-items:center">${xBtn('leave')}<span class="small" style="color:var(--crayon);opacity:.7">${s.st.speed?`speed pick · ${s.st.minutes} min`:`${s.st.minutes} min to swipe`}</span></div>
   <div style="flex:1"></div>
   ${gooseImg(140,'wob','pace')}
   <div style="display:flex;flex-direction:column;gap:8px"><h1 class="big">you're in!</h1><div>waiting for ${esc(host ? host.first : 'the host')} to start the swiping.</div></div>
   ${stack(people,44)}
   <div class="small" style="color:var(--crayon);opacity:.7">${people.length} ${people.length===1?'person':'people'} in so far</div>
   <div style="flex:1"></div>
   <div class="small" style="color:var(--crayon);opacity:.7">keep this page open. it starts on its own.</div>
  </div>`;
};

V.swipe = () => {
  const s = A.s, card = s.deck[s.index], next = s.deck[s.index+1];
  return `<div class="scr sw" style="animation:none">
    ${next?`<div class="cardw next">${cardHTML(next,0)}</div>`:''}
    ${card?`<div class="cardw" id="card" aria-label="${esc(card.name)}. swipe right for goose, left for duck">${cardHTML(card,s.photo)}</div>`:''}
    <div class="top" id="topbar">${topBar()}</div>
    <div style="position:absolute;right:12px;bottom:10px;z-index:4">${gooseImg(64,'r','', 'swGoose')}</div>
    <button class="undo" data-a="undo" aria-label="undo last swipe" style="opacity:${s.undo.length?1:0};pointer-events:${s.undo.length?'auto':'none'}"><svg width="18" height="16" viewBox="0 0 18 16" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 1L2 5l4 4"/><path d="M2 5h9a5 5 0 010 10H8"/></svg></button>
    ${s.index===0&&!s.undo.length?`<div class="hint">drag right = goose · left = duck</div>`:''}
    ${A.menu?`<button class="menu" data-a="leave">leave pick</button>`:''}
  </div>`;
};
function topBar() {
  const s = A.s;
  return `<span class="bold" style="font-variant-numeric:tabular-nums">${Math.min(s.index+1,s.deck.length)} of ${s.deck.length}</span><span style="flex:1"></span>
    ${stack(others_(s),22,true,s.deck.length)}<span style="flex:1"></span><span class="cd" data-cd>${fmtCd(s)}</span>${dotsBtn(false)}`;
}
function cardHTML(p, pi) {
  const tags = A.s.st.dietary.slice().sort().map(d=>`<span style="font-size:13px;opacity:.7">${d} options</span>`).join('');
  return `${photo(p,pi)}<div class="glow"></div>
   <div class="dots">${p.photos.map((_,i)=>`<i class="${i===pi?'on':''}"></i>`).join('')}</div>
   <div class="stamp big"></div>
   <div class="panel info" style="bottom:86px"><h2 class="title">${esc(p.name)}</h2><div style="opacity:.9">${esc(info(p))}</div>
   <div style="display:flex;gap:8px;flex-wrap:wrap;align-items:baseline"><span style="opacity:.9">${esc(p.hours)}${p.soon?' · closes soon':''}</span>${tags}</div>
   <div style="display:flex;justify-content:space-between;align-items:center;margin-top:4px"><span style="font-size:11px;opacity:.6">${p.src==='osm'?'© OpenStreetMap':p.real?`Google Maps${p.photoBy&&p.photoBy[pi]&&p.photoBy[pi].length?' · photo '+esc(p.photoBy[pi][0].name):''}`:'sample data'}</span><span style="font-size:13px;font-weight:700;color:var(--deep)">${p.src==='osm'?'details':'what they sell'} ›</span></div></div>`;
}

V.waiting = () => {
  const s = A.s, still = stillSwiping(s), done = !still.length;
  return `<div class="scr pad" style="background:var(--mint);padding-top:48px;padding-bottom:24px;align-items:center;gap:24px;animation:none">
   <div style="align-self:flex-end">${dotsBtn(false)}</div><div style="flex:1"></div>
   ${gooseImg(140,'wob','pace')}
   <div style="display:flex;flex-direction:column;align-items:center;gap:10px"><h2 class="title" style="text-align:center">${esc(waitingLine(s))}</h2>${done?'':`<span class="cd" data-cd style="color:var(--gray)">${fmtCd(s)}</span>`}</div>
   ${stack(s.parts.filter(p=>p.joined&&!p.left),40,true,s.deck.length)}
   <div style="flex:1"></div>
   ${done?'':`<button class="btn out" data-a="nudge" ${s.nudged?'disabled style="opacity:.5"':''}>${s.nudged?'nudged':'nudge everyone'}</button>`}
   ${A.menu?`<button class="menu" data-a="leave">leave pick</button>`:''}
  </div>`;
};

V.tie = () => {
  const s = A.s;
  return `<div class="scr pad" style="padding-top:64px;padding-bottom:24px;gap:14px;align-items:center;text-align:center">
   <div style="flex:1"></div>${gooseImg(110,'wob')}
   <h1 class="big">it's a tie</h1><div>${esc(s.tied.length<=3?s.tied.map(t=>t.p.name).join(' vs '):`${s.tied[0].p.name}, ${s.tied[1].p.name} and ${s.tied.length-2} more`)}</div>
   <div class="small">${s.tied[0].yes} of ${s.tieVoters} liked each. how should we break it?</div>
   <div style="flex:1"></div>
   <button class="btn beak" data-a="goosePicks">goose picks</button>
   <button class="btn out" data-a="rematch">rematch</button></div>`;
};
V.rematch = () => {
  const s = A.s, mine = s.myRematch;
  return `<div class="scr pad" style="padding-top:60px;padding-bottom:20px;gap:14px">
   <h2 class="title">${mine?'waiting on the others...':'rematch. tap one.'}</h2>
   ${s.rematchPlaces.map(p=>`<button data-a="rm:${p.id}" ${mine?'disabled':''} style="position:relative;flex:1;border-radius:20px;overflow:hidden;text-align:left;${mine&&mine!==p.id?'opacity:.45':''};${mine===p.id?'box-shadow:0 0 0 3px var(--beak)':''}">${photo(p)}<div class="panel" style="bottom:12px"><div class="title">${esc(p.name)}</div><div style="font-size:13px;opacity:.85">${esc(info(p))}</div></div></button>`).join('')}
   <div class="small" style="text-align:center">${s.rematchVotes?Object.keys(s.rematchVotes).length:0} of ${s.parts.filter(p=>!p.left).length} voted</div></div>`;
};
V.noMatch = () => `<div class="scr pad" style="padding-top:56px;padding-bottom:24px;gap:14px;align-items:center;text-align:center">
   <div style="align-self:flex-start">${xBtn('close')}</div><div style="flex:1"></div>${gooseImg(110)}
   <h1 class="big">tough crowd.</h1><div>nobody agreed. honk.</div><div style="flex:1"></div>
   <button class="btn beak" data-a="newDeck">deal a new deck</button><button class="btn out" data-a="widen">widen the search</button></div>`;

V.flash = () => {
  const s = A.s, step = s.flashStep, seq = s.flashSeq, cur = seq[Math.min(step, seq.length-1)], goose = step >= seq.length-1;
  return `<div class="scr" style="animation:none">${photo(cur)}
    <div style="position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:flex-end;gap:12px;text-align:center;padding:20px 20px 30%">
    <div class="big pop" style="color:${goose?'var(--beak)':'var(--crayon)'}">${goose?'goose!':'duck...'}</div><div class="title">${esc(cur.name)}</div></div></div>`;
};
V.reveal = () => {
  const s = A.s, r = s.reveal, p = r.winner.p;
  return `<div class="scr" style="background:var(--feather);animation:none">
    <div class="land" style="position:absolute;inset:0">${photo(p)}</div>
    <div style="position:absolute;top:52px;left:16px;right:16px;display:flex;justify-content:space-between;align-items:flex-start">
      ${xBtn('finish',true)}
      <button class="x ph" data-a="share" aria-label="share"><svg width="16" height="18" viewBox="0 0 16 18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M8 11V1M4 5l4-4 4 4M2 9v7h12V9"/></svg></button></div>
    <div style="position:absolute;bottom:262px;right:22px;z-index:2">${gooseImg(96,'dance r')}</div>
    <div class="panel" style="bottom:16px;gap:8px;padding:18px" id="revealBody">
      <div style="opacity:.9">${esc(headline(r.winner.yes, r.voters))}</div>
      <button class="big rise" data-a="info:${p.id}" style="text-align:left">${esc(p.name)} <span style="font-size:15px;font-weight:700;color:var(--deep);letter-spacing:0;vertical-align:middle">${p.src==='osm'?'details':'what they sell'} ›</span></button>
      <div style="font-size:13px;opacity:.75">${esc(likeLine(r.winner, r.voters, s.st.showWho))}</div>
      <div style="padding-top:12px"><button class="btn beak" data-a="maps:${p.id}">open in Maps</button></div>
      <button data-a="backups" style="font-size:13px;opacity:.8;padding-top:6px">⌃ ${r.backups.length?'backups':'save this group'}</button>
    </div></div>`;
};

/* ---------- sheets ---------- */
const SH = {};
/* ---------- friends and saved groups ---------- */
// group members you're still friends with (people you removed or blocked drop out)
const groupPeople = g => g.members.map(id => myFriends().find(f => f.id === id)).filter(Boolean);
const inviteCards = () => A.invites.length ? `<div class="sec" style="gap:10px">${A.invites.map(iv => `<div class="card pop" style="padding:14px;display:flex;align-items:center;gap:12px;background:var(--creamsicle)">${avatar(iv.from,44)}<div style="flex:1;min-width:0"><div class="bold">${esc(iv.from.first)} invited you to a pick</div><div class="small">@${esc(iv.from.user)} · ${relDate(iv.at)}</div></div><button class="btn beak" style="height:42px;width:auto;padding:0 18px;flex:none" data-a="joinInvite:${esc(iv.pick)}">join</button><button data-a="dismissInvite:${esc(iv.pick)}" aria-label="no thanks" style="padding:6px;color:var(--crayon);opacity:.7">✕</button></div>`).join('')}</div>` : '';
const personRow = (f, right, i) => `<div style="display:flex;align-items:center;gap:12px;padding:10px 0;${i?'border-top:1px solid var(--hl)':''}">${avatar(f,42)}<div style="flex:1;min-width:0"><div style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${esc(f.first)}</div><div class="small">@${esc(f.user)}</div></div>${right}</div>`;
const miniBtn = (label, act, main) => `<button class="${main?'btn beak':'chip'}" style="${main?'height:38px;width:auto;padding:0 16px;flex:none;font-size:15px':'flex:none'}" data-a="${act}">${label}</button>`;
V.friends = () => {
  const F = A.fr, list = myFriends(), inc = requests(), out = DEMO ? [] : A.friends.filter(f => f.status === 'outgoing'), blocked = DEMO ? [] : A.friends.filter(f => f.status === 'blocked');
  const box = (title, rows, extra='') => `<div class="sec" style="gap:8px"><div class="bold" style="font-size:17px">${title}</div>${extra}<div class="card" style="padding:2px 14px;background:var(--mist);border:1.5px solid var(--hl)">${rows}</div></div>`;
  return `<div class="scr wide" style="background:var(--feather)"><div class="scroll"><div class="pad" style="display:flex;flex-direction:column;gap:26px;padding-top:52px;padding-bottom:110px;max-width:640px;margin:0 auto;width:100%">
    <h1 class="big">friends</h1>
    ${DEMO ? `<div class="small" style="font-size:15px">these are sample friends for trying GoosePick alone. with real accounts you add friends by their username.</div>` : `
    <form id="addFriend" class="card" style="padding:16px;display:flex;flex-direction:column;gap:10px;background:var(--mist);border:1.5px solid var(--hl)">
      <label class="bold" for="frName">add a friend</label>
      <div style="display:flex;gap:10px"><input class="field" id="frName" placeholder="their username" autocomplete="off" autocapitalize="none" spellcheck="false" value="${esc(F.name)}" style="background:var(--feather)"><button class="btn beak" type="submit" style="width:90px;flex:none" ${F.name.length>=3&&!F.busy?'':'disabled'}>${F.busy?'...':'add'}</button></div>
      ${F.msg?`<div class="small" role="status" style="font-weight:700;color:${F.msg.ok?'var(--crayon)':'var(--deep)'}">${esc(F.msg.text)}</div>`:''}
      <div class="small">your username is <b>@${esc(A.user?.user||'')}</b>. friends add you with it. <button type="button" data-a="shareMe" style="color:var(--deep);font-weight:700">share it</button></div>
    </form>`}
    ${inc.length ? box(`friend requests · ${inc.length}`, inc.map((f,i)=>personRow(f, `<div style="display:flex;gap:6px">${miniBtn('accept','frYes:'+f.id,true)}${miniBtn('no','frNo:'+f.id)}</div>`, i)).join('')) : ''}
    ${box(`your friends${list.length?` · ${list.length}`:''}`, list.length ? list.map((f,i)=>personRow(f, DEMO?'<span class="small">sample</span>':`<button data-a="frMenu:${f.id}" aria-label="options for ${esc(f.first)}" style="width:40px;height:36px;color:var(--crayon)">•••</button>`, i)).join('') : `<div style="padding:14px 0;color:var(--gray)">no friends yet. ask for their username, or share yours.</div>`)}
    ${out.length ? box('waiting for them to say yes', out.map((f,i)=>personRow(f, miniBtn('cancel','frCancel:'+f.id), i)).join('')) : ''}
    ${blocked.length ? `<details class="sec"><summary>blocked · ${blocked.length}</summary><div class="card" style="padding:2px 14px;margin-top:8px;background:var(--mist);border:1.5px solid var(--hl)">${blocked.map((f,i)=>personRow(f, miniBtn('unblock','frUnblock:'+f.id), i)).join('')}</div></details>` : ''}
    <div class="small" style="text-align:center">profiles are private. only friends can invite you or see your name.</div>
  </div></div>${tabBar('friends')}</div>`;
};
SH.friend = () => {
  const f = A.friends.find(x => x.id === A.frSel); if (!f) return '';
  const inGroups = A.groups.filter(g => g.members.includes(f.id)).map(g => g.name);
  return `<div class="dim" data-a="closeSheet"></div><div class="sheet" style="height:auto"><div class="grab"></div>
  <div class="pad" style="display:flex;flex-direction:column;gap:12px;padding-top:22px;padding-bottom:26px">
   <div style="display:flex;align-items:center;gap:14px">${avatar(f,56)}<div><div class="bold" style="font-size:19px">${esc(f.first)}</div><div class="small">@${esc(f.user)}${inGroups.length?` · in ${esc(inGroups.join(', '))}`:''}</div></div></div>
   <button class="btn beak" data-a="pickWith:${f.id}">start a pick with ${esc(f.first)}</button>
   <button class="btn out" data-a="frRemove:${f.id}" ${A.frArm==='rm'?'style="color:var(--deep)"':''}>${A.frArm==='rm'?'tap again to remove':'remove friend'}</button>
   <button class="small" data-a="frBlock:${f.id}" style="padding:8px;align-self:center;${A.frArm==='block'?'color:var(--deep);font-weight:700':''}">${A.frArm==='block'?`tap again. ${esc(f.first)} won't be able to find or invite you`:'block'}</button>
  </div></div>`;
};
SH.group = () => {
  const d = A.gdraft, list = myFriends();
  return `<div class="dim" data-a="closeSheet"></div><div class="sheet" style="height:86%"><div class="grab"></div>
  <form id="groupForm" style="display:flex;flex-direction:column;flex:1;min-height:0">
  <div class="scroll"><div class="pad" style="display:flex;flex-direction:column;gap:20px;padding-top:20px;padding-bottom:16px">
   <h2 class="title">${d.id?'edit group':'new group'}</h2>
   <input class="field" id="gName" maxlength="30" placeholder="roommates, lunch crew..." autocomplete="off" value="${esc(d.name)}">
   <div class="sec" style="gap:4px"><div class="small">who's in it? ${d.members.size?`· ${d.members.size} picked`:''}</div>
   ${list.length ? list.map((f,i)=>{const on=d.members.has(f.id);return `<button type="button" data-a="gToggle:${f.id}" aria-pressed="${on}" style="display:flex;align-items:center;gap:12px;padding:8px 0;text-align:left;${i?'border-top:1px solid var(--hl)':''}">${avatar(f,40)}<div style="flex:1"><div>${esc(f.first)}</div><div class="small">@${esc(f.user)}</div></div><span class="gcheck ${on?'on':''}">${on?'✓':''}</span></button>`}).join('')
     : `<div style="padding:14px 0;color:var(--gray)">groups are made of friends. add some first.</div><button type="button" class="btn out" data-a="tab:friends">add friends</button>`}
   </div>
   ${d.err?`<div class="small" role="alert" style="color:var(--deep);font-weight:700">${esc(d.err)}</div>`:''}
   ${d.id?`<button type="button" class="small" data-a="gDelete" style="padding:6px;align-self:center;${d.delArm?'color:var(--deep);font-weight:700':''}">${d.delArm?'tap again to delete this group':'delete group'}</button>`:''}
  </div></div>
  <div class="pad" style="padding-top:12px;padding-bottom:22px"><button class="btn beak" type="submit" ${d.name.trim()&&d.members.size&&!d.busy?'':'disabled'}>${d.busy?'saving...':d.id?'save':'save group'}</button></div>
  </form></div>`;
};
// the "invite friends" part of the host's lobby (real accounts)
const inviteFriendsBox = s => {
  const list = myFriends(), others = others_(s);
  if (!list.length) return `<div class="sec" style="gap:6px"><div class="bold">invite from GoosePick</div><div class="small">add friends on the friends tab and you can invite them right here next time.</div></div>`;
  const st = f => others.some(o => o.id === f.id) ? 'in' : s.invited.has(f.id) ? 'inv' : 'no';
  const groups = A.groups.filter(g => groupPeople(g).length);
  return `<div class="sec" style="gap:6px"><div class="bold">invite friends</div><div class="small">they get it on their GoosePick home screen.</div>
   ${groups.length?`<div class="chips" style="padding:6px 0">${groups.map(g=>chip(g.name, groupPeople(g).every(f=>st(f)!=='no'), 'invRealGroup:'+g.id)).join('')}</div>`:''}
   ${list.map(f=>{const x=st(f);return `<button style="display:flex;align-items:center;gap:12px;padding:8px 0;text-align:left" data-a="invReal:${f.id}" ${x==='no'?'':'aria-disabled="true"'}>${avatar(f,40)}<div style="flex:1"><div>${esc(f.first)}</div><div class="small">@${esc(f.user)}</div></div>
     ${x==='no'?'<span class="bold" style="color:var(--deep)">invite</span>':x==='inv'?'<span class="small">invited</span>':'<span style="font-size:13px;background:var(--creamsicle);padding:5px 10px;border-radius:99px" class="pop">✓ in</span>'}</button>`}).join('')}</div>`;
};

const standalone = () => matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;
const isIOS = () => /iphone|ipad|ipod/i.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
window.addEventListener('beforeinstallprompt', e => { e.preventDefault(); A.installEvt = e; });
SH.install = () => {
  const step = (n, t) => `<div style="display:flex;align-items:center;gap:12px"><span style="width:28px;height:28px;border-radius:50%;background:var(--creamsicle);display:flex;align-items:center;justify-content:center;font-weight:700;flex:none">${n}</span><div>${t}</div></div>`;
  const shareIcon = `<svg width="14" height="16" viewBox="0 0 16 18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" style="vertical-align:-2px"><path d="M8 11V1M4 5l4-4 4 4M2 9v7h12V9"/></svg>`;
  return `<div class="dim" data-a="closeSheet"></div><div class="sheet" style="height:auto"><div class="grab"></div>
  <div class="pad" style="display:flex;flex-direction:column;gap:16px;padding-top:22px;padding-bottom:26px">
  <div style="display:flex;align-items:center;gap:14px"><img src="/icons/icon-192.png" alt="" style="width:56px;height:56px;border-radius:14px"><h2 class="title">add GoosePick to your home screen</h2></div>
  ${A.installEvt ? `<button class="btn beak" data-a="installNow">add it</button>` : isIOS()
    ? `${step(1, `tap the share button ${shareIcon} at the bottom of Safari`)}${step(2, 'scroll down and tap <b>Add to Home Screen</b>')}${step(3, 'tap <b>Add</b>. the goose lives on your phone now')}`
    : `${step(1, 'open your browser menu (the ⋮ button)')}${step(2, 'tap <b>Add to Home screen</b> or <b>Install app</b>')}`}
  <button class="btn out" data-a="closeSheet">got it</button></div></div>`;
};
const INTRO = [
  ['👋', 'start a pick', 'pick when and where. GoosePick finds real food spots near you.'],
  ['🔗', 'bring your friends', 'send the link or the 6-letter code. everyone swipes on their own phone.'],
  ['🪿', 'goose or duck', 'drag right (goose) if you\'d eat there, left (duck) if not. the spot the most people goose wins.'],
];
SH.intro = () => { const i = A.introStep || 0, [ic, t, d] = INTRO[i], last = i === INTRO.length - 1;
  return `<div class="dim"></div><div class="sheet" style="height:auto"><div class="grab"></div>
  <div class="pad" style="display:flex;flex-direction:column;gap:14px;padding-top:26px;padding-bottom:26px;align-items:center;text-align:center">
  <div style="font-size:64px;line-height:1">${ic}</div><h2 class="title">${t}</h2><div style="font-size:16px;color:var(--gray);max-width:340px">${d}</div>
  <div style="display:flex;gap:6px;margin:6px 0" aria-hidden="true">${INTRO.map((_,k)=>`<span style="width:8px;height:8px;border-radius:50%;background:var(${k===i?'--deep':'--hl'})"></span>`).join('')}</div>
  <button class="btn beak" data-a="introNext">${last?"let's eat":'next'}</button>
  ${last?'':`<button class="small" data-a="introDone" style="padding:6px">skip</button>`}</div></div>`; };
SH.code = () => `<div class="dim" data-a="closeSheet"></div><div class="sheet" style="height:auto"><div class="grab"></div>
  <form id="codeForm" class="pad" style="display:flex;flex-direction:column;gap:14px;padding-top:22px;padding-bottom:26px">
  <h2 class="title">join with a code</h2><div class="small" style="font-size:15px">ask whoever started the pick for the code on their screen.</div>
  <input class="field code" id="pickCode" maxlength="7" placeholder="ABC123" autocomplete="off" autocapitalize="characters" spellcheck="false" style="text-transform:uppercase;letter-spacing:4px;text-align:center;font-size:24px" value="${esc(A.codeIn||'')}">
  ${A.codeErr?`<div class="small" role="alert" style="color:var(--deep);font-weight:700">${esc(A.codeErr)}</div>`:''}
  <button class="btn beak" type="submit" ${(A.codeIn||'').length===6?'':'disabled'}>join</button></form></div>`;
SH.start = () => {
  const st = A.draft, row = (t, body) => `<div class="sec"><div class="small">${t}</div>${body}</div>`;
  return `<div class="dim" data-a="closeSheet"></div><div class="sheet" style="height:94%"><div class="grab"></div>
  <div class="scroll"><div class="pad" style="display:flex;flex-direction:column;gap:26px;padding-bottom:24px">
   <h2 class="title" style="padding-top:20px">start a pick</h2>
   ${row('when',`<div class="chips">${chip('now',!st.later,'d:later:0')}${chip('later',st.later,'d:later:1')}</div>${st.later?`<input class="field" type="datetime-local" id="laterAt" value="${esc(st.laterAt)}">`:''}`)}
   ${row('where',`<div class="chips">${chip('near me',st.where==='near','d:where:near')}${chip('somewhere else',st.where==='else','d:where:else')}</div>${st.where==='else'?`<input class="field" id="somewhere" placeholder="near campus, downtown, an address..." value="${esc(st.somewhere)}">`:`<div class="small">we only use this to find spots. friends never see where you are.</div>`}`)}
   ${row('how far',`<div class="chips">${['walk','short drive','anywhere'].map(d=>chip(d,st.distance===d,'d:distance:'+d)).join('')}</div>`)}
   ${row('price',`<div class="chips">${[1,2,3,4].map(n=>chip('$'.repeat(n),st.maxPrice===n,'d:maxPrice:'+n)).join('')}</div>`)}
   ${row('time to swipe',`<div class="chips">${[5,10,30,60].map(n=>chip(n+' min',st.minutes===n,'d:minutes:'+n)).join('')}</div>`)}
   <button class="bold" data-a="d:more" style="display:flex;justify-content:space-between;align-items:center;padding:16px;border-radius:16px;background:var(--cream)">more<span style="display:inline-block;transition:transform .3s;transform:rotate(${st.more?180:0}deg)">⌄</span></button>
   ${st.more?`${row('cuisine (nothing picked = everything)',`<div class="chips">${CUISINES.map(c=>chip(c,st.cuisines.includes(c),'dt:cuisines:'+c)).join('')}</div>`)}
     ${row('dietary',`<div class="chips">${DIETS.map(c=>chip(c,st.dietary.includes(c),'dt:dietary:'+c)).join('')}</div>`)}
     <button data-a="d:showWho" style="display:flex;align-items:center;gap:12px;text-align:left" role="switch" aria-checked="${st.showWho}"><div style="flex:1"><div>show who liked what</div><div class="small">${st.showWho?'names show after the reveal':'anonymous, like "4 of 5 liked this"'}</div></div><span class="tog ${st.showWho?'on':''}"></span></button>`:''}
  </div></div>
  <div class="pad" style="padding-top:12px;padding-bottom:22px"><button class="btn beak" data-a="invite">invite friends</button></div></div>`;
};
SH.profile = () => {
  const n = A.earned.size;
  return `<div class="dim" data-a="closeSheet"></div><div class="sheet" style="height:90%"><div class="grab"></div>
  <div class="scroll"><div class="pad" style="display:flex;flex-direction:column;gap:22px;padding-top:20px;padding-bottom:28px">
  <div style="display:flex;align-items:center;gap:14px">${avatar(A.user,56)}<div style="flex:1"><div class="bold">${esc(A.user.first)}</div><div class="small">@${esc(A.user.user)}</div></div>${gooseImg(64)}</div>
  <div style="display:grid;grid-template-columns:repeat(3,1fr);gap:10px;text-align:center">${[[(DEMO?41:0)+A.history.length,'picks'],[A.top.length,'spots ranked'],[DEMO?'4 wk':bestStreak()+' wk','best streak']].map(([v,l])=>`<div style="padding:12px 4px;border-radius:16px;background:var(--cream)"><div class="bold" style="font-size:20px">${v}</div><div class="small">${l}</div></div>`).join('')}</div>
  <div class="sec"><div style="display:flex;justify-content:space-between"><span class="bold">stickers</span><span class="small">${n} of ${STICKERS.length}</span></div>
    <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:14px 6px">${STICKERS.map(st=>{const on=A.earned.has(st.id);return `<div class="stk ${on?'':'off'}" title="${esc(st.how)}"><i style="background:var(${st.bg})">${st.icon}</i>${esc(on?st.name:st.how)}</div>`}).join('')}</div></div>
  <div class="sec"><div style="display:flex;justify-content:space-between"><span class="bold">goose closet</span><span class="small">stickers unlock outfits</span></div>
    <div style="display:flex;gap:8px;overflow-x:auto;padding-bottom:4px" id="closet">${Object.entries(OUTFITS).map(([k,o])=>{const locked=n<o.need;return `<button class="fitb ${A.outfit===k?'on':''} ${locked?'off':''}" data-a="outfit:${k}" aria-pressed="${A.outfit===k}"><span style="position:relative;width:54px;height:54px;display:block"><img src="${GOOSE}" alt="" style="width:100%">${o.svg?`<svg class="fit" viewBox="0 0 320 320">${o.svg}</svg>`:''}</span>${locked?`🔒 ${o.need}`:esc(o.name)}</button>`}).join('')}</div></div>
  <div class="sec"><span class="bold">your top spots</span>
    <div class="card" style="padding:4px 14px;background:var(--mist);border:1.5px solid var(--hl)">${A.top.map((n,i)=>`<button data-a="info:${P_(n).id}" style="display:flex;align-items:center;gap:12px;width:100%;padding:9px 0;text-align:left;${i?'border-top:1px solid var(--hl)':''}"><span class="bold" style="width:20px;color:var(--deep)">${i+1}</span>${thumb(P_(n),34,9)}<span style="flex:1">${esc(n)}</span></button>`).join('')}</div></div>
  <button data-a="theme" style="display:flex;align-items:center;gap:12px;text-align:left;padding:4px 0" role="switch" aria-checked="${isDark()}"><div style="flex:1">dark mode</div><span class="tog ${isDark()?'on':''}"></span></button>
  ${acct.accounts?`<button class="btn out" data-a="editProfile">edit name or username</button>`:''}
  <button class="btn out" data-a="logout" ${A.outArm?'style="color:var(--deep)"':''}>${A.outArm?"tap again. you can't log back in without an email":'log out'}</button>
  ${acct.accounts?`<button class="small" data-a="deleteAccount" style="padding:6px;align-self:center;${A.delArm?'color:var(--deep);font-weight:700':''}">${A.delArm?'tap again to delete your account for good':'delete my account'}</button>`:''}</div></div></div>`;
};
SH.story = () => {
  const r = A.s.reveal, p = r.winner.p, ppl = A.s.parts.filter(x=>!x.left).map(x=>x.f);
  return `<div class="dim" data-a="closeSheet"></div><div class="sheet" style="height:auto"><div class="grab"></div>
  <div class="pad" style="display:flex;flex-direction:column;gap:16px;padding-top:20px;padding-bottom:24px;align-items:center">
  <div class="bold">share to your story</div>
  <div class="story"><div class="logo" style="font-size:28px;-webkit-text-stroke:5px #3A2A20;text-shadow:0 3px 0 #3A2A20">GoosePick</div>
    <div style="flex:1"></div><div style="font-size:54px;line-height:1">${EMOJI[p.cuisine]}</div>
    <div style="font-size:14px">we're eating at</div><div style="font-size:26px;font-weight:800;line-height:1.05;letter-spacing:-.5px">${esc(p.name)}</div>
    <div style="font-size:12px">${p.rating.toFixed(1)} ★ · ${p.cuisine} · ${'$'.repeat(p.price)}</div>
    <div style="margin-top:6px">${stack(ppl,28)}</div><div style="flex:1"></div>
    <div style="position:absolute;right:8px;bottom:8px">${gooseImg(64,'dance r')}</div>
    <div style="font-size:11px;font-weight:700;align-self:flex-start">picked with GoosePick</div></div>
  <div style="display:flex;gap:10px;width:100%"><button class="btn beak" data-a="shareStory">share to stories</button><button class="btn out" data-a="saveStory" style="width:120px;flex:none">save</button></div>
  </div></div>`;
};
SH.rank = () => {
  const r = A.rank, p = P_(r.place);
  if (r.done) return `<div class="dim" data-a="skipRank"></div><div class="sheet" style="height:auto"><div class="grab"></div>
    <div class="pad" style="display:flex;flex-direction:column;gap:14px;padding-top:24px;padding-bottom:26px;align-items:center;text-align:center">
    ${gooseImg(90,'dance')}<div class="title">${esc(r.place)} is #${r.pos} on your list</div><div class="small">your top spots live on your profile.</div>
    <button class="btn beak" data-a="skipRank">nice</button></div></div>`;
  const mid = Math.floor((r.lo + r.hi)/2), vs = P_(A.top[mid]);
  const opt = (q, val) => `<button data-a="better:${val}" style="flex:1;display:flex;flex-direction:column;align-items:center;gap:8px;padding:16px 8px;border-radius:20px;background:var(--cream);border:2px solid var(--hl)">${thumb(q,72,16)}<span class="bold">${esc(q.name)}</span><span class="small">${q.cuisine}</span></button>`;
  return `<div class="dim" data-a="skipRank"></div><div class="sheet" style="height:auto"><div class="grab"></div>
  <div class="pad" style="display:flex;flex-direction:column;gap:16px;padding-top:24px;padding-bottom:26px">
  <div style="text-align:center"><div class="title">which was better?</div><div class="small" style="margin-top:4px">tap the one you liked more. a couple taps and it's ranked.</div></div>
  <div style="display:flex;gap:12px;align-items:center">${opt(p,1)}<span class="bold small">or</span>${opt(vs,0)}</div>
  <button class="small" data-a="skipRank" style="align-self:center;padding:6px">skip</button></div></div>`;
};
SH.snap = () => {
  const d = A.draftSnap, recent = [...new Set(A.history.map(h=>h.winner.name))].slice(0,3);
  return `<div class="dim" data-a="closeSheet"></div><div class="sheet" style="height:94%"><div class="grab"></div>
  <div class="scroll"><div class="pad" style="display:flex;flex-direction:column;gap:20px;padding-top:20px;padding-bottom:24px">
    <h2 class="title">snap your food</h2>
    <label class="drop" for="snapFile">${d.photo?`<img class="snapimg" src="${d.photo}" alt="your food photo">`:`<svg width="34" height="30" viewBox="0 0 34 30" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linejoin="round"><path d="M3 8h6l3-4h10l3 4h6v19H3z"/><circle cx="17" cy="16" r="6"/></svg><span class="bold" style="color:var(--crayon)">take a photo</span><span class="small">or pick one from your camera roll</span>`}</label>
    <input type="file" id="snapFile" accept="image/*" capture="environment" style="display:none">
    <div class="sec"><div class="small">what'd you eat?</div><input class="field" id="snapWhat" placeholder="tacos, boba, a whole pizza..." value="${esc(d.what)}" autocomplete="off"></div>
    <div class="sec"><div class="small">where? (optional)</div>${recent.length?`<div class="chips">${recent.map(n=>chip(n,d.place===n,'snapPlace:'+n)).join('')}</div>`:''}<input class="field" id="snapPlace" placeholder="place name" value="${esc(d.place)}" autocomplete="off"></div>
    <div class="sec"><div class="small">who with?</div><div class="chips">${chip('just me',!d.with.length,'snapSolo')}${FRIENDS.map(f=>chip(f.first,d.with.includes(f.id),'snapWith:'+f.id)).join('')}</div></div>
    <div class="sec"><div class="small">when</div><input class="field" type="date" id="snapDate" value="${d.date}" max="${d.max}"></div>
  </div></div>
  <div class="pad" style="padding-top:12px;padding-bottom:22px"><button class="btn beak" data-a="saveSnap" ${d.what.trim()?'':'disabled'}>add to calendar</button></div></div>`;
};
SH.details = () => {
  const p = A.detail ? (placeById(A.detail) || stubPlace(A.detail)) : A.s.deck[A.s.index];
  const top = `<div style="display:flex;gap:14px;align-items:center">${thumb(p,64,16)}<div><h2 class="title">${esc(p.name)}</h2><div class="small" style="font-size:14px">${esc(info(p))}</div></div></div>`;
  const pill = (t, i) => `<div style="display:flex;align-items:center;gap:12px;padding:10px 12px;border-radius:14px;background:var(--feather)"><span style="width:26px;height:26px;border-radius:50%;background:var(--creamsicle);display:flex;align-items:center;justify-content:center;font-size:13px;font-weight:700;flex:none">${i+1}</span>${esc(t)}</div>`;
  const body = p.real ? `
   ${p.src==='osm' ? `<div>${esc(p.kind)}${p.about?' · '+esc(p.about):''}</div>` : p.about ? `<div>${esc(p.about)}</div>` : p.kind ? `<div>${esc(p.kind)}.</div>` : ''}
   ${p.says && p.says.length ? `<div class="sec" style="gap:8px"><div class="bold">what people say</div>${p.says.map(q => `<div style="padding:10px 12px;border-radius:14px;background:var(--feather)"><div>"${esc(q.text)}"</div><div class="small" style="margin-top:4px">${q.uri?`<a href="${esc(q.uri)}" target="_blank" rel="noopener" style="color:inherit">${esc(q.by)}</a>`:esc(q.by)} on Google</div></div>`).join('')}</div>` : ''}
   ${p.src==='osm' ? (p.hours && !p.weekHours.length ? `<div class="small">${esc(p.hours)}</div>` : '') : `<div class="small">${p.reviews} reviews · ${esc(p.hours)}${p.soon?' · closes soon':''}</div>`}
   ${p.weekHours && p.weekHours.length ? `<details class="small" ${p.src==='osm'?'open':''}><summary>${p.src==='osm'?'hours':'all hours'}</summary>${p.weekHours.map(h => `<div>${esc(h)}</div>`).join('')}</details>` : ''}
   ${p.diet.length?`<div class="small">has ${p.diet.slice().sort().join(' · ')} options</div>`:''}
   <div class="small" style="font-size:11px">${p.src==='osm'?`info from <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noopener" style="color:inherit">© OpenStreetMap contributors</a>. hours can be out of date.`:'info from Google Maps'}</div>
   ${p.maps ? `<a class="btn out" href="${esc(p.maps)}" target="_blank" rel="noopener">view on Google Maps</a>` : ''}` : `
   <div>${esc(p.about || '')}</div>
   ${p.popular && p.popular.length ? `<div class="sec" style="gap:8px"><div class="bold">what's popular</div>${p.popular.map(pill).join('')}</div>` : ''}
   <div class="small">${p.reviews} reviews · ${esc(p.hours)}${p.soon?' · closes soon':''}</div>
   ${p.diet.length?`<div class="small">has ${p.diet.slice().sort().join(' · ')} options</div>`:''}
   <div class="small" style="font-size:11px">sample spot. real ones show up once Google is connected.</div>`;
  return `<div class="dim" data-a="closeSheet"></div><div class="sheet cream" style="max-height:82%"><div class="grab"></div>
   <div class="scroll"><div class="pad" style="display:flex;flex-direction:column;gap:14px;padding-top:20px;padding-bottom:24px">${top}${body}</div></div></div>`;
};
SH.backups = () => {
  const s = A.s, r = s.reveal;
  return `<div class="dim" data-a="closeSheet"></div><div class="sheet cream" style="height:60%"><div class="grab"></div>
   <div class="scroll"><div class="pad" style="display:flex;flex-direction:column;gap:14px;padding-top:20px;padding-bottom:28px">
   ${r.backups.length?`<h2 class="title">backups</h2>${r.backups.map(b=>`<button data-a="info:${b.p.id}" style="display:flex;gap:12px;align-items:center;text-align:left">${thumb(b.p,52,12)}<div style="flex:1"><div>${esc(b.p.name)}</div><div class="small">${esc(likeLine(b,r.voters,s.st.showWho))}</div></div><span style="color:var(--deep);font-weight:700">›</span></button>`).join('')}`:''}
   <div class="sec" style="padding-top:16px"><div class="bold">save this group?</div>
   ${s.saveMsg?`<div class="small" role="status">${esc(s.saveMsg)}</div>`:''}
   ${s.saved?`<div class="small">saved. it'll show up first next time.</div>`:`<form id="saveForm" style="display:flex;gap:10px;align-items:center"><input class="field" id="groupName" placeholder="roommates, lunch crew..." style="background:var(--feather);padding:12px;border-radius:12px" autocomplete="off"><button class="bold" style="color:var(--deep)">save</button></form>`}</div>
   </div></div></div>`;
};

/* ---------- pick logic: real group picks shared between phones (see live.js) ---------- */
const whereLabel = st => st.where==='near' ? 'near me' : st.somewhere.trim() ? 'near '+st.somewhere.trim() : 'somewhere else';
const laterLabel = v => { const d = new Date(v); return isNaN(d) ? '' : d.toLocaleString('en-US',{weekday:'short',hour:'numeric',minute:'2-digit'}).toLowerCase(); };
const others_ = s => s.parts.filter(p=>!p.me&&!p.left);
const stillSwiping = s => s.parts.filter(p=>p.joined&&!p.finished&&!p.left);
function waitingLine(s) {
  const n = stillSwiping(s).filter(p=>!p.me).map(p=>p.f.first);
  if (!n.length) return "everyone's done";
  if (n.length === 1) return 'waiting on ' + n[0];
  if (n.length <= 3) { const o = n.length-1; return `waiting on ${n[0]} and ${o} other${o===1?'':'s'}`; }
  return `waiting on ${n.length} people`;
}
const headline = (yes, voters) => voters <= 1 ? "you're down for" : yes >= voters ? "everyone's down for" : `${yes} of ${voters} picked`;
function likeLine(r, voters, names) {
  if (!names || !r.likers.length) return `${r.yes} of ${voters} liked this`;
  const n = r.likers;
  if (n.length === 1) return `${n[0]} liked this`;
  if (n.length === 2) return `${n[0]} and ${n[1]}`;
  const o = n.length-2; return `${n[0]}, ${n[1]} and ${o} other${o===1?'':'s'}`;
}
function makeDeck(st, exclude=new Set()) {
  const max = {walk:1,'short drive':5,anywhere:1e9}[st.distance];
  let list = PLACES.filter(p => p.miles <= max && p.price <= st.maxPrice && (!st.cuisines.length || st.cuisines.includes(p.cuisine)) && st.dietary.every(d=>p.diet.includes(d)) && !exclude.has(p.id));
  return shuffle(list).slice(0, st.deckSize);
}
const sleep = ms => new Promise(r => setTimeout(r, ms));
// real spots from Google when it's set up, sample spots otherwise
async function dealDeck(st, exclude) {
  const real = await findReal(st, exclude);
  return real ? real : makeDeck(st, exclude);
}
const lookup = S => id => S.places[id] || placeById(id);
const linkFor = code => { const u = new URL(location.href); u.search = '?p=' + code; u.hash = ''; return u.toString(); };
const meF = () => ({id:'me', first:'you', user:A.user ? A.user.user : 'you'});
const nameOf = id => id === MY_ID ? 'you' : (A.s?.S?.parts.find(p=>p.id===id)?.first || friend(id).first);
let conn = null;

function blankSession(st, host) {
  return {st, deck:[], index:0, photo:0, parts:[], votes:{}, undo:[], endsAt:null, nudged:false, reveal:null, saved:false,
    host, seen:new Set(), invited:new Set(), S:null};
}
function failPick(msg) { const s = A.s; if (!s) return; s.failMsg = msg; A.screen = 'failed'; clearActive(); conn?.close(); conn = null; render(); }

// host: make the pick, then wait for friends in the lobby
async function newSession(st, preselect=[]) {
  endPick(false);
  if (!st.speed) A.lastPrice = st.maxPrice;
  const s = blankSession(st, true);
  A.s = s; A.screen = 'loading'; A.menu = false; render();
  let deck;
  try { [deck] = await Promise.all([dealDeck(st, new Set()), sleep(600)]); }
  catch (e) { if (A.s === s) { s.failMsg = e.message; A.screen = 'failed'; render(); } return; }
  if (A.s !== s) return;
  if (!deck.length) { s.failMsg = 'slim pickings out here.'; A.screen = 'failed'; render(); return; }
  deck.forEach(p => { s.seen.add(p.id); remember(p); });
  const row = {id:newCode(6), host:MY_ID, settings:{st, deck:deck.map(p=>p.id), deckId:newCode(6), places:deck.filter(p=>p.real)}};
  try { await transport.createPick(row); }
  catch (e) { console.error(e); if (A.s === s) failPick("couldn't reach GoosePick. check your internet and try again."); return; }
  if (A.s !== s) return;
  openPick(row);
  conn.post(MY_ID, 'join', {first:A.user.first, user:A.user.user});
  if (DEMO) preselect.filter(id => FRIENDS.some(f=>f.id===id)).forEach(id => inviteBot(id, true));
  else inviteReal(preselect);
}
// friend: opened a link
async function joinPick(code, resuming) {
  endPick(false);
  const s = blankSession(defaults(), false);
  A.s = s; A.screen = 'loading'; A.menu = false; render();
  let row = null;
  try { row = await transport.getPick(code); }
  catch (e) { console.error(e); if (A.s === s) failPick("couldn't reach GoosePick. check your internet and try again."); return; }
  if (A.s !== s) return;
  if (!row) { failPick("that pick link doesn't work anymore."); return; }
  s.host = row.host === MY_ID; s.st = row.settings.st;
  s.wantJoin = !resuming;
  openPick(row);
}
function openPick(row) {
  const s = A.s;
  s.pick = row; s.code = row.id; s.link = linkFor(row.id);
  saveActive(row.id);
  conn?.close();
  conn = connect(row.id, (events, err) => { if (A.s === s) sync(events, err); });
}
function endPick(go = true) {
  conn?.close(); conn = null; clearActive(); clearTimers(); botTimers.clear();
  if (new URL(location.href).searchParams.has('p')) history.replaceState(null, '', location.pathname);
  if (go) goHome();
}

// turn the shared events into what this phone shows
function sync(events, err) {
  const s = A.s;
  if (err) toast("that didn't send. check your internet.");
  const S = derive(s.pick, events); s.S = S;
  if (S.cancelled) { if (!s.host) toast('the pick was cancelled'); endPick(); return; }
  const meIn = S.parts.find(p => p.id === MY_ID);
  if (s.wantJoin) {
    s.wantJoin = false;
    if (!meIn) {
      if (S.phase === 'lobby') { conn.post(MY_ID, 'join', {first:A.user.first, user:A.user.user}); return; }
      failPick('this pick already started. catch the next one!'); return;
    }
  }
  if (!meIn) { if (events.some(e => e.mine)) return; toast("you're not in this pick anymore"); endPick(); return; }
  if (meIn.left) { endPick(); return; }

  S.parts.forEach(p => { if (p.id !== MY_ID && !FRIENDS.some(f=>f.id===p.id)) A.people[p.id] = {id:p.id, first:p.first, user:p.user}; });
  s.st = S.st; s.endsAt = S.endsAt;
  if (s.deckId !== S.deckId) { s.deckId = S.deckId; s.photo = 0; s.closeSent = false; }
  s.deck = S.deck.map(lookup(S)).filter(Boolean); s.deck.forEach(remember);
  s.deck.forEach(p => s.seen.add(p.id));
  const started = S.phase !== 'lobby';
  s.parts = S.parts.map(p => ({id:p.id, f:p.id===MY_ID ? meF() : {id:p.id, first:p.first, user:p.user}, me:p.id===MY_ID, bot:p.bot,
    joined:true, swiped:Object.keys(S.votes[p.id]||{}).length, finished:started && S.done(p), left:p.left}))
    .sort((a, b) => b.me - a.me);
  s.votes = {}; for (const k in S.votes) s.votes[k === MY_ID ? 'me' : k] = S.votes[k];
  const mine = Object.keys(S.votes[MY_ID] || {});
  s.index = mine.length; s.undo = S.phase === 'swiping' ? mine : [];
  s.nudged = !!S.nudgedAt;
  if (s.host) runBots(S);

  let next;
  if (S.phase === 'lobby') next = s.host ? 'invite' : 'lobby';
  else if (S.phase === 'swiping') next = s.index >= s.deck.length ? 'waiting' : 'swipe';
  else next = results(S);
  if (!next) return;
  const key = s.deckId + ':' + s.index;
  if (next !== A.screen || (next === 'swipe' && s.key !== key)) { s.key = key; A.screen = next; if (next !== 'swipe') A.menu = false; render(); }
  else if (next === 'swipe') refresh();
  else if (['invite','lobby','waiting','rematch'].includes(next)) keepScroll();
}

// returns the screen to show, or null if a reveal is already playing
function results(S) {
  const s = A.s, R = rank(S, lookup(S));
  const withNames = r => ({...r, likers:r.likerIds.map(nameOf).sort()});
  if (!R.ranked.length) return 'noMatch';
  if (R.tied.length > 1) {
    s.tied = R.tied.map(withNames); s.tieVoters = R.voters; s.ranked = R.ranked.map(withNames);
    if (!S.tie) return 'tie';
    if (S.tie.mode === 'goose') {
      const w = s.tied.find(t => t.p.id === S.tie.winner) || s.tied[0];
      return reveal(w, R.voters, s.ranked.filter(r => r.p.id !== w.p.id));
    }
    s.rematchPlaces = s.tied.slice(0, 2).map(t => t.p);
    s.rematchVotes = {}; for (const k in S.rematch) s.rematchVotes[k === MY_ID ? 'me' : k] = S.rematch[k];
    s.myRematch = S.rematch[MY_ID] || null;
    const ids = S.active.map(p => p.id);
    if (!ids.every(id => S.rematch[id])) return 'rematch';
    const counts = s.rematchPlaces.map(pl => ({pl, n:ids.filter(id => S.rematch[id] === pl.id).length}));
    const best = Math.max(...counts.map(c => c.n));
    const win = counts.filter(c => c.n === best).map(c => c.pl).sort((a, b) => (b.rating||0) - (a.rating||0) || a.name.localeCompare(b.name))[0];
    const w = {p:win, yes:best, likers:ids.filter(id => S.rematch[id] === win.id).map(nameOf).sort()};
    const loser = s.tied.find(t => t.p.id !== win.id);
    return reveal(w, ids.length, loser ? [loser] : []);
  }
  return reveal(withNames(R.ranked[0]), R.voters, R.ranked.slice(1).map(withNames));
}
function reveal(winner, voters, backups) {
  const s = A.s;
  if (s.revealedFor === s.deckId) return ['flash','reveal'].includes(A.screen) ? null : 'reveal';
  s.revealedFor = s.deckId;
  showReveal(winner, voters, backups);
  return null;
}
function showReveal(winner, voters, backups) {
  const s = A.s;
  s.reveal = {winner, voters, backups};
  A.history.unshift({winner:winner.p, people:s.parts.filter(p=>!p.left).map(p=>p.me ? ME : p.f), date:new Date()});
  if (s.st.speed) earn('speed'); if (new Date().getHours() >= 22) earn('night'); earn('first');
  A.pending = {place:winner.p.name, who:s.parts.filter(p=>!p.left&&!p.me).map(p=>p.f.first).slice(0,3).join(', ') || 'yourself'};
  save(); clearActive();
  let ducks = backups.slice(0,3).map(b=>b.p); if (ducks.length===1) ducks.push(ducks[0]);
  s.flashSeq = [...ducks, winner.p]; s.flashStep = 0;
  A.menu = false;
  if (reduce || ducks.length === 0) { A.screen = 'reveal'; render(); return; }
  A.screen = 'flash'; render();
  const tick = () => { if (A.s !== s) return; s.flashStep++; if (s.flashStep >= s.flashSeq.length) { A.screen = 'reveal'; render(); buzz(); return; } render(); later(tick, s.flashStep < s.flashSeq.length-1 ? 480 : 650); };
  later(tick, 480);
}

/* sample friends: pretend people the host's phone plays for, so you can try a pick alone */
const botTimers = new Map();
function inviteBot(id, on) {
  const s = A.s; if (!s || !conn || s.S?.phase !== 'lobby') return;
  if (on) {
    if (s.invited.has(id) || s.S.parts.some(p => p.id === id)) return;
    s.invited.add(id);
    later(() => { if (A.s !== s || !s.invited.has(id) || s.S.phase !== 'lobby') return; const f = friend(id); conn.post(id, 'join', {first:f.first, user:f.user, bot:true}); buzz(); }, rnd(700, 2800));
  } else {
    s.invited.delete(id);
    if (s.S.parts.some(p => p.id === id)) conn.post(MY_ID, 'unjoin', {who:id});
  }
  keepScroll();
}
function runBots(S) {
  const s = A.s;
  const bots = S.active.filter(p => p.bot);
  if (S.phase === 'swiping') bots.filter(p => !S.done(p)).forEach(p => {
    const n = Object.keys(S.votes[p.id] || {}).length, key = S.deckId + ':' + n;
    if (botTimers.get(p.id) === key) return; botTimers.set(p.id, key);
    const slow = s.slowBot === p.id && !S.nudgedAt;
    later(() => {
      const S2 = A.s === s && s.S; if (!S2 || !conn || S2.deckId !== S.deckId || S2.phase !== 'swiping') return;
      if (Object.keys(S2.votes[p.id] || {}).length !== n) return;
      const place = lookup(S2)(S2.deck[n]); if (!place) return;
      const likes = (TASTES[p.id] || []).includes(place.cuisine) ? .8 : s.favs?.has(place.id) ? .75 : .22;
      conn.post(p.id, 'vote', {place:place.id, vote:Math.random() < likes ? 'goose' : 'duck', deckId:S2.deckId});
    }, slow ? rnd(2200, 4200) : n === 0 ? rnd(500, 1500) : rnd(350, 1400));
  });
  if (S.phase === 'results' && S.tie && S.tie.mode === 'rematch') bots.filter(p => !S.rematch[p.id]).forEach(p => {
    const key = S.deckId + ':rm'; if (botTimers.get(p.id) === key) return; botTimers.set(p.id, key);
    later(() => {
      if (A.s !== s || !conn) return;
      const opts = s.rematchPlaces || []; if (!opts.length) return;
      const liked = opts.filter(pl => (TASTES[p.id] || []).includes(pl.cuisine));
      conn.post(p.id, 'rmvote', {place:(liked.length === 1 ? liked[0] : pick(opts)).id, deckId:S.deckId});
    }, rnd(600, 2500));
  });
}

function startSwiping() {
  const s = A.s, S = s.S; if (!S || !s.host) return;
  s.invited.clear();
  const bots = S.parts.filter(p => p.bot);
  s.slowBot = S.parts.length >= 3 && bots.length ? pick(bots).id : null;
  s.favs = new Set(shuffle(S.deck).slice(0, 1 + Math.floor(Math.random()*2)));
  conn.post(MY_ID, 'start', {endsAt:Date.now() + s.st.minutes*60000});
}
function refresh() {
  if (A.screen === 'swipe') { const t = $('#topbar'); if (t) t.innerHTML = topBar(); }
  else if (A.screen === 'waiting') render();
}
function swipe(vote) {
  const s = A.s, card = s.deck[s.index]; if (!card || !conn) return;
  conn.post(MY_ID, 'vote', {place:card.id, vote, deckId:s.deckId});
  if (A.screen === 'swipe') gooseDo('#swGoose', vote === 'goose' ? 'yum' : 'meh', vote === 'goose' ? pick(['yum!','ooh','me too']) : pick(['meh','nah','pass']));
}
function undo() {
  const s = A.s, last = s.undo[s.undo.length - 1]; if (!last || !conn) return;
  conn.post(MY_ID, 'unvote', {place:last, deckId:s.deckId});
}
async function reloadDeck(widen) {
  const s = A.s; if (!conn || s.dealing) return;
  const st = {...s.st};
  if (widen) { st.distance = 'anywhere'; st.maxPrice = 4; st.cuisines = []; st.dietary = []; }
  s.dealing = true; toast('dealing a new deck...');
  let d = [];
  try { d = await dealDeck(st, s.seen); if (!d.length) d = await dealDeck(st, new Set()); }
  catch (e) { toast(e.message); }
  s.dealing = false;
  if (A.s !== s || !conn) return;
  if (!d.length) { toast('no more spots to deal'); return; }
  s.favs = new Set(shuffle(d).slice(0,2).map(p=>p.id));
  conn.post(MY_ID, 'redeal', {from:s.deckId, deck:d.map(p=>p.id), places:d.filter(p=>p.real), deckId:newCode(6), st, endsAt:Date.now() + st.minutes*60000});
}
async function shareLink() {
  const s = A.s; if (!s || !s.link) return;
  const text = `${A.user.first} started a GoosePick. come swipe on where we're eating!`;
  if (navigator.share) { try { await navigator.share({title:'GoosePick', text, url:s.link}); return; } catch (e) { if (e.name === 'AbortError') return; } }
  copyLink();
}
async function copyLink() {
  try { await navigator.clipboard.writeText(A.s.link); toast('link copied'); }
  catch (e) { toast(A.s.link); }
}
function keepScroll() { const sc = $('#over .scroll')?.scrollTop; render(); if (sc) $('#over .scroll').scrollTop = sc; }
function openSnap(date) { const t = new Date(), iso = d => `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;
  A.draftSnap = {photo:null, what:'', place:'', with:[], date:date || iso(t), max:iso(t)}; A.sheet = 'snap'; render(); }
function keepScrollSheet() { const sc = $('#over .scroll')?.scrollTop || 0, cl = $('#closet')?.scrollLeft || 0; render(); const e = $('#over .scroll'); if (e) e.scrollTop = sc; const c = $('#closet'); if (c) c.scrollLeft = cl; }
function goHome() { conn?.close(); conn = null; clearTimers(); A.s = null; A.sheet = null; A.menu = false; A.screen = 'home'; render();  refreshSocial(); }
function buzz() { try { navigator.vibrate && navigator.vibrate(12); } catch (e) {} }

/* ---------- render ---------- */
function render() {
  $('#app').innerHTML = V[A.screen]();
  $('#over').innerHTML = A.sheet ? SH[A.sheet]() : '';
  if (A.screen === 'swipe') bindCard();
  clearInterval(A.sniffT); if (A.screen === 'loading') { let k = 0; A.sniffT = setInterval(() => { const e = $('#sniff'); if (!e) return clearInterval(A.sniffT); e.textContent = SNIFF[++k % SNIFF.length]; }, 2200); }
  if (A.screen === 'home' && !A.cheered && !A.sheet) { A.cheered = true; setTimeout(() => { const g = $('#homeGoose'); if (g) { gooseDo(g, 'honk', DEMO ? '4 weeks with roommates!' : (A.history.length ? 'honk! hungry again?' : 'honk! start your first pick')); const b = g.querySelector('.bub'); clearTimeout(g.bt); g.bt = setTimeout(() => b.classList.remove('on'), 2600); } }, 700); }
  if (A.sheet === 'backups') { const f = $('#saveForm'); f && f.addEventListener('submit', e => { e.preventDefault(); const n = $('#groupName').value.trim(); if (n) saveFromPick(n); }); }
  if (A.sheet === 'group') { const d = A.gdraft, f = $('#groupForm'), i = $('#gName');
    i.addEventListener('input', e => { d.name = e.target.value; f.querySelector('[type=submit]').disabled = !(d.name.trim() && d.members.size) || d.busy; });
    f.addEventListener('submit', e => { e.preventDefault(); saveGroupDraft(); }); }
  if (A.screen === 'friends' && !DEMO) { const f = $('#addFriend'), i = $('#frName');
    i.addEventListener('input', e => { const v = e.target.value.toLowerCase().replace(/^@/, '').replace(/[^a-z0-9._]/g, '').slice(0, 20); e.target.value = v; A.fr.name = v; f.querySelector('[type=submit]').disabled = v.length < 3 || A.fr.busy; });
    f.addEventListener('submit', e => { e.preventDefault(); addFriend(); }); }
  if (A.sheet === 'code') { const f = $('#codeForm'), i = $('#pickCode');
    i.addEventListener('input', e => { const v = e.target.value.toLowerCase().replace(/[^a-z0-9]/g,'').slice(0,6); e.target.value = v.toUpperCase(); A.codeIn = v; A.codeErr = null; f.querySelector('[type=submit]').disabled = v.length !== 6; });
    if (matchMedia('(pointer:fine)').matches) i.focus();
    f.addEventListener('submit', async e => { e.preventDefault(); const c = A.codeIn; if (!c || c.length !== 6) return;
      let row = null; try { row = await transport.getPick(c); } catch (err) { A.codeErr = "couldn't reach GoosePick. check your internet."; render(); return; }
      if (!row) { A.codeErr = "no pick with that code. check it with your friend."; render(); return; }
      A.sheet = null; A.codeIn = ''; joinPick(c, c === localStorage.getItem('gp-active')); }); }
  if (A.screen === 'auth') {
    const au = A.auth, btn = sel => $(sel);
    const bind = (id, key, fix, check) => { const el = $('#'+id); if (!el) return; el.addEventListener('input', e => { if (fix) e.target.value = fix(e.target.value); au[key] = e.target.value; check(); }); };
    bind('contact','contact',null,() => { btn('[data-a=sendCode]').disabled = !contactOk(au) || au.busy; });
    bind('code','code',v=>v.replace(/\D/g,'').slice(0,6),() => { btn('[data-a=verify]').disabled = au.code.length !== 6 || au.busy; if (au.code.length === 6 && !au.busy) btn('[data-a=verify]').click(); });
    const pc = () => { btn('[data-a=finishSignup]').disabled = !(au.name.trim() && /^[a-z0-9._]{3,20}$/.test(au.user) && au.age) || au.busy; const av = $('.av'); if (av) av.firstChild.textContent = (au.name.trim()||'?')[0].toUpperCase(); };
    bind('pname','name',null,pc); bind('puser','user',v=>v.toLowerCase().replace(/[^a-z0-9._]/g,''),pc);
    const first = $('#contact,#code,#pname'); if (first && matchMedia('(pointer:fine)').matches) first.focus();
  }
  if (A.sheet === 'snap') {
    const d = A.draftSnap;
    $('#snapWhat').addEventListener('input', e => { d.what = e.target.value; $('[data-a=saveSnap]').disabled = !d.what.trim(); });
    $('#snapPlace').addEventListener('input', e => d.place = e.target.value);
    $('#snapDate').addEventListener('input', e => d.date = e.target.value);
    $('#snapFile').addEventListener('change', e => { const f = e.target.files[0]; if (!f) return;
      const img = new Image(); const url = URL.createObjectURL(f);
      img.onload = () => { const k = Math.min(1, 700/Math.max(img.width, img.height)), cv = document.createElement('canvas');
        cv.width = img.width*k; cv.height = img.height*k; cv.getContext('2d').drawImage(img, 0, 0, cv.width, cv.height);
        d.photo = cv.toDataURL('image/jpeg', .82); URL.revokeObjectURL(url); const sc = $('#over .scroll').scrollTop; render(); $('#over .scroll').scrollTop = sc; };
      img.onerror = () => toast("couldn't open that photo");
      img.src = url; });
  }
  if (A.sheet === 'start') {
    const la = $('#laterAt'); la && la.addEventListener('input', e => A.draft.laterAt = e.target.value);
    const sw = $('#somewhere'); sw && sw.addEventListener('input', e => A.draft.somewhere = e.target.value);
  }
}
setInterval(() => {
  const w = A.screen === 'auth' && A.auth.step === 'code' && $('[data-wait]');
  if (w) { const left = Math.max(0, 60 - Math.floor((Date.now() - A.auth.sentAt)/1000)); w.disabled = left > 0; w.innerHTML = left ? `new code in ${left}s` : '<b style="color:var(--deep)">send a new code</b>'; }
  if (!A.s || !A.s.endsAt) return;
  document.querySelectorAll('[data-cd]').forEach(el => { el.textContent = fmtCd(A.s); el.classList.toggle('low', A.s.endsAt - Date.now() < 60000); });
  // time's up: whoever notices first tells everyone, so all phones close the same votes
  if (Date.now() >= A.s.endsAt && conn && A.s.S && A.s.S.phase === 'swiping' && !A.s.S.closed && !A.s.closeSent) { A.s.closeSent = true; conn.post(MY_ID, 'close', {deckId:A.s.deckId}); }
}, 500);

/* ---------- swipe gesture ---------- */
function bindCard() {
  const el = $('#card'); if (!el) return;
  const W = el.offsetWidth, TH = 110;
  let sx=0, sy=0, dx=0, dy=0, down=false, moved=false, t0=0, past=false, onInfo=false;
  const glow = el.querySelector('.glow'), stamp = el.querySelector('.stamp');
  const paint = () => {
    el.style.transform = `translate(${dx}px,${dy}px) rotate(${reduce?0:dx/22}deg)`;
    glow.style.opacity = Math.max(0, Math.min(.35, dx/TH*.35));
    stamp.textContent = dx > 0 ? 'goose' : dx < 0 ? 'duck' : '';
    stamp.style.color = dx > 0 ? 'var(--beak)' : 'var(--crayon)';
    stamp.style.opacity = Math.min(1, Math.abs(dx)/TH);
  };
  el.addEventListener('pointerdown', e => { if (A.menu) { A.menu=false; render(); return; } down=true; moved=false; onInfo=!!e.target.closest('.info'); sx=e.clientX; sy=e.clientY; t0=performance.now(); el.setPointerCapture(e.pointerId); el.style.transition='none'; el.style.cursor='grabbing'; });
  el.addEventListener('pointermove', e => { if (!down) return; dx=e.clientX-sx; dy=e.clientY-sy; if (Math.abs(dx)+Math.abs(dy) > 6) moved = true; const p = dx > TH; if (p && !past) buzz(); past = p; paint(); });
  const end = () => {
    if (!down) return; down=false; el.style.cursor='';
    const v = dx / Math.max(1, performance.now()-t0);
    if (!moved && onInfo) { A.detail = null; A.sheet = 'details'; $('#over').innerHTML = SH.details(); return; }
    if (!moved) { const s = A.s, n = s.deck[s.index].photos.length; s.photo = (s.photo+1)%n; el.innerHTML = cardHTML(s.deck[s.index], s.photo); return; }
    if (dx > TH || (v > .6 && dx > 40)) return fly('goose');
    if (dx < -TH || (v < -.6 && dx < -40)) return fly('duck');
    if (dy < -100 && Math.abs(dx) < 70) { A.sheet = 'details'; }
    el.style.transition = 'transform .35s cubic-bezier(.3,1.4,.5,1)'; dx=0; dy=0; paint();
    if (A.sheet === 'details') $('#over').innerHTML = SH.details();
  };
  el.addEventListener('pointerup', end); el.addEventListener('pointercancel', end);
  function fly(vote) {
    const dir = vote === 'goose' ? 1 : -1;
    el.style.transition = reduce ? 'opacity .25s' : 'transform .22s ease-out';
    if (reduce) el.style.opacity = 0; else { dx = dir*W*1.4; dy += 40; paint(); }
    buzz();
    setTimeout(() => swipe(vote), 220);
  }
  el.fly = fly;
}

/* ---------- clicks ---------- */
document.addEventListener('click', e => {
  const b = e.target.closest('[data-a]'); if (!b || b.disabled) return;
  const [a, x, y] = b.dataset.a.split(':');
  const s = A.s;
  if (A.menu && a !== 'leave' && a !== 'menu') { A.menu = false; render(); if (a !== 'undo') return; }
  switch (a) {
    case 'info': A.detail = x; A.sheet = 'details'; render(); break;
    case 'tab': if (x === 'friends') { A.screen = 'friends'; A.fr.msg = null; render(); refreshSocial(); break; } if (x === 'calendar') { if (!A.cal) { const t = new Date(); A.cal = {y:t.getFullYear(), m:t.getMonth(), view:'me', sel:null}; } A.screen = 'calendar'; } else A.screen = 'home'; render(); break;
    case 'month': { const c = A.cal, d = new Date(c.y, c.m + +x, 1); c.y = d.getFullYear(); c.m = d.getMonth(); c.sel = null; render(); break; }
    case 'calview': A.cal.view = x; A.cal.sel = null; render(); break;
    case 'clearSel': A.cal.sel = null; render(); break;
    case 'day': { const has = A.snaps.some(sn => dayKey(sn.at) === x && (A.cal.view === 'me' ? sn.by === 'me' : sn.by !== 'me'));
      if (has) { A.cal.sel = A.cal.sel === x ? null : x; render(); }
      else if (A.cal.view === 'me') { const [yy,mm,dd] = x.split('-'); openSnap(`${yy}-${mm.padStart(2,'0')}-${dd.padStart(2,'0')}`); }
      break; }
    case 'snap': openSnap(); break;
    case 'snapPlace': A.draftSnap.place = A.draftSnap.place === b.dataset.a.slice(10) ? '' : b.dataset.a.slice(10); keepScroll(); break;
    case 'snapSolo': A.draftSnap.with = []; keepScroll(); break;
    case 'snapWith': { const w = A.draftSnap.with, i = w.indexOf(x); i < 0 ? w.push(x) : w.splice(i,1); keepScroll(); break; }
    case 'saveSnap': { const d = A.draftSnap, [yy,mm,dd] = d.date.split('-').map(Number), now = new Date();
      const at = new Date(yy, mm-1, dd, now.getHours(), now.getMinutes());
      const place = [...KNOWN.values()].find(p => p.name.toLowerCase() === d.place.trim().toLowerCase());
      A.snaps.push({id:'m'+Date.now(), at, by:'me', what:d.what.trim(), place:d.place.trim(), with:d.with.slice(), photo:d.photo, emoji:place?EMOJI[place.cuisine]:'🍽️', hue:place?place.photos[0]:.07});
      A.cal = {y:at.getFullYear(), m:at.getMonth(), view:'me', sel:null}; A.sheet = null; A.screen = 'calendar'; render(); saveSnaps(); toast('added to ' + shortDate(at)); break; }
    case 'theme': setTheme(!isDark()); break;
    case 'auth': A.auth = {mode:x, step:acct.accounts ? 'contact' : 'profile', by:acct.phoneOn ? 'phone' : 'email', contact:'', code:'', age:false, name:'', user:'', err:null, busy:false}; A.screen = 'auth'; render(); break;
    case 'sendCode': case 'resend': sendCode(); break;
    case 'verify': verifyCode(); break;
    case 'quickStart': quickStart(); break;
    case 'editProfile': A.auth = {mode:'edit', step:'profile', age:true, name:A.user.first, user:A.user.user, err:null, busy:false}; A.sheet = null; A.screen = 'auth'; render(); break;
    case 'deleteAccount': if (!A.delArm) { A.delArm = true; keepScrollSheet(); later(() => { A.delArm = false; if (A.sheet === 'profile') keepScrollSheet(); }, 4000); break; }
      A.delArm = false; acct.deleteAccount().then(() => { forgetMe(); toast('your account is deleted'); }).catch(e => toast(e.message)); break;
    case 'by': A.auth.by = x; A.auth.contact = ''; A.auth.err = null; render(); break;
    case 'age': A.auth.age = !A.auth.age; render(); break;
    case 'authBack': { const au = A.auth; au.err = null;
      if (au.mode === 'edit') { A.screen = 'home'; }
      else if (au.step === 'code') au.step = 'contact';
      else if (au.step === 'profile' && acct.accounts) { acct.signOut(); MY_ID = null; A.screen = 'welcome'; }
      else A.screen = 'welcome';
      render(); break; }
    case 'finishSignup': finishProfile(); break;
    case 'profile': A.sheet = 'profile'; render(); break;
    case 'logout':
      if (A.quick && !A.outArm) { A.outArm = true; keepScrollSheet(); later(() => { A.outArm = false; if (A.sheet === 'profile') keepScrollSheet(); }, 4000); break; }
      A.outArm = false; if (acct.accounts) acct.signOut(); forgetMe(); break;
    case 'openStart': A.draft = defaults(); A.sheet = 'start'; render(); break;
    case 'closeSheet': A.sheet = null; A.detail = null; A.codeErr = null; render(); break;
    case 'introNext': if ((A.introStep||0) < INTRO.length - 1) { A.introStep = (A.introStep||0) + 1; render(); break; } // fall through
    case 'introDone': A.introSeen = true; A.introStep = 0; A.sheet = null; save(); render(); break;
    case 'codeOpen': A.codeIn = ''; A.codeErr = null; A.sheet = 'code'; render(); break;
    case 'speed': newSession({...defaults(), minutes:5, deckSize:10, speed:true}); break;
    case 'group': { const g = A.groups.find(g=>g.id===x); if (!g) break; const ids = groupPeople(g).map(f=>f.id);
      if (!ids.length) { openGroup(g); break; } newSession(defaults(), ids); break; }
    case 'newGroup': openGroup(null); break;
    case 'editGroup': openGroup(A.groups.find(g=>g.id===x)); break;
    case 'gToggle': { const m = A.gdraft.members; m.has(x) ? m.delete(x) : m.add(x); A.gdraft.err = null; keepView(); break; }
    case 'gDelete': if (!A.gdraft.delArm) { A.gdraft.delArm = true; keepScrollSheet(); break; } deleteGroupDraft(); break;
    case 'joinInvite': A.invites = A.invites.filter(i => i.pick !== x); joinPick(x, x === localStorage.getItem('gp-active')); break;
    case 'dismissInvite': A.invites = A.invites.filter(i => i.pick !== x); render(); fr.dismiss(x).catch(() => {}); break;
    case 'frYes': case 'frNo': friendDo(() => fr.answer(x, a === 'frYes'), a === 'frYes' ? `you and ${friend(x).first} are friends now` : null); break;
    case 'frCancel': friendDo(() => fr.remove(x), 'request cancelled'); break;
    case 'frUnblock': friendDo(() => fr.unblock(x), 'unblocked. you can add them again if you want.'); break;
    case 'frMenu': A.frSel = x; A.frArm = null; A.sheet = 'friend'; render(); break;
    case 'frRemove': case 'frBlock': { const k = a === 'frRemove' ? 'rm' : 'block';
      if (A.frArm !== k) { A.frArm = k; render(); later(() => { if (A.frArm === k) { A.frArm = null; if (A.sheet === 'friend') render(); } }, 4000); break; }
      const n = friend(x).first; A.frArm = null; A.sheet = null; friendDo(() => k === 'rm' ? fr.remove(x) : fr.block(x), k === 'rm' ? `removed ${n}` : `blocked ${n}`); break; }
    case 'pickWith': A.sheet = null; newSession(defaults(), [x]); break;
    case 'shareMe': shareMe(); break;
    case 'invReal': if (s && !s.invited.has(x) && !others_(s).some(o => o.id === x)) inviteReal([x]); break;
    case 'invRealGroup': { const g = A.groups.find(g=>g.id===x); if (s && g) inviteReal(groupPeople(g).map(f=>f.id).filter(id => !s.invited.has(id) && !others_(s).some(o => o.id === id))); break; }
    case 'goose': gooseDo(b, 'honk', pick(HONKS)); buzz(); break;
    case 'waddle': { const g = b.querySelector('img'); g.classList.remove('waddle'); void g.offsetWidth; g.classList.add('waddle'); buzz(); break; }
    case 'd': { const st = A.draft;
      if (x === 'later') { st.later = y === '1'; if (st.later && !st.laterAt) { const d = new Date(Date.now()+2*3600e3); d.setMinutes(0); st.laterAt = new Date(d - d.getTimezoneOffset()*60000).toISOString().slice(0,16); } }
      else if (x === 'where') st.where = y; else if (x === 'distance') st.distance = y;
      else if (x === 'maxPrice' || x === 'minutes') st[x] = +y; else st[x] = !st[x];
      const sc = $('#over .scroll')?.scrollTop; render(); if (sc) $('#over .scroll').scrollTop = sc; break; }
    case 'dt': { const arr = A.draft[x], i = arr.indexOf(y); i < 0 ? arr.push(y) : arr.splice(i,1); const sc = $('#over .scroll').scrollTop; render(); $('#over .scroll').scrollTop = sc; break; }
    case 'invite': { const st = A.draft; A.sheet = null; newSession(st); break; }
    case 'close': if (s && s.S && conn) { if (s.host && s.S.phase === 'lobby') conn.post(MY_ID, 'cancel'); else if (s.S.phase !== 'results') conn.post(MY_ID, 'leave'); } endPick(); break;
    case 'leave': if (conn) conn.post(MY_ID, s.host && s.S?.phase === 'lobby' ? 'cancel' : 'leave'); endPick(); break;
    case 'share': A.sheet = 'story'; render(); break;
    case 'shareLink': shareLink(); break;
    case 'copyLink': copyLink(); break;
    case 'install': A.sheet = 'install'; A.installSeen = true; save(); render(); break;
    case 'installNow': if (A.installEvt) { A.installEvt.prompt(); A.installEvt = null; A.sheet = null; render(); } break;
    case 'installHide': A.installSeen = true; save(); render(); break;
    case 'finish': endPick(); break;
    case 'toggle': inviteBot(x, !(s.invited.has(x) || others_(s).some(p=>p.f.id===x))); break;
    case 'invgroup': (A.groups.find(g=>g.id===x) || {members: x === 'g-practice-1' ? ['f-maya','f-priya','f-ava'] : ['f-jake','f-leo','f-sam','f-noah']}).members.forEach(id => inviteBot(id, true)); break;
    case 'startSwiping': startSwiping(); break;
    case 'undo': undo(); break;
    case 'menu': A.menu = !A.menu; render(); break;
    case 'nudge': if (conn) conn.post(MY_ID, 'nudge'); buzz(); toast('nudged ' + stillSwiping(s).filter(p=>!p.me).map(p=>p.f.first).join(', ')); break;
    case 'goosePicks': if (conn) conn.post(MY_ID, 'tie', {mode:'goose', winner:pick(s.tied).p.id, deckId:s.deckId}); break;
    case 'rematch': if (conn) conn.post(MY_ID, 'tie', {mode:'rematch', deckId:s.deckId}); break;
    case 'rm': if (!s.myRematch && conn) { s.myRematch = x; conn.post(MY_ID, 'rmvote', {place:x, deckId:s.deckId}); } break;
    case 'newDeck': reloadDeck(false); break;
    case 'widen': reloadDeck(true); break;
    case 'backups': A.sheet = 'backups'; render(); break;
    case 'maps': case 'gmaps': { const pl = placeById(x); if (pl && pl.maps) window.open(pl.maps, '_blank', 'noopener'); else toast((pl ? pl.name : 'this') + " is a sample spot, so there's no map"); break; }
    case 'shareStory': toast('sharing to stories is coming soon'); A.sheet = null; render(); break;
    case 'saveStory': toast('saving the card is coming soon'); break;
    case 'wrapped': A.wrap = 0; A.screen = 'wrapped'; render(); earn('wrapped'); break;
    case 'wrapStep': A.wrap = Math.max(0, Math.min(wrapData().length-1, A.wrap + +x)); render(); break;
    case 'wrapClose': A.screen = 'home'; render(); break;
    case 'went': if (x === 'no') { toast("ok! we'll ask again tomorrow"); A.pending = null; render(); break; }
      { const pl = A.pending.place; A.top = A.top.filter(n => n !== pl); A.rank = {place:pl, lo:0, hi:A.top.length, done:false}; A.pending = null;
        if (!A.top.length) { A.top.push(pl); A.rank.done = true; A.rank.pos = 1; earn('rank'); } A.sheet = 'rank'; render(); } break;
    case 'better': { const r = A.rank, mid = Math.floor((r.lo + r.hi)/2); if (x === '1') r.hi = mid; else r.lo = mid + 1;
      if (r.lo >= r.hi) { A.top.splice(r.lo, 0, r.place); r.done = true; r.pos = r.lo + 1; earn('rank'); } render(); break; }
    case 'skipRank': A.sheet = null; A.rank = null; render(); break;
    case 'outfit': { const o = OUTFITS[x]; if (A.earned.size < o.need) { toast(`earn ${o.need} stickers to unlock the ${o.name}`); break; } A.outfit = x; keepScrollSheet(); break; }
  }
  save();
});
document.addEventListener('keydown', e => {
  if (e.key === 'Enter' && A.screen === 'auth') { const b = document.querySelector('#app .btn.beak'); if (b && !b.disabled) b.click(); return; }
  if (e.target.matches('input')) return;
  if (A.screen === 'swipe' && !A.sheet) {
    const c = $('#card');
    if (e.key === 'ArrowRight' && c) c.fly('goose');
    else if (e.key === 'ArrowLeft' && c) c.fly('duck');
    else if (e.key === 'ArrowUp') { A.sheet = 'details'; render(); }
    else if (e.key === 'z' || e.key === 'Backspace') undo();
  } else if (e.key === 'Escape' && A.sheet) { A.sheet = null; render(); }
});

/* ---------- accounts ---------- */
async function sendCode() {
  const au = A.auth; if (au.busy) return;
  au.busy = true; au.err = null; render();
  try { await acct.sendCode(au.by, au.contact); au.step = 'code'; au.code = ''; au.sentAt = Date.now(); }
  catch (e) { au.err = e.message; }
  au.busy = false; if (A.auth === au) render();
}
// signed in from the email's link (in another tab, or this one): carry on
async function linkSignedIn() {
  const au = A.auth;
  if (A.screen !== 'auth' || au.step !== 'code' || au.busy) return;
  let ses = null; try { ses = await acct.session(); } catch (e) {}
  if (!ses || A.auth !== au || au.step !== 'code') return;
  MY_ID = ses.user.id;
  let prof = null; try { prof = await acct.loadProfile(MY_ID); } catch (e) {}
  if (prof) { A.user = prof; save(); toast('welcome back, ' + prof.first); afterSignIn(); return; }
  au.step = 'profile'; au.age = false; render();
}
setInterval(linkSignedIn, 3000);
async function quickStart() {
  const au = A.auth; if (au.busy) return;
  au.busy = true; au.err = null; render();
  try { const ses = await acct.quickStart(); MY_ID = ses.user.id; A.quick = true; au.step = 'profile'; au.age = false; }
  catch (e) { au.err = e.message; }
  au.busy = false; if (A.auth === au) render();
}
async function verifyCode() {
  const au = A.auth; if (au.busy) return;
  au.busy = true; au.err = null; render();
  try {
    const ses = await acct.verifyCode(au.by, au.contact, au.code);
    MY_ID = ses.user.id;
    const prof = await acct.loadProfile(MY_ID);
    au.busy = false;
    if (prof) { A.user = prof; save(); toast('welcome back, ' + prof.first); afterSignIn(); return; }
    au.step = 'profile'; au.age = false;
  } catch (e) { au.err = e.message; au.code = ''; }
  au.busy = false; if (A.auth === au) render();
}
async function finishProfile() {
  const au = A.auth, first = au.name.trim(), user = au.user;
  if (rude(first) || rude(user)) { au.err = 'pick a different name or username. keep it friendly!'; render(); return; }
  if (!acct.accounts) { A.user = {id:MY_ID, first, user}; save(); toast('welcome to GoosePick, ' + first); afterSignIn(); return; }
  if (au.busy) return;
  au.busy = true; au.err = null; render();
  try {
    if (!(await acct.usernameFree(user, MY_ID))) throw new Error('that username is taken. try another.');
    A.user = await acct.saveProfile(MY_ID, first, user); save();
    au.busy = false;
    if (au.mode === 'edit') { toast('saved'); A.screen = 'home'; render(); return; }
    toast('welcome to GoosePick, ' + first); afterSignIn(); return;
  } catch (e) { au.err = e.message; }
  au.busy = false; if (A.auth === au) render();
}
function forgetMe() {
  endPick(false); stopSocial(); A.friends = []; A.invites = []; if (!DEMO) A.groups = []; A.cal = null; A.user = null; A.quick = false; A.sheet = null; A.s = null;
  if (acct.accounts) MY_ID = null;
  try { localStorage.removeItem('gp-state'); } catch (e) {}
  A.screen = 'welcome'; render();
}

/* ---------- friends, groups and invites ---------- */
// re-draw without jumping the page or an open sheet back to the top
function keepView() { const a = $('#app .scroll')?.scrollTop || 0, o = $('#over .scroll')?.scrollTop || 0; render(); const ea = $('#app .scroll'), eo = $('#over .scroll'); if (ea) ea.scrollTop = a; if (eo) eo.scrollTop = o; }
const isUuid = v => /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/.test(v);
let socialBusy = false, socialAgain = false, stopWatch = null;
// fetch friends, groups and invites; quietly keeps the last copy when offline
async function refreshSocial() {
  if (DEMO || !A.user || !MY_ID) return;
  if (socialBusy) { socialAgain = true; return; }
  socialBusy = true;
  const [f, g, iv] = await Promise.allSettled([fr.listFriends(), fr.listGroups(), fr.listInvites()]);
  socialBusy = false;
  if (!A.user) return;
  const before = new Set(A.invites.map(i => i.pick)), reqs = requests().length;
  if (f.status === 'fulfilled') A.friends = f.value;
  // groups saved on this phone before groups were real stay until you edit them
  if (g.status === 'fulfilled') A.groups = [...g.value, ...A.groups.filter(x => !isUuid(x.id))];
  if (iv.status === 'fulfilled') {
    A.invites = iv.value.filter(i => i.pick !== A.s?.code);
    const fresh = A.invites.find(i => !before.has(i.pick));
    if (fresh && A.screen !== 'home' && !A.s) toast(`${fresh.from.first} invited you to a pick`);
    if (fresh) buzz();
  }
  if (requests().length > reqs && A.screen !== 'friends') toast('new friend request');
  save();
  if (socialAgain) { socialAgain = false; return refreshSocial(); }
  const typing = document.activeElement && document.activeElement.matches('input');
  if (!typing && ['home', 'friends', 'calendar'].includes(A.screen) && !['group', 'start', 'snap'].includes(A.sheet)) keepView();
  else if (A.screen === 'invite') keepView();
}
function startSocial() {
  if (DEMO || !MY_ID) return;
  refreshSocial();
  if (!stopWatch) { try { stopWatch = fr.watchInvites(MY_ID, refreshSocial); } catch (e) { stopWatch = null; } }
}
function stopSocial() { if (stopWatch) { try { stopWatch(); } catch (e) {} stopWatch = null; } }
// safety net for the live ping (phones drop it when the screen locks)
setInterval(() => { if (document.visibilityState === 'visible' && ['home', 'friends', 'calendar', 'invite'].includes(A.screen)) refreshSocial(); }, 20000);
document.addEventListener('visibilitychange', () => document.visibilityState === 'visible' && refreshSocial());

const ADD_MSG = {
  sent: [true, n => `request sent to @${n}. you'll be friends once they say yes.`],
  friends: [true, n => `you and @${n} are friends now!`],
  already: [true, n => `you're already friends with @${n}.`],
  pending: [true, n => `you already asked @${n}. waiting on them.`],
  self: [false, () => "that's you! type a friend's username."],
  not_found: [false, n => `no one is called @${n}. check the spelling with them.`],
  slow_down: [false, () => "that's a lot of requests today. try again tomorrow."],
};
async function addFriend() {
  const F = A.fr, n = F.name; if (F.busy || n.length < 3) return;
  F.busy = true; F.msg = null; render();
  try { const r = await fr.addFriend(n); const [ok, t] = ADD_MSG[r] || [false, () => 'something went wrong. try again.']; F.msg = {ok, text:t(n)}; if (ok) F.name = ''; }
  catch (e) { F.msg = {ok:false, text:e.message}; }
  F.busy = false; await refreshSocial(); if (A.screen === 'friends') render();
}
async function friendDo(fn, done) {
  try { await fn(); if (done) toast(done); } catch (e) { toast(e.message); }
  await refreshSocial(); render();
}
async function shareMe() {
  const text = `add me on GoosePick! my username is @${A.user.user}`, url = location.origin;
  if (navigator.share) { try { await navigator.share({title:'GoosePick', text, url}); return; } catch (e) { if (e.name === 'AbortError') return; } }
  try { await navigator.clipboard.writeText(text + ' ' + url); toast('copied. paste it to your friends'); } catch (e) { toast(text); }
}

function openGroup(g) {
  A.gdraft = {id:g ? g.id : null, name:g ? g.name : '', members:new Set(g ? groupPeople(g).map(f => f.id) : []), err:null, busy:false, delArm:false};
  A.sheet = 'group'; render();
}
async function saveGroupDraft() {
  const d = A.gdraft, name = d.name.trim(), ids = [...d.members];
  if (!name || !ids.length || d.busy) return;
  if (rude(name)) { d.err = 'pick a different name. keep it friendly!'; render(); return; }
  if (DEMO) {
    const g = A.groups.find(x => x.id === d.id);
    if (g) Object.assign(g, {name, members:ids}); else A.groups.unshift({id:'g' + Date.now(), name, members:ids});
    A.sheet = null; A.gdraft = null; save(); render(); toast(g ? 'saved' : `saved ${name}`); return;
  }
  d.busy = true; d.err = null; keepScrollSheet();
  try {
    await fr.saveGroup(isUuid(d.id || '') ? d.id : null, name, ids);
    if (d.id && !isUuid(d.id)) A.groups = A.groups.filter(x => x.id !== d.id);
    A.sheet = null; A.gdraft = null; toast(d.id ? 'saved' : `saved ${name}`);
    await refreshSocial(); render();
  } catch (e) { d.busy = false; d.err = e.message; if (A.gdraft === d) keepScrollSheet(); }
}
async function deleteGroupDraft() {
  const d = A.gdraft; if (!d || !d.id) return;
  A.groups = A.groups.filter(x => x.id !== d.id); A.sheet = null; A.gdraft = null; save(); render();
  if (!DEMO && isUuid(d.id)) { try { await fr.deleteGroup(d.id); } catch (e) { toast(e.message); } refreshSocial(); }
}
// after a pick: save everyone (who's your friend) as a group
async function saveFromPick(name) {
  const s = A.s; if (!s || s.saving) return;
  if (rude(name)) { s.saveMsg = 'pick a different name. keep it friendly!'; render(); return; }
  const people = s.parts.filter(p => !p.me && !p.left).map(p => p.f.id);
  const ids = DEMO ? people : people.filter(id => myFriends().some(f => f.id === id));
  const notYet = people.filter(id => !ids.includes(id)).map(nameOf);
  if (!ids.length) { s.saveMsg = 'groups are made of friends. add them on the friends tab first, then save.'; render(); return; }
  if (DEMO) { A.groups.unshift({id:'g' + Date.now(), name, members:ids}); s.saved = true; save(); render(); return; }
  s.saving = true; s.saveMsg = null; render();
  try { await fr.saveGroup(null, name, ids); s.saved = true; if (notYet.length) s.saveMsg = `${notYet.join(', ')} ${notYet.length > 1 ? "aren't" : "isn't"} your friend yet, so they were left out.`; refreshSocial(); }
  catch (e) { s.saveMsg = e.message; }
  s.saving = false; if (A.s === s) render();
}
// host invites friends to the pick from the app
async function inviteReal(ids) {
  const s = A.s; ids = ids.filter(id => myFriends().some(f => f.id === id)); if (!s || !ids.length) return;
  ids.forEach(id => s.invited.add(id)); keepView();
  try { await fr.invite(s.code, ids); }
  catch (e) { ids.forEach(id => s.invited.delete(id)); toast(e.message); if (A.s === s) keepView(); }
}

/* ---------- theme ---------- */
function setTheme(dark) {
  document.documentElement.dataset.theme = dark ? 'dark' : 'light';
  try { localStorage.setItem('gp-theme', dark ? 'dark' : 'light'); } catch (e) {}
  paintThemeColor();
  if (A.screen === 'swipe') { $('#over').innerHTML = A.sheet ? SH[A.sheet]() : ''; } else render();
}
function paintThemeColor() { const m = document.querySelector('meta[name=theme-color]'); if (m) m.content = isDark() ? '#1C1B14' : '#FFFDF2'; }
try { const t = localStorage.getItem('gp-theme'); if (t) document.documentElement.dataset.theme = t; } catch (e) {}
paintThemeColor();

/* ---------- saving on this phone ---------- */
function save() {
  const keep = {user:A.user, groups:A.groups, friends:A.friends, top:A.top, earned:[...A.earned], outfit:A.outfit, pending:A.pending, lastPrice:A.lastPrice, people:A.people,
    history:A.history.slice(0, 30).map(h => ({winner:h.winner.id, people:h.people, date:+h.date})), installSeen:A.installSeen, introSeen:!!A.introSeen,
    // real spots we still need (history, top list), without photo names since Google says those expire
    places:[...KNOWN.values()].filter(p => p.real && (A.history.some(h => h.winner.id === p.id) || A.top.includes(p.name) || A.pending?.place === p.name)).slice(0, 80).map(p => ({...p, photoRefs:[], photoBy:[]}))};
  try { localStorage.setItem('gp-state', JSON.stringify(keep)); } catch (e) {}
}
function saveSnaps() {
  try { localStorage.setItem('gp-snaps', JSON.stringify(A.snaps.filter(sn => sn.by === 'me' && !String(sn.id).match(/^s\d+$/) ).map(sn => ({...sn, at:+sn.at})))); }
  catch (e) { try { localStorage.setItem('gp-snaps', JSON.stringify(A.snaps.filter(sn => sn.by === 'me' && !String(sn.id).match(/^s\d+$/)).map(sn => ({...sn, at:+sn.at, photo:null})))); } catch (e2) {} }
}
function load() {
  try {
    const k = JSON.parse(localStorage.getItem('gp-state') || 'null');
    if (k) {
      Object.assign(A, {user:k.user, groups:k.groups || A.groups, top:k.top || A.top, outfit:k.outfit || 'none', pending:k.pending ?? A.pending,
        lastPrice:k.lastPrice || 2, people:k.people || {}, friends:(!DEMO && k.friends) || [], installSeen:!!k.installSeen, introSeen:!!k.introSeen});
      if (k.earned) A.earned = new Set(k.earned);
      (k.places || []).forEach(remember);
      A.history = (k.history || []).map(h => ({winner:placeById(h.winner), people:h.people, date:new Date(h.date)})).filter(h => h.winner);
      if (!DEMO) { // clear sample data saved by older versions
        A.groups = A.groups.filter(g => !['g-roomies','g-lunch'].includes(g.id));
        if (A.pending && A.pending.place === 'Pho Real' && A.pending.who === 'roommates') A.pending = null;
        const sampleTop = ['Seoul Bowl','Boba & Bao','Slice Society','Crust Fund','Halal Cart Co.'];
        if (A.top.length === 5 && A.top.every((t, i) => t === sampleTop[i])) A.top = [];
        if (!A.history.length) ['first','streak','snap'].forEach(x => A.earned.delete(x));
      }
    }
  } catch (e) {}
  A.snaps = DEMO ? seedSnaps() : [];
  try { (JSON.parse(localStorage.getItem('gp-snaps') || '[]')).forEach(sn => A.snaps.push({...sn, at:new Date(sn.at)})); } catch (e) {}
}
function saveActive(code) { try { localStorage.setItem('gp-active', code); } catch (e) {} }
function clearActive() { try { localStorage.removeItem('gp-active'); } catch (e) {} }

/* ---------- start up ---------- */
load();
A.joinCode = new URL(location.href).searchParams.get('p');
function afterSignIn() {
  startSocial();
  const active = localStorage.getItem('gp-active');
  if (A.joinCode) { const c = A.joinCode; A.joinCode = null; joinPick(c, c === active); }
  else if (active) joinPick(active, true);
  else { A.screen = 'home'; if (!A.introSeen) { A.introStep = 0; A.sheet = 'intro'; } render(); }
}
if (!acct.accounts) { if (A.user) afterSignIn(); else { A.screen = 'welcome'; render(); } }
else {
  A.screen = 'splash'; render();
  (async () => {
    let ses = null;
    try { ses = await acct.session(); } catch (e) {}
    if (!ses) { A.user = null; A.screen = 'welcome'; render(); return; }
    MY_ID = ses.user.id; A.quick = acct.isQuick(ses);
    let prof = null;
    try { prof = await acct.loadProfile(MY_ID); }
    catch (e) { if (A.user && A.user.id === MY_ID) prof = A.user; } // offline: use what this phone remembers
    if (prof) { A.user = prof; save(); afterSignIn(); return; }
    A.user = null; A.auth = {mode:'signup', step:'profile', by:'email', contact:'', code:'', age:false, name:'', user:'', err:null, busy:false};
    A.screen = 'auth'; render();
  })();
}
window.addEventListener('pagehide', save);
document.addEventListener('visibilitychange', () => document.visibilityState === 'hidden' && save());
if ('serviceWorker' in navigator && import.meta.env.PROD) navigator.serviceWorker.register('/sw.js').catch(() => {});
}
