# QUALIA — DATABASE SCHEMA (v2, Supabase / Postgres)

> Draft. Built after the UI (mock repositories first). All tables use RLS.
> `id uuid default gen_random_uuid()` and `created_at timestamptz default now()` everywhere.

## Enums
- user_role: user | moderator | admin
- content_status: draft | published | removed
- audio_category: meditation | talk | sleep | breathing | other
- activity_type: breathing | sound | audio | journal
- report_status: open | actioned | dismissed

## Users
**profiles** (id = auth.users.id): display_name, username (unique), avatar_url, bio, role user_role default 'user', is_suspended, interests text[], terms_accepted_at, timezone
**blocks**: blocker_id, blocked_id (pk both)
**device_tokens**: user_id, token, platform

## Podcast
**podcast_episodes**: guid (unique, from RSS), title, description, audio_url, image_url, duration_sec, published_at, synced_at
Filled by an Edge Function that reads the RSS feed on a schedule. App reads only.
**playback_progress**: user_id, item_type (episode | audio), item_id, position_sec, completed (pk user_id + item_type + item_id)

## Stan's audio
**audio_posts**: author_id (admin), title, description, category audio_category, audio_path (Storage), cover_path, duration_sec, status content_status, published_at
Insert/update: admins only.

## Meditate
Breathing patterns and ambient sounds are bundled in the app (no table needed).
**sessions**: user_id, activity_type, ref (pattern id / sound ids / audio id), seconds, completed_at

## Personal plan
**plans**: user_id (unique), goal, experience, minutes_per_day, preferred_time, preferences text[], reminder_time, updated_at
**plan_items**: plan_id, weekday (0–6), sort, activity_type, ref, minutes

## Journal
**journal_entries**: user_id, body, session_id?
RLS: owner only.

## Book club
**books**: title, author, cover_url, description, buy_url
**club_months**: month (date, unique), book_id
**threads**: author_id (admin), title, body, is_pinned, is_open_discussion, is_locked, book_id?, status
**posts**: thread_id, author_id, body, parent_post_id? (replies), status, likes_count
**post_likes**: post_id, user_id (pk both)
**polls**: title, opens_at, closes_at, created_by (admin), winner_book_id?
**poll_options**: poll_id, book_id
**poll_votes**: poll_id, user_id (pk both), option_id
**book_recommendations**: user_id, title, author, reason, status (new | shortlisted | used)

Rules: only admins insert threads (members insert posts). In a locked thread nobody posts. One vote per user per poll (pk).

## Moderation
**reports**: reporter_id, target_type (post | profile), target_id, reason, details, status, handled_by, handled_at
**moderation_log**: actor_id, action, target_type, target_id, note

## Payments (later)
**subscriptions**: written only by the RevenueCat webhook.

## Storage
- audio (Stan's MP3s): read via signed URLs, write admins only
- covers, avatars: public read
