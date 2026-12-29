# SONORA — Product Specification (`PRODUCT_SPEC.md`)

> **Brand:** SONORA  
> **Tagline:** YOUR MUSIC. YOUR UNIVERSE.  
> **Document Version:** 1.0 (Phase 0 — Pre-Implementation Review)  
> **Status:** Awaiting Stakeholder Approval

---

## 1. Executive Summary & Requirements Analysis

SONORA is an original online music streaming, discovery intelligence, social listening, and personal music creation ecosystem. Across the 19-phase brief, the product combines **five distinct capability pillars**:

| Pillar | Scope | Technical Reality Check |
| :--- | :--- | :--- |
| **1. Hybrid Authorized Streaming & Catalog** | Official **YouTube Data API v3 + YouTube IFrame Player API** (zero-upload massive catalog) PLUS direct authorized catalog (`tracks`, `artists`, `albums`, `audio_assets`, `track_licenses`) for uploaded/CC0/original tracks. | We **cannot** scrape/rip YouTube (`yt-dlp`/stream extraction) or hide the iframe as audio-only. YouTube tracks stream legally via the **official visible YouTube IFrame Player (`≥200×200px`)** with zero server bandwidth cost. Uploaded/original tracks stream via signed range URLs and unlock full Web Audio processing. |
| **2. Global Audio Engine & Advanced Listening** | Unified engine wrapping **two official adapters**: `DirectAudioAdapter` (HTML5 Audio + Web Audio API graph) and `YouTubeIframeAdapter` (official IFrame Player API). Orbit Player, queue, shuffle/repeat, history, sleep/listening timers. | On **`DirectAudioAdapter`**: EQ, stereo pan, LUFS normalization, dual-deck crossfade, gapless, and real FFT visualizer work (subject to CORS/iOS background rules). On **`YouTubeIframeAdapter`**: YouTube controls adaptive bitrate (`Opus`/`AAC`) inside a cross-origin iframe, so **EQ, LUFS normalization, stereo pan, FFT visualizer, and true crossfade are unavailable** — UI honestly reflects active source capabilities rather than faking DSP. |
| **3. Intelligence, Discovery & AI Assistant** | Mood Navigator, Genre Constellation, Artist Universe, Time Capsule, Hidden Gems, Deep Discovery, Sound DNA profile, natural-language + typo-tolerant search, explainable recommendations, optional AI assistant. | "Never fabricate songs." The AI assistant **must** run tool-grounded retrieval against the live catalog + cached official YouTube search metadata only, with deterministic rule-based fallback when no LLM key is configured. Sound DNA strictly analyzes *music attributes* — zero inference of sensitive personal traits (health, race, politics, religion, sexual orientation, financial status). |
| **4. Social Listening & Sonic Collections** | Sonic Collections (story/memory/season-based), profiles, follows, activity feed, collaborative playlists, synchronized Listening Rooms, taste compatibility, playlist challenges, moderation. | Real-time room sync uses **server-authoritative anchor timestamps** (`position_ms_at_anchor`, `anchor_server_time_ms`, `is_playing`, `playback_rate`) + NTP-style clock-offset estimation rather than spamming position updates every second. Client drift correction uses soft rate nudging (`0.97×`–`1.03×` on Direct Audio) or threshold `seekTo` (`>1.5s`) on YouTube IFrame. |
| **5. Creative Studio, Account & Admin** | Playlist Architect, Setlist Builder, Visualizer Studio, Cover Art Studio, Smart Playlist Rules, Music Journal, Personal Radio Builder, Data Export, RBAC Admin Control Center, PWA. | High breadth creates scope-creep risk. We must ship **modular vertical slices** where every visible control is backed by real database state — zero dead buttons or fake charts. Admin authorization is always enforced server-side via PostgreSQL RLS + server action role checks + immutable `admin_audit_logs`. |

### Critical Architectural Findings (Pushback on Naive Implementation)

