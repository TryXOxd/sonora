# SONORA — API Specification (`API_SPEC.md`)

> **Base URL:** `/api` (Next.js App Router Route Handlers + Server Actions for colocated forms)  
> **Format:** JSON (`application/json`), validated on **both** client and server with shared Zod schemas in `/src/lib/validation/`.  
> **Auth:** Supabase session HTTP-only cookies (automatically rotated by middleware); never pass service keys or user IDs in request bodies as trust claims.

---

## 1. Conventions & Standard Envelopes

### Success Envelope
```json
{
  "data": {},
  "meta": {
    "requestId": "req_01J...",
    "nextCursor": "eyJ...",
    "hasMore": true,
    "mode": "live"
  }
}
```

### Error Envelope (Consistent Across All Endpoints)
```json
{
  "error": {
    "code": "LICENSE_RESTRICTED",
    "message": "This track is not currently licensed for streaming in your region.",
    "details": {},
    "requestId": "req_01J..."
  }
}
```

### Standard HTTP Codes & Domain Error Codes
- `200` OK · `201` Created · `204` No Content
- `400` `VALIDATION_ERROR` (Zod issues included in `details`)
- `401` `UNAUTHENTICATED`
- `403` `FORBIDDEN` / `LICENSE_RESTRICTED` / `OFFLINE_NOT_PERMITTED` / `PUBLIC_ROOM_NOT_PERMITTED`
- `404` `NOT_FOUND`
- `409` `CONFLICT` / `STALE_SYNC_VERSION` / `DUPLICATE_ENTRY`
- `413` `PAYLOAD_TOO_LARGE`
- `415` `UNSUPPORTED_MEDIA_TYPE`
- `429` `RATE_LIMITED` (includes `Retry-After` header)
- `500` `INTERNAL_ERROR` (never leaks stack traces or SQL errors)
- `503` `SERVICE_UNAVAILABLE` (external adapter unreachable)

### Pagination
- **Feeds / History / Search / Catalog:** Keyset cursor pagination (`?limit=24&cursor=...`, max `limit=100`).
- **Admin Tables:** Page/offset pagination with explicit `sortBy`, `sortDir` allow-listed server-side (`?page=1&pageSize=25`).

---

## 2. Capabilities & Health

| Method & Path | Auth | Purpose |
| :--- | :--- | :--- |
| `GET /api/health` | Public | Liveness & DB connectivity check (returns version, no secrets) |
| `GET /api/capabilities` | Public | Exposes safe feature availability flags (`{ googleOAuth, youtubeApiEnabled, aiAssistantMode: "llm"\|"rule_based", translationEnabled, storageProvider, ffmpegWorker }`) so UI never fakes unavailable integrations |

---

## 3. Catalog & Audio Delivery

| Method & Path | Auth | Query / Body | Response / Notes |
| :--- | :--- | :--- | :--- |
| `GET /api/tracks` | Public | `source=all\|direct\|youtube`, `genre`, `mood`, `language`, `releaseType`, `energyMin/Max`, `valenceMin/Max`, `bpmMin/Max`, `hiddenGems`, `sort`, `limit`, `cursor` | Published catalog tracks with primary artist, album, genres, moods, `sourceType`, safe license projection (`allowOfflineDownload`, `allowPublicRoom`, `attributionText`, `licenseType`) |
| `GET /api/tracks/[id]` | Public | — | Full track detail: credits, available audio quality tiers (no raw keys; `youtube_embed` reports adaptive YouTube playback), album context, rights/attribution block, `lyricsAvailable`, bookmarks count |
| `GET /api/youtube/search` | Public | `q`, `category=music`, `limit=12`, `pageToken?` | Server-side proxy to **official YouTube Data API v3** (`videoEmbeddable=true`, `videoCategoryId=10`), API key strictly server-side. Checks `youtube_search_cache` first to protect `10,000 units/day` quota. Upserts metadata stub rows (`source_type='youtube_embed'`, `license_type='youtube_official_embed'`, `allow_offline_download=false`) — **never extracts audio streams**. Rate limited (`20/min`). |
| `GET /api/audio/[trackId]/stream` | Public* | `?quality=high_256&roomId=...` | **Rights-First Gate:** If `youtube_embed`, returns `{ mode: "youtube_iframe", videoId, capabilities: { eq: false, crossfade: false, offline: false, visualizer: false } }`. If `direct`, verifies published + active verified license + `allow_streaming` + territory + (if `roomId`) `allow_public_room` and returns signed URL (TTL **15 min**). Rate limit: `60/min/IP`. |
| `GET /api/audio/[trackId]/offline-grant` | User | `?quality=standard_128` | Checks `source_type === 'direct'` AND `track_licenses.allow_offline_download === true`. Returns signed download URL + SHA-256 checksum; otherwise `403 OFFLINE_NOT_PERMITTED` (always blocked for YouTube embeds). |
| `GET /api/tracks/[id]/lyrics` | Public | `?lang=en&translateTo=...` | Verifies `license_status='verified'` and `track_licenses.allow_lyrics_display=true`. Translation only runs if `allow_lyrics_translation=true`. |
| `GET /api/artists`, `GET /api/artists/[id]` | Public | `genre`, `verified`, `cursor` | Artist list & Artist Universe payload (releases, credits, collaborating/adjacent artists graph) |
| `GET /api/albums`, `GET /api/albums/[id]` | Public | `type=album\|single\|ep`, `artistId`, `cursor` | Album detail with ordered playable tracklist & license summary |
| `GET /api/genres` & `GET /api/moods` | Public | — | Taxonomy with `constellation_x/y` and `valence_center`/`energy_center` coordinates |

