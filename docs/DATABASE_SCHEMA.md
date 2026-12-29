# SONORA — Database Schema (`DATABASE_SCHEMA.md`)

> **Engine:** PostgreSQL 15/16 (Supabase)  
> **Extensions Required:** `pgcrypto`, `pg_trgm`, `unaccent`, `citext` (or lower-case unique functional indexes)  
> **Primary Keys:** UUID (`gen_random_uuid()`) across entities; composite PKs on pure join tables.  
> **Timestamps:** All `timestamptz NOT NULL DEFAULT now()`.  
> **Durations:** Integer milliseconds (`duration_ms`, `position_ms`) — never floats!

---

## 1. Entity-Relationship Overview

```mermaid
erDiagram
    PROFILES ||--|| USER_PREFERENCES : has
    PROFILES ||--o| SOUND_DNA_PROFILES : computes
    PROFILES ||--o{ PLAYLISTS : owns
    PROFILES ||--o{ SONIC_COLLECTIONS : curates
    PROFILES ||--o{ LISTENING_HISTORY : generates
    PROFILES ||--o{ MUSIC_JOURNALS : writes
    PROFILES ||--o{ LISTENING_ROOMS : hosts

    ARTISTS ||--o{ ALBUMS : releases
    ARTISTS ||--o{ TRACKS : performs
    ALBUMS ||--o{ TRACKS : contains
    TRACKS ||--o{ TRACK_CREDITS : credits
    TRACKS ||--o{ AUDIO_ASSETS : encodes
    TRACKS ||--o{ TRACK_LICENSES : licensed_by
    TRACKS ||--o{ LYRICS : displays
    TRACKS ||--o{ TRACK_GENRES : categorized
    GENRES ||--o{ TRACK_GENRES : maps
    TRACKS ||--o{ TRACK_MOODS : tagged
    MOODS ||--o{ TRACK_MOODS : maps

    PLAYLISTS ||--o{ PLAYLIST_TRACKS : orders
    PLAYLISTS ||--o{ PLAYLIST_RULES : automates
    SONIC_COLLECTIONS ||--o{ COLLECTION_ITEMS : collects
    LISTENING_ROOMS ||--o{ ROOM_PARTICIPANTS : seats
    LISTENING_ROOMS ||--o{ ROOM_QUEUE : queues
```

---

## 2. Core Identity, Accounts & Platform Tables

### `profiles`
| Column | Type | Constraints / Notes |
| :--- | :--- | :--- |
| `id` | `uuid` | PK, FK → `auth.users(id) ON DELETE CASCADE` |
| `username` | `text` | `NOT NULL UNIQUE`, `CHECK (username ~ '^[a-z0-9_]{3,28}$')` |
| `display_name` | `text` | `NOT NULL`, length `1..60` |
| `bio` | `text` | Default `''`, max `400` chars |
| `avatar_url` | `text` | Nullable, validated HTTPS/storage URL |
| `banner_url` | `text` | Nullable |
| `role` | `text` | `NOT NULL DEFAULT 'listener' CHECK (role IN ('listener','creator','moderator','admin'))` |
| `is_public` | `boolean` | `NOT NULL DEFAULT true` |
| `is_suspended` | `boolean` | `NOT NULL DEFAULT false` |
| `created_at` / `updated_at` | `timestamptz` | Managed by trigger |

*Security note:* `role` and `is_suspended` are **never** writable by end users via RLS; only server-side admin procedures update them.

### `user_preferences`
- `user_id` (`uuid` PK FK → `profiles.id` CASCADE)
- `language` (`text` default `'en'`), `preferred_region` (`text` default `'WORLD'`)
- `audio_quality` (`text` check in `data_saver_64`, `standard_128`, `high_256`, `lossless_flac` default `'high_256'`)
- `crossfade_ms` (`integer` check `0..12000` default `0`)
- `gapless_enabled` (`boolean` default `true`)
- `normalize_volume` (`boolean` default `true`)
- `eq_preset` (`text` default `'flat'`), `eq_bands_db` (`jsonb` — 10-band float array `-12..+12`)
- `stereo_balance` (`real` check `-1.0..1.0` default `0.0`)
- `playback_speed` (`real` check `0.5..2.0` default `1.0`)
- `shuffle_enabled` (`boolean`), `repeat_mode` (`text` check `off`, `all`, `one`)
- `pause_listening_history` (`boolean` default `false`)
- `enable_personalization` (`boolean` default `true`)
- `show_activity_feed` (`boolean` default `true`)
- `reduced_motion_override` (`text` check `system`, `on`, `off`)
- `notification_settings` (`jsonb` — granular email/in-app toggles)
- `last_track_id` (`uuid` nullable FK → `tracks.id` SET NULL), `last_position_ms` (`integer` default `0`)
- `updated_at` (`timestamptz`)

