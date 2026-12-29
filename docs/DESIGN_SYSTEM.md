# SONORA — Design System & Brand Direction (`DESIGN_SYSTEM.md`)

> **Brand:** SONORA  
> **Tagline:** YOUR MUSIC. YOUR UNIVERSE.  
> **Aesthetic:** *Celestial Editorial Acoustics* — calm, nocturnal, tactile, intelligent.

---

## 1. Visual Philosophy (Anti-Clone Manifesto)

Mainstream streaming apps converge on identical dark-gray sidebars, bright-green or bright-red rounded buttons, and endless rows of cramped square cards. **SONORA rejects that grammar completely:**

- **No saturated neon green/red chrome.** Brand energy comes from *Obsidian depth*, *Warm Ivory typography*, restrained *Muted Crimson* focal anchors, *Electric Violet* sonic intelligence, and slow-breathing *Aurora* light derived from active artwork.
- **No fixed sidebar clutter.** Desktop navigation uses a serene floating **Glass Rail** (icon + subtle micro-label on hover/expand, `68px` collapsed) paired with generous asymmetric editorial canvas space. Mobile uses a minimal **4+1 Floating Dock** anchored cleanly above safe-area insets.
- **Editorial print meets observatory hardware.** Generous line heights, asymmetrical grids, fine hairline rules (`1px` at `8%` ivory opacity), tabular technical readouts (`BPM`, `LUFS`, `24-bit / 48 kHz`), and tactile circular orbital controls inspired by precision analog turntables and astronomical charts.
- **Controlled motion.** Every animation obeys physics (spring-damped or smooth cubic deceleration), runs strictly on `transform` and `opacity` for 60 fps, and respects `prefers-reduced-motion: reduce`.

---

## 2. Color Tokens (CSS Custom Properties)

All text-surface pairings are validated for **WCAG 2.1 AA** (≥ 4.5:1 normal text, ≥ 3.0:1 large display/UI icons).

### Core Neutrals (Obsidian & Warm Ivory)
| Token | Hex | Role | Contrast on `--bg-void` |
| :--- | :--- | :--- | :--- |
| `--bg-void` | `#07070A` | Primary application canvas (Obsidian Black) | — |
| `--bg-abyss` | `#0D0D13` | Elevated shell, drawer wells, quiet cards | — |
| `--bg-surface` | `#14141D` | Interactive cards, panels, modals | — |
| `--bg-surface-hover` | `#1C1C28` | Hovered rows & subtle active highlights | — |
| `--border-hairline` | `rgba(244, 240, 232, 0.09)` | Delicate dividers, grid hairlines | — |
| `--border-strong` | `rgba(244, 240, 232, 0.18)` | Focus shells, glass rim highlights | — |
| `--text-ivory` | `#F4F0E8` | Primary headlines, titles, active controls (Warm Ivory) | **17.4:1** |
| `--text-sand` | `#B8B1A5` | Secondary copy, artist names, descriptions | **9.3:1** |
| `--text-muted` | `#8E877D` | Captions, timestamps, inactive metadata | **5.4:1** *(AA safe)* |
| `--text-subtle` | `#66605A` | Decorative indices & disabled states only | `3.1:1` *(non-body only)* |

### Signature Accents & Semantic Tokens
| Token | Hex | Role | Usage Rule |
| :--- | :--- | :--- | :--- |
| `--accent-crimson` | `#B23A48` | Muted Crimson — emotional heart, live pulse, play focal state, liked glyph | Max 1 primary crimson anchor per viewport; hover `#C74756` |
| `--accent-crimson-soft` | `rgba(178, 58, 72, 0.16)` | Subtle liked pill & recording badge wash | Background tint only |
| `--accent-violet` | `#7C5CFF` | Electric Violet — Discovery Atlas, Sound DNA, AI assistant, smart rules | Paired with `--text-ivory` on buttons (`>= 4.6:1` with `#6C4DF0` fill) |
| `--accent-violet-text` | `#A792FF` | High-contrast violet text/links on Obsidian | **7.0:1** on `#07070A` |
| `--aurora-teal` | `#2E8A8B` | Ambient aurora secondary stop (subtle background radial washes only) | Max `14%` opacity behind canvas |
| `--aurora-amber` | `#C88A5B` | Time Capsule / warm analog nostalgia highlight | Editorial tags, bookmark pins |
| `--semantic-success` | `#3FA37A` | Verified license, room synced, upload complete | With clear text label (never color alone) |
| `--semantic-warning` | `#D49B4B` | Partial browser support, expiring license, drift warning | Clear banner/badge |
| `--semantic-danger` | `#D95360` | Playback failure, rights revocation, destructive confirm | Clear error text |

