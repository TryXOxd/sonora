# SONORA — Technical Architecture (`ARCHITECTURE.md`)

> **Stack:** Next.js (App Router, latest LTS 15.x) · TypeScript (`strict: true`) · Tailwind CSS v4 · Supabase (PostgreSQL 15/16, Auth, Realtime, Storage) · Optional Cloudflare R2 S3-compatible audio CDN · Zod · TanStack Query / Zustand (UI + Audio state) · Vitest + Playwright  
> **Document Version:** 1.0 (Phase 0)

---

## 1. High-Level System Architecture

```mermaid
flowchart TB
    subgraph Client["Client (PWA / Desktop / Mobile Browser)"]
        UI["Next.js App Router UI (RSC + Client Islands)"]
        Audio["Singleton Global Audio Engine (Dual HTML5 Deck + Web Audio Graph)"]
        SW["Service Worker (App Shell + Rights-Gated Offline Cache)"]
        IDB["IndexedDB (Offline Rights-Cleared Assets & Resume Snapshot)"]
        UI <--> Audio
        UI <--> SW
        Audio <--> IDB
    end

    subgraph Server["Next.js Server / Edge Layer"]
        MW["Middleware (Auth Session Refresh, Security Headers, Rate Limit)"]
        RSC["Server Components (Catalog Reads, SEO, Initial State)"]
        API["Route Handlers & Server Actions (Zod-Validated Mutations, RBAC)"]
        Adapters["Service Adapters (Storage, AI, Translation, Telemetry)"]
        MW --> RSC
        MW --> API
        API --> Adapters
    end

    subgraph Data["Supabase + External Storage"]
        PG[("PostgreSQL + pg_trgm + FTS + RLS")]
        Auth["Supabase Auth (Email + Google OAuth)"]
        RT["Supabase Realtime (Room Broadcast & Presence)"]
        Storage["Object Storage (Supabase Storage / Cloudflare R2 + CDN Range)"]
    end

    subgraph Optional["Optional External Services"]
        LLM["AI Provider (Gemini / OpenAI / Anthropic)"]
        Worker["FFmpeg Audio Analysis Worker (Queue/Cron)"]
    end

    UI -->|"HTTPS RSC / JSON API"| MW
    Audio -->|"Signed HTTP Range (206 Partial)"| Storage
    Client -->|"WSS Room Anchor Sync"| RT
    Client -->|"Direct Presigned PUT Upload"| Storage
    RSC --> PG
    API --> PG
    API --> Auth
    Adapters --> Storage
    Adapters -->|"Server-side only (fallback if unset)"| LLM
    Worker --> Storage
    Worker --> PG
```

### Key Architectural Invariants
1. **Never proxy audio bytes through Next.js.** API routes validate rights and return short-lived **signed object-storage URLs** (5–15 min TTL). Clients stream directly from CDN/object storage via HTTP `Range` (`206 Partial Content`).
2. **One Audio Engine Instance per Tab.** Mounted once inside `/src/app/(app)/layout.tsx` (root persistent shell) outside dynamic route slots, guarded by a module-level singleton ref. Navigating between `/`, `/discover`, `/search`, `/artist/[id]`, `/rooms`, `/admin`, etc. **never** unmounts or re-creates `<audio>`.
3. **Database-First Authorization.** PostgreSQL Row Level Security (RLS) is the ultimate gate for user-owned rows; Next.js server handlers additionally enforce explicit Zod validation, RBAC role checks (`admin`/`moderator`), and license state checks before signing URLs or running privileged writes using the service-role client (isolated strictly to `/src/lib/supabase/admin.ts` with `server-only` import guard).
4. **Zero Silent Mocks.** Unconfigured optional APIs (LLM, translation, Google OAuth) return explicit capability flags from `/api/capabilities` so UI presents honest states and working deterministic fallbacks rather than pretending an external API responded.

---

## 2. Repository & Module Structure