### `subscriptions`
- `id` (`uuid` PK), `user_id` (`uuid` FK → `profiles.id` CASCADE UNIQUE)
- `tier` (`text` check `free`, `supporter`, `studio` default `'free'`)
- `status` (`text` check `active`, `trialing`, `past_due`, `canceled` default `'active'`)
- `provider` (`text` nullable — placeholder for future Stripe/LemonSqueezy)
- `provider_customer_id`, `provider_subscription_id` (`text` nullable)
- `current_period_end` (`timestamptz` nullable)
- `entitlements` (`jsonb` default `'{"max_rooms":2,"high_res":true}'`)
- `created_at`, `updated_at`

### `platform_config`
- `key` (`text` PK), `value` (`jsonb` NOT NULL), `description` (`text`), `updated_by` (`uuid` FK → `profiles.id`), `updated_at`

---

## 3. Music Catalog & Rights Tables

### `artists`
- `id` (`uuid` PK), `slug` (`text UNIQUE NOT NULL`)
- `name` (`text NOT NULL`), `sort_name` (`text`), `bio` (`text`)
- `avatar_url`, `banner_url`, `origin_country` (`text`), `formed_year` (`smallint`)
- `primary_genres` (`text[]` default `'{}'`), `verified` (`boolean` default `false`)
- `owner_user_id` (`uuid` nullable FK → `profiles.id` SET NULL)
- `social_links` (`jsonb` default `'{}'`), `search_tsv` (`tsvector` generated/triggered)
- `monthly_listeners` (`integer` default `0`), `status` (`text` check `draft`, `published`, `archived` default `'published'`)
- `created_at`, `updated_at`

### `albums`
- `id` (`uuid` PK), `slug` (`text UNIQUE NOT NULL`)
- `artist_id` (`uuid` NOT NULL FK → `artists.id` RESTRICT)
- `title` (`text NOT NULL`)
- `release_type` (`text` NOT NULL check `album`, `single`, `ep`, `compilation`, `live`)
- `release_date` (`date`), `cover_url` (`text`), `cover_palette` (`jsonb` — `{a, b}` clamped hex)
- `description` (`text`), `label` (`text`), `upc` (`text`), `language` (`text` default `'en'`)
- `track_count` (`integer` default `0`), `total_duration_ms` (`integer` default `0`)
- `status` (`text` check `draft`, `published`, `archived` default `'draft'`)
- `search_tsv` (`tsvector`), `created_at`, `updated_at`

### `tracks`
- `id` (`uuid` PK), `slug` (`text UNIQUE NOT NULL`)
- `album_id` (`uuid` nullable FK → `albums.id` SET NULL)
- `primary_artist_id` (`uuid` NOT NULL FK → `artists.id` RESTRICT)
- `title` (`text NOT NULL`), `subtitle` (`text`)
- `track_number` (`smallint` default `1`), `disc_number` (`smallint` default `1`)
- `duration_ms` (`integer` NOT NULL `CHECK (duration_ms > 0)`)
- `release_date` (`date`), `language` (`text` default `'en'`), `explicit` (`boolean` default `false`)
- `cover_url` (`text`), `cover_palette` (`jsonb`)
- `bpm` (`real` nullable `CHECK (bpm > 0 AND bpm < 350)`), `musical_key` (`text` nullable, e.g. `'Fm'`)
- **Audio Feature Vectors (for Discovery Atlas & Sound DNA — `0.0..1.0`):**
  - `energy` (`real` check `0..1`), `valence` (`real` check `0..1`), `danceability` (`real` check `0..1`)
  - `acousticness` (`real` check `0..1`), `instrumentalness` (`real` check `0..1`), `warmth` (`real` check `0..1`)
