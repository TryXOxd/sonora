import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/sonora_models.dart';

const List<String> kAudiusGenres = [
  'All',
  'Electronic',
  'Pop',
  'Hip-Hop/Rap',
  'Lo-Fi',
  'Ambient',
  'R&B/Soul',
  'Acoustic',
  'Classical',
  'Soundtrack',
];

/// Official zero-API-key client for Audius open artist-authorized music catalog.
/// No scraping, no ripping, no DRM/encryption bypass — all streams come straight
/// from Audius public `/v1/tracks/{id}/stream` endpoints.
class AudiusService {
  static const _hosts = [
    'https://api.audius.co/v1',
    'https://discoveryprovider.audius.co/v1',
  ];
  static const _appName = 'SONORA';

  Future<List<SonoraTrack>> fetchTrending({String? genre, int limit = 20}) async {
    final g = (genre != null && genre.isNotEmpty && genre != 'All')
        ? '&genre=${Uri.encodeQueryComponent(genre)}'
        : '';
    return _getTrackList('/tracks/trending?app_name=$_appName&limit=$limit$g');
  }

  Future<List<SonoraTrack>> searchTracks(String query, {int limit = 25}) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    return _getTrackList(
      '/tracks/search?query=${Uri.encodeQueryComponent(q)}&app_name=$_appName&limit=$limit',
    );
  }

  Future<List<SonoraTrack>> _getTrackList(String pathAndQuery) async {
    Object? lastErr;
    for (final host in _hosts) {
      try {
        final uri = Uri.parse('$host$pathAndQuery');
        final resp = await http.get(uri, headers: {'Accept': 'application/json'}).timeout(const Duration(seconds: 9));
        if (resp.statusCode != 200) {
          lastErr = 'Audius HTTP ${resp.statusCode}';
          continue;
        }
        final map = jsonDecode(resp.body) as Map<String, dynamic>;
        final data = map['data'] as List<dynamic>? ?? const [];
        final out = <SonoraTrack>[];
        for (final raw in data) {
          if (raw is! Map<String, dynamic>) continue;
          final parsed = _mapTrack(raw, host);
          if (parsed != null) out.add(parsed);
        }
        return out;
      } catch (e) {
        lastErr = e;
      }
    }
    throw Exception('Could not reach Audius open catalog: $lastErr');
  }

  SonoraTrack? _mapTrack(Map<String, dynamic> j, String host) {
    final id = (j['id'] ?? '').toString().trim();
    final title = (j['title'] ?? '').toString().trim();
    if (id.isEmpty || title.isEmpty) return null;

    final isStreamable = j['is_streamable'] != false;
    if (!isStreamable) return null;

    final user = j['user'] as Map<String, dynamic>?;
    final artist = (user?['name'] ?? user?['handle'] ?? 'Independent Artist').toString().trim();
    final durSec = (j['duration'] as num?)?.toInt() ?? 180;
    final genre = (j['genre'] ?? 'Electronic').toString().trim();
    final rawMood = (j['mood'] ?? '').toString().trim();
    final mood = rawMood.isNotEmpty ? rawMood : _inferMood(genre);

    final art = j['artwork'] as Map<String, dynamic>?;
    final cover = (art?['480x480'] ?? art?['1000x1000'] ?? art?['150x150'] ?? '').toString();
    final hasNetCover = cover.startsWith('http');

    // Derive deterministic gentle atlas placement from genre + duration
    final hash = id.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0xFFFF);
    final energy = _genreBaseEnergy(genre) + ((hash % 24) - 12) / 100.0;
    final valence = 0.35 + ((hash ~/ 17) % 50) / 100.0;

    return SonoraTrack(
      id: 'aud-$id',
      title: title,
      artist: artist,
      album: (j['album'] ?? genre).toString().trim().isEmpty ? 'Audius Single' : (j['album'] ?? 'Audius Open').toString().trim(),
      sourceType: SonoraSourceType.audiusStream,
      streamUrl: '$host/tracks/$id/stream?app_name=$_appName',
      coverPath: hasNetCover ? cover : 'assets/images/orbit_vinyl.jpg',
      isNetworkCover: hasNetCover,
      durationMs: (durSec <= 0 ? 180 : durSec) * 1000,
      genre: genre.isEmpty ? 'Electronic' : genre,
      mood: mood,
      energy: energy.clamp(0.15, 0.92),
      valence: valence.clamp(0.15, 0.92),
      acousticness: genre.toLowerCase().contains('acoustic') || genre.toLowerCase().contains('classical') ? 0.86 : 0.38,
      warmth: 0.72,
      isHiddenGem: ((j['play_count'] as num?)?.toInt() ?? 0) < 5000,
      attribution: 'Streamed legally via Audius official open API · $artist',
    );
  }

  String _inferMood(String genre) {
    final g = genre.toLowerCase();
    if (g.contains('ambient') || g.contains('chill') || g.contains('lo-fi')) return 'Calm';
    if (g.contains('acoustic') || g.contains('folk')) return 'Warm';
    if (g.contains('classical') || g.contains('soundtrack')) return 'Nocturnal';
    if (g.contains('electronic') || g.contains('hip-hop')) return 'Hypnotic';
    return 'Warm';
  }

  double _genreBaseEnergy(String genre) {
    final g = genre.toLowerCase();
    if (g.contains('ambient') || g.contains('classical')) return 0.30;
    if (g.contains('lo-fi') || g.contains('acoustic')) return 0.38;
    if (g.contains('pop') || g.contains('r&b')) return 0.56;
    if (g.contains('electronic') || g.contains('hip-hop')) return 0.72;
    return 0.52;
  }
}
