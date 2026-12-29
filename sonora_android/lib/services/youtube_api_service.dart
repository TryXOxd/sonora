import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sonora_models.dart';

class YouTubeLookupResult {
  final String videoId;
  final List<String> candidateVideoIds;
  final String channelTitle;
  final int durationMs;
  const YouTubeLookupResult({
    required this.videoId,
    required this.candidateVideoIds,
    required this.channelTitle,
    required this.durationMs,
  });
}

/// Official YouTube Data API v3 Bring-Your-Own-Key (BYOK) resolver.
/// The key lives ONLY on the user's own device (SharedPreferences) and is never
/// bundled in the APK, committed to git, or sent to any third-party server.
/// Caches ranked embeddable video candidates for 7 days to preserve daily quota.
class YouTubeApiService {
  static const _cachePrefsKey = 'yt_resolved_cache_v2';
  static const _cacheTtlMs = 7 * 24 * 60 * 60 * 1000;
  static const _ytIdRe = r'^[A-Za-z0-9_-]{11}$';

  final Map<String, Map<String, dynamic>> _cache = {};
  bool _cacheLoaded = false;

  Future<void> _ensureCacheLoaded() async {
    if (_cacheLoaded) return;
    _cacheLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cachePrefsKey);
      if (raw == null) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final now = DateTime.now().millisecondsSinceEpoch;
      map.forEach((k, v) {
        if (v is Map<String, dynamic> && ((v['exp'] as num?)?.toInt() ?? 0) > now) {
          _cache[k] = v;
        }
      });
    } catch (_) {}
  }

  Future<void> _persistCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_cache.length > 300) {
        final keys = _cache.keys.take(_cache.length - 300).toList();
        for (final k in keys) {
          _cache.remove(k);
        }
      }
      await prefs.setString(_cachePrefsKey, jsonEncode(_cache));
    } catch (_) {}
  }

  Future<void> clearCache() async {
    _cache.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cachePrefsKey);
    await prefs.remove('yt_resolved_cache_v1');
  }

  String _cacheKey(SonoraTrack track) => '${track.title}::${track.artist}'.toLowerCase().trim();

  /// Promotes a candidate ID that actually started playing (`state == 1`) to #1 in cache.
  Future<void> promoteCandidate(SonoraTrack track, String workingVideoId) async {
    if (!RegExp(_ytIdRe).hasMatch(workingVideoId)) return;
    await _ensureCacheLoaded();
    final k = _cacheKey(track);
    final hit = _cache[k];
    if (hit == null) return;
    final list = (hit['vids'] as List<dynamic>? ?? const []).map((e) => e.toString()).where((id) => RegExp(_ytIdRe).hasMatch(id)).toList();
    if (list.isNotEmpty && list.first == workingVideoId) return;
    list.remove(workingVideoId);
    list.insert(0, workingVideoId);
    _cache[k] = {
      ...hit,
      'vid': workingVideoId,
      'vids': list,
      'exp': DateTime.now().millisecondsSinceEpoch + _cacheTtlMs,
    };
    await _persistCache();
  }

  /// Validates the user's YouTube Data API v3 key with a cheap 1-unit call.
  Future<String?> validateKey(String apiKey) async {
    final key = apiKey.trim();
    if (key.length < 20) return 'Key looks too short — copy the full API key (starts with AIza...) from Google Cloud Console.';
    try {
      final uri = Uri.https('www.googleapis.com', '/youtube/v3/videos', {
        'part': 'id',
        'id': 'dQw4w9WgXcQ',
        'key': key,
      });
      final resp = await http.get(uri).timeout(const Duration(seconds: 9));
      if (resp.statusCode == 200) return null;
      final body = jsonDecode(resp.body) as Map<String, dynamic>?;
      final msg = ((body?['error'] as Map<String, dynamic>?)?['message'] ?? 'HTTP ${resp.statusCode}').toString();
      final lower = msg.toLowerCase();
      if (lower.contains('not been used') || lower.contains('disabled')) {
        return 'Enable "YouTube Data API v3" in Google Cloud Console → APIs & Services → Library, wait 1 min, then retry.';
      }
      if (lower.contains('referer') || lower.contains('blocked') || lower.contains('android')) {
        return 'Key restriction blocked this phone: set Application restrictions → None in Console and retry.';
      }
      return 'Google API rejected this key: $msg';
    } catch (_) {
      return 'Network error while verifying key. Check internet and try again.';
    }
  }

  /// Resolves up to 6 ranked, embeddable, full-length YouTube candidates for an original track.
  Future<YouTubeLookupResult?> resolveTrack(SonoraTrack track, String apiKey) async {
    final key = apiKey.trim();
    if (key.isEmpty) return null;
    await _ensureCacheLoaded();

    final k = _cacheKey(track);
    final hit = _cache[k];
    if (hit != null && ((hit['exp'] as num?)?.toInt() ?? 0) > DateTime.now().millisecondsSinceEpoch) {
      final vids = (hit['vids'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .where((id) => RegExp(_ytIdRe).hasMatch(id))
          .toList();
      final primary = hit['vid']?.toString() ?? (vids.isNotEmpty ? vids.first : '');
      if (RegExp(_ytIdRe).hasMatch(primary)) {
        if (!vids.contains(primary)) vids.insert(0, primary);
        return YouTubeLookupResult(
          videoId: primary,
          candidateVideoIds: vids,
          channelTitle: hit['ch']?.toString() ?? track.artist,
          durationMs: (hit['dur'] as num?)?.toInt() ?? track.durationMs,
        );
      }
    }

    final cleanTitle = track.title
        .replaceAll(RegExp(r'\(From.*?\)', caseSensitive: false), '')
        .replaceAll(RegExp(r'\[.*?\]'), '')
        .trim();
    final primaryArtist = track.artist.split(RegExp(r',|&|feat\.', caseSensitive: false)).first.trim();
    // Avoid over-constraining query with "official audio" since Topic/lyrical uploads are often the embeddable ones.
    final q = '$cleanTitle $primaryArtist';

    final searchUri = Uri.https('www.googleapis.com', '/youtube/v3/search', {
      'part': 'snippet',
      'type': 'video',
      'videoEmbeddable': 'true',
      'videoCategoryId': '10',
      'maxResults': '10',
      'q': q,
      'key': key,
    });

    final resp = await http.get(searchUri).timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) {
      String detail = '';
      try {
        final b = jsonDecode(resp.body) as Map<String, dynamic>?;
        detail = ((b?['error'] as Map<String, dynamic>?)?['message'] ?? '').toString();
      } catch (_) {}
      if (resp.statusCode == 403 && detail.toLowerCase().contains('quota')) {
        throw Exception('YouTube API daily quota reached (10,000 units/day). Resets tomorrow.');
      }
      if (resp.statusCode == 403) {
        throw Exception('YouTube API key blocked (403). Check Application restrictions → None & API enabled.');
      }
      throw Exception('YouTube API error (${resp.statusCode})${detail.isNotEmpty ? ': $detail' : ''}.');
    }

    final rawItems = ((jsonDecode(resp.body) as Map<String, dynamic>)['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (rawItems.isEmpty) return null;

    final itemById = <String, Map<String, dynamic>>{};
    for (final item in rawItems) {
      final vid = (item['id'] as Map<String, dynamic>?)?['videoId']?.toString() ?? '';
      if (RegExp(_ytIdRe).hasMatch(vid)) itemById.putIfAbsent(vid, () => item);
    }
    if (itemById.isEmpty) return null;

    // 1 single batch quota unit verifies status.embeddable, region blocks, and full-length duration for ALL candidates!
    final embeddableMeta = <String, Map<String, dynamic>>{};
    try {
      final vUri = Uri.https('www.googleapis.com', '/youtube/v3/videos', {
        'part': 'contentDetails,status',
        'id': itemById.keys.join(','),
        'key': key,
      });
      final vResp = await http.get(vUri).timeout(const Duration(seconds: 7));
      if (vResp.statusCode == 200) {
        final vItems = (jsonDecode(vResp.body) as Map<String, dynamic>)['items'] as List<dynamic>? ?? const [];
        for (final raw in vItems.whereType<Map<String, dynamic>>()) {
          final id = raw['id']?.toString() ?? '';
          final status = raw['status'] as Map<String, dynamic>? ?? const {};
          if (status['embeddable'] == false) continue;
          final cd = raw['contentDetails'] as Map<String, dynamic>? ?? const {};
          final blocked = ((cd['regionRestriction'] as Map<String, dynamic>?)?['blocked'] as List<dynamic>? ?? const [])
              .map((e) => e.toString().toUpperCase())
              .toSet();
          if (blocked.contains('IN')) continue;
          final durMs = _parseIsoDurationMs(cd['duration']?.toString() ?? '');
          // Skip teasers/shorts (< 45s) and long jukeboxes (> 12 min)
          if (durMs > 0 && (durMs < 45000 || durMs > 720000)) continue;
          embeddableMeta[id] = {'dur': durMs > 0 ? durMs : track.durationMs};
        }
      }
    } catch (_) {}

    final validIds = embeddableMeta.isNotEmpty ? embeddableMeta.keys.toList() : itemById.keys.toList();
    validIds.sort((a, b) => _scoreCandidate(itemById[b]!, cleanTitle, primaryArtist).compareTo(_scoreCandidate(itemById[a]!, cleanTitle, primaryArtist)));

    final topIds = validIds.take(6).toList();
    if (topIds.isEmpty) return null;
    final bestId = topIds.first;
    final bestItem = itemById[bestId]!;
    final channel = (bestItem['snippet'] as Map<String, dynamic>?)?['channelTitle']?.toString() ?? track.artist;
    final durMs = (embeddableMeta[bestId]?['dur'] as int?) ?? (track.durationMs > 45000 ? track.durationMs : 210000);

    _cache[k] = {
      'vid': bestId,
      'vids': topIds,
      'ch': channel,
      'dur': durMs,
      'exp': DateTime.now().millisecondsSinceEpoch + _cacheTtlMs,
    };
    await _persistCache();

    return YouTubeLookupResult(
      videoId: bestId,
      candidateVideoIds: topIds,
      channelTitle: channel,
      durationMs: durMs,
    );
  }

  int _scoreCandidate(Map<String, dynamic> item, String title, String artist) {
    final snip = item['snippet'] as Map<String, dynamic>? ?? const {};
    final t = (snip['title'] ?? '').toString().toLowerCase();
    final ch = (snip['channelTitle'] ?? '').toString().toLowerCase();
    int score = 0;

    // "- Topic" auto-generated official audio channels usually embed cleanly & play full studio master audio
    if (ch.endsWith('- topic')) score += 50;
    if (RegExp(r't-series|sony music|zee music|yrf|saregama|tips|vevo|speed records|universal|warner|atlantic|desimusicfactory|white hill|jjust|panorama|ishtar|aditya music').hasMatch(ch)) {
      score += 42;
    }
    if (artist.length >= 3 && ch.contains(artist.toLowerCase())) score += 24;
    if (t.contains('official audio')) score += 28;
    if (t.contains('full audio') || t.contains('full song')) score += 24;
    if (t.contains('lyrical') || t.contains('lyrics')) score += 22;
    if (t.contains('official video') || t.contains('official music video')) score += 16;
    if (title.length >= 3 && t.contains(title.toLowerCase())) score += 20;
    if (RegExp(r'\bcover\b|reaction|karaoke|instrumental|slowed|reverb|8d|ringtone|status|shorts|#shorts|teaser|trailer|promo|mashup|remix|dj ').hasMatch(t)) {
      score -= 45;
    }
    return score;
  }

  int _parseIsoDurationMs(String iso) {
    final m = RegExp(r'^PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$').firstMatch(iso);
    if (m == null) return 0;
    final h = int.tryParse(m.group(1) ?? '0') ?? 0;
    final min = int.tryParse(m.group(2) ?? '0') ?? 0;
    final s = int.tryParse(m.group(3) ?? '0') ?? 0;
    return (h * 3600 + min * 60 + s) * 1000;
  }
}