- `waveform_peaks` (`jsonb` — array of 160–240 normalized ints `0..100` for scrubber/orbit contour)
- `play_count` (`bigint` default `0`), `like_count` (`integer` default `0`)
- `source_type` (`text` NOT NULL check `direct`, `youtube_embed` default `'direct'`)
- `external_source_id` (`text` nullable — e.g., YouTube `videoId`, unique partial index where `source_type = 'youtube_embed'`)
- `source_metadata_cached_at` (`timestamptz` nullable — enforces YouTube Data API ≤30-day metadata refresh policy; never stores audio/video streams)
- `featured_rank` (`integer` nullable), `is_hidden_gem` (`boolean` default `false`)
- `status` (`text` NOT NULL check `draft`, `in_review`, `published`, `suspended`, `archived` default `'draft'`)
- `published_at` (`timestamptz` nullable)
- `search_tsv` (`tsvector`), `created_at`, `updated_at`

### `youtube_search_cache` *(Optional Quota Shield)*
- `query_hash` (`text` PK), `query_text` (`text NOT NULL`), `result_track_ids` (`uuid[]`), `expires_at` (`timestamptz NOT NULL` — max 24h–7d TTL to conserve `10,000 units/day` YouTube Data API quota), `created_at`

### `track_credits`
- `id` (`uuid` PK), `track_id` (`uuid` NOT NULL FK → `tracks.id` CASCADE)
- `artist_id` (`uuid` nullable FK → `artists.id` SET NULL)
- `person_name` (`text NOT NULL`)
- `role` (`text` NOT NULL — `primary_artist`, `featured_artist`, `producer`, `composer`, `lyricist`, `vocalist`, `mixer`, `mastering`)
- `credit_order` (`smallint` default `0`)

### `audio_assets` *(Required for `source_type = 'direct'`; omitted for `youtube_embed`)*
- `id` (`uuid` PK), `track_id` (`uuid` NOT NULL FK → `tracks.id` CASCADE)
- `quality_tier` (`text` NOT NULL check `data_saver_64`, `standard_128`, `high_256`, `lossless_flac`)
- `storage_provider` (`text` NOT NULL check `supabase`, `r2`, `s3`, `gcs`, `local_dev`)
- `storage_bucket` (`text` NOT NULL), `storage_key` (`text` NOT NULL)
- `mime_type` (`text` NOT NULL), `codec` (`text`), `bitrate_kbps` (`integer`), `sample_rate_hz` (`integer`), `channels` (`smallint` default `2`)
- `file_size_bytes` (`bigint` NOT NULL `CHECK (file_size_bytes > 0)`), `checksum_sha256` (`text` NOT NULL)
- `loudness_lufs` (`real` nullable), `true_peak_db` (`real` nullable)
- `cors_enabled` (`boolean` default `true`), `transcode_status` (`text` check `pending`, `ready`, `source_only`, `failed`)
- `UNIQUE (track_id, quality_tier)`

### `track_licenses` (Mandatory Rights Gate)
- `id` (`uuid` PK), `track_id` (`uuid` NOT NULL UNIQUE FK → `tracks.id` CASCADE)
- `license_type` (`text` NOT NULL check `original_owned`, `exclusive_license`, `non_exclusive_license`, `cc0`, `cc_by`, `cc_by_sa`, `public_domain`, `artist_direct_upload`, `youtube_official_embed`)
- `rights_holder` (`text NOT NULL`), `attribution_text` (`text`), `license_url` (`text`), `source_origin_url` (`text`)
- `isrc` (`text`), `territory_codes` (`text[]` NOT NULL default `'{WORLD}'`)
- `valid_from` (`timestamptz` default `now()`), `valid_until` (`timestamptz` nullable)
- `allow_streaming` (`boolean` NOT NULL default `true`)
- `allow_offline_download` (`boolean` NOT NULL default `false` — **forced `false` for `youtube_official_embed`**)
- `allow_public_room` (`boolean` NOT NULL default `true`)
- `allow_remix_eq` (`boolean` NOT NULL default `true`)
- `allow_lyrics_display` (`boolean` NOT NULL default `false`)
- `allow_lyrics_translation` (`boolean` NOT NULL default `false`)
- `proof_document_ref` (`text` nullable — **admin-only**, never exposed to public API)
- `verification_status` (`text` NOT NULL check `pending`, `verified`, `expired`, `revoked` default `'pending'`)
- `verified_by` (`uuid` nullable FK → `profiles.id`), `verified_at` (`timestamptz` nullable)
- `created_at`, `updated_at`

