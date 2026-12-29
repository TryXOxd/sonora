import 'dart:math' as math;
import '../models/sonora_models.dart';

const String kSonoraApiBase = 'https://sonora-1026352262451.asia-southeast1.run.app';

const List<String> kMoods = ['Nocturnal', 'Rainy', 'Calm', 'Warm', 'Hypnotic', 'Melancholic'];

const List<Map<String, dynamic>> kGenreStars = [
  {'name': 'Ambient', 'x': 0.22, 'y': 0.28, 'color': 0xFF2E8A8B},
  {'name': 'Lo-Fi', 'x': 0.34, 'y': 0.62, 'color': 0xFFC88A5B},
  {'name': 'Electronic', 'x': 0.66, 'y': 0.24, 'color': 0xFF9D8BF5},
  {'name': 'Neo-Classical', 'x': 0.52, 'y': 0.50, 'color': 0xFFF4F0E8},
  {'name': 'Acoustic', 'x': 0.20, 'y': 0.78, 'color': 0xFFD4B483},
  {'name': 'Cinematic', 'x': 0.78, 'y': 0.66, 'color': 0xFFB23A48},
  {'name': 'YouTube Discovery', 'x': 0.74, 'y': 0.40, 'color': 0xFFE07A85},
];

const List<SonoraTrack> kStudioTracks = [
  SonoraTrack(
    id: 'nocturne-in-obsidian',
    title: 'Nocturne in Obsidian',
    artist: 'SONORA Acoustic Ensemble',
    album: 'Hours After Midnight',
    sourceType: SonoraSourceType.direct,
    assetAudioPath: 'audio/nocturne_in_obsidian.wav',
    coverPath: 'assets/images/nocturne_hero.jpg',
    durationMs: 34000,
    genre: 'Ambient',
    mood: 'Nocturnal',
    bpm: 72,
    musicalKey: 'Dm',
    energy: 0.28,
    valence: 0.34,
    acousticness: 0.72,
    warmth: 0.88,
    attribution: 'Original studio composition bundled offline inside SONORA',
    lyrics: [
      LyricLine(startMs: 0, text: 'Quiet room · low amber lamp across smoked glass'),
      LyricLine(startMs: 8500, text: 'Dm9 swell unfolds through soft tape shimmer'),
      LyricLine(startMs: 17000, text: 'Bbmaj9 pulse settles below the late-night floor'),
      LyricLine(startMs: 25500, text: 'Am9 echo fades cleanly into silence'),
    ],
  ),
  SonoraTrack(
    id: 'eclipse-over-glass',
    title: 'Eclipse Over Glass',
    artist: 'Vespera Meridian',
    album: 'Orbital Studies',
    sourceType: SonoraSourceType.direct,
    assetAudioPath: 'audio/eclipse_over_glass.wav',
    coverPath: 'assets/images/orbit_vinyl.jpg',
    durationMs: 34000,
    genre: 'Electronic',
    mood: 'Hypnotic',
    bpm: 88,
    musicalKey: 'Fm',
    energy: 0.54,
    valence: 0.42,
    acousticness: 0.35,
    warmth: 0.76,
    isHiddenGem: true,
    attribution: 'Original studio composition bundled offline inside SONORA',
    lyrics: [
      LyricLine(startMs: 0, text: 'First rim of light catches the smoked glass disc'),
      LyricLine(startMs: 9000, text: 'Fm7 pulse enters with steady nocturnal drive'),
      LyricLine(startMs: 18000, text: 'Harmonic reflections bend across stereo space'),
      LyricLine(startMs: 26500, text: 'Drift slows toward the quiet eclipse horizon'),
    ],
  ),
  SonoraTrack(
    id: 'rain-on-old-glass',
    title: 'Rain on Old Glass',
    artist: 'Aarav & Quiet Tape',
    album: 'Monsoon Window Notes',
    sourceType: SonoraSourceType.direct,
    assetAudioPath: 'audio/rain_on_old_glass.wav',
    coverPath: 'assets/images/rain_collection.jpg',
    durationMs: 34000,
    genre: 'Lo-Fi',
    mood: 'Rainy',
    bpm: 66,
    musicalKey: 'Cmaj',
    energy: 0.21,
    valence: 0.48,
    acousticness: 0.89,
    warmth: 0.94,
    isHiddenGem: true,
    attribution: 'Original studio composition bundled offline inside SONORA',
    lyrics: [
      LyricLine(startMs: 0, text: 'Baarish ki boondein · warm tungsten beyond the frame'),
      LyricLine(startMs: 8500, text: 'Soft piano harmonics settle over distant glow'),
      LyricLine(startMs: 17000, text: 'Still tea beside an open notebook at midnight'),
      LyricLine(startMs: 25500, text: 'Only rain lingers after the final chord dissolves'),
    ],
  ),
  SonoraTrack(
    id: 'silk-harmonics',
    title: 'Silk Harmonics',
    artist: 'Noor Solis',
    album: 'Chamber Air',
    sourceType: SonoraSourceType.direct,
    assetAudioPath: 'audio/silk_harmonics.wav',
    coverPath: 'assets/images/aurora_space.jpg',
    durationMs: 34000,
    genre: 'Neo-Classical',
    mood: 'Calm',
    bpm: 96,
    musicalKey: 'Em',
    energy: 0.62,
    valence: 0.64,
    acousticness: 0.61,
    warmth: 0.72,
    attribution: 'Original studio composition bundled offline inside SONORA',
    lyrics: [
      LyricLine(startMs: 0, text: 'Thin silk ribbons suspend across an empty hall'),
      LyricLine(startMs: 8500, text: 'Arpeggiated bells rise in crisp stereo arcs'),
      LyricLine(startMs: 17000, text: 'Mid-tempo pulse lifts into calm kinetic focus'),
      LyricLine(startMs: 25500, text: 'Harmonic tail clears gently into open air'),
    ],
  ),
  SonoraTrack(
    id: 'travertine-morning',
    title: 'Travertine Morning',
    artist: 'Kavi & Stone',
    album: 'Early Light Sketches',
    sourceType: SonoraSourceType.direct,
    assetAudioPath: 'audio/travertine_morning.wav',
    coverPath: 'assets/images/dawn_acoustic.jpg',
    durationMs: 34000,
    genre: 'Acoustic',
    mood: 'Warm',
    bpm: 78,
    musicalKey: 'Amaj',
    energy: 0.36,
    valence: 0.78,
    acousticness: 0.92,
    warmth: 0.91,
    isHiddenGem: true,
    attribution: 'Original studio composition bundled offline inside SONORA',
    lyrics: [
      LyricLine(startMs: 0, text: 'Subah ki pehli kiran · shadows retreat across stone'),
      LyricLine(startMs: 8500, text: 'Open walnut piano chords breathe without hurry'),
      LyricLine(startMs: 17000, text: 'Bright fifths carry warm coffee-hour clarity'),
      LyricLine(startMs: 25500, text: 'Gentle stillness holds before the day begins'),
    ],
  ),
  SonoraTrack(
    id: 'monsoon-horizon',
    title: 'Monsoon Horizon',
    artist: 'Basalt Choir',
    album: 'Coastal Frequencies',
    sourceType: SonoraSourceType.direct,
    assetAudioPath: 'audio/monsoon_horizon.wav',
    coverPath: 'assets/images/monsoon_nights.jpg',
    durationMs: 34000,
    genre: 'Cinematic',
    mood: 'Melancholic',
    bpm: 104,
    musicalKey: 'Gm',
    energy: 0.72,
    valence: 0.31,
    acousticness: 0.44,
    warmth: 0.68,
    attribution: 'Original studio composition bundled offline inside SONORA',
    lyrics: [
      LyricLine(startMs: 0, text: 'Deep ocean mist gathers along volcanic coast'),
      LyricLine(startMs: 8500, text: '104 BPM horizon pulse builds quiet momentum'),
      LyricLine(startMs: 17000, text: 'Distant crimson dusk lingers beneath storm cloud'),
      LyricLine(startMs: 25500, text: 'Tide falls back into cool twilight calm'),
    ],
  ),
];

