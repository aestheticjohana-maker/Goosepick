# GoosePick (website / web app)

The full GoosePick app running in the browser. Friends open a link and swipe
together on their phones. It can also be added to a phone's home screen,
where it opens like a normal app.

- Built with plain JavaScript + [Vite](https://vite.dev). The screens come
  straight from the approved clickable preview, so the look is the same.
- Live group picks go through [Supabase](https://supabase.com) (free plan).
- Meant to be hosted on [Vercel](https://vercel.com) (free plan).
- Restaurants come from OpenStreetMap (free). Google Places is built in and can be switched on with a key.

## What works now

- Real accounts: sign up / log in with a 6-digit code sent by email (phone codes are built in, switched off until a text provider is set up)
- Unique usernames you can change later, first name, 13+ check, log out, delete account
- Real restaurants near you from OpenStreetMap (free): name, cuisine, distance, hours when listed, dietary tags, open in Maps.
  Near me (uses your location, rounded to about a block, only sent to our server) or "somewhere else" (type a place)
- Start a pick (or speed pick) → share a link → signed-in friends join a lobby → everyone swipes the same deck with the same timer
- Results are worked out the same way on every phone: most yes votes wins, ties go to "goose picks" or a rematch
- Sample friends you can add to practice alone
- Calendar food diary, wrapped, stickers, goose closet, top list (saved on the phone for now)
- Add to home screen

Anything not set up yet falls back on its own: no Supabase = no accounts and picks only between tabs
in one browser; no Google key = OpenStreetMap.

## Not yet

- Friends list and saved groups with real people, group chat, push notifications, story sharing
- Calendar, stickers and top list are saved on the phone, not the account

## Put it online

You need 2 free accounts, no card. About 20 minutes.

### 1. Supabase: accounts and live picks

1. supabase.com → sign up (GitHub is easiest) → **New project** (name `goosepick`, make up a database password and save it, region closest to you, free plan).
2. **SQL Editor → New query** → paste all of [`supabase/schema.sql`](supabase/schema.sql) → **Run**. (Already ran an older copy? Run the new one too. It updates safely.)
3. **Authentication → Emails → Templates**: open **Magic link**, paste [`supabase/email-code.html`](supabase/email-code.html) as the body,
   subject `your GoosePick code: {{ .Token }}`, save. Do the same for **Confirm signup**. (This makes the email show a 6-digit code instead of a link.)
4. **Authentication → URL Configuration → Site URL**: your Vercel address (step 3 below), once you have it.
5. **Project Settings → API Keys**: copy the **publishable key** (or **anon public** key). **Project Settings → Data API**: copy the **Project URL**.

Email limit: Supabase's built-in email only sends **2 emails an hour** for the whole app, and it ignores the
template above (people get a link, not a code). Fine for you testing, not for friends. Fix it with your own
email sender (Resend, free for 100 emails a day):

1. Get a domain (about $10 to $15 a year). Easiest: Vercel → **Domains → Buy**, so it can also be the website address.
2. resend.com → sign up → **Domains → Add domain** → type the domain. Resend shows a few DNS records.
   Add each one in Vercel → **Domains → your domain → DNS Records** (copy Type, Name and Value exactly).
   Back in Resend, tap **Verify**. It can take a few minutes up to a few hours.
3. Resend → **API Keys → Create API key** (permission: Sending access) → copy it. It's shown once.
4. Supabase → **Authentication → Emails → SMTP Settings** → turn on **Enable custom SMTP**:
   sender email `hello@your-domain`, sender name `GoosePick`, host `smtp.resend.com`, port `465`,
   username `resend`, password = the Resend API key. Save.
5. Supabase → **Authentication → Rate Limits** → emails per hour: `100`. Save.
6. Redo step 3 above (templates) if you haven't, then sign up with a new email to test.

### 2. Restaurants: nothing to set up

Restaurants come free from OpenStreetMap (no account, no card). Cards show the cuisine picture
instead of photos, and there are no ratings or reviews. Every card credits "© OpenStreetMap contributors",
which their license requires, so leave that in.

Later, for photos, ratings and reviews, Google Places can be switched back on: make a Google Cloud
project with billing, enable **Places API (New)**, make an API key restricted to it, set a budget alert,
and add it on Vercel as `GOOGLE_PLACES_KEY`. Roughly 50 picks a month fit in Google's free amount.
The Google code is still in `server/places.js`.

### 3. Vercel: the website

1. vercel.com → sign up with GitHub → **Add New → Project** → import `Goosepick`.
2. **Root Directory**: `web`. Framework: **Vite**.
3. **Environment Variables**:
   - `VITE_SUPABASE_URL` = Supabase Project URL
   - `VITE_SUPABASE_ANON_KEY` = Supabase publishable key
   - (only if you switch Google back on) `GOOGLE_PLACES_KEY`
   - optional later: `VITE_PHONE_SIGNIN` = `on` after setting up a text provider (Twilio) in Supabase **Authentication → Sign In / Providers → Phone**. Texts cost money per message.
4. **Deploy**. Vercel builds `main`; until the web app is merged, set **Settings → Environments → Production → Branch Tracking** to this branch, or merge first.

## For developers

```bash
cd web
npm install
cp .env.example .env.local   # optional: add Supabase keys
npm run dev                  # http://localhost:5173
npm run build                # makes dist/
```

Code map:

- `src/app.js` all screens and taps (same structure as the preview)
- `src/live.js` live picks: events, sync, and the rules for who wins
- `src/account.js` sign in with a code, profiles, usernames
- `src/realplaces.js` + `api/places.js`, `api/photo.js`, `server/osm.js` (OpenStreetMap, default), `server/places.js` (Google, optional) real restaurants
- `src/styles.css`, `src/font.css` look and logo font (Grandstander, OFL)
- `public/` app icons, manifest, service worker
- `supabase/schema.sql` database tables and safety rules