**Database Enforcement Trigger:** `trg_require_verified_license` raises an exception if any `UPDATE`/`INSERT` sets `tracks.status = 'published'` without a matching `track_licenses` row having `verification_status = 'verified'` and `allow_streaming = true`.

### `genres`, `track_genres`, `moods`, `track_moods`
- `genres`: `id` (`uuid` PK), `slug` (`text UNIQUE`), `name` (`text UNIQUE`), `parent_genre_id` (`uuid` nullable self-FK), `color_token` (`text`), `constellation_x` (`real`), `constellation_y` (`real`), `description` (`text`).
- `track_genres`: `(track_id, genre_id)` composite PK, `weight` (`real` check `0..1` default `1.0`).
- `moods`: `id` (`uuid` PK), `slug` (`text UNIQUE`), `name` (`text UNIQUE`), `valence_center` (`real`), `energy_center` (`real`), `color_hex` (`text`), `description` (`text`).
- `track_moods`: `(track_id, mood_id)` composite PK, `weight` (`real` check `0..1` default `1.0`).

### `lyrics`
- `id` (`uuid` PK), `track_id` (`uuid` NOT NULL FK → `tracks.id` CASCADE)
- `language` (`text` NOT NULL default `'en'`), `is_original` (`boolean` NOT NULL default `true`)
- `format` (`text` NOT NULL check `plain`, `lrc`, `word_synced`)
- `content` (`text` NOT NULL — raw LRC/text), `lines_json` (`jsonb` — `[{start_ms, end_ms, text}]`)
- `attribution` (`text`), `license_status` (`text` check `pending`, `verified`, `revoked` default `'pending'`)
- `allow_translation` (`boolean` default `false`)
- `UNIQUE (track_id, language, is_original)`

### `audio_processing_jobs`
- `id` (`uuid` PK), `track_id` (`uuid` FK → `tracks.id` CASCADE), `storage_key_raw` (`text NOT NULL`)
- `status` (`text` check `queued`, `processing`, `completed`, `failed`), `attempts` (`smallint` default `0`), `error_message` (`text`), `created_at`, `updated_at`.

---

## 4. Library, Playlists, Collections & Personalization

### `playlists`
- `id` (`uuid` PK), `owner_id` (`uuid` NOT NULL FK → `profiles.id` CASCADE)
- `title` (`text NOT NULL`, max `120`), `description` (`text` default `''`, max `1000`)
- `cover_url` (`text`), `cover_config` (`jsonb` — Cover Art Studio recipe)
- `kind` (`text` check `standard`, `smart`, `setlist`, `daily_mix`, `radio_seed`, `ai_generated` default `'standard'`)
- `visibility` (`text` check `private`, `unlisted`, `public` default `'private'`)
- `is_collaborative` (`boolean` default `false`)
- `track_count` (`integer` default `0`), `total_duration_ms` (`integer` default `0`), `follower_count` (`integer` default `0`)
- `search_tsv` (`tsvector`), `created_at`, `updated_at`

### `playlist_collaborators`
- `(playlist_id, user_id)` PK, `role` (`text` check `editor`, `viewer`), `added_by` (`uuid`), `created_at`

### `playlist_tracks`
- `id` (`uuid` PK), `playlist_id` (`uuid` NOT NULL FK → `playlists.id` CASCADE)
- `track_id` (`uuid` NOT NULL FK → `tracks.id` CASCADE)
- `added_by` (`uuid` FK → `profiles.id` SET NULL)
- `position` (`double precision` NOT NULL — fractional indexing avoids mass row rewrites on drag-drop!)
- `transition_note` (`text` nullable — Setlist Builder cue), `cue_in_ms` (`integer` nullable)
- `added_at` (`timestamptz`)