```text
/
├── docs/                          # Phase 0 architecture & specification docs
├── supabase/
│   ├── migrations/                # Numbered idempotent SQL migrations (0001..0010)
│   ├── seed/                      # Verified CC0/original demo catalog + license rows
│   └── config.toml                # Local Supabase CLI config
├── public/
│   ├── manifest.webmanifest       # PWA install manifest
│   ├── icons/                     # Original SONORA maskable & standard icons
│   └── sw.js                      # Service worker (network-first API, cache-first shell)
├── src/
│   ├── app/
│   │   ├── layout.tsx             # Fonts, Theme tokens, Providers, Persistent Audio Shell
│   │   ├── globals.css            # Design tokens & reduced-motion/transparency rules
│   │   ├── (auth)/                # /login, /signup, /auth/callback
│   │   ├── (main)/                # Shared persistent shell (Glass Rail + Mini Capsule)
│   │   │   ├── page.tsx           # / — Soundscape Home
│   │   │   ├── discover/          # /discover
│   │   │   ├── discovery-atlas/   # /discovery-atlas
│   │   │   ├── search/            # /search
│   │   │   ├── artist/[id]/       # /artist/[id]
│   │   │   ├── album/[id]/        # /album/[id]
│   │   │   ├── track/[id]/        # /track/[id]
│   │   │   ├── playlist/[id]/     # /playlist/[id]
│   │   │   ├── collection/[id]/   # /collection/[id]
│   │   │   ├── library/           # /library (My Universe)
│   │   │   ├── liked/             # /liked
│   │   │   ├── history/           # /history
│   │   │   ├── journey/           # /journey (Music Journey Timeline)
│   │   │   ├── sound-dna/         # /sound-dna
│   │   │   ├── radio/             # /radio (Context & Personal Radio Builder)
│   │   │   ├── rooms/             # /rooms (Listening Rooms lobby)
│   │   │   ├── room/[id]/         # /room/[id] (Synchronized Room)
│   │   │   ├── journal/           # /journal (Music Journal)
│   │   │   ├── visualizer/        # /visualizer (Listening Space & Studio)
│   │   │   ├── studio/            # /studio (Playlist Architect, Setlist, Cover Art, Smart Rules)
│   │   │   ├── profile/[username]/# /profile/[username]
│   │   │   └── settings/          # /settings
│   │   ├── admin/                 # Protected RBAC Admin Control Center
│   │   └── api/                   # REST Route Handlers (see API_SPEC.md)
│   ├── components/
│   │   ├── ui/                    # Headless accessible primitives (Button, Dialog, Slider, Toast...)
│   │   ├── layout/                # GlassRail, MobileDock, AmbientAurora, CommandPalette
│   │   ├── player/                # MiniCapsule, OrbitPlayer, ListeningSpace, QueuePanel, LyricsView, EqPanel
│   │   ├── discovery/             # MoodNavigator, GenreConstellation, ArtistUniverse, ExplainPill
│   │   ├── collections/           # EditorialSpread, CollectionEditor, ChapterBlock
│   │   ├── rooms/                 # RoomSyncController, SharedQueue, ReactionBar
│   │   ├── studio/                # PlaylistArchitect, SetlistBuilder, CoverArtStudio, SmartRuleEditor
│   │   └── admin/                 # UploadPipeline, LicenseForm, ModerationQueue, AuditTable
│   ├── lib/
│   │   ├── audio/                 # Singleton AudioEngine, WebAudioGraph, CrossfadeScheduler, MediaSessionBridge
│   │   ├── adapters/              # storage/, ai/, translation/, realtime/, telemetry/
│   │   ├── domain/                # discovery/scoring.ts, sound-dna/analyzer.ts, lyrics/lrc-parser.ts, room/sync.ts
│   │   ├── supabase/              # client.ts, server.ts, admin.ts (import 'server-only'), middleware.ts
│   │   ├── validation/            # Shared Zod schemas (client + server)
│   │   ├── security/              # rate-limit.ts, csrf.ts, url-guard.ts, file-validator.ts
│   │   └── env.ts                 # Runtime-validated environment config (fails fast on missing required vars)
│   ├── stores/                    # Zustand stores (playerStore, uiStore, roomStore)
│   └── types/                     # Generated Supabase DB types + domain DTOs
└── tests/
    ├── unit/                      # Audio engine logic, scoring, LRC parser, sync math, validators
    ├── integration/               # API handlers, RLS matrix, rights gate, upload signing
    └── e2e/                       # Playwright desktop/mobile journeys, audio continuity, room sync
```

---

## 3. Global Audio Engine Architecture (`src/lib/audio/`)

