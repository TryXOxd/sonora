# SONORA — Testing & Verification Strategy (`TESTING.md`)

> **Verification Mandate:** Never claim a test, UI check, audio behavior, or security control passed without actually executing it and inspecting real outputs, screenshots, logs, and HTTP responses.

---

## 1. Test Pyramid & Tooling

| Layer | Tooling | Scope | Target Runtime |
| :--- | :--- | :--- | :--- |
| **Static & Type Safety** | `tsc --noEmit`, ESLint, `next build`, secret-leak grep, `npm audit` | Type strictness, dead imports, bundle size, no leaked secrets | < 45s |
| **Unit Tests** | **Vitest** | Audio state machine, queue/shuffle/repeat, equal-power crossfade math, LRC parser, NL search intent parser, discovery scoring + diversity cap, Sound DNA analyzer, room anchor drift math, Zod validators, magic-byte file checker | < 15s |
| **Integration Tests** | **Vitest + Local Postgres/Supabase** | Every API route handler, **RLS isolation matrix**, rights gate triggers (`publish_track_tx`), signed URL expiry/revocation, smart playlist rule evaluator, AI assistant post-validator (no hallucinated IDs), upload finalize validation, account deletion cascade | < 60s |
| **E2E Browser Tests** | **Playwright** (Desktop `1440×900`, Tablet `768×1024`, Mobile `390×844`) + `@axe-core/playwright` | Auth flows, navigation continuity, real audio playback, Orbit Player, Listening Space, search, playlists, collections, Listening Room 2-tab sync, Admin CRUD/publish/revoke, PWA offline fallback, visual screenshots, console/network zero-error checks | < 3 min |

---

## 2. Feature Verification Matrix

| Area | Automated Verification Scenarios |
| :--- | :--- |
| **Auth & Permissions** | Register, email validation errors, login, logout, session reload persistence, protected route redirect (`/library`, `/settings`, `/admin`), Google OAuth capability badge when unset, listener denied `403` on `/api/admin/*`, user cannot modify `profiles.role`. |
| **Catalog & Rights Gate** | Track pagination/filter combos; publishing track without verified `track_licenses` fails at DB trigger; revoked/expired license returns `403` on `/api/audio/[id]/stream`; `allow_offline_download=false` blocks `/offline-grant`; `allow_public_room=false` blocks room queueing; CC-BY attribution renders visibly. |
| **Global Audio Engine** | Load/play/pause (no autoplay on boot), seek forward/back/edge, prev/next across queue bounds, shuffle determinism + no instant repeat, repeat `off/all/one`, drag queue reorder preserving playing track, speed/volume/mute, crossfade ramp without peak clipping or double audio, A-B loop precision, URL-expiry auto-refresh + `MEDIA_ERR_NETWORK` retry backoff, zero unmount/dropout across 8 route transitions, Media Session handlers wired, single `<audio>` instance pair confirmed. |
| **Search & Discovery** | Exact title/artist/album, typo tolerance (`"nocturn"` → `"Nocturne"`), NL query parsing (`"rainy night under 4 min"`), unauthorized lyrics excluded from search hits, diversity cap prevents >1 same artist in 6 tracks, explainability reason strings match actual scoring factors. |
| **Sound DNA & AI Assistant** | Sound DNA updates after logged playback; respects `pause_listening_history`; Reset clears profile cleanly; AI returns **only** existing catalog IDs under adversarial prompt (`"add Shape of You by Ed Sheeran"` → refuses/explains not in catalog instead of fabricating); rule-based fallback works cleanly with empty `AI_API_KEY`. |
| **Playlists, Collections & Studio** | Create/edit/delete playlist, fractional-index reorder persistence across refresh, collaborator access vs non-collaborator denial, Smart Playlist rules evaluate accurately, Sonic Collection mixed chapter/track/album/note rendering, Cover Art Studio saves deterministic recipe, Music Journal attaches timestamp, Data Export downloads valid JSON. |
| **Listening Rooms** | Create/join/leave room, **two-context Playwright sync test** verifying play/pause/seek/track advance propagate inside `≤ 750ms` p95, stale `expectedVersion` returns `409 STALE_SYNC_VERSION`, non-host rejected in `host_only` mode, reconnect resyncs position cleanly, reaction rate limit enforces `429`. |
| **Admin & File Uploads** | Admin KPI live counts, presigned upload init rejects >150 MB & bad extensions, finalize rejects disguised HTML/SVG renamed `.mp3`/`.png`, publish/unpublish/revoke flows write immutable `admin_audit_logs`, `UPDATE`/`DELETE` on audit logs fails at DB layer, moderation report resolves and optionally suspends content. |
| **PWA & Responsive UI** | Manifest valid & installable criteria met, service worker caches app shell & never caches `/api/admin/*` or `/api/audio/*/stream`, offline route renders cleanly, zero horizontal overflow at `375px`, `390px`, `768px`, `1280px`, `1440px`, touch targets `≥ 44px`, safe-area padding clears bottom capsule. |