const List<SonicCollection> kCuratedCollections = [
  SonicCollection(
    id: 'col-monsoon',
    title: 'After the Monsoon Glass',
    subtitle: 'Quiet rain textures, warm reflections, and slow late-night chords.',
    story: 'Built for the hour right after heavy rain stops — when street lamps double on glass and nothing rushes you.',
    seasonTag: 'Monsoon · 2026',
    coverPath: 'assets/images/rain_collection.jpg',
    items: [
      CollectionBlock(type: 'chapter', title: 'Chapter I · The Window', text: 'Settle into filtered rain and soft piano.'),
      CollectionBlock(type: 'track', trackId: 'rain-on-old-glass'),
      CollectionBlock(type: 'track', trackId: 'nocturne-in-obsidian'),
      CollectionBlock(type: 'chapter', title: 'Chapter II · Horizon', text: 'Open outward toward salt air and pulse.'),
      CollectionBlock(type: 'track', trackId: 'monsoon-horizon'),
    ],
  ),
  SonicCollection(
    id: 'col-architecture',
    title: 'Quiet Architecture',
    subtitle: 'Minimal acoustic resonance and morning light for deep focus.',
    story: 'Three spacious compositions crafted with generous headroom for reading, writing, and calm mornings.',
    seasonTag: 'Focus Capsule',
    coverPath: 'assets/images/dawn_acoustic.jpg',
    items: [
      CollectionBlock(type: 'track', trackId: 'travertine-morning'),
      CollectionBlock(type: 'note', text: 'Use Sleep Timer or A–B repeat in Orbit Player for continuous focus ambience.'),
      CollectionBlock(type: 'track', trackId: 'silk-harmonics'),
      CollectionBlock(type: 'track', trackId: 'eclipse-over-glass'),
    ],
  ),
];