### Dynamic Aurora Extraction
When a track plays, an offscreen `<canvas>` (8×8 downsample, throttled once per track load, zero main-thread thrashing) extracts 2 dominant desaturated hues from album artwork, clamps lightness to `18%–38%` and saturation to `≤ 45%`, and blends them at `0.10–0.18` alpha into `--aurora-a` and `--aurora-b`. This keeps Warm Ivory typography readable on every cover art ever uploaded.

---

## 3. Typography System

Using Google Fonts loaded via `next/font/google` (self-hosted at build time for zero CLS and privacy):

| Voice | Family | Weights | Purpose |
| :--- | :--- | :--- | :--- |
| **Display / Editorial** | **Instrument Serif** *(or Cormorant Garamond fallback)* | 400 regular + italic | Hero headlines, Sonic Collection titles, Artist names, Sound DNA archetype titles |
| **UI / Body** | **Plus Jakarta Sans** *(or Inter variable)* | 400, 500, 600 | Navigation, buttons, body copy, search, track lists, settings |
| **Technical / Telemetry** | **JetBrains Mono** | 400, 500 | Timecodes (`03:42`), BPM, key (`Fm`), bitrate, LUFS, version hashes, shortcuts (`Space`) |

### Fluid Type Scale
| Token | Size (`clamp`) | Line Height | Tracking | Sample Usage |
| :--- | :--- | :--- | :--- | :--- |
| `--text-hero` | `clamp(2.75rem, 6vw, 5.5rem)` | `0.98` | `-0.025em` | Soundscape Home title, Collection hero (Display Serif) |
| `--text-h1` | `clamp(2rem, 3.8vw, 3.25rem)` | `1.06` | `-0.02em` | Page headers, Artist/Album detail titles |
| `--text-h2` | `clamp(1.4rem, 2.2vw, 2rem)` | `1.18` | `-0.015em` | Major section headers |
| `--text-h3` | `1.125rem` (`18px`) | `1.3` | `-0.01em` | Card titles, Room headers, modal titles |
| `--text-body` | `0.9375rem` (`15px`) | `1.6` | `0` | Prose, editorial notes, lyrics secondary lines |
| `--text-ui` | `0.875rem` (`14px`) | `1.4` | `0.005em` | Track titles, buttons, nav items |
| `--text-caption` | `0.75rem` (`12px`) | `1.4` | `0.02em` | Artist subtitles, tags, badges |
| `--text-micro` | `0.6875rem` (`11px`) | `1.2` | `0.08em` uppercase | Section kickers, technical spec tags (`LOSSLESS`, `CC-BY`) |

*Rule:* Always apply `font-variant-numeric: tabular-nums` to durations, seek readouts, queue indices, room listener counts, and stats counters so values never jitter horizontally.

---

## 4. Spacing, Layout & Responsive Breakpoints

- **Base unit:** `4px` (`0.25rem`).
- **Spacing scale:** `4, 8, 12, 16, 20, 24, 32, 40, 48, 64, 80, 96, 128` (`--space-1` → `--space-32`).
- **Corner radii:** Hairline editorial containers (`rounded-sm: 6px`), tactile panels (`rounded-md: 12px`), floating capsules (`rounded-xl: 20px`), orbital/avatar/badges (`rounded-full: 9999px`).
- **Max reading width:** `1440px` fluid canvas with `24px–56px` side gutters (`16px` mobile). Editorial notes constrained to `68ch`.
- **Safe clearance for persistent player:** All scrollable pages reserve `padding-bottom: calc(96px + env(safe-area-inset-bottom))` on mobile and `104px` on desktop so no last row, button, or footer link is ever obscured by the Mini Capsule.