This is SONORA's most critical client subsystem.

### Unified Hybrid Playback Architecture (`PlaybackAdapter`)
SONORA's singleton controller wraps **two official playback adapters** behind one interface (`load`, `play`, `pause`, `seekTo`, `setVolume`, `setRate`, `getState`, `getCapabilities`):

1. **`YouTubeIframeAdapter` (Zero-Upload Official Catalog):** Loads YouTube's official `https://www.youtube.com/iframe_api` inside a **visible obsidian-framed viewport (`≥200×200px`, never hidden/`0×0`/audio-only per YouTube ToS)** docked cleanly inside the Mini Video Capsule, Orbit Player, or Listening Space. Zero audio bytes hit our servers; YouTube adapts audio bitrate automatically (no raw stream extraction, no lossless FLAC stream available).
2. **`DirectAudioAdapter` (Uploaded / Original / CC0 / Licensed Catalog):** Uses Dual HTML5 `<audio>` Decks + Web Audio API graph below for full DSP features.

| Capability | `YouTubeIframeAdapter` (Official IFrame) | `DirectAudioAdapter` (HTML5 + Web Audio) |
| :--- | :--- | :--- |
| Play / Pause / Seek / Queue / Shuffle / Repeat / Speed | Yes | Yes |
| Playback History / Playlists / Collections / Rooms | Yes | Yes |
| A-B Repeat / Sleep Timer / Shortcuts | Yes | Yes |
| Real-time 10-Band EQ / Stereo Pan / LUFS Normalization | **No** (cross-origin iframe) | Yes (when CORS enabled) |
| True Dual-Deck Crossfade / Gapless | **No** (single official iframe) | Yes |
| Real FFT Audio Visualizer | **No** (ambient aurora reactive to metadata/mood only) | Yes (when CORS enabled) |
| Offline PWA Download | **Never** (forbidden by YouTube ToS) | Only when `allow_offline_download = true` |
| Mobile Background Playback | Subject to OS / YouTube app rules | Standard HTML5 media session support |

### DirectAudioAdapter Dual-Deck Topology
```text
Deck A (<audio id="sonora-deck-a" crossOrigin="anonymous" preload="auto">)
Deck B (<audio id="sonora-deck-b" crossOrigin="anonymous" preload="auto">)
   │
   ▼  (only attached when CORS headers pass preflight & browser supports AudioContext)
MediaElementAudioSourceNode(A) ──► GainNode(crossfadeA) ─┐
MediaElementAudioSourceNode(B) ──► GainNode(crossfadeB) ─┼─► BiquadFilterNode[10-band EQ]
                                                         │        │
                                                         │        ▼
                                                         │   DynamicsCompressorNode (limiter/norm)
                                                         │        │
                                                         │        ▼
                                                         │   StereoPannerNode (L/R balance)
                                                         │        │
                                                         │        ▼
                                                         │   GainNode(masterVolume)
                                                         │     ├──► AnalyserNode (FFT visualizer, read-only)
                                                         │     └──► AudioContext.destination
```

