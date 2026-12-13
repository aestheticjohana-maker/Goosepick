import Foundation

/// Placeholder for the real server.
///
/// Plan (a guess, easy to change): Supabase, because its free tier covers
/// sign-in with email or phone, a Postgres database for friends, groups and
/// picks, and realtime updates so everyone sees joins and swipes live.
///
/// To turn it on later:
/// 1. Make a free project at supabase.com and run `docs/supabase-schema.sql` in its SQL editor.
/// 2. Paste the project URL and the public "anon" key below.
/// 3. Add the `supabase-swift` package in Xcode (File > Add Package Dependencies).
/// 4. Write `SupabasePickBackend: PickBackend` using that package.
///    `MockPickBackend` shows exactly what each method needs to do.
///
/// Until then, `isConfigured` is false and the app uses `MockPickBackend`.
enum SupabaseConfig {
    static let projectURL = ""      // e.g. "https://abcd1234.supabase.co"
    static let anonKey = ""         // public anon key, safe to ship in the app

    static var isConfigured: Bool { !projectURL.isEmpty && !anonKey.isEmpty }
}