1. **Scope Risk vs. Quality:** Trying to build 23 routes, 33+ tables, 8 studio tools, social sync, AI assistant, and admin uploads simultaneously guarantees brittle half-finished screens. **Decision:** Execute strictly in milestone waves (MVP Core → Discovery & Audio Craft → Social & Studio → Admin, PWA & Hardening) defined in [ROADMAP.md](./ROADMAP.md).
2. **YouTube Integration Compliance (No Scraping / No Hidden Audio):** Following the requirement to play real songs from YouTube without uploading files manually, SONORA integrates **exclusively via YouTube Data API v3 + Official YouTube IFrame Player API**. We explicitly **reject** `yt-dlp`, stream-URL extraction, ad-stripping, hidden `0×0` iframes, and offline downloading of YouTube streams (all violate YouTube ToS & copyright rules). Metadata cache refreshes within ≤30 days to conserve the `10,000 units/day` free quota (`search.list = 100 units` → cache heavily!).
3. **Offline Audio & PWA Honesty:** Browser service workers cannot guarantee indefinite background playback across mobile OS lock screens (especially iOS), YouTube IFrame pauses on mobile background unless the user runs YouTube/Premium, and **offline caching of YouTube streams is forbidden**. Offline download buttons are strictly shown only for `DirectAudioAdapter` tracks where `track_licenses.allow_offline_download = true`.
4. **Synced Lyrics & Translation Licensing:** Displaying third-party lyrics or machine-translating copyrighted lyrics may require separate publishing rights. The `lyrics` table gates display and translation per-track via `license_status` and `allow_translation`.
5. **Dual-Engine Crossfade & CORS:** `Web Audio API` `AnalyserNode` (visualizer) and `BiquadFilterNode` (EQ) work **only** on `DirectAudioAdapter` sources returning `Access-Control-Allow-Origin` (`crossOrigin="anonymous"`), and are gracefully bypassed with honest UI badges on `YouTubeIframeAdapter` or non-CORS sources.

---

## 2. Product Positioning

**Positioning Statement:**  
*For intentional listeners, crate-diggers, and creative music communities who feel reduced to passive algorithm feeds on mainstream streaming apps, **SONORA** is a calm, spatial music universe that fuses authorized high-craft playback, transparent Sound DNA intelligence, memory-driven Sonic Collections, and synchronized listening rooms — giving users authorship over how they discover, feel, organize, and share sound.*

**What SONORA Is NOT:**
- Not a generic dark-green/dark-red streaming clone with dense horizontal thumbnail carousels.
- Not a short-form vertical video feed optimized for dopamine retention.
- Not an opaque black-box recommendation engine.
- Not an aggregator/scraper of third-party walled gardens.

---

## 3. Unique Selling Propositions (USPs)

1. **Spatial Music Identity, Not Algorithmic Sludge:** Instead of hiding taste in a black box, **Sound DNA** renders an evolving, inspectable, resettable music profile (*strictly audio & genre/mood habits — never sensitive demographics*).
2. **Explainable & Anti-Fatigue Discovery:** Every recommended track includes a human-readable *why* pill (e.g., *"Matches your late-night ambient arc + low-skip streak · new artist"*), backed by a diversity penalty that prevents artist repetition.
3. **Memory-First Organization (Sonic Collections):** Go beyond flat track lists. Pair tracks, full albums, visual atmosphere, narrative notes, and listening context (travel, season, memory, story) into editorial capsules.
4. **Dual-Personality Playback (`Orbit Player` + `Listening Space`):** Seamless transition from a quiet bottom edge capsule to the **Orbit Player** (kinetic radial artwork + precision controls) to an immersive **Listening Space** (reactive aurora canvas, synced lyrics, bookmarks, annotations, EQ).
5. **Zero-Hallucination Grounded AI + Rule-Based Parity:** Ask in plain language (*"45-minute rainy night focus set with deep vocals"*) and receive playable playlists composed exclusively from rights-cleared catalog rows — with full deterministic fallback when no LLM provider key exists.
6. **Built-In Creator-Listener Studio:** Playlist Architect, Setlist Builder (with BPM/key/energy flow), Smart Rule Playlists, Music Journal, Cover Art Studio, and Visualizer Studio live natively beside listening.

---

## 4. Differentiating Feature Matrix