### `playlist_rules`
- `id` (`uuid` PK), `playlist_id` (`uuid` NOT NULL UNIQUE FK → `playlists.id` CASCADE)
- `match_mode` (`text` check `all`, `any` default `'all'`)
- `conditions` (`jsonb` NOT NULL — e.g. `[{"field":"genre","op":"in","value":["ambient"]},{"field":"bpm","op":"between","value":[60,95]}]`)
- `sort_by` (`text` default `'recent'`), `max_tracks` (`integer` check `1..500` default `50`), `max_duration_ms` (`integer` nullable)
- `last_evaluated_at` (`timestamptz`)

### `sonic_collections`
- `id` (`uuid` PK), `owner_id` (`uuid` NOT NULL FK → `profiles.id` CASCADE)
- `slug` (`text`), `title` (`text NOT NULL`), `subtitle` (`text`), `story_markdown` (`text`)
- `theme_type` (`text` check `memory`, `mood`, `story`, `travel`, `season`, `activity`, `personal`)
- `season_tag` (`text` nullable), `location_label` (`text` nullable — user-entered free text only)
- `cover_url` (`text`), `cover_config` (`jsonb`), `accent_hex` (`text` default `'#7C5CFF'`)
- `visibility` (`text` check `private`, `unlisted`, `public` default `'private'`)
- `is_featured` (`boolean` default `false`), `like_count` (`integer` default `0`)
- `created_at`, `updated_at`

### `collection_items`
- `id` (`uuid` PK), `collection_id` (`uuid` NOT NULL FK → `sonic_collections.id` CASCADE)
- `item_type` (`text` NOT NULL check `track`, `album`, `note`, `chapter`)
- `track_id` (`uuid` nullable FK → `tracks.id` CASCADE)
- `album_id` (`uuid` nullable FK → `albums.id` CASCADE)
- `chapter_title` (`text` nullable), `note_text` (`text` nullable), `position` (`double precision` NOT NULL)
- `CHECK ((item_type = 'track' AND track_id IS NOT NULL) OR (item_type = 'album' AND album_id IS NOT NULL) OR (item_type IN ('note','chapter') AND note_text IS NOT NULL))`

### `likes`
- `id` (`uuid` PK), `user_id` (`uuid` NOT NULL FK → `profiles.id` CASCADE)
- `entity_type` (`text` NOT NULL check `track`, `album`, `playlist`, `collection`)
- `entity_id` (`uuid` NOT NULL), `created_at`
- `UNIQUE (user_id, entity_type, entity_id)`

### `follows`
- `id` (`uuid` PK), `follower_id` (`uuid` NOT NULL FK → `profiles.id` CASCADE)
- `target_type` (`text` NOT NULL check `user`, `artist`)
- `target_id` (`uuid` NOT NULL), `created_at`
- `UNIQUE (follower_id, target_type, target_id)`

### `listening_sessions`
- `id` (`uuid` PK), `user_id` (`uuid` NOT NULL FK → `profiles.id` CASCADE)
- `started_at` (`timestamptz`), `ended_at` (`timestamptz` nullable)
- `device_class` (`text`), `source_context` (`text` — `home`, `radio`, `room`, `playlist`, `search`, `atlas`)
- `is_excluded_from_dna` (`boolean` default `false`)

### `listening_history`
- `id` (`uuid` PK), `user_id` (`uuid` NOT NULL FK → `profiles.id` CASCADE)
- `track_id` (`uuid` NOT NULL FK → `tracks.id` CASCADE)
- `session_id` (`uuid` nullable FK → `listening_sessions.id` SET NULL)
- `played_at` (`timestamptz` default `now()`)
- `ms_played` (`integer` NOT NULL `CHECK (ms_played >= 0)`)
- `track_duration_ms` (`integer` NOT NULL)
- `completion_ratio` (`real` generated/checked `0..1.5`)
- `was_skipped` (`boolean` default `false`), `source_context` (`text`), `room_id` (`uuid` nullable)

