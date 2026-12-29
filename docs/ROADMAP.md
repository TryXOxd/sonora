# SONORA — Release Roadmap (`ROADMAP.md`)

> **Execution Strategy:** Incremental vertical slices with strict verification gates after every wave. Zero giant unreviewable code dumps. Every shipped screen connects to real PostgreSQL state, real auth, and real audio.

---

## Wave Breakdown

```mermaid
flowchart LR
    W0["Wave 0: Architecture & Specs (NOW)"] --> W1["Wave 1: Foundation, DB, Auth & Rights-Cleared Seed"]
    W1 --> W2["Wave 2: Global Audio Engine & Core Playback Shell"]
    W2 --> W3["Wave 3: Catalog, Smart Search & Discovery Engine"]
    W3 --> W4["Wave 4: Sound DNA, Listening Space, Lyrics & AI Assistant"]
    W4 --> W5["Wave 5: Sonic Collections, Social & Listening Rooms"]
    W5 --> W6["Wave 6: Creative Studio & Admin Control Center"]
    W6 --> W7["Wave 7: PWA, Perf & Four Dedicated Audit Gates"]
```

---

### Wave 0 — Product Research & Architecture *(Current Phase — Awaiting Approval)*
- Deliverables: All 8 `/docs/*.md` specifications (`PRODUCT_SPEC`, `ARCHITECTURE`, `DATABASE_SCHEMA`, `API_SPEC`, `DESIGN_SYSTEM`, `SECURITY`, `ROADMAP`, `TESTING`).
- **Exit Gate:** Stakeholder approves stack (Supabase vs all-GCP Cloud SQL), audio storage option (Supabase Storage vs Cloudflare R2), and Wave 1 scope.

### Wave 1 — Foundation, Database, Auth & Verified Seed Catalog
- Next.js 15 App Router + TypeScript strict + Tailwind v4 + design token CSS (`DESIGN_SYSTEM.md`).
- Original SONORA SVG marks, Glass Rail + Mobile Dock shell, Loading/Empty/Error UI primitives, `Cmd+K` shell.
- Numbered Supabase SQL migrations (`0001`–`0008`) for all 33+ tables, triggers (`trg_require_verified_license`, `search_tsv`, `updated_at`), indexes, transactional RPCs, and RLS policies.
- Real Auth (`/login`, `/signup`, `/auth/callback`, Email + Google OAuth capability detection, `/settings` basics).
- **Verified Audio Seed Script:** Real playable, rights-cleared **original synthesized Web-rendered / CC0 studio-grade tracks** stored in the configured storage adapter with full `audio_assets`, `track_licenses`, `artists`, `albums`, `genres`, `moods`, `track_credits`, and synced LRC `lyrics` (zero broken placeholder URLs).
- **Exit Gate:** Migrations apply cleanly from scratch; RLS isolation test passes; signup/login/logout persist across reload.

### Wave 2 — Global Audio Engine & Core Playback Views
- Singleton Dual-Deck HTML5 + Web Audio engine (`src/lib/audio/`): Play/pause, prev/next, seek, shuffle, repeat (`off/all/one`), queue + drag reorder, volume, speed (`0.5×–2×`), equal-power crossfade, gapless prebuffer, LUFS normalization, CORS auto-fallback, URL-expiry silent recovery, `MediaSession`, keyboard map, persistent resume snapshot.
- UI surfaces: **Mini Capsule**, **Orbit Player** (radial progress + A-B loop arc + bookmark pins), **Queue Panel**, and persistent zero-dropout navigation layout.
- Routes live: `/` (**Soundscape Home**), `/artist/[id]`, `/album/[id]`, `/track/[id]`, `/library`, `/liked`, `/history`.
- **Exit Gate:** Audio plays continuously across 8+ route navigations with 0 ms reload dropout; unit tests cover queue/shuffle/repeat/recovery state machine.

### Wave 3 — Catalog Filtering, Smart Search & Discovery Engine
- Full catalog pagination & multi-facet filters (genre, mood, language, BPM, energy, valence, hidden gems).
- `/search`: Weighted FTS + `pg_trgm` typo tolerance + natural-language filter parser + authorized lyrics search + live suggestions.
- `/discover`: Daily Mixes, Trending, Hidden Gems, Deep Discovery, Time Capsule, explainable `Why` pills, diversity cap enforcement.
- `/discovery-atlas`: Interactive **Mood Navigator** (2D plane), **Genre Constellation** (graph), and **Artist Universe** (orbits) with accessible table fallbacks.
- `/radio`: Context & Personal Radio builder backed by dynamic anti-repeat queue.
- **Exit Gate:** Search p95 ≤ 200ms; typo queries match expected tracks; explainability breakdown renders on recommendations.