| Differentiator | How Mainstream Apps Handle It | SONORA Approach |
| :--- | :--- | :--- |
| **Soundscape Home (`/`)** | Rows of identical square tiles competing for clicks | Calm editorial hero composition anchored by time-of-day soundscape, one featured sonic story, resume capsule, and spatially staggered discovery portals |
| **Orbit Player** | Standard rectangular bottom bar + vertical modal | Kinetic floating capsule that expands into an orbital ring scrubber showing track energy contours, A-B loop arc, and bookmark pins around circular vinyl/celestial artwork |
| **Discovery Atlas (`/discovery-atlas`)** | Static genre grid boxes | Interactive 2D **Mood Navigator**, **Genre Constellation** (force/cluster graph), and **Artist Universe** (credit & sonic similarity orbits) |
| **Sonic Collections (`/collection/[id]`)** | Flat playlists with tiny description box | Editorial zine-style chaptered collections mixing tracks, albums, Markdown notes, date/season context, and custom procedural cover art |
| **Music Journey Timeline (`/journey`)** | Annual wrapped marketing stunt once a year | Continuous, interactive chronological narrative of listening milestones, first-heard discoveries, evolving eras, and bookmarked moments |
| **Explainable Recommendations** | Black-box "Made for you" | Deterministic weighted scoring with inspectable factor breakdown, novelty diversity caps, and one-tap *"Reset Sound DNA"* / *"Pause tracking"* |
| **Catalog-Grounded AI Assistant** | Generic chatbots or hallucinated titles | Provider-agnostic LLM interface + tool-called SQL/FTS catalog retrieval + rule-based NLP intent parser fallback |

---

## 5. Design Principles

1. **Calm Over Clutter:** Generous negative space (`Obsidian Void` surfaces), max 1 focal narrative per viewport band, progressive disclosure of dense metadata and controls.
2. **Artwork as Atmosphere:** Album art drives subtle, throttled `aurora` ambient washes and color extraction — never neon rainbow overload.
3. **Honest Affordances:** Every button does something real; unsupported browser features, unlicensed offline downloads, or unconfigured AI APIs disclose their exact state politely instead of simulating success.
4. **Spatial Continuity:** Playback never dies across internal route transitions. Artwork, active track, and queue morph fluidly between Mini Capsule → Orbit Player → Listening Space.
5. **Accessible by Default:** WCAG 2.1 AA minimum contrast (`Warm Ivory` on `Obsidian`), full keyboard operation (`Space`, `J`/`L`, `M`, `Cmd/Ctrl+K`, arrow scrubbing), reduced-motion fallback disabling continuous aurora/orbital rotation, semantic ARIA labels, screen-reader-friendly visualizer alternatives.
6. **Editorial Restraint:** Serif editorial display voice paired with crisp geometric UI sans and tabular monospace for timestamps, BPM, bitrates, and technical audio metadata.

---

## 6. External Services & Integration Boundaries

All external services live behind **replaceable adapter interfaces** in `/src/lib/adapters/` so zero vendor lock-in leaks into UI components or core domain logic.

| Service Category | Primary Provider | Adapter Interface | Fallback When Unconfigured / Limited |
| :--- | :--- | :--- | :--- |
| **Database & Relational Storage** | Supabase PostgreSQL (15+/16+) | `Repository` layer + Drizzle/Supabase JS typed client | Local PostgreSQL / Supabase CLI dev stack (no fake memory-array mock disguised as prod) |
| **Authentication** | Supabase Auth (Email + Google OAuth) | `AuthProvider` | Email/password works via Supabase local/cloud; Google OAuth button gracefully states provider setup status if OAuth credentials are unset |
| **Realtime Sync (Listening Rooms)** | Supabase Realtime (Broadcast + Presence) | `RealtimeTransport` | Polling/SSE fallback (`3s` interval) on anchor endpoint if WebSocket fails or drops |
| **Audio & Artwork Object Storage** | Supabase Storage (S3-compatible) / Cloudflare R2 | `MediaStorageProvider` (`getSignedUrl`, `upload`, `delete`, `head`) | Swap cleanly to S3/R2/GCS via env config without DB row changes (`audio_assets.storage_provider`) |
| **AI Music Assistant** | Provider-agnostic (Gemini / OpenAI / Anthropic server-side) | `AiAssistantProvider` | **Deterministic Rule-Based Intent Engine** parsing duration, mood, vocal/bass descriptors, obscurity, genres, and weather/time keywords directly against PostgreSQL |
| **Audio Metadata / Loudness Analysis** | Server-side FFmpeg/ffprobe worker (or Web Audio offline analysis for browser pre-flight) | `AudioAnalysisPipeline` | If FFmpeg binary is absent in serverless runtime, extract duration/channels/peaks on client upload validation + mark server normalization pending in queue |
| **Lyrics Translation** | Optional server-side translation adapter | `TranslationProvider` | Only offered when `lyrics.allow_translation = true` and provider configured; never silently mutates licensed originals |
| **Observability / Error Tracking** | Structured JSON logs + optional Sentry/OTel | `TelemetrySink` | Stdout structured logs with request correlation IDs |

