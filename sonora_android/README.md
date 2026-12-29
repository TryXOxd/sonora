# SONORA for Android (`v2.0.0`)

**Your Music. Your Universe.** — Native Flutter Android hybrid music streaming & discovery app.

## Install on Android (APK)
Download `SONORA-v2.0.0-android.apk` from the [GitHub Releases](https://github.com/TryXOxd/sonora/releases/tag/v2.0.0-android) page and open it on your Android phone (enable *Install unknown apps* if prompted).

## Key Features
- **Zero-Upload Official YouTube Playback**: Paste any YouTube / YouTube Music song URL or 11-character ID to stream legally via the official visible YouTube IFrame Player (zero API key required for link loading; zero scraping or hidden audio extraction). Optional keyword search connects to the SONORA Cloud Run backend when `YOUTUBE_API_KEY` is configured server-side.
- **Offline Bundled Studio Masters**: 6 original stereo WAV compositions bundled inside the app with custom artwork.
- **Soundscape Home & Sonic Collections**: Editorial dark obsidian/warm ivory/muted crimson design, time-of-day hero, story-driven collections, and explainable recommendations.
- **Discovery Atlas**: Daily Mix / Hidden Gems / Deep Discovery modes, interactive 2D Valence–Energy Mood Plane, and Genre Constellation star map.
- **Smart Search**: Typo-tolerant bilingual (English + Hinglish like `baarish`, `raat`, `subah`, `shaanti`) search across your on-device library.
- **Orbit Player**: Custom ring progress visual, synchronized tap-to-seek lyrics (when licensed/bundled), reorderable queue, A–B repeat, sleep timer, playback speed, and grounded Music Assistant (API + offline rule fallback).
- **My Universe & Sound DNA**: Persisted on-device playlists, likes, listening history, timestamp bookmarks, Music Journal, 6-axis Harmonic Radar chart, pause tracking, and DNA reset.

## Honest Capability Notes
- Signed with the debug keystore for direct sideloading (not Play Store signed).
- Official YouTube IFrame playback uses adaptive bitrate directly from YouTube CDN (no offline download, no EQ/LUFS/FFT visualizer, no lossless FLAC claim).
- The YouTube video viewport stays visible (`>= 204dp` tall) while playing and pauses automatically if collapsed, respecting YouTube ToS.

## Build from Source
```bash
cd sonora_android
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
Output: `build/app/outputs/flutter-apk/app-release.apk`.
