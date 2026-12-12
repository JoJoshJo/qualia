# QUALIA — MASTER PLAN

> Read this first. Source of truth for what Qualia is and how we build it.
> Companion docs: FEATURES.md (what), SCHEMA.md (data), DESIGN.md (look).
> Last updated: 2026-12-08 (v2: concept changed after meeting with Stan)

## 1. What Qualia is

The Qualia Experience app: the home of Stan's podcast, plus a calm space to relax and a book club community.
Main inspiration: Calm. Goal: people use Qualia to relax and release stress, listen to the podcast, and talk about books.

Four sections:
1. **Podcast**: only The Qualia Experience. Episodes load automatically from the show's RSS feed (Spotify for Creators) and play inside the app.
2. **Audio**: Stan's meditations and talks, posted weekly or every two weeks.
3. **Meditate**: the Calm-style space: breathing exercises, ambient sounds (rain, ocean, forest…), Stan's meditations, and a personal meditation plan.
4. **Book club**: a forum: one open discussion, admin-created threads, monthly book chosen by vote, members can recommend books.

## 2. What changed from v1
- No creator platform. Users do NOT upload audio, podcasts, or journeys.
- Only admins (Stan and J) post audio, create threads, run book votes.
- "Journeys" built by creators → replaced by a personal meditation plan each user builds from a quiz.
- Groups / live events → replaced by the book club forum (live events parked).
- Two admin dashboards: in-app (now), web (later, needs hosting).

## 3. Locked decisions

| Area | Decision |
|---|---|
| Platforms | iOS + Android, Flutter |
| Language | English only |
| Sign-in | Apple, Google, email + password |
| Podcast | RSS feed from Spotify for Creators, played in our own player (never leave the app) |
| Stan's audio | Recorded on Riverside, exported as MP3, uploaded from the in-app admin. In-app recording = later backup option |
| Meditate | Bubble hub: breathing, sounds, Stan's meditations, my plan. Free ambient sounds |
| Personal plan | Short quiz → weekly plan; user can edit (swap items, change days). Gentle progress, no guilt |
| Book club | Admins create threads; one open discussion thread anyone posts in; members reply; monthly book by vote; "Recommend a book" |
| Moderation | Report + block on every post/comment/profile (Apple 1.2); admins act within 24 hours |
| Admins | Stan and J. Roles: user, moderator, admin. More moderators later |
| Admin dashboard | In-app (now): post audio, manage threads and book votes, reports, block users. Web dashboard later |
| Transitions | Smooth animated page transitions throughout |
| Money | Freemium, decided later |
| Brand | Navy / slate / gold, glass, breathing gold blobs; podcast cover = logo for now |

## 4. Roles

| Role | Can do |
|---|---|
| user | listen, meditate, personal plan, journal, post and reply in book club, vote, recommend books, report, block |
| moderator | user + remove posts/comments, suspend users, handle reports |
| admin | moderator + post audio, create/pin threads, run book votes, set the book, assign roles |

Stan and J = admin. J also owns the technical side (backend, hosting, database).

## 5. Tech stack

| Layer | Choice |
|---|---|
| App | Flutter, Riverpod, go_router |
| Backend (later) | Supabase: Postgres + RLS, Auth, Storage, Edge Functions |
| Audio | just_audio + audio_service (background, lock screen), offline downloads |
| Podcast | RSS parse (Edge Function caches episodes) → play MP3 links in our player |
| Push | FCM |
| Payments | RevenueCat (later) |
| Web admin | Later (proposed Next.js) |
| Motion | Hero / shared-element transitions, animations package, Rive / Lottie, shaders |

## 6. Ground rules (never break)
1. Every table has RLS.
2. Role changes only through an admin-only Edge Function.
3. Only admins post audio, create threads, open book votes.
4. Journal and personal plans readable only by their owner.
5. Blocked users' content never appears for the blocker.
6. Secrets only in Edge Functions, never in Flutter.
7. Every Claude Code prompt starts with `pwd && git remote -v` (repo JoJoshJo/qualia).
8. Build UI-first on mock repositories; swap to Supabase later without touching screens.
9. Test each step on J's phone via APK before moving on.

## 7. Build order
Done: 1. Setup, theme, shell. 2. Login + onboarding (mock).
3. Update shell to new tabs: Home, Podcast, Meditate, Book club, Profile (+ page transitions)
4. Audio player (shared by podcast, audio, meditate)
5. Podcast page (mock RSS data, then real feed)
6. Meditate hub: breathing exercises, ambient sounds mixer, Stan's audio list
7. Personal plan: quiz, weekly plan, edit, reminders
8. Book club: threads, open discussion, replies, book vote, recommend a book
9. Journal + progress
10. Report / block, settings
11. In-app admin (Stan): post audio, threads, votes, reports, block
12. Supabase backend + real auth
13. Polish, onboarding refresh, store prep
14. Web admin (after hosting)

## 8. Parked (remind J)
- Yoga / animated stretching
- Live events
- In-app voice recording for Stan
- Letting members start their own book club threads
- AI features
- Free vs premium split
- Playful breathing/login animation ("out of the ordinary")
- App icon version of the logo
- Get the RSS feed from Stan (creators.spotify.com → Settings → Availability → RSS Distribution); use a podcast-only email since enabling the feed makes the email public

## 9. Pre-launch checklist (do not ship without)
- [ ] Remove the developer role switch (Profile → About → tap version 7 times)
- [ ] Remove assets/audio/sample/sample-voice-breathing.m4a (non-commercial license) and point mock content at real audio
- [ ] Final Terms of Use + Privacy Policy text (reviewed by someone qualified)
- [ ] Contact / support email wired in Profile → Contact
- [ ] Podcast RSS feed from Stan (with a podcast-only email on the feed)
- [ ] App icon version of the logo
- [ ] Delete account also deletes the server account (Apple requirement)
