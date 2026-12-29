# SONORA — *Your Music. Your Universe.*

Next-generation hybrid music streaming, spatial discovery, social listening, and personal music creation ecosystem — powered by an original **Celestial Editorial Acoustics** design language (Obsidian Black, Warm Ivory, Muted Crimson, Deep Aurora Teal).

## Highlights

- **Hybrid Official Playback Engine** (single persistent instance across all routes):
  - **Official YouTube Player (`YouTubeIframeAdapter`)**: Paste any YouTube / YouTube Music link or 11-char Video ID (works zero-key via official `oEmbed`), or configure `YOUTUBE_API_KEY` server-side for live YouTube Data API v3 music search inside a ToS-compliant visible obsidian viewport. Zero scraping, zero manual uploads needed.
  - **Studio Direct Audio (`DirectAudioAdapter`)**: Dual HTML5 `<audio>` decks + Web Audio API graph with **10-band EQ**, presets, **stereo balance**, **volume normalization (`-14 LUFS`)**, **equal-power crossfade**, **A–B repeat**, **sleep timer**, **Media Session API**, and real **FFT Canvas2D visualizer**. Ships with **6 original synthesized stereo compositions** and custom editorial cover artwork.
- **Original Product Concepts**:
  - **Soundscape Home (`/`)** — time-of-day editorial hero, instant YouTube stream loader, resume capsule, explainable listening arcs.
  - **Orbit Player (`O`)** — circular celestial scrub ring enveloping vinyl artwork.
  - **Listening Space (`F`)** — full-screen reactive acoustic canvas or expanded official YouTube frame + synced lyrics.
  - **Discovery Atlas (`/discovery-atlas`)** — interactive 2D valence–energy **Mood Navigator** and **Genre Constellation**.
  - **Sound DNA & Journey Timeline (`/sound-dna`)** — radial harmonic identity derived strictly from music habits (zero sensitive demographics), Pause Tracking & Reset controls.
  - **Sonic Collections (`/collections`, `/collection/:id`)** — chaptered memory/season/story capsules.
  - **Listening Rooms (`/rooms`, `/room/:id`)** — real-time anchor-timestamp synchronized playback, collaborative DJ mode, live emoji reactions.
  - **Creative Studio (`/studio`)** — Smart Playlist Rule builder, Cover Art Studio, JSON Data Export.
  - **Music Journal (`/journal`)**, **Radio (`/radio`)**, **My Universe (`/library`, `/liked`, `/history`)**, **Settings (`/settings`)**, and **Control Center (`/admin`)**.
- **Grounded AI / Rule-Based Music Assistant** (`POST /api/assistant`): Returns only real tracks from the live catalog — zero hallucinated songs. Works deterministically with no API key configured.
- **PWA Support**: Web manifest, orbital brand SVG icon, and service worker (caches app shell while bypassing API/audio/YouTube traffic).

## Architecture & Phase 0 Docs

Full technical documentation lives in [`/docs`](./docs):
- `PRODUCT_SPEC.md` · `ARCHITECTURE.md` · `DATABASE_SCHEMA.md` · `API_SPEC.md`
- `DESIGN_SYSTEM.md` · `SECURITY.md` · `ROADMAP.md` · `TESTING.md`

## Local Development

```bash
npm install   # or bun install
cp .env.example .env.local  # optional: add YOUTUBE_API_KEY
npm run build
npm start     # serves http://localhost:8080
```

Run tests & static checks:

```bash
npm run typecheck
npm run check:server
npm run test:unit
```

## Security & Licensing

- Firestore security rules (`firestore.rules`) scored **4/5** on independent audit (zero critical/major/moderate findings).
- Zero YouTube scraping, zero stream extraction, zero offline caching of YouTube streams.
- Prototype security rules and generated assets should be reviewed before broad public launch.
