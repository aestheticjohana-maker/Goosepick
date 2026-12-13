# GoosePick

Swipe on nearby restaurants with your friends. GoosePick shows the spot most of you said yes to, so the group chat can stop arguing.

This is the first version of the iPhone app, built in SwiftUI from the design brief.

## What works right now

- **Home:** "where are we eating?", start a pick, speed pick, saved group bubbles, the "go again" card, recent picks, and a goose you can tap.
- **Start a pick:** now or later, near me or somewhere else, how far, price, time to swipe, plus cuisine, dietary and "show who liked what" under "more".
- **Invite:** pick friends or a saved group, watch their faces fill the circles as they join, then start swiping.
- **Swipe:** full-screen cards. Right is goose (yes), left is duck (no), up shows more, tap flips photos. Undo, countdown, and friends' progress rings.
- **Waiting room:** "waiting on Maya and 2 others", the goose bobbing, and a nudge button.
- **Reveal:** duck, duck, goose, then the winner with open in Maps, call, backups, share image and "save this group?".
- **Ties and no match:** goose picks or rematch, and "tough crowd" with a new deck or a wider search.
- Dark mode, Reduce Motion and haptics.

## What's pretend for now

- **Friends are fake.** `MockPickBackend` makes up 8 friends who join and swipe by themselves, so one person can try the whole flow. One of them is always slow, so the waiting room and nudge get used.
- **Restaurants are made up.** `SampleRestaurants.swift` has 26 fake places with colored placeholder "photos".
- No sign-in, real friends list, notifications, chat, widget or Live Activity yet.

## How to run it (needs a Mac)

1. Install **Xcode** from the Mac App Store (it's free, and big, so give it a while).
2. On GitHub, open this repo, click the green **Code** button, then **Download ZIP**. Unzip it.
3. Double-click **GoosePick.xcodeproj**. Xcode opens.
4. At the top of Xcode, pick an iPhone simulator (for example "iPhone 16") from the device menu.
5. Press the **▶ Play** button, or Command-R. The app opens in a pretend iPhone on your screen.

To run it on your own iPhone: plug it in, pick it from the same device menu, then go to the **Signing & Capabilities** tab for the GoosePick target and choose your Apple ID under **Team**. A free Apple ID works for testing on your own phone.

## Where things live

| File | What it's for |
| --- | --- |
| `GoosePick/Theme/Theme.swift` | Every color (light and dark), the four type sizes, corner sizes and animation springs. Change the orange here and it changes everywhere. |
| `GoosePick/Data/RestaurantProvider.swift` | Where restaurant decks come from. Google Places plugs in here later. |
| `GoosePick/Data/SampleRestaurants.swift` | The made-up restaurants. |
| `GoosePick/Backend/PickBackend.swift` | Everything the app needs from a server (friends, groups, live picks). |
| `GoosePick/Backend/MockPickBackend.swift` | The fake friends. |
| `GoosePick/Backend/SupabaseBackend.swift` | Steps to switch to the real server (Supabase, free tier). |
| `docs/supabase-schema.sql` | A first draft of the database tables. |
| `GoosePick/Logic/PickResolver.swift` | Who wins: most goose votes, ties, no match, and the "everyone's down for" wording. |
| `GoosePick/Flow/PickSession.swift` | One pick from invite to reveal. |
| `GoosePick/Views/` | The screens. |

## Next up

1. Sign up (email or phone, first name, username, birthday for 13+) and a real friends list on Supabase.
2. Google Places for real restaurants and photos, with location permission.
3. Push notifications: invited, pick is in, mealtime nudge.
4. Group chat, history with "did you go?", widget and Live Activity.