### Wave 4 — Sound DNA, Advanced Listening & Grounded AI Assistant
- `/sound-dna`: Harmonic radial chart, archetype synthesis (strictly music metrics!), genre/mood distribution, taste evolution, Pause Tracking & Reset DNA controls.
- `/journey`: Continuous chronological **Music Journey Timeline**.
- `/visualizer`: Full-screen **Listening Space** (reactive Canvas2D aurora/spectrum, synced LRC lyrics with tap-to-seek + rights-gated translation, A-B loop, 10-band EQ + presets, stereo pan, listening/sleep timer, quick bookmark/annotation).
- `/api/assistant`: Provider-agnostic LLM adapter + deterministic rule-based fallback, live DB-grounded playlist creation, zero hallucinated songs, honest mode badge (`AI` vs `Rule Engine`).
- **Exit Gate:** Turning off `AI_API_KEY` keeps assistant fully functional via rule-based mode; EQ/visualizer fallback cleanly when CORS unavailable; sleep timer pauses smoothly.

### Wave 5 — Sonic Collections, Social Listening & Rooms
- `/collection/[id]` & editor: Editorial spreads mixing tracks, albums, chapters, Markdown notes, seasons/themes, visibility & sharing.
- `/playlist/[id]`: Public/private/collaborative playlists, fractional-index drag reorder, collaborator invites.
- `/profile/[username]`: Follows, activity feed, taste compatibility score, notifications center, playlist challenges.
- `/rooms` & `/room/[id]`: Real-time anchor-timestamp Listening Rooms (clock offset sync, soft rate nudge drift correction, reconnection recovery, HTTP polling fallback, `allow_public_room` enforcement, emoji reactions, moderation/reporting).
- **Exit Gate:** Two concurrent browser tabs stay within ≤ 250ms–750ms sync across play/pause/seek/track advance; non-host blocked (`403`) from hijacking `host_only` rooms.

### Wave 6 — Creative Music Studio & Protected Admin Control Center
- `/studio`: Modular functional tools — **Playlist Architect**, **Setlist Builder** (BPM/key transition cues), **Visualizer Studio** (theme/sensitivity presets), **Cover Art Studio** (deterministic procedural Obsidian/Aurora SVG/PNG cover generator saved to DB), **Smart Playlist Rules** (rule editor + live SQL evaluator), **Personal Radio Builder**, **Music Data Export** (JSON).
- `/journal`: Functional Music Journal attached to tracks/timestamps/moods.
- `/admin`: Complete RBAC-protected console — Overview KPIs, Direct Presigned Upload pipeline with progress & magic-byte validation, Artists/Albums/Genres/Moods CRUD, **License Records & Publish Gate**, User management, Reports/Moderation (including one-click DMCA revoke), Storage metrics, Platform Config, immutable **Audit Logs**.
- **Exit Gate:** Non-admin receives `403` on every `/api/admin/*` route; unverified-license track cannot publish; upload rejects spoofed `.mp3` executables.

### Wave 7 — PWA, Performance, Hardening & Pre-Launch Audits
- Installable PWA manifest, maskable icons, Service Worker shell caching, offline fallback page, rights-gated offline download flow (`allow_offline_download`).
- Bundle optimization, lazy-loading Atlas/Visualizer/Studio, image optimization, Web Vitals check.
- **Four Mandatory Pre-Launch Audit Passes** *(detailed in [TESTING.md](./TESTING.md))*:
  1. **World-Class Product Designer Review** — screen-by-screen visual originality, typography, artwork, spatial rhythm, desktop & mobile screenshot audit.
  2. **Complete Functional Completeness Audit** — crawl every button, route, modal, form, and API link; eliminate every dead control or mock interaction.
  3. **Dedicated Global Audio Engine Stress Audit** — exhaustive playback, seeking, queue, shuffle, repeat, crossfade, route continuity, Media Session, expired URL, and network-drop recovery pass.
  4. **Independent QA & Security Audit** — full RLS/RBAC/XSS/CSRF/upload/rights/a11y/perf review with prioritized bug report; fix **100% of Critical and High** issues before sign-off.
- Final deployment runbook, `.env.example`, and backup/migration verification.

---

## v1.1+ Post-Launch Backlog (Explicitly Deferred)
- Real payment processing (`subscriptions` checkout via Stripe / LemonSqueezy).
- Native FFmpeg transcoder container for automatic HLS/DASH + multi-tier Opus encoding.
- Audio waveform pre-computation queue worker.
- Admin mandatory TOTP MFA (`aal2`) enforcement UI.
- Collaborative live playlist editing presence cursors.
- Public Artist Submission Portal (self-serve onboarding with rights verification queue).