### `sound_dna_profiles`
- `user_id` (`uuid` PK FK → `profiles.id` CASCADE)
- `archetype_code` (`text`), `archetype_label` (`text`), `archetype_summary` (`text`)
- `genre_distribution` (`jsonb`), `mood_distribution` (`jsonb`)
- `audio_profile` (`jsonb` — avg `energy`, `valence`, `acousticness`, `danceability`, `tempo_bpm`, `instrumentalness`, `discovery_index`)
- `listening_patterns` (`jsonb` — hour-of-day distribution, weekday/weekend split, avg session minutes)
- `top_artists` (`jsonb`), `taste_evolution` (`jsonb` — monthly snapshots)
- `total_plays_analyzed` (`integer` default `0`), `reset_at` (`timestamptz` nullable), `computed_at` (`timestamptz`)

### `recommendation_events`
- `id` (`uuid` PK), `user_id` (`uuid` nullable FK → `profiles.id` CASCADE)
- `track_id` (`uuid` NOT NULL FK → `tracks.id` CASCADE)
- `surface` (`text` — `daily_mix`, `deep_discovery`, `hidden_gems`, `radio`, `ai_assistant`, `atlas`)
- `score` (`real`), `reason_codes` (`text[]`), `served_at` (`timestamptz`)
- `clicked` (`boolean` default `false`), `completed` (`boolean` default `false`), `skipped` (`boolean` default `false`)

### `music_bookmarks`
- `id` (`uuid` PK), `user_id` (`uuid` NOT NULL FK → `profiles.id` CASCADE)
- `track_id` (`uuid` NOT NULL FK → `tracks.id` CASCADE)
- `position_ms` (`integer` NOT NULL `CHECK (position_ms >= 0)`), `end_position_ms` (`integer` nullable — replay clip end)
- `label` (`text` NOT NULL, max `80`), `annotation` (`text` max `1000`), `is_public` (`boolean` default `false`)
- `created_at`

### `music_journals`
- `id` (`uuid` PK), `user_id` (`uuid` NOT NULL FK → `profiles.id` CASCADE)
- `title` (`text NOT NULL`), `body_markdown` (`text NOT NULL`), `mood_tag` (`text`)
- `attached_track_id` (`uuid` nullable FK → `tracks.id` SET NULL)
- `attached_album_id` (`uuid` nullable FK → `albums.id` SET NULL)
- `attached_timestamp_ms` (`integer` nullable)
- `entry_date` (`date` default `CURRENT_DATE`), `visibility` (`text` check `private`, `public` default `'private'`)
- `created_at`, `updated_at`

---

## 5. Social Listening, Rooms & Moderation

### `listening_rooms`
- `id` (`uuid` PK), `code` (`text UNIQUE NOT NULL` — short join slug)
- `host_id` (`uuid` NOT NULL FK → `profiles.id` CASCADE)
- `title` (`text NOT NULL`), `description` (`text`), `theme_mood` (`text`)
- `visibility` (`text` check `public`, `invite_only`, `private` default `'public'`)
- `queue_mode` (`text` check `host_only`, `collaborative_dj` default `'collaborative_dj'`)
- `max_participants` (`smallint` default `25`)
- **Authoritative Sync Anchor:**
  - `current_track_id` (`uuid` nullable FK → `tracks.id` SET NULL)
  - `is_playing` (`boolean` default `false`)
  - `position_ms_at_anchor` (`integer` default `0`)
  - `anchor_server_time_ms` (`bigint` NOT NULL)
  - `playback_rate` (`real` default `1.0`)
  - `sync_version` (`integer` default `1`)
- `status` (`text` check `active`, `ended` default `'active'`), `created_at`, `updated_at`

### `room_participants`
- `(room_id, user_id)` PK, `role` (`text` check `host`, `co_host`, `listener` default `'listener'`)
- `joined_at` (`timestamptz`), `last_seen_at` (`timestamptz`), `is_muted` (`boolean` default `false`)

