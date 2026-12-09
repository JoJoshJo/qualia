# QUALIA — FEATURES (v2)

> Every feature with its logic. Tick a box only after it's verified on a real phone.

## 1. Auth + onboarding (built, mock)
- [x] Welcome screen, Apple / Google / email (mock)
- [x] Terms + community rules
- [x] Interests bubble picker
- [x] Profile setup
- [ ] Back on first onboarding step: confirm before signing out
- [ ] Onboarding adds the personal plan quiz (or offers it after, see §5)

## 2. Navigation
- [ ] Tabs: Home, Podcast, Meditate, Book club, Profile (floating glass bar)
- [ ] Smooth transitions: shared-element (cover image grows into the player / detail page), fade-through between tabs, slide-up player sheet
- [ ] Mini player above the tab bar while audio plays

## 3. Home
- [ ] Greeting + today's plan item ("Your plan today: 5-min breathing")
- [ ] Latest podcast episode
- [ ] Newest audio from Stan
- [ ] This month's book + active vote
- [ ] Quick bubbles: Breathe, Rain, Ocean, Sleep

## 4. Podcast
- [ ] The Qualia Experience show header (cover, description)
- [ ] Episode list from RSS: title, date, length, description
- [ ] Play in-app (background + lock screen), resume where you left off
- [ ] Download for offline
- [ ] New episode push notification (later, needs backend)

## 5. Meditate (Calm-style hub)
- [ ] Bubble menu: Breathe, Sounds, Stan's meditations, My plan
- [ ] Breathing exercises: box (4-4-4-4), 4-7-8, calm (4-6), with animated breathing blob, haptics, optional sound, length picker
- [ ] Ambient sounds: rain, ocean, forest, night, fire, wind (free licensed loops); mix up to 3 with volume sliders; timer
- [ ] Stan's audio list (the Audio section): newest first, categories
- [ ] Sleep timer on everything

## 6. Personal plan
Logic (based on Balance app): quiz → weekly plan → user edits → reminders.
- [ ] Quiz: goal (stress, sleep, focus, calm, self-reflection), experience (new / some / regular), time per day (3 / 5 / 10 / 20 min), best time (morning / midday / evening / night), what helps (breathing / sounds / guided audio)
- [ ] Generates a week: which days, which activity
- [ ] Edit: swap an activity, change days, change time
- [ ] Daily reminder at chosen time (local notification)
- [ ] Gentle progress: "days practiced this week", no streak-break guilt
- [ ] Retake quiz anytime

## 7. Audio (Stan's posts)
- [ ] List + detail + player
- [ ] Categories (meditation, talk, sleep…)
- [ ] Save / download

## 8. Book club
- [ ] This month's book card: cover, title, author, where to get it
- [ ] Threads list: pinned "Open discussion" (anyone posts), admin threads (e.g. "Week 1: chapters 1–5")
- [ ] Thread page: posts, replies, likes
- [ ] Vote: admin opens a vote with 3–4 books; one vote per member; result shown; winner becomes next month's book
- [ ] Recommend a book: title, author, why → list admins pick candidates from
- [ ] Report post / comment / user, block user

## 9. Journal + progress
- [ ] Private journal entries (optional prompt after a session)
- [ ] Minutes meditated, sessions this week, episodes listened

## 10. Profile + settings
- [ ] Profile, edit, saved, downloads
- [ ] Notifications, reminder time
- [ ] Reduce motion
- [ ] Blocked users
- [ ] Terms, privacy, contact
- [ ] Sign out, delete account (Apple requires it)

## 11. In-app admin (Stan + J)
Visible only to admins (Profile → Admin).
- [ ] Post audio: pick MP3 from phone, title, description, category, cover; draft or publish
- [ ] Edit / remove audio
- [ ] Book club: create / pin / lock threads; set this month's book; open and close votes; see recommendations
- [ ] Reports queue: view, remove content, dismiss, suspend user (24-hour target)
- [ ] Block / suspend users
- [ ] Basic stats: users, plays, posts

## 12. Later / parked
- Web admin dashboard
- In-app recording
- Yoga / stretching animations
- Live events
- Member-created threads
- AI
- Premium