---

## 4. Discovery, Search, Sound DNA & AI Assistant

| Method & Path | Auth | Query / Body | Response / Notes |
| :--- | :--- | :--- | :--- |
| `GET /api/search` | Public | `q`, `types=track,artist,album,playlist,collection,lyric`, `limit`, `cursor` | Weighted FTS + `pg_trgm` typo tolerance + NL filter extraction (`"under 4 min"`, `"rainy"`, `"deep bass"`). Returns parsed `appliedFilters` alongside grouped hits & suggestion correction (`didYouMean`). |
| `GET /api/discover` | Optional | `surface=home\|daily_mix\|hidden_gems\|deep_discovery\|trending\|time_capsule` | Personalized or cold-start curated feed using explainable scoring formula + diversity cap. Each item includes `why: { summary, reasonCodes[] }`. |
| `GET /api/discover/atlas` | Optional | `mode=mood\|genre\|artist`, `valence`, `energy`, `artistId`, `genreSlug` | Returns coordinates/nodes/edges for interactive Discovery Atlas views |
| `GET /api/radio` | Optional | `seedType=mood\|genre\|artist\|track\|dna`, `seedId`, `obscurity=0..1`, `energy=0..1`, `limit` | Dynamic context/personal radio queue with anti-repeat memory (`excludeIds[]`) |
| `GET /api/sound-dna` | User | — | Returns cached `sound_dna_profiles` dossier + `isPaused` + `lastComputedAt` |
| `POST /api/sound-dna/recompute` | User | — | Re-aggregates music habits from non-excluded listening history (`429` cooldown `1/min`) |
| `POST /api/sound-dna/reset` | User | `{ confirm: true }` | Clears computed Sound DNA & recommendation history baseline (`personalization` reset) |
| `POST /api/assistant` | User* | `{ prompt: string, history?: [], action?: "suggest"\|"create_playlist" }` | Tool-grounded catalog assistant. Returns `{ mode: "llm"\|"rule_based", message, tracks[], draftPlaylist?, appliedCriteria }`. **Post-validator guarantees 100% of returned track IDs exist in DB.** Rate limit: `20/day` (LLM) / `60/hr` (rule-based). |

---

## 5. Playback Telemetry, Library, Playlists & Collections

| Method & Path | Auth | Payload / Notes |
| :--- | :--- | :--- |
| `POST /api/playback/events` | User | Logs `{ trackId, sessionId, msPlayed, trackDurationMs, wasSkipped, sourceContext, roomId }`. Respects `pause_listening_history`. Updates `user_preferences.last_track_id` / `last_position_ms`. Supports `sendBeacon`. |
| `GET /api/playback/resume` | User | Returns last saved track + `lastPositionMs` + playback preferences |
| `POST /api/likes/toggle` | User | `{ entityType, entityId }` → atomic toggle, returns `{ liked, count }` |
| `GET /api/library` | User | Aggregated saved tracks, albums, playlists, followed artists, Sonic Collections |
| `GET /api/history` | User | Cursor-paginated listening history + `GET /api/journey` monthly timeline milestones |
| `POST /api/playlists`, `GET /api/playlists/[id]`, `PATCH /api/playlists/[id]`, `DELETE /api/playlists/[id]` | User / Public | CRUD + visibility + collaborative toggle + cover recipe |
| `POST /api/playlists/[id]/tracks` | Owner / Collab | Add track (validates published status) |
| `PATCH /api/playlists/[id]/tracks/reorder` | Owner / Collab | Fractional index reorder RPC (`{ itemId, prevPos, nextPos }`) |
| `DELETE /api/playlists/[id]/tracks/[itemId]` | Owner / Collab | Remove item |
| `PUT /api/playlists/[id]/rules` | Owner | Save Smart Playlist Rules + immediate server evaluation preview |
| `POST /api/playlists/[id]/evaluate` | Owner | Re-runs rule engine and refreshes smart playlist membership |
| `POST /api/playlists/[id]/collaborators` | Owner | Invite/remove collaborators by username |
| `GET / POST /api/collections`, `GET / PATCH / DELETE /api/collections/[id]`, `PUT /api/collections/[id]/items` | User / Public | Editorial Sonic Collections + chapter/note/track/album block ordering |
| `GET / POST / DELETE /api/bookmarks` | User | Track timestamp bookmarks & annotations (`positionMs`, `endPositionMs`, `label`, `annotation`) |
| `GET / POST / PATCH / DELETE /api/journal` | User | Personal Music Journal CRUD linked to optional track/album/timestamp |

