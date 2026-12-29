import 'package:flutter_test/flutter_test.dart';
import 'package:sonora_android/data/catalog.dart';
import 'package:sonora_android/models/sonora_models.dart';
import 'package:sonora_android/services/download_manager.dart';
import 'package:sonora_android/services/vibe_engine.dart';
import 'package:sonora_android/services/youtube_api_service.dart';

void main() {
  test('formatMs and formatBytes format cleanly', () {
    expect(formatMs(0), '0:00');
    expect(formatMs(34000), '0:34');
    expect(formatMs(125000), '2:05');
    expect(formatBytes(512), '512 B');
    expect(formatBytes(2048), '2 KB');
    expect(formatBytes(3 * 1024 * 1024), '3.0 MB');
  });

  test('inferLanguageTag classifies Bollywood, Hollywood, K-Pop, and all regional languages', () {
    expect(inferLanguageTag('Tu Mil Jaaye', 'Arijit Singh, Sachin-Jigar', 'Bollywood'), 'hindi');
    expect(inferLanguageTag('G.O.A.T.', 'Diljit Dosanjh', 'Punjabi'), 'punjabi');
    expect(inferLanguageTag('Raga of Revenge', 'Anirudh Ravichander', 'Tamil'), 'tamil');
    expect(inferLanguageTag('Guns And Roses', 'S.S. Thaman', 'Telugu'), 'telugu');
    expect(inferLanguageTag('Illuminati', 'Sushin Shyam', 'Malayalam'), 'malayalam');
    expect(inferLanguageTag('Tu Hai Maya', 'Ajay-Atul', 'Marathi'), 'marathi');
    expect(inferLanguageTag('52 Gaj Ka Daman', 'Renuka Panwar', 'Haryanvi'), 'haryanvi');
    expect(inferLanguageTag('Sorry Sorry', 'Pawan Singh', 'Bhojpuri'), 'bhojpuri');
    expect(inferLanguageTag('Seven', 'Jungkook', 'K-Pop'), 'kpop');
    expect(inferLanguageTag('betty', 'HINDIA', 'Folk'), 'english');
    expect(inferLanguageTag('Blinding Lights', 'The Weeknd', 'Pop'), 'english');
  });

  test('VibeEngine builds same-vibe queue matching regional language & Bollywood vibe', () {
    const seed = SonoraTrack(
      id: 'orig-1',
      title: 'Tu Mil Jaaye',
      artist: 'Arijit Singh',
      album: 'KING',
      sourceType: SonoraSourceType.officialPreview,
      coverPath: 'assets/images/sonora_logo.jpg',
      durationMs: 315000,
      genre: 'Bollywood',
      mood: 'Original',
      languageTag: 'hindi',
      energy: 0.55,
      attribution: 'test',
    );
    const pool = [
      seed,
      SonoraTrack(
        id: 'orig-2',
        title: 'Apna Bana Le',
        artist: 'Sachin-Jigar',
        album: 'Bhediya',
        sourceType: SonoraSourceType.officialPreview,
        coverPath: 'assets/images/sonora_logo.jpg',
        durationMs: 261000,
        genre: 'Bollywood',
        mood: 'Original',
        languageTag: 'hindi',
        energy: 0.50,
        attribution: 'test',
      ),
      SonoraTrack(
        id: 'orig-3',
        title: 'Starboy',
        artist: 'The Weeknd',
        album: 'Starboy',
        sourceType: SonoraSourceType.officialPreview,
        coverPath: 'assets/images/sonora_logo.jpg',
        durationMs: 230000,
        genre: 'Pop',
        mood: 'Original',
        languageTag: 'english',
        energy: 0.85,
        attribution: 'test',
      ),
    ];
    final q = VibeEngine.buildSameVibeQueue(seed, pool, const [], const {});
    expect(q.first.id, 'orig-1');
    expect(q[1].id, 'orig-2');
    expect(q[1].reason, contains('Bollywood'));
  });

  test('VibeEngine penalizes skips and boosts full listens', () {
    const history = [
      HistoryEntry(
        trackId: 'skip1',
        trackTitle: 'Skipped',
        artist: 'X',
        genre: 'Pop',
        mood: 'Original',
        languageTag: 'english',
        msPlayed: 4000,
        totalMs: 180000,
        skipped: true,
        playedAt: '2026-12-29T08:00:00.000Z',
      ),
      HistoryEntry(
        trackId: 'ok1',
        trackTitle: 'Loved Bollywood',
        artist: 'Arijit Singh',
        genre: 'Bollywood',
        mood: 'Original',
        languageTag: 'hindi',
        msPlayed: 28000,
        totalMs: 30000,
        skipped: false,
        playedAt: '2026-12-29T08:05:00.000Z',
      ),
    ];
    final profile = VibeEngine.analyze(history, const {}, kStudioTracks);
    expect(profile.topLanguage, 'hindi');
    expect(profile.trackPenalty['skip1']! > 0, isTrue);
  });

  test('VibeEngine preferredLanguages and Taste Mixes work cleanly', () {
    const pool = [
      SonoraTrack(
        id: 't1',
        title: 'Raga of Revenge',
        artist: 'Anirudh',
        album: 'DC',
        sourceType: SonoraSourceType.officialPreview,
        coverPath: 'assets/images/sonora_logo.jpg',
        durationMs: 210000,
        genre: 'Tamil',
        mood: 'Original',
        languageTag: 'tamil',
        energy: 0.72,
        attribution: 'test',
      ),
      SonoraTrack(
        id: 'h1',
        title: 'Apna Bana Le',
        artist: 'Arijit Singh',
        album: 'Bhediya',
        sourceType: SonoraSourceType.officialPreview,
        coverPath: 'assets/images/sonora_logo.jpg',
        durationMs: 240000,
        genre: 'Bollywood',
        mood: 'Original',
        languageTag: 'hindi',
        energy: 0.50,
        attribution: 'test',
      ),
    ];
    final recs = VibeEngine.recommendForUser(pool, const [], const {}, preferredLanguages: {'tamil'});
    expect(recs.first.id, 't1');
    final desi = VibeEngine.buildTasteMix('desi', pool, const {});
    expect(desi.any((t) => t.id == 'h1'), isTrue);
  });

  test('YouTubeApiService rejects short keys and YouTubeLookupResult retains fallback candidates', () async {
    final svc = YouTubeApiService();
    final err = await svc.validateKey('short');
    expect(err, isNotNull);
    const res = YouTubeLookupResult(
      videoId: 'abc12345678',
      candidateVideoIds: ['abc12345678', 'xyz98765432'],
      channelTitle: 'T-Series',
      durationMs: 240000,
    );
    expect(res.candidateVideoIds.length, 2);
    expect(res.candidateVideoIds.first, res.videoId);
  });
}
