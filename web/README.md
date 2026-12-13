# GoosePick (website / web app)

The full GoosePick app running in the browser. Friends open a link and swipe
together on their phones. It can also be added to a phone's home screen,
where it opens like a normal app.

- Built with plain JavaScript + [Vite](https://vite.dev). The screens come
  straight from the approved clickable preview, so the look is the same.
- Live group picks go through [Supabase](https://supabase.com) (free plan).
- Meant to be hosted on [Vercel](https://vercel.com) (free plan).
- Restaurants are still sample data. Google Places comes later.

## What works now

- Welcome screen, quick profile (name, username, 13+), light/dark mode
- Start a pick (or speed pick) → get a link → friends open it, join, and wait in a lobby
- Host taps start → everyone swipes the same deck with the same timer
- Live progress rings, nudge, undo, leave, details sheet
- Results are worked out the same way on every phone: most yes votes wins,
  ties go to "goose picks" or a 2-place rematch, "tough crowd" can deal a new deck
- Sample friends you can add to practice alone (they swipe on their own)
- Calendar food diary, wrapped, stickers, goose closet, top list (saved on the phone)
- Add-to-home-screen card with steps for iPhone and Android, works offline-ish

Without Supabase set up, picks only work between tabs in the same browser
(handy for testing). With Supabase, they work between any phones.

## Not yet

- Real accounts with a phone/email code (right now a profile lives on the phone)
- Real friends list, saved groups that invite real people, group chat
- Push notifications, real restaurants and photos, story sharing

## Put it online (one time setup)

### 1. Supabase (the live database)

1. Go to supabase.com, sign up (signing in with GitHub is easiest).
2. Click **New project**. Name it `goosepick`, make up a database password
   (save it somewhere), pick the region closest to you, free plan.
3. When it's ready, open **SQL Editor** in the left menu, click **New query**,
   paste everything from [`supabase/schema.sql`](supabase/schema.sql), and press **Run**.
   It should say "Success".
4. Open **Project Settings → API Keys**. Copy the **publishable key**
   (starts with `sb_publishable_`; older projects call it the **anon public** key).
   Then open **Project Settings → Data API** (or the project's home page) and copy the **Project URL**
   (looks like `https://abcd1234.supabase.co`).

### 2. Vercel (the website)

1. Go to vercel.com and sign up with GitHub.
2. Click **Add New → Project** and import the `Goosepick` repository.
3. Set **Root Directory** to `web`. The framework should say **Vite**.
4. Open **Environment Variables** and add:
   - `VITE_SUPABASE_URL` = your Project URL
   - `VITE_SUPABASE_ANON_KEY` = your publishable key
5. Click **Deploy**. You get a link like `goosepick.vercel.app`.

Vercel builds the `main` branch. Until the web app is merged into `main`,
open the project's **Settings → Environments → Production → Branch Tracking**
and point it at the web app's branch, or merge first.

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
- `src/styles.css`, `src/font.css` look and logo font (Grandstander, OFL)
- `public/` app icons, manifest, service worker
- `supabase/schema.sql` database tables and safety rules