### Engine Guarantees & Browser Trade-Offs
| Feature | Mechanism | Known Limitation & Explicit Fallback |
| :--- | :--- | :--- |
| **Single Instance** | `window.__SONORA_AUDIO_ENGINE__` guard + React strict-mode idempotent mount/cleanup (only detaches listeners, never destroys active element on dev HMR unless disposed intentionally) | Prevents double playback in Next.js React 19 Strict Mode double-effects |
| **Autoplay Compliance** | Audio engine initializes `AudioContext` **only** inside a user gesture handler (`play()` click/keydown). Never calls `.play()` on mount. | Resume banner restores visual state at saved `position_ms` waiting for user tap |
| **CORS Safety** | Before wiring `createMediaElementSource`, verify asset metadata flag `cors_enabled === true`. If a stream lacks CORS or errors under `crossOrigin="anonymous"`, fall back seamlessly to direct native HTML5 `<audio>` output | Native fallback disables custom EQ, Stereo Pan, Compressor normalization, and FFT Visualizer, displaying a calm status tooltip (*"Direct stream mode — EQ unavailable for this source"*) |
| **Crossfade & Gapless** | When `crossfade_ms > 0` and remaining duration hits `crossfade_ms + prebuffer_lead`, Deck B fetches signed URL for `nextTrack`, loads metadata, seeks to `0`, and ramps `crossfadeA: 1→0`, `crossfadeB: 0→1` using **equal-power curves** (`cos/sin`) so perceived loudness doesn't dip in the middle | DirectAudioAdapter only; on iOS Safari background tabs or YouTube tracks, gracefully advances cleanly via `ended` |
| **Volume Normalization** | Track `audio_assets.loudness_lufs` drives target gain (`target = -14 LUFS`, clamped `[-12 dB, +6 dB]`) applied via per-deck `normalizeGain` + gentle `DynamicsCompressorNode` ceiling (`-1 dBTP`) | Skipped transparently on YouTube or if track lacks measured `loudness_lufs` |
| **A-B Repeat Loop** | Monitored via `requestAnimationFrame` (active tab) + `timeupdate` fallback (background tab). Jumps cleanly back to `loopA` when `currentTime >= loopB` | Precision `~20ms` active / `~250ms` background (`~250ms–500ms` on YouTube IFrame) |
| **Media Session API** | Syncs `navigator.mediaSession.metadata` (title, artist, album, multi-size artwork) and action handlers (`play`, `pause`, `previoustrack`, `nexttrack`, `seekbackward`, `seekforward`, `seekto`) + `setPositionState` | Feature-detected safely (`'mediaSession' in navigator`) |
| **URL Expiry Recovery** | Signed audio URLs expire after 15 min. If a seek/resume hits `MEDIA_ERR_SRC_NOT_SUPPORTED` / `MEDIA_ERR_NETWORK` after > 12 min or HTTP 403, engine silently requests a fresh signed URL from `/api/audio/[trackId]/stream`, preserves `currentTime`, retries **once** with exponential backoff (`500ms`, `1.5s`, `4s` for transient drops), and surfaces a clear error toast if unrecoverable | Prevents broken mid-song scrubbing after leaving a tab paused overnight |
| **Playback History Telemetry** | Sends debounced heartbeat + `ended`/`skip` events (`ms_played`, `duration_ms`, `completion_ratio`, `source_context`) via `POST /api/playback/events` + `navigator.sendBeacon` on tab hide | Respects `user_preferences.pause_listening_history` and `privacy_mode` |
| **State Persistence** | Debounced (every `5s` + on pause/track change) snapshot written to `localStorage` (`sonora_playback_v1`) and synced to `user_preferences` / `listening_sessions` for logged-in users across devices | Never blocks UI thread |
| **Quality Selector** | Selects matching `audio_assets` variant (`data_saver_64`, `standard_128`, `high_256`, `lossless_flac`) preserving `currentTime` during seamless swap | On YouTube tracks, shows honest *"Managed adaptively by YouTube"* label rather than fake lossless toggle |

---

## 4. Discovery, Recommendation & Sound DNA Architecture

### Transparent Scoring Formula (Explainable Recommendations)
For every candidate published track `t` and user `u` (excluding tracks blocked by territory/license or explicitly skipped recently):

$$
\text{Score}(u, t) =
  w_g \cdot S_{\text{genre}}(u, t)
+ w_m \cdot S_{\text{mood}}(u, t)
+ w_a \cdot S_{\text{artist}}(u, t)
+ w_e \cdot S_{\text{audioFeatures}}(u, t)
+ w_c \cdot S_{\text{completion}}(u, t)
+ w_r \cdot S_{\text{recency}}(t)
+ w_n \cdot S_{\text{novelty}}(u, t)
- P_{\text{skip}}(u, t)
- P_{\text{artistRepeat}}(\text{batch}, t.\text{artist})
$$

