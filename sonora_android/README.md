# SONORA for Android (`v2.1.0`)

**Your Music. Your Universe.** — Native Flutter Android music streaming & discovery app.

## Install on Android (APK)
Download `SONORA-v2.1.0-android.apk` from [GitHub Releases](https://github.com/TryXOxd/sonora/releases/tag/v2.1.0-android) and open it on your Android phone (Android 7.0+ / API 24–36; enable *Install unknown apps* if prompted).

## Highlights (`v2.1.0`)
- **Live Open Music Charts & Search (Audius Official API)**: Stream full-length artist-authorized songs & genre trending charts with zero API key, zero uploads, and zero scraping.
- **Background & Lock-Screen Media Controls**: `just_audio` + `audio_service` + `audio_session` for Audius, phone local files, and studio audio.
- **Real 5-Band Hardware Android Equalizer**: Presets (*Flat*, *Warm*, *Deep Bass*, *Vocal Air*, *Nocturne*) + custom band sliders powered by `AndroidEqualizer`.
- **Dynamic Artwork Gradients & Themes**: Dominant-color full-bleed gradients in Now Playing, 6 accent color presets, Pure AMOLED Black mode, swipe-up mini player, and marquee scrolling titles.
- **Phone Local Music (`My Music`)**: Import MP3 / M4A / FLAC / WAV / OGG files from phone storage via Android scoped storage.
- **Share-to-SONORA (Official YouTube Player)**: Tap **Share → SONORA** in YouTube or YouTube Music to play in the visible official IFrame Player (`>= 204dp` tall; pauses automatically if collapsed).
- **Portable JSON Backup & Restore**: Export/import playlists, likes, bookmarks, and Music Journal via Android share sheet.
- **Discovery Atlas, Smart Search & Sound DNA**: Interactive 2D Valence–Energy Mood Plane, Genre Constellation, English/Hinglish fuzzy search, 6-axis Harmonic Radar, and 6 offline studio masters.

## Honest Notes
- Debug-signed for direct sideloading (not Play Store signed).
- Contains zero unofficial YouTube/JioSaavn scraping, decryption, or pirated download code.
- Hardware EQ and background lock-screen controls apply to Audius, Local, and Studio tracks (YouTube IFrame does not allow DSP or background audio extraction).

## Build from Source
```bash
cd sonora_android
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
Output: `build/app/outputs/flutter-apk/app-release.apk`.
