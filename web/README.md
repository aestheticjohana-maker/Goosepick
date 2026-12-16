# GoosePick (website / web app)

The full GoosePick app running in the browser. Friends open a link and swipe
together on their phones. It can also be added to a phone's home screen,
where it opens like a normal app.

- Built with plain JavaScript + [Vite](https://vite.dev). The screens come
  straight from the approved clickable preview, so the look is the same.
- Live group picks go through [Supabase](https://supabase.com) (free plan).
- Meant to be hosted on [Vercel](https://vercel.com) (free plan).
- Restaurants come from Google Maps (Places API).

## What works now

- Real accounts: sign up / log in with a 6-digit code sent by email (phone codes are built in, switched off until a text provider is set up)
- Unique usernames you can change later, first name, 13+ check, log out, delete account
- Real restaurants near you from Google Maps: photos, rating, price, open hours, "what people say", open in Maps, call.
  Near me (uses your location, rounded to about a block, only sent to our server) or "somewhere else" (type a place)
- Start a pick (or speed pick) → share a link → signed-in friends join a lobby → everyone swipes the same deck with the same timer
- Results are worked out the same way on every phone: most yes votes wins, ties go to "goose picks" or a rematch
- Sample friends you can add to practice alone
- Calendar food diary, wrapped, stickers, goose closet, top list (saved on the phone for now)
- Add to home screen

Anything not set up yet falls back on its own: no Supabase = no accounts and picks only between tabs
in one browser; no Google key = sample restaurants.

## Not yet

- Friends list and saved groups with real people, group chat, push notifications, story sharing
- Calendar, stickers and top list are saved on the phone, not the account

## Put it online

You need 3 free accounts (Google needs a card on file, see costs below). About 30 minutes.

### 1. Supabase: accounts and live picks

1. supabase.com → sign up (GitHub is easiest) → **New project** (name `goosepick`, make up a database password and save it, region closest to you, free plan).
2. **SQL Editor → New query** → paste all of [`supabase/schema.sql`](supabase/schema.sql) → **Run**. (Already ran an older copy? Run the new one too. It updates safely.)
3. **Authentication → Emails → Templates**: open **Magic link**, paste [`supabase/email-code.html`](supabase/email-code.html) as the body,
   subject `your GoosePick code: {{ .Token }}`, save. Do the same for **Confirm signup**. (This makes the email show a 6-digit code instead of a link.)
4. **Authentication → URL Configuration → Site URL**: your Vercel address (step 3 below), once you have it.
5. **Project Settings → API Keys**: copy the **publishable key** (or **anon public** key). **Project Settings → Data API**: copy the **Project URL**.

Email limit: Supabase's built-in email only sends **2 emails an hour** for the whole app. Fine for you testing,
not for friends. To lift it, add your own email sender under **Authentication → Emails → SMTP Settings**
(for example Resend's free plan). That needs a domain name (about $10 to $15 a year), which can also be the website address.

### 2. Google Maps: real restaurants

1. console.cloud.google.com → sign in → create a project called `goosepick`.
2. **Billing**: add a card. Google gives free monthly usage, so testing costs $0 (see costs below).
3. **APIs & Services → Library** → search **Places API (New)** → **Enable**.
4. **APIs & Services → Credentials → Create credentials → API key**. Edit the key: under **API restrictions** pick
   **Restrict key** → **Places API (New)** → save. Copy the key. Never put it in the app code or share it.
5. Safety nets: **Billing → Budgets & alerts** → make a $5 budget with email alerts. **APIs & Services → Places API (New) → Quotas** → lower the daily request limit (for example 300).

Costs (Dec 2026): each pick uses 1 search (1,000 free a month, then about $40 per 1,000) and up to ~20 photos
(1,000 free a month, then $7 per 1,000; photos are shared between friends in the same pick). So roughly 50 picks a month are free.

### 3. Vercel: the website

1. vercel.com → sign up with GitHub → **Add New → Project** → import `Goosepick`.
2. **Root Directory**: `web`. Framework: **Vite**.
3. **Environment Variables**:
   - `VITE_SUPABASE_URL` = Supabase Project URL
   - `VITE_SUPABASE_ANON_KEY` = Supabase publishable key
   - `GOOGLE_PLACES_KEY` = the Google key (no `VITE_` in front, so it stays secret on the server)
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
- `src/realplaces.js` + `api/places.js`, `api/photo.js`, `server/places.js` real restaurants (Google key stays on the server)
- `src/styles.css`, `src/font.css` look and logo font (Grandstander, OFL)
- `public/` app icons, manifest, service worker
- `supabase/schema.sql` database tables and safety rules
