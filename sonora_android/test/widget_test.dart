import 'package:flutter_test/flutter_test.dart';
import 'package:sonora_android/data/catalog.dart';
import 'package:sonora_android/models/sonora_models.dart';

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

  test('formatMs formats durations as m:ss', () {
    expect(formatMs(0), '0:00');
    expect(formatMs(-500), '0:00');
    expect(formatMs(34000), '0:34');
    expect(formatMs(125000), '2:05');
  });

  test('searchCatalogFuzzy supports Hindi/English moods and typo tolerance', () {
    final rainHits = searchCatalogFuzzy(kStudioTracks, 'baarish');
    expect(rainHits.isNotEmpty, isTrue);
    expect(rainHits.first.id, 'rain-on-old-glass');

    final typoHits = searchCatalogFuzzy(kStudioTracks, 'nocturn');
    expect(typoHits.any((t) => t.id == 'nocturne-in-obsidian'), isTrue);
  });

  test('rankRecommendations diversifies artists and explains picks', () {
    final ranked = rankRecommendations(kStudioTracks, const [], {'rain-on-old-glass'});
    expect(ranked.length, kStudioTracks.length);
    expect(ranked.first.reason, isNotNull);
    expect(ranked.any((t) => t.reason == 'From your liked constellation'), isTrue);
  });

  test('computeSoundDna handles empty and populated listening history', () {
    final emptyDna = computeSoundDna(const [], kStudioTracks);
    expect(emptyDna.archetype, 'Fresh Orbit');
    expect(emptyDna.totalPlays, 0);

    final history = [
      const HistoryEntry(
        trackId: 'nocturne-in-obsidian',
        trackTitle: 'Nocturne in Obsidian',
        artist: 'SONORA Acoustic Ensemble',
        genre: 'Ambient',
        mood: 'Nocturnal',
        msPlayed: 30000,
        playedAt: '2026-12-28T23:30:00.000Z',
      ),
    ];
    final populated = computeSoundDna(history, kStudioTracks);
    expect(populated.totalPlays, 1);
    expect(populated.topGenres.first.key, 'Ambient');
  });
}