### Breakpoints
| Name | Range | Navigation Pattern | Player Presentation | Grid Columns |
| :--- | :--- | :--- | :--- | :--- |
| **Mobile** | `< 640px` | Bottom Floating Glass Dock (Home, Discover, Search, Universe, More drawer) | Compact docked Mini Capsule above dock; swipe/tap opens full-screen Listening Space | 1–2 col |
| **Tablet** | `640px–1023px` | Slim Top Bar + Collapsible Slide Rail | Floating centered Mini Capsule (up to `540px` wide) | 2–3 col |
| **Desktop** | `1024px–1439px` | Left `68px` Floating Glass Rail (expands to `220px` on toggle) | Floating Bottom Capsule + side Queue/Lyrics/AI drawer | Asymmetric 12-col |
| **Wide** | `≥ 1440px` | Expanded Glass Rail + generous observatory margins | Orbit Player expands seamlessly inside viewport without clipping | Asymmetric 12-col |

---

## 5. Elevation, Glass & Surface Hierarchy

SONORA uses **luminance steps + translucent glass refraction + 1px hairline rims** — not heavy muddy drop shadows.

| Layer | Z-Index | Surface Style | Purpose |
| :--- | :--- | :--- | :--- |
| **0 — Ambient Aurora** | `0` | Fixed pointer-events-none radial mesh gradient (`blur(110px)`, `opacity: 0.14`) | Subtle mood atmosphere |
| **1 — Canvas** | `1` | `--bg-void` (`#07070A`) | Scrollable page content |
| **2 — Quiet Cards** | `2` | `--bg-abyss` (`#0D0D13`) + `1px solid --border-hairline` | Collection tiles, track rows, journal entries |
| **3 — Raised Glass** | `20` | `rgba(14, 14, 21, 0.72)` + `backdrop-filter: blur(20px) saturate(135%)` + `--border-strong` | Floating Rail, Header pill, Mini Capsule |
| **4 — Drawers & Orbit** | `40` | `rgba(10, 10, 15, 0.88)` + `backdrop-filter: blur(32px)` + inner top specular highlight | Queue drawer, AI Assistant, Orbit Player |
| **5 — Listening Space** | `60` | Full viewport obsidian + reactive WebGL/Canvas2D audio aurora | Immersive full-screen playback |
| **6 — Dialogs / Toasts** | `80` | Solid `--bg-surface` + high-contrast hairline border + dim scrim `rgba(0,0,0,0.68)` | Command palette (`Cmd+K`), auth modal, confirmations, alerts |

*Performance fallback:* Respect `@media (prefers-reduced-transparency: reduce)` and low-end mobile GPUs by swapping heavy `backdrop-filter` to opaque `rgba(14, 14, 21, 0.96)`.

---

## 6. Motion Principles

- **Easing curves:**
  - *Spatial Settle:* `cubic-bezier(0.22, 1, 0.36, 1)` (`320ms–480ms`) — expanding Orbit Player, drawer slides.
  - *Tactile Micro:* `cubic-bezier(0.2, 0.8, 0.2, 1)` (`140ms–180ms`) — button hover, heart toggle, row focus.
  - *Ambient Drift:* `linear` very slow (`28s–45s`) — subtle aurora shift or vinyl orbital glow only while audio is *actively playing*.
- **Reduced Motion (`prefers-reduced-motion: reduce`):** Instantly disable orbital rotation, aurora drift, waveform bounce, and layout spring overshoot; use clean `120ms` opacity fades only.
- **No scroll-jacking.** Native browser scroll remains crisp at all times.

---

## 7. Seven Signature Design Concepts

1. **SOUNDSCAPE HOME (`/`)**: Opens with a time-aware editorial banner (*"Nocturne Hours · 21:40"*), a single featured sonic story with large serif typography and asymmetrical vinyl-sleeve artwork, a subtle *"Resume your orbit"* capsule if paused state exists, followed by curated listening arcs — never a 6-row grid of identical squares.
2. **ORBIT PLAYER (Global persistent expansion)**: A circular celestial scrub ring enveloping rotating high-res artwork. Around the orbital circumference: an **audio progress arc** (Muted Crimson → Warm Ivory tip), **A-B repeat bracket markers**, **bookmark pin ticks**, and quick radial satellites (EQ preset, Lyrics toggle, Like, Sleep timer, Space expand). On touch devices, drag cleanly anywhere on the ring OR use the accessible linear scrubber right underneath.
3. **DISCOVERY ATLAS (`/discovery-atlas`)**: Interactive spatial canvas combining three views:
   - *Mood Navigator*: 2D valence-energy plane with soft atmospheric clusters (drag crosshair to filter live catalog).
   - *Genre Constellation*: Interactive node-link star map where node radius = catalog depth and lines = shared listener transitions / hybrid tracks.
   - *Artist Universe*: Selected artist at center; collaborators, producers, and sonically adjacent artists orbit along weighted rings.