---

## 6. Social Listening, Listening Rooms & Challenges

| Method & Path | Auth | Notes |
| :--- | :--- | :--- |
| `GET /api/profiles/[username]` | Public | Public profile, taste compatibility score (if viewer signed in & both public), public playlists/collections |
| `POST /api/follows/toggle` | User | `{ targetType: "user"\|"artist", targetId }` |
| `GET /api/feed` | User | Cursor-paginated activity feed of followed users |
| `GET /api/notifications`, `POST /api/notifications/read` | User | In-app notifications & batch mark-read |
| `GET / POST /api/rooms` | Public / User | List active public rooms; create new room with generated short code |
| `GET /api/rooms/[id]` | Public / Member | Room state, authoritative sync anchor, participants, ordered queue |
| `GET /api/rooms/[id]/clock` | Public / Member | Returns `{ serverTimeMs }` for client RTT offset calibration |
| `POST /api/rooms/[id]/join`, `POST /api/rooms/[id]/leave` | User | Membership & presence tracking |
| `POST /api/rooms/[id]/control` | Host / Co-host* | Mutates anchor: `{ action: "play"\|"pause"\|"seek"\|"next"\|"rate", positionMs?, expectedVersion }` (uses optimistic fencing `409 STALE_SYNC_VERSION` to stop race conditions!) |
| `POST /api/rooms/[id]/queue` | Member | Enforces `allow_public_room === true` license gate before adding track |
| `POST /api/rooms/[id]/reactions` | Member | Rate-limited emoji reaction broadcast (`5/2s`) |
| `GET / POST /api/challenges`, `POST /api/challenges/[id]/entries` | Public / User | Community playlist challenges & voting |
| `POST /api/reports` | User | Content, abuse, audio defect, or `copyright_claim` report submission |

---

## 7. Account, Export & Privacy

| Method & Path | Auth | Notes |
| :--- | :--- | :--- |
| `GET / PATCH /api/me/preferences` | User | Audio preferences, privacy controls, EQ preset, language, notifications |
| `PATCH /api/me/profile` | User | Safe profile fields (`display_name`, `bio`, `avatar_url`, `is_public`, `username` with uniqueness check) |
| `GET /api/me/export` | User | Streams downloadable **JSON archive** of user's playlists, collections, bookmarks, journal, likes, history, Sound DNA, preferences (`Content-Disposition: attachment`) |
| `DELETE /api/me/account` | User | Requires `{ confirmationPhrase: "DELETE MY ACCOUNT" }` + recent session check; runs atomic account wipe RPC + auth user deletion |

---

## 8. Admin Control Center (`/api/admin/*`)

*Every route runs `requireAdmin(req)` (or `requireModerator(req)` for reports/moderation) server-side, checks `profiles.role` in DB directly (never trusting JWT claim alone if stale), and writes an immutable `admin_audit_logs` record on every mutation.*

| Method & Path | Role | Purpose |
| :--- | :--- | :--- |
| `GET /api/admin/overview` | Admin/Mod | Live KPIs (tracks, published/draft, pending licenses, open reports, storage bytes, active rooms, plays 7d) |
| `POST /api/admin/uploads/init` | Admin | Validates metadata + returns presigned PUT upload URL (quarantine prefix, max 150 MB audio / 10 MB art) |
| `POST /api/admin/uploads/finalize` | Admin | Verifies uploaded bytes header + SHA-256 + creates `audio_assets` + queues `audio_processing_jobs` |
| `GET / POST / PATCH / DELETE /api/admin/tracks` | Admin | Catalog CRUD; `POST /api/admin/tracks/[id]/publish` runs transactional `publish_track_tx` rights gate |
| `PUT /api/admin/tracks/[id]/license` | Admin | Upsert & verify/revoke `track_licenses` (revoking auto-suspends track immediately) |
| `POST / PATCH / DELETE /api/admin/artists`, `/albums`, `/genres`, `/moods` | Admin | Taxonomy & metadata management |
| `GET / PATCH /api/admin/users` | Admin | User directory, suspend/unsuspend, role assignment (with self-demotion safeguard) |
| `GET / PATCH /api/admin/reports` | Mod/Admin | Triage queue + action execution (dismiss, warn, unpublish/revoke) |
| `GET /api/admin/audit-logs` | Admin | Read-only filterable audit log stream |
| `GET / PUT /api/admin/config` | Admin | Platform feature flags & limits (`platform_config`) |
| `GET /api/admin/storage` | Admin | Breakdown of object storage consumption by bucket/quality tier |