String formatMs(int ms) {
  if (ms < 0) return '0:00';
  final total = ms ~/ 1000;
  final m = total ~/ 60;
  final s = total % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

String? extractYouTubeId(String input) {
  final raw = input.trim();
  final idRe = RegExp(r'^[A-Za-z0-9_-]{11}$');
  if (idRe.hasMatch(raw)) return raw;
  try {
    final uri = Uri.parse(raw.startsWith('http') ? raw : 'https://$raw');
    final host = uri.host.replaceFirst(RegExp(r'^(www\.|m\.)'), '');
    if (host == 'youtu.be') {
      final seg = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '';
      return idRe.hasMatch(seg) ? seg : null;
    }
    if (host == 'youtube.com' || host == 'music.youtube.com' || host == 'youtube-nocookie.com') {
      final v = uri.queryParameters['v'] ?? '';
      if (idRe.hasMatch(v)) return v;
      if (uri.pathSegments.length >= 2) {
        final head = uri.pathSegments[0];
        final tail = uri.pathSegments[1];
        if ((head == 'embed' || head == 'shorts' || head == 'live') && idRe.hasMatch(tail)) {
          return tail;
        }
      }
    }
  } catch (_) {
    return null;
  }
  return null;
}

Map<String, String> greetingContext() {
  final h = DateTime.now().hour;
  if (h < 6) {
    return {'window': 'DEEP NOCTURNE', 'greeting': 'After Hours', 'hint': 'Quiet ambient textures for the silent stretch.'};
  }
  if (h < 12) {
    return {'window': 'FIRST HOURS', 'greeting': 'Morning Light', 'hint': 'Warm acoustic sketches and unhurried clarity.'};
  }
  if (h < 17) {
    return {'window': 'FOCUS ARC', 'greeting': 'Midday Orbit', 'hint': 'Balanced harmonic pulses to hold attention.'};
  }
  if (h < 21) {
    return {'window': 'GOLDEN DRIFT', 'greeting': 'Dusk Horizon', 'hint': 'Twilight textures bridging work into rest.'};
  }
  return {'window': 'LATE LISTENING', 'greeting': 'Nocturne Hours', 'hint': 'Muted crimson glow, warm pads, and open space.'};
}

List<SonoraTrack> rankRecommendations(
  List<SonoraTrack> tracks,
  List<HistoryEntry> history,
  Set<String> likes, {
  String? seedMood,
}) {
  final gCounts = <String, double>{};
  final mCounts = <String, double>{};
  for (final h in history) {
    gCounts[h.genre] = (gCounts[h.genre] ?? 0) + 1;
    mCounts[h.mood] = (mCounts[h.mood] ?? 0) + 1;
  }
  final maxG = gCounts.values.fold<double>(1, math.max);
  final maxM = mCounts.values.fold<double>(1, math.max);

  final scored = tracks.map((t) {
    final g = (gCounts[t.genre] ?? 0) / maxG;
    final m = (mCounts[t.mood] ?? 0) / maxM;
    final likedBonus = likes.contains(t.id) ? 0.22 : 0.0;
    final gemBonus = t.isHiddenGem ? 0.16 : 0.0;
    final seedBonus = (seedMood != null && t.mood.toLowerCase() == seedMood.toLowerCase()) ? 0.55 : 0.0;
    final score = 0.25 + g * 0.26 + m * 0.22 + likedBonus + gemBonus + seedBonus;

    String reason = 'Balanced pick for your current listening window';
    if (seedBonus > 0) {
      reason = 'Matches ${t.mood.toLowerCase()} mood';
    } else if (likedBonus > 0) {
      reason = 'From your liked constellation';
    } else if (t.isYouTube) {
      reason = 'From your official YouTube stream library';
    } else if (t.isHiddenGem) {
      reason = 'Hidden gem discovery boost';
    }
    return MapEntry(t.copyWith(reason: reason), score);
  }).toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  final out = <SonoraTrack>[];
  final pool = scored.map((e) => e.key).toList();
  while (pool.isNotEmpty) {
    final prev = out.isNotEmpty ? out.last.artist : null;
    final idx = pool.indexWhere((t) => t.artist != prev);
    out.add(pool.removeAt(idx >= 0 ? idx : 0));
  }
  return out;
}

List<SonoraTrack> searchCatalogFuzzy(List<SonoraTrack> tracks, String rawQuery) {
  final q = rawQuery.trim().toLowerCase();
  if (q.isEmpty) return tracks;
  final wantRain = RegExp(r'rain|baarish|monsoon').hasMatch(q);
  final wantNight = RegExp(r'night|raat|dark|midnight').hasMatch(q);
  final wantCalm = RegExp(r'calm|focus|study|shaanti|sleep|ambient').hasMatch(q);
  final tokens = q.split(RegExp(r'\s+')).where((w) => w.length >= 2).toList();

  final scored = <MapEntry<SonoraTrack, double>>[];
  for (final t in tracks) {
    final hay = '${t.title} ${t.artist} ${t.album} ${t.genre} ${t.mood} ${t.lyrics.map((l) => l.text).join(' ')}'.toLowerCase();
    double score = 0;
    if (hay.contains(q)) score += 10;
    for (final tok in tokens) {
      if (hay.contains(tok)) {
        score += 3;
      } else if (tok.length >= 4 && hay.contains(tok.substring(0, tok.length - 1))) {
        score += 1.5;
      }
    }
    if (wantRain && (t.mood == 'Rainy' || hay.contains('rain') || hay.contains('monsoon'))) score += 4;
    if (wantNight && (t.mood == 'Nocturnal' || t.energy < 0.45)) score += 3;
    if (wantCalm && (t.mood == 'Calm' || t.energy <= 0.55)) score += 3;
    if (score > 0) scored.add(MapEntry(t, score));
  }
  scored.sort((a, b) => b.value.compareTo(a.value));
  return scored.map((e) => e.key).toList();
}

SoundDnaSummary computeSoundDna(List<HistoryEntry> history, List<SonoraTrack> tracks) {
  final byId = {for (final t in tracks) t.id: t};
  final genreCounts = <String, int>{};
  double energy = 0, warmth = 0, acoustic = 0, valence = 0;
  int feat = 0, nocturnal = 0, totalMs = 0;
  final uniq = <String>{};

  for (final h in history) {
    uniq.add(h.trackId);
    totalMs += h.msPlayed;
    genreCounts[h.genre] = (genreCounts[h.genre] ?? 0) + 1;
    final dt = DateTime.tryParse(h.playedAt);
    if (dt != null && (dt.hour >= 21 || dt.hour < 5)) nocturnal++;
    final tr = byId[h.trackId];
    if (tr != null) {
      energy += tr.energy;
      warmth += tr.warmth;
      acoustic += tr.acousticness;
      valence += tr.valence;
      feat++;
    }
  }

  final n = math.max(1, history.length);
  final avgE = feat > 0 ? energy / feat : 0.42;
  final avgW = feat > 0 ? warmth / feat : 0.78;
  final avgA = feat > 0 ? acoustic / feat : 0.64;
  final avgV = feat > 0 ? valence / feat : 0.48;
  final disc = history.isEmpty ? 0.62 : math.min(1.0, uniq.length / math.max(1.0, history.length * 0.85));
  final noc = history.isEmpty ? 0.45 : nocturnal / n;

  String archetype = 'Quiet Cartographer';
  String subtitle = 'Balanced curiosity across warm acoustics and open sonic spaces.';
  if (history.isEmpty) {
    archetype = 'Fresh Orbit';
    subtitle = 'Play a few tracks to calibrate your personal music identity.';
  } else if (noc > 0.55) {
    archetype = 'Nocturne Architect';
    subtitle = 'Drawn to late-night atmosphere, low shimmer, and contemplative pacing.';
  } else if (avgE > 0.58) {
    archetype = 'Kinetic Horizon';
    subtitle = 'Leans into forward pulse, deeper low-end, and cinematic motion.';
  } else if (avgA > 0.72) {
    archetype = 'Analog Naturalist';
    subtitle = 'Prefers organic room tone, felt keys, rain texture, and warmth.';
  }

  final topG = genreCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  return SoundDnaSummary(
    archetype: archetype,
    subtitle: subtitle,
    totalPlays: history.length,
    totalMinutes: history.isEmpty ? 0 : math.max(1, totalMs ~/ 60000),
    avgEnergy: avgE,
    avgWarmth: avgW,
    avgAcoustic: avgA,
    avgValence: avgV,
    discoveryIndex: disc,
    nocturnalRatio: noc,
    topGenres: topG.take(5).toList(),
  );
}