---

## 3. Four Mandatory Pre-Launch Audit Gates

Built directly into Wave 7 before declaring SONORA production-ready:

### Gate A — World-Class Product Designer Review
- Capture full-page + viewport screenshots across desktop (`1440×900`) and mobile (`390×844`) for every major route (`/`, `/discover`, `/discovery-atlas`, `/search`, `/track/[id]`, `/collection/[id]`, `/sound-dna`, `/rooms`, `/visualizer`, `/studio`, `/admin`).
- Inspect: originality vs mainstream clones, serif/sans/mono typographic pairing, artwork aspect ratios & obsidian aura blending, negative space rhythm, Mini Capsule vs Orbit Player transition polish, mobile dock overlap, and all Loading/Empty/Error states.

### Gate B — Complete Functional Completeness Audit
- Scripted + interactive crawl clicking **every** visible button, tab, link, form submit, filter chip, kebab menu, and modal action across all 23 routes.
- Output a punch-list categorizing any dead button, broken link (`404`/500), mock data leak, console error, failed network request (`>= 400` unexpected), or React hydration warning — fix all before sign-off.

### Gate C — Dedicated Global Audio Engine Stress Audit
- Execute isolated Playwright + unit stress suite specifically testing:
  1. Rapid play/pause/skip spam (20 clicks in 2 seconds) → zero orphan audio or desynced UI state.
  2. Seeking to `0%`, `50%`, `99.9%` during crossfade ramp.
  3. Switching tracks during network offline → smooth recovery on reconnect.
  4. Route changes (`/ → /search → /discovery-atlas → /sound-dna → /rooms → /settings`) verifying `audio.currentTime` advances monotonically with zero pause/reload.
  5. Shuffle toggle mid-queue + removing currently playing item or next item.
  6. Expired signed URL simulation (`403` mid-track) → seamless transparent refresh once.
  7. Native fallback mode when CORS header removed (`crossOrigin` error) → audio still plays, EQ/visualizer display honest fallback banner.
  8. Media Session metadata & action handlers verified on `navigator.mediaSession`.

### Gate D — Independent QA & Security Audit
- Red-team checklist across frontend, backend, DB RLS, auth/session cookies, upload polyglots, XSS Markdown/lyrics injection, CSRF origin checks, rate limits, copyright/license enforcement, WCAG 2.1 AA contrast & keyboard traps (`axe-core`), and Lighthouse Perf/SEO/A11y/PWA scores.
- Produce a **Prioritized Bug Report** (`P0 Critical`, `P1 High`, `P2 Medium`, `P3 Low`).
- **Release Blocker Rule:** Zero open `P0` or `P1` defects allowed at launch.

---

## 4. Test Execution Conventions

- CI / local full suite command (once scaffolded in Wave 1+):
  - `npm run typecheck`
  - `npm run lint`
  - `npm run test:unit`
  - `npm run test:integration`
  - `npm run test:e2e`
  - `npm run build`
- Every bug fix gets a regression test failing before the fix and passing after.
- Test artifacts (Playwright traces, failure screenshots, Lighthouse JSON) written to `/test-results/` (gitignored).