### `room_queue`
- `id` (`uuid` PK), `room_id` (`uuid` NOT NULL FK → `listening_rooms.id` CASCADE)
- `track_id` (`uuid` NOT NULL FK → `tracks.id` CASCADE)
- `added_by` (`uuid` FK → `profiles.id` SET NULL)
- `position` (`double precision` NOT NULL), `status` (`text` check `queued`, `playing`, `played`, `skipped` default `'queued'`)
- `votes` (`integer` default `0`), `created_at`

### `room_reactions` (Ephemeral persisted burst log)
- `id` (`uuid` PK), `room_id` (`uuid` FK CASCADE), `user_id` (`uuid` FK CASCADE), `emoji` (`text`), `track_id` (`uuid` nullable), `created_at`

### `playlist_challenges` & `challenge_entries`
- `playlist_challenges`: `id`, `creator_id`, `title`, `prompt_theme`, `max_duration_ms`, `starts_at`, `ends_at`, `status` (`active`, `voting`, `closed`).
- `challenge_entries`: `(challenge_id, playlist_id)` PK, `submitted_by`, `votes`, `created_at`.

### `activity_feed`
- `id` (`uuid` PK), `actor_id` (`uuid` NOT NULL FK → `profiles.id` CASCADE)
- `verb` (`text` check `liked_track`, `created_playlist`, `created_collection`, `hosted_room`, `wrote_journal`, `completed_challenge`)
- `entity_type` (`text`), `entity_id` (`uuid`), `summary_json` (`jsonb`), `visibility` (`text` check `public`, `followers`), `created_at`

### `notifications`
- `id` (`uuid` PK), `recipient_id` (`uuid` NOT NULL FK → `profiles.id` CASCADE)
- `actor_id` (`uuid` nullable FK → `profiles.id` SET NULL)
- `type` (`text` check `follow`, `room_invite`, `playlist_collab`, `like`, `report_update`, `system`)
- `payload` (`jsonb`), `read_at` (`timestamptz` nullable), `created_at`

### `reports`
- `id` (`uuid` PK), `reporter_id` (`uuid` NOT NULL FK → `profiles.id` SET NULL)
- `entity_type` (`text` check `track`, `album`, `artist`, `playlist`, `collection`, `room`, `profile`, `lyric`, `journal`)
- `entity_id` (`uuid` NOT NULL)
- `category` (`text` check `copyright_claim`, `abusive_content`, `metadata_error`, `audio_defect`, `spam`, `other`)
- `details` (`text NOT NULL`), `status` (`text` check `open`, `reviewing`, `resolved`, `dismissed` default `'open'`)
- `resolution_note` (`text`), `handled_by` (`uuid` nullable FK → `profiles.id`), `created_at`, `resolved_at`

### `admin_audit_logs` (Append-Only Immutable)
- `id` (`uuid` PK), `actor_id` (`uuid` NOT NULL FK → `profiles.id` RESTRICT)
- `action` (`text NOT NULL`, e.g. `track.publish`, `license.revoke`, `user.suspend`, `config.update`)
- `target_type` (`text`), `target_id` (`uuid` nullable)
- `diff_json` (`jsonb` — `{ before, after }` scrubbed of secrets)
- `ip_hash` (`text`), `request_id` (`text`), `created_at`
- **Immutability rule:** Revoke `UPDATE` and `DELETE` on `admin_audit_logs` for all app roles via trigger/grants.

---

## 6. Critical Indexes

