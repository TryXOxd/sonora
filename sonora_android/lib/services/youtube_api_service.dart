import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sonora_models.dart';

class YouTubeLookupResult {
  final String videoId;
  final String channelTitle;
  final int durationMs;
  const YouTubeLookupResult({
    required this.videoId,
    required this.channelTitle,
    required this.durationMs,
  });
}

/// Official YouTube Data API v3 Bring-Your-Own-Key (BYOK) resolver.
/// The key lives ONLY on the user's own device (SharedPreferences) and is never
/// bundled in the APK, committed to git, or sent to any third-party server.
/// Caches resolved video IDs for 7 days so the free 10,000 units/day quota goes far.
class YouTubeApiService {
  static const _cachePrefsKey = 'yt_resolved_cache_v1';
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
      // Keep cache bounded to 300 entries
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
  }

  /// Validates the user's YouTube Data API v3 key with a cheap 1-result check.
  Future<String?> validateKey(String apiKey) async {
    final key = apiKey.trim();
    if (key.length < 20) return 'Key looks too short — copy the full API key from Google Cloud Console.';
    try {
      final uri = Uri.parse(
        'https://www.googleapis.com/youtube/v3/videos?part=id&id=dQw4w9WgXcQ&key=${Uri.encodeQueryComponent(key)}',
      );
      final resp = await http.get(uri).timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) return null;
      final body = jsonDecode(resp.body) as Map<String, dynamic>?;
      final msg = ((body?['error'] as Map<String, dynamic>?)?['message'] ?? 'HTTP ${resp.statusCode}').toString();
      return 'Google API rejected this key: $msg';
    } catch (_) {
      return 'Network error while verifying key. Check internet and try again.';
    }
  }

  /// Resolves the best official full-length embeddable music video for an original track.
  Future<YouTubeLookupResult?> resolveTrack(SonoraTrack track, String apiKey) async {
    final key = apiKey.trim();
    if (key.isEmpty) return null;
    await _ensureCacheLoaded();

    final cacheKey = '${track.title}::${track.artist}'.toLowerCase().trim();
    final hit = _cache[cacheKey];
    if (hit != null && ((hit['exp'] as num?)?.toInt() ?? 0) > DateTime.now().millisecondsSinceEpoch) {
      final vid = hit['vid']?.toString() ?? '';
      if (RegExp(_ytIdRe).hasMatch(vid)) {
        return YouTubeLookupResult(
          videoId: vid,
          channelTitle: hit['ch']?.toString() ?? track.artist,
          durationMs: (hit['dur'] as num?)?.toInt() ?? track.durationMs,
        );
      }
    }

    final cleanTitle = track.title.replaceAll(RegExp(r'\(From.*?\)', caseSensitive: false), '').trim();
    final primaryArtist = track.artist.split(RegExp(r',|&|feat\.', caseSensitive: false)).first.trim();
    final q = '$cleanTitle $primaryArtist official audio';

    final searchUri = Uri.https('www.googleapis.com', '/youtube/v3/search', {
      'part': 'snippet',
      'type': 'video',
      'videoEmbeddable': 'true',
      'videoCategoryId': '10',
      'maxResults': '6',
      'q': q,
      'key': key,
    });

    final resp = await http.get(searchUri).timeout(const Duration(seconds: 9));
    if (resp.statusCode != 200) {
      throw Exception(resp.statusCode == 403
          ? 'YouTube API quota reached or key restricted (set Application restrictions to None).'
          : 'YouTube API error (${resp.statusCode}).');
    }

    final rawItems = ((jsonDecode(resp.body) as Map<String, dynamic>)['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (rawItems.isEmpty) return null;

    // Score candidates to pick the real official studio upload over covers/shorts/reaction videos
    rawItems.sort((a, b) => _scoreCandidate(b, cleanTitle, primaryArtist).compareTo(_scoreCandidate(a, cleanTitle, primaryArtist)));
    final chosen = rawItems.first;
    final vid = (chosen['id'] as Map<String, dynamic>?)?['videoId']?.toString() ?? '';
    if (!RegExp(_ytIdRe).hasMatch(vid)) return null;
    final channel = (chosen['snippet'] as Map<String, dynamic>?)?['channelTitle']?.toString() ?? track.artist;

    int durMs = track.durationMs;
    try {
      final vUri = Uri.https('www.googleapis.com', '/youtube/v3/videos', {
        'part': 'contentDetails',
        'id': vid,
        'key': key,
      });
      final vResp = await http.get(vUri).timeout(const Duration(seconds: 6));
      if (vResp.statusCode == 200) {
        final vItems = (jsonDecode(vResp.body) as Map<String, dynamic>)['items'] as List<dynamic>? ?? const [];
        if (vItems.isNotEmpty) {
          final iso = ((vItems.first as Map<String, dynamic>)['contentDetails'] as Map<String, dynamic>?)?['duration']?.toString() ?? '';
          final parsed = _parseIsoDurationMs(iso);
          if (parsed > 20000) durMs = parsed;
        }
      }
    } catch (_) {}

    _cache[cacheKey] = {
      'vid': vid,
      'ch': channel,
      'dur': durMs,
      'exp': DateTime.now().millisecondsSinceEpoch + _cacheTtlMs,
    };
    await _persistCache();

    return YouTubeLookupResult(videoId: vid, channelTitle: channel, durationMs: durMs);
  }

  int _scoreCandidate(Map<String, dynamic> item, String title, String artist) {
    final snip = item['snippet'] as Map<String, dynamic>? ?? const {};
    final t = (snip['title'] ?? '').toString().toLowerCase();
    final ch = (snip['channelTitle'] ?? '').toString().toLowerCase();
    int score = 0;

    if (RegExp(r't-series|sony music|zee music|yrf|saregama|tips|vevo|speed records|universal|warner|atlantic|topic$').hasMatch(ch)) {
      score += 45;
    }
    if (ch.contains(artist.toLowerCase()) && artist.length >= 3) score += 25;
    if (t.contains('official audio')) score += 28;
    if (t.contains('official video') || t.contains('official music video')) score += 20;
    if (t.contains('lyrical') || t.contains('lyrics')) score += 14;
    if (t.contains(title.toLowerCase()) && title.length >= 3) score += 18;
    if (RegExp(r'\bcover\b|reaction|karaoke|instrumental|slowed|reverb|8d|ringtone|status|shorts|#shorts').hasMatch(t)) {
      score -= 40;
    }
    return score;
  }

  int _parseIsoDurationMs(String iso) {
    final m = RegExp(r'^PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$').firstMatch(iso);
    if (m == null) return 210000;
    final h = int.tryParse(m.group(1) ?? '0') ?? 0;
    final min = int.tryParse(m.group(2) ?? '0') ?? 0;
    final s = int.tryParse(m.group(3) ?? '0') ?? 0;
    return (h * 3600 + min * 60 + s) * 1000;
  }
}