> **Architecture Decision Note on Hosting / Cloud Stack:**  
> This spec follows the requested **Next.js + TypeScript + Supabase + PostgreSQL** stack. As Principal Architect, I flag one alternative for stakeholder sign-off before Phase 1: if you prefer zero external Supabase signup and want to host inside your connected Google Cloud account, **Cloud Run + Cloud SQL / Firebase SQL Connect (PostgreSQL)** is also viable, though it trades away Supabase's bundled Realtime + Auth + RLSDX and requires replacing Supabase Auth/Realtime adapters. Let us confirm the target stack choice before scaffolding Phase 1.

---

## 7. Copyright, Licensing & Content Compliance

SONORA enforces a **"Rights-First Gate"** — no track can transition from `draft` to `published` without a valid `track_licenses` row.

### Mandatory Rights Metadata (`track_licenses`)
- `license_type`: `original_owned`, `exclusive_license`, `non_exclusive_license`, `cc0`, `cc_by`, `cc_by_sa`, `public_domain`, `artist_direct_upload`
- `rights_holder`, `license_url`, `attribution_text`, `territory_codes[]` (default `['WORLD']`)
- `valid_from`, `valid_until` (nullable = perpetual)
- `allow_streaming` (boolean), `allow_offline_download` (boolean), `allow_public_room` (boolean), `allow_remix_eq` (boolean), `allow_lyrics_display` (boolean), `allow_lyrics_translation` (boolean)
- `isrc` (optional), `proof_document_ref` (admin-only private storage path)
- `verification_status`: `pending`, `verified`, `expired`, `revoked`

### Enforcement Rules
1. **No Scraping / No Unauthorized Mirrors:** Ingest pipelines reject URLs pointing to third-party streaming platforms (`youtube.com`, `spotify.com`, `soundcloud.com`, etc.).
2. **Signed URL Issuance Check:** `/api/audio/[trackId]/stream` verifies:
   - Track is `published` (or requester is `admin`/`owner`)
   - `track_licenses.verification_status = 'verified'`
   - `allow_streaming = true` and `NOW()` is within `[valid_from, valid_until]`
   - User region matches `territory_codes` (if header/preference indicates restriction)
3. **Listening Rooms Check:** Adding a track to a public room requires `allow_public_room = true` and valid active license across the room context.
4. **Offline PWA Check:** Caching an audio segment into Cache Storage / IndexedDB requires `allow_offline_download = true`.
5. **Attribution UI:** Tracks with `cc_by` / `cc_by_sa` display required creator attribution visibly on `/track/[id]`, `/album/[id]`, and the Listening Space credits tab.
6. **Takedown & DMCA Workflow:** `reports` supports `copyright_claim` category triggering immediate admin triage and atomic unpublish (`verification_status = 'revoked'`), immediately invalidating future signed URL issuance.

---

## 8. Free-Tier Capacity & Cost Estimations

Building on free tiers (e.g., **Supabase Free + Vercel Hobby / Cloud Run Free Tier** or **Cloudflare R2 Free**) imposes hard physics limits that shape our Phase 1 architecture:

| Resource | Typical Free-Tier Limit | SONORA Budget & Implication | Mitigation |
| :--- | :--- | :--- | :--- |
| **PostgreSQL DB Storage** | 500 MB (Supabase Free) | ~2 KB/track metadata + ~500 bytes/history row → supports ~50K tracks + ~500K history rows | Archive/aggregate old `listening_history` > 12 months into monthly rollups; keep binary audio/art **out** of Postgres |
| **Supabase Auth MAU** | 50,000 MAU | Plenty for beta/early launch | Clean session expiry, rate-limit signups |
| **Supabase Storage** | 1 GB total, 2–5 GB cached egress/month (free) | **Severe bottleneck for audio!** One 5-min 192 kbps AAC/MP3 ≈ 7.2 MB; 1 GB fits ~130 songs; 5 GB egress ≈ ~700 full plays/month! | **Critical Recommendation:** Pair Supabase DB/Auth with **Cloudflare R2** (10 GB free storage, **\$0 egress**) or keep MVP catalog to **128–160 kbps Opus/AAC** (~3.5–4.5 MB/track) + strict HTTP `Range` chunking + `Cache-Control` headers. Never proxy audio bytes through Next.js API functions (burns serverless bandwidth/timeouts). |
| **Supabase Realtime** | 200 concurrent connections, 2M messages/month | ~20 rooms × 10 users max concurrently; anchor-sync sends ~2–4 msgs/min (vs 60 msgs/min naive) | Use anchor-timestamp sync, close inactive room channels after `15 min` idle, fallback to HTTP polling |
| **Project Pausing** | Supabase Free pauses after 7 days inactivity | Breaks cold demos | Document keep-alive / upgrade path ($25/mo Pro) before public launch |
| **Serverless Function Payload / Duration** | 4.5 MB request body (Vercel Hobby), 10–60s timeout | **Blocks uploading MP3/FLAC through API routes!** | Use **direct-to-object-storage presigned PUT uploads** with client pre-flight validation + server finalization webhook/endpoint |
| **AI Assistant API** | Variable / requires user key | \$0 when unconfigured | Optional server key + per-user rate limit (`20 msgs/day` free) + rule-based fallback |

---

## 9. Performance Targets (SLOs)

Measured under simulated mid-tier mobile (4× CPU throttle, Fast 4G) and desktop broadband:

| Metric | Target | Measurement Method |
| :--- | :--- | :--- |
| **LCP (Home `/` & Discover)** | ≤ 2.2s (desktop), ≤ 3.0s (mobile) | Lighthouse CI & Playwright Web Vitals |
| **INP (Player controls / nav)** | ≤ 150 ms | Chrome Performance / Web Vitals |
| **CLS (All primary routes)** | ≤ 0.05 | Playwright layout shift observer |
| **Time-to-First-Audio (TTFA)** | ≤ 800 ms warm / ≤ 1.8s cold signed URL | Audio Engine telemetry (`loadstart` → `playing`) |
| **Route Switch Playback Dropout** | 0 ms (zero audio reset across internal `<Link>` nav) | Automated audio continuity E2E test |
| **Search API Latency (p95)** | ≤ 200 ms (typo-tolerant + FTS up to 100K tracks) | Vitest/k6 API benchmark against Postgres GIN + `pg_trgm` |
| **Listening Room Sync Drift** | ≤ 250 ms median, ≤ 750 ms p95 on stable Wi-Fi | Two-tab Playwright simulation with injected latency |
| **Client Bundle Budget (Initial JS)** | ≤ 220 KB gzipped (route-split Visualizer/Atlas/Studio) | `next build` bundle analyzer |
| **Accessibility Score** | ≥ 95 Lighthouse / zero critical axe-core violations | Automated axe-core Playwright pass |
| **Audio Memory Footprint** | ≤ 150 MB active tab after 20 track switches (zero leaked `AudioContext` / `ObjectURL` / `MediaElement` nodes) | Heap snapshot audit |

---

## 10. Non-Goals (Out of Scope for v1.0)

- DRM / Widevine / FairPlay licensing integration.
- Automated ingestion/ripping from external streaming platforms.
- Real-time P2P audio voice chat inside Listening Rooms (text reactions + synced playback only for v1).
- Native iOS/Android app store binaries (installable PWA covers mobile v1).
- Paid billing/subscription charge collection (schema supports `subscriptions` table and entitlement flags cleanly, with Stripe/LemonSqueezy deferred until post-launch approval).
- Sensitive demographic profiling or behavioral ad targeting.
