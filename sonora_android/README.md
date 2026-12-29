# SONORA for Android (`v2.2.0`)

Frosted-glass native Flutter Android music streaming, smart same-vibe radio & legal offline download app.

## Download APK
Download `SONORA-v2.2.0-android.apk` from [GitHub Releases](https://github.com/TryXOxd/sonora/releases/tag/v2.2.0-android) (Android 7.0+ / API 24–36).

## What's New (`v2.2.0`)
- **Frosted Glass Design & Animations**: Live ambient aurora backdrop, blurred floating 4-tab pill bar & mini player, full-bleed blurred artwork Now Playing sheet with spinning orbital halo, bouncy tap feedback, and dancing equalizer bars.
- **120–160 Hz High-Refresh Unlock**: Native Kotlin `preferredDisplayModeId` unlock up to 165 Hz + dedicated `positionMsNotifier` to eliminate unnecessary full-tree rebuilds.
- **Clean 4 Tabs**: **Home**, **Search**, **Library**, **Settings** (old Sound DNA & Mood Plane screens removed).
- **Bollywood / Hindi & English Recommendations**: Dedicated live carousels (`Made for Your Vibe`, `Trending Bollywood & Hindi`, `Trending English & Global`, `Punjabi & Desi Hits`, `Chill & Late Night`, `Free Offline Downloads`).
- **Smart Same-Vibe Auto Queue**: Playing any song automatically generates a randomized Up Next queue matching language, genre, energy & silent play/skip/like habits.
- **Offline Download Manager**: Downloads artist-authorized ungated Audius tracks into app storage with live progress bars, cancel, delete, and offline playback (`Library → Downloads`).
- **Share → SONORA (Official YouTube Player)**, **Local Phone Music**, **Background Lock-Screen Controls**, **5-Band Hardware EQ**, and **JSON Backup/Restore**.

## Honest Notes
- Debug-signed for direct sideloading (not Play Store signed).
- Strictly legal downloads only: ungated artist-authorized Audius tracks and built-in studio masters (no YouTube ripping or 403 bypass).

## Build from Source
```bash
cd sonora_android
flutter pub get && flutter analyze && flutter test && flutter build apk --release
```