```sql
-- Fuzzy + Full-Text Search
CREATE INDEX idx_tracks_search_tsv ON tracks USING GIN (search_tsv);
CREATE INDEX idx_tracks_title_trgm ON tracks USING GIN (title gin_trgm_ops);
CREATE INDEX idx_artists_name_trgm ON artists USING GIN (name gin_trgm_ops);
CREATE INDEX idx_albums_title_trgm ON albums USING GIN (title gin_trgm_ops);
CREATE INDEX idx_playlists_search_tsv ON playlists USING GIN (search_tsv);

-- Catalog & Filtering
CREATE INDEX idx_tracks_published_release ON tracks (published_at DESC) WHERE status = 'published';
CREATE INDEX idx_tracks_artist ON tracks (primary_artist_id, status);
CREATE INDEX idx_tracks_album ON tracks (album_id, disc_number, track_number);
CREATE INDEX idx_tracks_features ON tracks (energy, valence, bpm) WHERE status = 'published';
CREATE INDEX idx_licenses_active ON track_licenses (track_id) WHERE verification_status = 'verified' AND allow_streaming = true;

-- User Library & Telemetry
CREATE INDEX idx_history_user_played ON listening_history (user_id, played_at DESC);
CREATE INDEX idx_likes_user_type ON likes (user_id, entity_type, created_at DESC);
CREATE INDEX idx_follows_follower ON follows (follower_id, target_type);
CREATE INDEX idx_follows_target ON follows (target_type, target_id);
CREATE INDEX idx_playlist_tracks_order ON playlist_tracks (playlist_id, position ASC);
CREATE INDEX idx_collection_items_order ON collection_items (collection_id, position ASC);
CREATE INDEX idx_room_queue_order ON room_queue (room_id, status, position ASC);
CREATE INDEX idx_notifications_unread ON notifications (recipient_id, created_at DESC) WHERE read_at IS NULL;
CREATE INDEX idx_reports_open ON reports (status, created_at ASC) WHERE status IN ('open','reviewing');
CREATE INDEX idx_audit_created ON admin_audit_logs (created_at DESC);
```

---

## 7. Transactional RPCs (PostgreSQL Functions)

1. `publish_track_tx(p_track_id, p_actor_id)`: Locks row `FOR UPDATE`, verifies active `track_licenses` + at least 1 `ready`/`source_only` `audio_assets`, sets `status='published'`, updates `albums.track_count` + `total_duration_ms`, writes `admin_audit_logs`.
2. `reorder_playlist_track_tx(p_playlist_id, p_item_id, p_prev_pos, p_next_pos)`: Computes fractional midpoint; automatically re-normalizes evenly if gap `< 1e-6`.
3. `compute_taste_compatibility(p_user_a, p_user_b)`: Computes cosine similarity across genre/mood vectors + shared liked artists (public profiles only) without leaking raw private histories.
4. `delete_user_account_tx(p_user_id)`: Atomically deletes personal history, bookmarks, private collections, preferences, anonymizes collaborative/audit references, then deletes Auth user via admin API.

---

## 8. Row Level Security (RLS) Summary Matrix

*RLS is `ENABLE ROW LEVEL SECURITY` on **every single table** in `public`.*

| Table Group | `anon` (signed out) | `authenticated` (owner / peer) | `moderator` / `admin` |
| :--- | :--- | :--- | :--- |
| `artists`, `albums`, `tracks`, `track_credits`, `genres`, `moods`, `track_genres`, `track_moods` | `SELECT` published only | `SELECT` published only | Full CRUD (`admin`) |
| `track_licenses` | Public safe projection view only (**no** `proof_document_ref`) | Same safe view | Full CRUD (`admin`) |
| `audio_assets` | None directly (signed URL issued via server API only!) | None directly (signed URL API) | Full CRUD (`admin`) |
| `lyrics` | `SELECT` where `license_status='verified'` | Same | Full CRUD (`admin`) |
| `profiles` | `SELECT` where `is_public=true` | `SELECT` public or self; `UPDATE` self (excluding `role`, `is_suspended`) | `UPDATE` status (`admin`) |
| `user_preferences`, `listening_history`, `listening_sessions`, `sound_dna_profiles`, `music_bookmarks`, `notifications`, `subscriptions` | None | Owner-only (`auth.uid() = user_id`) | Support read-only / no raw history edit |
| `playlists`, `playlist_tracks`, `sonic_collections`, `collection_items` | `SELECT` where `visibility='public'` | Owner CRUD; collaborator edit if granted; `SELECT` public/unlisted link | Moderate hide |
| `listening_rooms`, `room_participants`, `room_queue`, `room_reactions` | `SELECT` public rooms (read metadata) | Participant/host rules; server route enforces anchor control | Moderate/close |
| `reports` | None | `INSERT` self; `SELECT` own reports only | `SELECT` / triage / resolve |
| `admin_audit_logs`, `platform_config`, `audio_processing_jobs` | None | None | `admin` read/insert (no update/delete on audit!) |