- **Default Weights** (`sum = 1.0` before penalties): `genre: 0.22`, `mood: 0.18`, `artist: 0.12`, `audioFeatures: 0.18` (cosine similarity on energy, valence, danceability, acousticness, tempo normalized), `completion: 0.12`, `recency: 0.08`, `novelty: 0.10` (boosts low-play-count Hidden Gems when user's `discovery_openness` is high).
- **Anti-Fatigue Diversity Constraint:** Maximum **1 track per primary artist per 6 consecutive recommendations** and **2 tracks per album per 20 tracks** in Daily Mixes / Radio / Deep Discovery.
- **Explainability Output:** Every scored track emits structured `reason_codes[]` (e.g., `['mood_match:nocturnal', 'high_completion_genre:ambient', 'hidden_gem_boost']`) mapped to concise editorial copy and logged in `recommendation_events` so we can measure click-through and completion lift.
- **Cold Start (New / Signed-Out Users):** Blends editorial curation + optional mood selector chips + recency + diverse genre sampling.

### Search Engine Architecture (PostgreSQL Native — Zero Paid Cluster Required)
- Combines **weighted `tsvector` FTS** (`A`: track title, artist name; `B`: album title, genre/mood tags; `C`: authorized lyrics where `allow_lyrics_display = true` and credits) + **`pg_trgm` trigram similarity** for typo tolerance (`"nocturn"` → `"Nocturne"`, `"mignight"` → `"Midnight"`) + **natural-language query parser** that extracts mood/duration/vocal/BPM/era filters (`"rainy night jazz under 4 minutes"` → `mood=rainy,night, genre=jazz, duration_ms<=240000`).
- Scales cleanly past 100K tracks inside Postgres with GIN indexes (`gin_trgm_ops` + `tsvector`), hitting `< 200ms` p95 with zero Algolia/Typesense vendor bill.

### Sound DNA Privacy Boundary
Computed asynchronously on event batching (or on-demand refresh, cached in `sound_dna_profiles`) strictly from **musical dimensions**: genres, moods, audio features (energy, valence, acousticness, tempo, instrumentalness), session hour histograms, discovery ratio, skip/completion rates, and artist spread. **Explicit prohibition:** zero inference of mental health, ethnicity, age, gender, religion, politics, location demographics, or ad segments. Users can **Pause Tracking**, **Exclude Individual Sessions**, or **Reset Sound DNA** in one click.

---

## 5. AI Music Assistant Architecture

```mermaid
sequenceDiagram
    participant U as User
    participant API as POST /api/assistant
    participant Guard as Rate Limit & Prompt Guard
    participant Parser as Intent Extractor (LLM or Rule-Based)
    participant Cat as Live Catalog Search (SQL/RLS)
    participant DB as Playlists / Preferences

    U->>API: "Create a 45-minute focus playlist with deep bass"
    API->>Guard: Check auth/quota & sanitize input
    Guard->>Parser: Detect provider configured?
    alt AI Provider Configured
        Parser->>LLM: Extract structured JSON intent (no song hallucination allowed!)
        LLM-->>Parser: { targetDurationMin: 45, moods: ["focus"], traits: ["deep_bass"], action: "create_playlist" }
    else Missing API Key / Timeout / Quota Fallback
        Parser-->>Parser: Deterministic NLP Rule Engine parses intent
    end
    Parser->>Cat: Query ONLY published & rights-verified catalog tracks
    Cat-->>Parser: Ranked candidate rows + durations + reasons
    Parser-->>API: Assemble playlist fitting ~45 min (greedy knapsack + diversity cap)
    API->>DB: Save draft or user-approved playlist (only if user clicks Save / confirms)
    API-->>U: Real playable tracks + honest explanation + mode badge ("AI" or "Rule Engine")
```

**Ironclad Guarantee:** The LLM **never** emits final track titles or IDs from its own training weights; it outputs **structured search parameters** (plus optional natural-language framing referencing only retrieved catalog rows). Post-generation validation strips any track ID not returned by the DB query in that exact request.

---

## 6. Listening Rooms Real-Time Sync Architecture

Naive apps broadcast `currentTime` every second over WebSockets — wasting messages and causing choppy seek stuttering. **SONORA uses Anchor-Timestamp Synchronization:**

- **Authoritative State (stored in `listening_rooms` + broadcast over Realtime):**
  ```ts
  interface RoomPlaybackAnchor {
    trackId: string | null;
    queueItemId: string | null;
    isPlaying: boolean;
    positionMsAtAnchor: number;     // Track position at anchorServerTimeMs
    anchorServerTimeMs: number;     // Server UTC epoch ms
    playbackRate: number;           // Default 1.0
    syncVersion: number;            // Monotonic fencing token (maps to listening_rooms.sync_version; prevents stale overwrites)
  }
  ```
- **Clock Offset Handshake:** On join (and every 60s), each client pings `GET /api/rooms/[id]/clock` to compute smoothed median offset `serverOffsetMs` over 3 RTT samples.
- **Expected Position:**  
  `expectedMs = anchor.isPlaying ? anchor.positionMsAtAnchor + (Date.now() + serverOffsetMs - anchor.anchorServerTimeMs) * anchor.playbackRate : anchor.positionMsAtAnchor`
- **Drift Reconciliation Policy:**
  - `|drift| < 180ms`: Do nothing (imperceptible).
  - `180ms ≤ |drift| ≤ 1500ms`: Gently nudge `audio.playbackRate` to `1.03` (behind) or `0.97` (ahead) until drift < `80ms`, then reset to `1.0`.
  - `|drift| > 1500ms`: Hard seek to `expectedMs`.
- **Resilience:** Reconnecting clients pull latest `anchor` from REST before re-subscribing; if WebSocket disconnects permanently, degrade seamlessly to 3s polling. Only `host` / `co_host` (or anyone when `room_mode = 'collaborative_dj'`) can mutate playback anchor — verified server-side.

---

## 7. Audio Processing & Upload Pipeline

```text
Admin selects audio file
  → Client pre-flight check (MIME/magic bytes header, extension, max size 150 MB, sample decode duration)
  → POST /api/admin/uploads/init (verifies admin role + validates metadata Zod schema)
  → Returns presigned PUT URL (quarantine bucket prefix: /uploads/raw/{uuid}.{ext})
  → Browser streams binary directly to object storage with XHR progress bar (supports cancel/retry)
  → POST /api/admin/uploads/finalize (verifies object exists, checks magic bytes + SHA-256)
  → Enqueues row in audio_processing_jobs:
      • Mode A (FFmpeg worker attached): ffprobe duration/codec/sampleRate/channels, EBU R128 loudness (LUFS),
        waveform peak JSON (200 bins), transcode 128k Opus/AAC + 256k AAC, move to /media/tracks/{id}/
      • Mode B (No FFmpeg worker in serverless free tier): verifies valid MP3/AAC/WAV/FLAC/OGG header,
        stores original playable asset + client-extracted waveform peaks, marks transcode_status = 'source_only'
  → Track remains 'draft' until valid verified track_licenses record exists
```

---

## 8. PWA & Caching Strategy

| Resource | Strategy | Rationale |
| :--- | :--- | :--- |
| Static hashed JS/CSS/fonts | Cache-First (immutable) | Instant repeat boots |
| App shell navigation (`/`, `/library`, `/offline`) | Network-First with offline fallback page | Fresh SSR data while surviving spotty networks |
| Artwork images | Stale-While-Revalidate (capped 100 entries LRU) | Smooth scrolling without disk bloat |
| Auth, `/api/admin/*`, `/api/audio/*/stream` | **Network-Only (never cache in SW)** | Security & short-lived signed URLs |
| Audio media downloads | Explicit user opt-in into dedicated `sonora-offline-audio-v1` Cache/IndexedDB store **only** when `track_licenses.allow_offline_download === true` | Strict copyright compliance & transparent quota meter |

---

## 9. Deployment Options & Trade-Off Comparison

| Option | Pros | Cons | Recommendation |
| :--- | :--- | :--- | :--- |
| **A. Vercel + Supabase (+ Cloudflare R2 for audio)** *(Primary spec)* | Native Next.js App Router DX, bundled Auth + Realtime + Postgres RLS, \$0 egress R2 audio CDN | Requires external Supabase + R2 project setup & env vars; free tier pauses after 7d | **Best fit for the explicit brief** |
| **B. Google Cloud Run + Firebase SQL Connect / Cloud SQL + GCS** | Lives inside already-connected Google Cloud account; no Supabase account needed | Replaces Supabase Auth/Realtime with Firebase Auth/Firestore or custom WS; Cloud SQL has baseline monthly cost (unlike free-tier Supabase) | Alternative if stakeholder wants all-GCP |
| **C. Local Docker Compose (Postgres + Supabase CLI + Local filesystem/MinIO adapter)** | Zero external credentials, works fully offline/in-sandbox for development & automated testing | Not publicly reachable without hosting | **Mandatory for Phase 1–18 local dev & CI** |
