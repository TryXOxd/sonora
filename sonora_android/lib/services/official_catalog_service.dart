import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/sonora_models.dart';

class MusicCategory {
  final String id;
  final String label;
  final String query;
  final int colorHex;
  const MusicCategory(this.id, this.label, this.query, this.colorHex);
}

const List<MusicCategory> kMusicCategories = [
  MusicCategory('all', 'All', 'top india', 0xFFB23A48),
  MusicCategory('bollywood', 'Bollywood', 'arijit singh pritam bollywood', 0xFFD94A60),
  MusicCategory('hollywood', 'Hollywood', 'the weeknd taylor swift drake', 0xFF7C5CFF),
  MusicCategory('international', 'International', 'billie eilish dua lipa bruno mars', 0xFF2E8A8B),
  MusicCategory('punjabi', 'Punjabi', 'karan aujla diljit dosanjh shubh', 0xFFC88A5B),
  MusicCategory('tamil', 'Tamil', 'anirudh ravichander ar rahman tamil', 0xFF3E7CB1),
  MusicCategory('telugu', 'Telugu', 'thaman devi sri prasad telugu', 0xFF8C52FF),
  MusicCategory('malayalam', 'Malayalam', 'sushin shyam malayalam', 0xFF2D9C7A),
  MusicCategory('kannada', 'Kannada', 'kannada hits sonu nigam', 0xFFB87439),
  MusicCategory('bengali', 'Bengali', 'bengali film songs arijit', 0xFFAD4E6E),
  MusicCategory('marathi', 'Marathi', 'ajay atul marathi', 0xFFD4763B),
  MusicCategory('haryanvi', 'Haryanvi', 'haryanvi hits dhanda nyoliwala', 0xFF5A738E),
  MusicCategory('bhojpuri', 'Bhojpuri', 'pawan singh khesari lal bhojpuri', 0xFF9C5252),
  MusicCategory('gujarati', 'Gujarati', 'gujarati hits jigardan gadhavi', 0xFFC79A3F),
  MusicCategory('kpop', 'K-Pop', 'bts jungkook blackpink jennie', 0xFFC45B7A),
];

/// Official zero-key catalog client backed by Apple Marketing Tools RSS charts
/// and iTunes Search/Lookup API — returns 100% REAL, ORIGINAL studio releases
/// across Bollywood, Hollywood, International, K-Pop & all Indian regional languages,
/// with 600x600 HD official album artwork and official 30s HQ studio previews.
class OfficialCatalogService {
  static const _headers = {'Accept': 'application/json', 'User-Agent': 'SONORA/2.3'};

  Future<List<SonoraTrack>> fetchChartCountry(String countryCode, {int limit = 20, String? forcedLang}) async {
    final rssUrl = 'https://rss.marketingtools.apple.com/api/v2/${countryCode.toLowerCase()}/music/most-played/$limit/songs.json';
    final resp = await http.get(Uri.parse(rssUrl), headers: _headers).timeout(const Duration(seconds: 9));
    if (resp.statusCode != 200) throw Exception('Charts HTTP ${resp.statusCode}');
    final results = ((jsonDecode(resp.body) as Map<String, dynamic>)['feed'] as Map<String, dynamic>)['results'] as List<dynamic>? ?? const [];
    final ids = results.map((e) => (e as Map<String, dynamic>)['id']?.toString() ?? '').where((id) => id.isNotEmpty).toList();
    if (ids.isEmpty) return const [];
    return _lookupByIds(ids, countryCode: countryCode, forcedLang: forcedLang);
  }

