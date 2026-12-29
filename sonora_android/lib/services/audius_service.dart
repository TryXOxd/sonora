import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/sonora_models.dart';

/// Official zero-API-key client for Audius open artist-authorized music catalog.
/// No scraping, no ripping, no DRM/encryption bypass — streams come straight
/// from `/v1/tracks/{id}/stream` and downloads ONLY when the artist enabled
/// ungated public download (`is_downloadable == true && !is_download_gated`).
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

  Future<List<SonoraTrack>> searchTracks(String query, {int limit = 24}) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    return _getTrackList(
      '/tracks/search?query=${Uri.encodeQueryComponent(q)}&app_name=$_appName&limit=$limit',
    );
  }

  /// Curated Bollywood & Hindi songs (filters out unrelated matches like "Hindia").
  Future<List<SonoraTrack>> fetchHindiBollywood() async {
    final queries = ['arijit singh', 'bollywood remix', 'hindi lofi', 'atif aslam'];
    final batches = await Future.wait(
      queries.map((q) => searchTracks(q, limit: 10).catchError((_) => <SonoraTrack>[])),
    );
    return _dedupeAndSortSingles(
      batches.expand((e) => e).where((t) {
        final hay = '${t.title} ${t.artist}'.toLowerCase();
        return !hay.contains('hindia') && t.durationMs >= 55000;
      }).toList(),
      preferredLang: 'hindi',
      maxCount: 18,
    );
  }

  /// Curated Punjabi & Desi party / chill tracks.
  Future<List<SonoraTrack>> fetchPunjabiHits() async {
    final queries = ['punjabi', 'diljit', 'punjabi remix'];
    final batches = await Future.wait(
      queries.map((q) => searchTracks(q, limit: 8).catchError((_) => <SonoraTrack>[])),
    );
    return _dedupeAndSortSingles(
      batches.expand((e) => e).where((t) => t.durationMs >= 55000).toList(),
      preferredLang: 'punjabi',
      maxCount: 14,
    );
  }

  /// Curated English / Global Hip-Hop, R&B, Electronic & Pop trending singles.
  Future<List<SonoraTrack>> fetchEnglishGlobal() async {
    final genres = ['Hip-Hop/Rap', 'R&B/Soul', 'Electronic'];
    final batches = await Future.wait(
      genres.map((g) => fetchTrending(genre: g, limit: 10).catchError((_) => <SonoraTrack>[])),
    );
    return _dedupeAndSortSingles(
      batches.expand((e) => e).where((t) => t.durationMs >= 60000).toList(),
      preferredLang: 'english',
      maxCount: 20,
    );
  }

  /// Chill Lo-Fi & Late-Night Vibes.
  Future<List<SonoraTrack>> fetchChillLofi() async {
    final queries = ['lofi chill', 'ambient night', 'hindi lofi'];
    final batches = await Future.wait(
      queries.map((q) => searchTracks(q, limit: 8).catchError((_) => <SonoraTrack>[])),
    );
    return _dedupeAndSortSingles(
      batches.expand((e) => e).where((t) => t.durationMs >= 60000).toList(),
      preferredLang: 'chill',
      maxCount: 14,
    );
  }

  /// Verified ungated, artist-authorized free downloadable tracks.
  Future<List<SonoraTrack>> fetchFreeDownloads() async {
    final queries = ['lofi', 'remix', 'bollywood', 'acoustic'];
    final batches = await Future.wait(
      queries.map((q) => searchTracks(q, limit: 18).catchError((_) => <SonoraTrack>[])),
    );
    final free = batches.expand((e) => e).where((t) => t.isDownloadable && t.downloadUrl != null).toList();
    return _dedupeAndSortSingles(free, maxCount: 14);
  }

  List<SonoraTrack> _dedupeAndSortSingles(
    List<SonoraTrack> raw, {
    String? preferredLang,
    int maxCount = 18,
  }) {
    final seen = <String>{};
    final deduped = <SonoraTrack>[];
    for (final t in raw) {
      if (seen.add(t.id)) {
        deduped.add(preferredLang != null && t.languageTag == 'english' && preferredLang != 'english'
            ? SonoraTrack(
                id: t.id,
                title: t.title,
                artist: t.artist,
                album: t.album,
                sourceType: t.sourceType,
                assetAudioPath: t.assetAudioPath,
                streamUrl: t.streamUrl,
                downloadUrl: t.downloadUrl,
                isDownloadable: t.isDownloadable,
                localFilePath: t.localFilePath,
                youtubeVideoId: t.youtubeVideoId,
                coverPath: t.coverPath,
                isNetworkCover: t.isNetworkCover,
                durationMs: t.durationMs,
                genre: t.genre,
                mood: t.mood,
                languageTag: preferredLang,
                bpm: t.bpm,
                musicalKey: t.musicalKey,
                energy: t.energy,
                valence: t.valence,
                acousticness: t.acousticness,
                warmth: t.warmth,
                isHiddenGem: t.isHiddenGem,
                attribution: t.attribution,
                lyrics: t.lyrics,
              )
            : t);
      }
    }
    // Prefer normal single lengths (1–8 min) over 45-min nonstop mixes
    deduped.sort((a, b) {
      final aSingle = a.durationMs <= 480000 ? 0 : 1;
      final bSingle = b.durationMs <= 480000 ? 0 : 1;
      return aSingle.compareTo(bSingle);
    });
    return deduped.take(maxCount).toList();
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
    if (j['is_streamable'] == false) return null;

    final user = j['user'] as Map<String, dynamic>?;
    final artist = (user?['name'] ?? user?['handle'] ?? 'Independent Artist').toString().trim();
    final durSec = (j['duration'] as num?)?.toInt() ?? 180;
    final genre = (j['genre'] ?? 'Electronic').toString().trim();
    final rawMood = (j['mood'] ?? '').toString().trim();
    final mood = rawMood.isNotEmpty ? rawMood : _inferMood(genre);
    final langTag = inferLanguageTag(title, artist, genre);

    final art = j['artwork'] as Map<String, dynamic>?;
    final cover = (art?['480x480'] ?? art?['1000x1000'] ?? art?['150x150'] ?? '').toString();
    final hasNetCover = cover.startsWith('http');

    // STRICT LEGAL CHECK: only expose downloadUrl when artist enabled UNGATED download
    final isFreeDl = j['is_downloadable'] == true &&
        j['is_download_gated'] != true &&
        j['download_conditions'] == null;

    final hash = id.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0xFFFF);
    final energy = _genreBaseEnergy(genre, langTag) + ((hash % 22) - 11) / 100.0;
    final valence = 0.36 + ((hash ~/ 17) % 48) / 100.0;

    return SonoraTrack(
      id: 'aud-$id',
      title: title,
      artist: artist,
      album: (j['album'] ?? genre).toString().trim().isEmpty ? 'Audius Single' : (j['album'] ?? 'Audius Open').toString().trim(),
      sourceType: SonoraSourceType.audiusStream,
      streamUrl: '$host/tracks/$id/stream?app_name=$_appName',
      downloadUrl: isFreeDl ? '$host/tracks/$id/download?app_name=$_appName' : null,
      isDownloadable: isFreeDl,
      coverPath: hasNetCover ? cover : 'assets/images/orbit_vinyl.jpg',
      isNetworkCover: hasNetCover,
      durationMs: (durSec <= 0 ? 180 : durSec) * 1000,
      genre: genre.isEmpty ? 'Pop' : genre,
      mood: mood,
      languageTag: langTag,
      energy: energy.clamp(0.15, 0.92),
      valence: valence.clamp(0.15, 0.92),
      acousticness: genre.toLowerCase().contains('acoustic') || genre.toLowerCase().contains('classical') ? 0.86 : 0.40,
      warmth: 0.74,
      isHiddenGem: ((j['play_count'] as num?)?.toInt() ?? 0) < 5000,
      attribution: isFreeDl
          ? 'Audius Official API · Free Download Authorized by $artist'
          : 'Audius Official API · Streamed legally ($artist)',
    );
  }

  String _inferMood(String genre) {
    final g = genre.toLowerCase();
    if (g.contains('ambient') || g.contains('chill') || g.contains('lo-fi')) return 'Calm';
    if (g.contains('acoustic') || g.contains('folk')) return 'Warm';
    if (g.contains('classical') || g.contains('soundtrack')) return 'Nocturnal';
    if (g.contains('electronic') || g.contains('hip-hop')) return 'Energetic';
    return 'Warm';
  }

  double _genreBaseEnergy(String genre, String langTag) {
    if (langTag == 'chill') return 0.34;
    if (langTag == 'punjabi') return 0.76;
    final g = genre.toLowerCase();
    if (g.contains('ambient') || g.contains('classical')) return 0.30;
    if (g.contains('lo-fi') || g.contains('acoustic')) return 0.40;
    if (g.contains('r&b') || g.contains('pop')) return 0.56;
    if (g.contains('electronic') || g.contains('hip-hop')) return 0.74;
    return 0.54;
  }
}
