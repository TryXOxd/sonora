import 'package:flutter_test/flutter_test.dart';
import 'package:sonora_android/data/catalog.dart';
import 'package:sonora_android/models/sonora_models.dart';
import 'package:sonora_android/services/download_manager.dart';
import 'package:sonora_android/services/vibe_engine.dart';

void main() {
  test('extractYouTubeId parses watch, youtu.be, music, shorts, and bare IDs', () {
    expect(extractYouTubeId('dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
    expect(extractYouTubeId('https://www.youtube.com/watch?v=dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
    expect(extractYouTubeId('https://music.youtube.com/watch?v=dQw4w9WgXcQ&list=RD'), 'dQw4w9WgXcQ');
    expect(extractYouTubeId('https://youtu.be/dQw4w9WgXcQ?t=12'), 'dQw4w9WgXcQ');
    expect(extractYouTubeId('https://www.youtube.com/shorts/dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
    expect(extractYouTubeId('https://example.com/watch?v=dQw4w9WgXcQ'), isNull);
    expect(extractYouTubeId('not a url'), isNull);
  });

  test('formatMs and formatBytes format cleanly', () {
    expect(formatMs(0), '0:00');
    expect(formatMs(34000), '0:34');
    expect(formatMs(125000), '2:05');
    expect(formatBytes(512), '512 B');
    expect(formatBytes(2048), '2 KB');
    expect(formatBytes(3 * 1024 * 1024), '3.0 MB');
  });

  test('inferLanguageTag separates Bollywood/Hindi, Punjabi, Chill, English and excludes Hindia', () {
    expect(inferLanguageTag('Tum Hi Ho', 'Arijit Singh', 'Pop'), 'hindi');
    expect(inferLanguageTag('Bollywood Remix', 'DJ Test', 'Electronic'), 'hindi');
    expect(inferLanguageTag('betty', 'HINDIA', 'Folk'), 'english');
    expect(inferLanguageTag('Punjabi Club Mix', 'Diljit', 'World'), 'punjabi');
    expect(inferLanguageTag('Night Study Beats', 'Lofi Room', 'Ambient'), 'chill');
    expect(inferLanguageTag('Golden Skin', 'Sasha', 'Electronic'), 'english');
  });

  test('VibeEngine builds same-vibe queue keeping seed first and matching language', () {
    final seed = const SonoraTrack(
      id: 'h1',
      title: 'Shayad Cover',
      artist: 'Artist A',
      album: 'Hindi',
      sourceType: SonoraSourceType.audiusStream,
      coverPath: 'assets/images/nocturne_hero.jpg',
      durationMs: 180000,
      genre: 'Pop',
      mood: 'Warm',
      languageTag: 'hindi',
      energy: 0.48,
      attribution: 'test',
    );
    final hindi2 = seed.copyWith().copyWith();
    final pool = [
      seed,
      const SonoraTrack(
        id: 'h2',
        title: 'Bollywood Lofi',
        artist: 'Artist B',
        album: 'Hindi',
        sourceType: SonoraSourceType.audiusStream,
        coverPath: 'assets/images/nocturne_hero.jpg',
        durationMs: 180000,
        genre: 'Pop',
        mood: 'Calm',
        languageTag: 'hindi',
        energy: 0.45,
        attribution: 'test',
      ),
      const SonoraTrack(
        id: 'e1',
        title: 'Hard Dubstep',
        artist: 'Artist C',
        album: 'EN',
        sourceType: SonoraSourceType.audiusStream,
        coverPath: 'assets/images/nocturne_hero.jpg',
        durationMs: 180000,
        genre: 'Dubstep',
        mood: 'Energetic',
        languageTag: 'english',
        energy: 0.90,
        attribution: 'test',
      ),
    ];
    expect(hindi2.id, 'h1');
    final q = VibeEngine.buildSameVibeQueue(seed, pool, const [], const {});
    expect(q.first.id, 'h1');
    expect(q[1].id, 'h2');
    expect(q[1].reason, contains('Hindi'));
  });

  test('VibeEngine penalizes quick skips and boosts completed likes', () {
    final history = [
      const HistoryEntry(
        trackId: 't-skip',
        trackTitle: 'Skip Song',
        artist: 'X',
        genre: 'Dubstep',
        mood: 'Energetic',
        languageTag: 'english',
        msPlayed: 8000,
        totalMs: 200000,
        skipped: true,
        playedAt: '2026-12-29T07:00:00.000Z',
      ),
      const HistoryEntry(
        trackId: 't-full',
        trackTitle: 'Full Hindi Song',
        artist: 'Arijit',
        genre: 'Pop',
        mood: 'Warm',
        languageTag: 'hindi',
        msPlayed: 190000,
        totalMs: 200000,
        skipped: false,
        playedAt: '2026-12-29T07:10:00.000Z',
      ),
    ];
    final profile = VibeEngine.analyze(history, const {}, kStudioTracks);
    expect(profile.topLanguage, 'hindi');
    expect(profile.trackPenalty['t-skip']! > 0, isTrue);
  });

  test('searchCatalogFuzzy supports Hindi/English moods and typo tolerance', () {
    final rainHits = searchCatalogFuzzy(kStudioTracks, 'baarish');
    expect(rainHits.first.id, 'rain-on-old-glass');
    final typoHits = searchCatalogFuzzy(kStudioTracks, 'nocturn');
    expect(typoHits.any((t) => t.id == 'nocturne-in-obsidian'), isTrue);
  });
}