4. **LISTENING SPACE (`/visualizer` & fullscreen trigger)**: Distraction-free sanctuary with dynamic album aura, gentle Canvas2D particle/spectrum field (no jarring strobe), large centered synchronized lyrics (with tap-to-seek line highlight and optional translation beneath), inline quick bookmark/annotation button, and A-B loop control.
5. **SOUND DNA PROFILE (`/sound-dna`)**: Editorial identity dossier featuring a **custom radial harmonic chart** (energy, warmth, acousticness, curiosity, tempo range, nocturnal tilt), archetype label (*e.g., "Velvet Cartographer"* — explicitly derived from music metrics only), genre ribbons, mood balance bars, taste-evolution dual-timeline, and prominent *Pause Personalization* / *Reset DNA* controls.
6. **SONIC COLLECTIONS (`/collection/[id]`)**: Editorial magazine-spread layout mixing playable tracks, full album cards, date/season stamps, pull-quote memories, Markdown liner notes, custom gradient/geometric covers from the Cover Art Studio, and a smooth single-action *"Play entire story"* control.
7. **MUSIC JOURNEY TIMELINE (`/journey`)**: Vertical chronological spine tracing listening milestones, first-heard discoveries, peak late-night sessions, favorite eras, journal entries, and saved track bookmarks across months.

---

## 8. Iconography & Asset Rules

- **Primary Icon Set:** `lucide-react` customized with uniform **`1.5px` stroke weight**, rounded caps/joins, paired with **6 bespoke SONORA SVG marks** (Brand Wordmark / Orbital Emblem, Orbit Player icon, Sound DNA glyph, Discovery Atlas star, Sonic Collection capsule, Listening Space horizon).
- **Sizes:** `16px` inline metadata, `18px` rows, `20px` nav rail, `24px` primary play controls (`44px × 44px` minimum touch target always!).
- **Artwork Policy:** Original procedural covers generated via Cover Art Studio (`Canvas` / SVG deterministic patterns seeded by album/collection ID with obsidian/aurora palettes), properly licensed CC photography/illustrations, or user-uploaded verified art. Zero scraped artist photos or trademarked logos.

---

## 9. Accessibility Standards

- **Keyboard Map (disabled automatically when focused inside `<input>`, `<textarea>`, `[contenteditable]`):**
  - `Space` — Play / Pause
  - `←` / `→` (`J` / `L`) — Seek `-5s` / `+5s` (`Shift` for `±15s`)
  - `↑` / `↓` — Volume `±5%`
  - `M` — Mute toggle
  - `N` / `P` — Next / Previous track
  - `S` — Shuffle toggle
  - `R` — Cycle Repeat (`off → all → one`)
  - `F` — Toggle Listening Space
  - `O` — Toggle Orbit Player
  - `C` — Toggle Lyrics drawer (`Shift+L` alias)
  - `B` — Drop quick bookmark at current playhead
  - `Cmd/Ctrl + K` — Smart Search / Command Palette
  - `?` — Show keyboard shortcuts cheat sheet
- **Focus Indicators:** Crisp `2px solid #A792FF` outline with `2px` offset (`:focus-visible`). Never `outline: none`.
- **Screen Readers:** `aria-live="polite"` region announcing track transitions, playback errors, queue changes, and room join/sync events. Data visualizations (Sound DNA radar, Genre Constellation) ship with accessible semantic `<table>` / list fallbacks directly underneath or toggled via *"Accessible view"*.
- **Contrast & Flashing:** Visualizer avoids any flashing > 3 Hz (WCAG 2.3.1 photosensitive safety).

---

## 10. Design Review Checklist (Pre-Launch Gate)

Every implemented screen will undergo a dedicated **World-Class Product Designer Review** checking:
1. Originality (zero Spotify/YouTube Music layout echoes).
2. Typographic hierarchy (Serif display + Sans UI + Mono tabular numerals aligned on baseline grid).
3. Artwork & negative space balance (no cramped cards or muddy shadows).
4. Mobile (`375px` & `390px`) & tablet (`768px`) touch targets (`≥ 44px`), safe-area insets, zero horizontal overflow.
5. Complete **Loading** (shaped obsidian shimmer skeletons), **Empty** (poetic guidance + real CTA), **Error** (actionable retry + calm tone), and **Success** states.