  Future<List<SonoraTrack>> _lookupByIds(List<String> ids, {String countryCode = 'IN', String? forcedLang}) async {
    final uri = Uri.parse('https://itunes.apple.com/lookup?id=${ids.join(',')}&country=${countryCode.toUpperCase()}');
    final resp = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 9));
    if (resp.statusCode != 200) return const [];
    final results = (jsonDecode(resp.body) as Map<String, dynamic>)['results'] as List<dynamic>? ?? const [];
    final byId = <String, SonoraTrack>{};
    for (final raw in results) {
      if (raw is! Map<String, dynamic>) continue;
      final t = _mapItunesTrack(raw, forcedLang: forcedLang);
      if (t != null) byId[raw['trackId'].toString()] = t;
    }
    // Preserve official chart ranking order!
    return ids.map((id) => byId[id]).whereType<SonoraTrack>().toList();
  }

  Future<List<SonoraTrack>> searchOriginal(String query, {String country = 'IN', int limit = 25, String? forcedLang}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final uri = Uri.parse(
      'https://itunes.apple.com/search?term=${Uri.encodeQueryComponent(q)}&country=${country.toUpperCase()}&entity=song&limit=$limit',
    );
    final resp = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 9));
    if (resp.statusCode != 200) throw Exception('Catalog search HTTP ${resp.statusCode}');
    final results = (jsonDecode(resp.body) as Map<String, dynamic>)['results'] as List<dynamic>? ?? const [];
    final seen = <String>{};
    final out = <SonoraTrack>[];
    for (final raw in results) {
      if (raw is! Map<String, dynamic>) continue;
      final t = _mapItunesTrack(raw, forcedLang: forcedLang);
      if (t != null && seen.add(t.id)) out.add(t);
    }
    return out;
  }

  Future<List<SonoraTrack>> fetchCategory(MusicCategory cat) async {
    if (cat.id == 'all') return fetchChartCountry('in', limit: 25);
    if (cat.id == 'hollywood') return fetchChartCountry('us', limit: 20, forcedLang: 'english');
    if (cat.id == 'international') return fetchChartCountry('gb', limit: 16, forcedLang: 'english');
    if (cat.id == 'kpop') return fetchChartCountry('kr', limit: 16, forcedLang: 'kpop');
    return searchOriginal(cat.query, country: 'IN', limit: 20, forcedLang: cat.id == 'bollywood' ? 'hindi' : cat.id);
  }

  SonoraTrack? _mapItunesTrack(Map<String, dynamic> j, {String? forcedLang}) {
    final trackId = j['trackId']?.toString() ?? '';
    final title = (j['trackName'] ?? '').toString().trim();
    final artist = (j['artistName'] ?? '').toString().trim();
    final preview = (j['previewUrl'] ?? '').toString().trim();
    if (trackId.isEmpty || title.isEmpty || artist.isEmpty || preview.isEmpty) return null;

    final rawArt = (j['artworkUrl100'] ?? j['artworkUrl60'] ?? '').toString();
    final hdArt = rawArt.isNotEmpty
        ? rawArt.replaceFirst(RegExp(r'\d+x\d+bb'), '600x600bb')
        : 'assets/images/nocturne_hero.jpg';
    final album = (j['collectionName'] ?? 'Single').toString().trim();
    final genre = (j['primaryGenreName'] ?? 'Pop').toString().trim();
    final durMs = (j['trackTimeMillis'] as num?)?.toInt() ?? 210000;
    final storeUrl = (j['trackViewUrl'] ?? '').toString().trim();
    final lang = forcedLang ?? inferLanguageTag(title, artist, genre);

    final hash = trackId.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0xFFFF);
    final energy = 0.45 + (hash % 40) / 100.0;
    final valence = 0.38 + ((hash ~/ 13) % 45) / 100.0;

    return SonoraTrack(
      id: 'orig-$trackId',
      title: title,
      artist: artist,
      album: album.isEmpty ? 'Single' : album,
      sourceType: SonoraSourceType.officialPreview,
      streamUrl: preview,
      externalStoreUrl: storeUrl.isNotEmpty ? storeUrl : null,
      coverPath: hdArt,
      isNetworkCover: rawArt.isNotEmpty,
      durationMs: durMs,
      genre: genre,
      mood: 'Original',
      languageTag: lang,
      energy: energy.clamp(0.2, 0.92),
      valence: valence.clamp(0.2, 0.92),
      warmth: 0.78,
      attribution: 'Official original catalog metadata & 30s HQ studio preview · $artist',
    );
  }
}
