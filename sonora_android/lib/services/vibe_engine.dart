import 'dart:math' as math;
import '../models/sonora_models.dart';

class VibeProfile {
  final Map<String, double> languageScores;
  final Map<String, double> genreScores;
  final Map<String, double> artistScores;
  final Map<String, double> trackPenalty;
  final double preferredEnergy;
  final int totalSessions;

  const VibeProfile({
    required this.languageScores,
    required this.genreScores,
    required this.artistScores,
    required this.trackPenalty,
    required this.preferredEnergy,
    required this.totalSessions,
  });

  String get topLanguage {
    if (languageScores.isEmpty) return 'hindi';
    final sorted = languageScores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first.key;
  }
}

class BecauseYouPlayedShelf {
  final String seedTitle;
  final List<SonoraTrack> tracks;
  const BecauseYouPlayedShelf({required this.seedTitle, required this.tracks});
}

class VibeEngine {
  static VibeProfile analyze(
    List<HistoryEntry> history,
    Set<String> likes,
    List<SonoraTrack> catalog, {
    Set<String> preferredLanguages = const {},
  }) {
    final byId = {for (final t in catalog) t.id: t};
    final langScores = <String, double>{};
    final genreScores = <String, double>{};
    final artistScores = <String, double>{};
    final penalties = <String, double>{};
    double energySum = 0;
    double energyWeight = 0;

    // Explicit user language selections give a strong clean baseline
    for (final lang in preferredLanguages) {
      langScores[lang] = (langScores[lang] ?? 0) + 4.5;
    }

    final nowHour = DateTime.now().hour;

    for (final h in history) {
      final playedAt = DateTime.tryParse(h.playedAt);
      final recency = playedAt == null
          ? 0.6
          : math.max(0.25, 1.0 - (DateTime.now().difference(playedAt).inDays / 30.0));
      final sameTimeBonus = playedAt != null && (playedAt.hour - nowHour).abs() <= 3 ? 1.25 : 1.0;

      final ratio = h.completionRatio;
      final behaviorWeight = h.skipped || ratio < 0.20
          ? -0.85
          : ratio >= 0.70
              ? 1.9
              : 0.95;

      final w = behaviorWeight * recency * sameTimeBonus;
      final lang = h.languageTag.isNotEmpty ? h.languageTag : (byId[h.trackId]?.languageTag ?? 'english');
      langScores[lang] = (langScores[lang] ?? 0) + w;
      genreScores[h.genre] = (genreScores[h.genre] ?? 0) + w;
      artistScores[h.artist.toLowerCase()] = (artistScores[h.artist.toLowerCase()] ?? 0) + w;

      if (behaviorWeight < 0) penalties[h.trackId] = (penalties[h.trackId] ?? 0) + 1.4;

      final tr = byId[h.trackId];
      if (tr != null && behaviorWeight > 0) {
        energySum += tr.energy * behaviorWeight;
        energyWeight += behaviorWeight;
      }
    }

    for (final id in likes) {
      final tr = byId[id];
      if (tr == null) continue;
      langScores[tr.languageTag] = (langScores[tr.languageTag] ?? 0) + 3.0;
      genreScores[tr.genre] = (genreScores[tr.genre] ?? 0) + 2.5;
      artistScores[tr.artist.toLowerCase()] = (artistScores[tr.artist.toLowerCase()] ?? 0) + 2.2;
      energySum += tr.energy * 2.5;
      energyWeight += 2.5;
    }

    final targetEnergy = energyWeight > 0 ? (energySum / energyWeight).clamp(0.20, 0.85) : 0.54;
    return VibeProfile(
      languageScores: langScores,
      genreScores: genreScores,
      artistScores: artistScores,
      trackPenalty: penalties,
      preferredEnergy: targetEnergy,
      totalSessions: history.length,
    );
  }

  static List<SonoraTrack> recommendForUser(
    List<SonoraTrack> pool,
    List<HistoryEntry> history,
    Set<String> likes, {
    Set<String> preferredLanguages = const {},
    int limit = 16,
  }) {
    final profile = analyze(history, likes, pool, preferredLanguages: preferredLanguages);
    final rng = math.Random();
    final scored = pool.where((t) => t.sourceType != SonoraSourceType.direct).map((t) {
      final langW = (profile.languageScores[t.languageTag] ?? 0).clamp(-2.0, 14.0) * 0.48;
      final genW = (profile.genreScores[t.genre] ?? 0).clamp(-2.0, 10.0) * 0.36;
      final artW = (profile.artistScores[t.artist.toLowerCase()] ?? 0).clamp(-2.0, 10.0) * 0.35;
      final energyFit = (1.0 - (t.energy - profile.preferredEnergy).abs()) * 1.8;
      final likeBonus = likes.contains(t.id) ? 1.5 : 0.0;
      final skipPenalty = profile.trackPenalty[t.id] ?? 0.0;
      final defaultIndiaBoost = (history.isEmpty && preferredLanguages.isEmpty && (t.languageTag == 'hindi' || t.languageTag == 'punjabi')) ? 1.6 : 0.0;
      final jitter = rng.nextDouble() * 0.55;
      final score = energyFit + langW + genW + artW + likeBonus + defaultIndiaBoost - skipPenalty + jitter;

      String reason;
      if (likes.contains(t.id)) {
        reason = 'Because you liked it';
      } else if (preferredLanguages.contains(t.languageTag)) {
        reason = 'From your ${_langLabel(t.languageTag)} taste';
      } else if ((profile.artistScores[t.artist.toLowerCase()] ?? 0) > 1.5) {
        reason = 'More from ${t.artist}';
      } else if (profile.totalSessions > 0) {
        reason = 'Matches your listening feel';
      } else {
        reason = 'Trending right now';
      }
      return MapEntry(t.copyWith(reason: reason), score);
    }).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return _diversifyArtists(scored.map((e) => e.key).toList(), limit);
  }

  /// Builds a dynamic "Because you played <Song>" shelf from the latest non-skipped song.
  static BecauseYouPlayedShelf? buildBecauseYouPlayed(
    List<SonoraTrack> pool,
    List<HistoryEntry> history,
    Set<String> likes, {
    Set<String> preferredLanguages = const {},
  }) {
    final valid = history.where((h) => !h.skipped && h.completionRatio >= 0.35).toList();
    if (valid.isEmpty) return null;
    final last = valid.first;
    final seed = pool.where((t) => t.id == last.trackId).firstOrNull;
    if (seed == null) return null;
    final queue = buildSameVibeQueue(
      seed,
      pool,
      history,
      likes,
      preferredLanguages: preferredLanguages,
      maxTracks: 13,
    );
    if (queue.length < 3) return null;
    return BecauseYouPlayedShelf(seedTitle: seed.title, tracks: queue.skip(1).toList());
  }

  /// Instant 1-tap curated radio mixes ("Desi Heat", "Late-Night Drive", "Global Chill", "Morning Lift").
  static List<SonoraTrack> buildTasteMix(String mixId, List<SonoraTrack> pool, Set<String> likes) {
    final rng = math.Random();
    final filtered = pool.where((t) {
      if (t.sourceType == SonoraSourceType.direct) return false;
      switch (mixId) {
        case 'desi':
          return t.languageTag == 'hindi' || t.languageTag == 'punjabi' || t.languageTag == 'haryanvi' || t.languageTag == 'bhojpuri';
        case 'night':
          return t.energy <= 0.65 || t.languageTag == 'hindi' || t.languageTag == 'chill';
        case 'global':
          return t.languageTag == 'english' || t.languageTag == 'kpop';
        case 'south':
          return t.languageTag == 'tamil' || t.languageTag == 'telugu' || t.languageTag == 'malayalam' || t.languageTag == 'kannada';
        default:
          return true;
      }
    }).toList();
    final src = filtered.isNotEmpty ? filtered : pool.where((t) => t.sourceType != SonoraSourceType.direct).toList();
    src.shuffle(rng);
    src.sort((a, b) => (likes.contains(b.id) ? 1 : 0).compareTo(likes.contains(a.id) ? 1 : 0));
    return _diversifyArtists(src, 20);
  }

  static List<SonoraTrack> buildSameVibeQueue(
    SonoraTrack seed,
    List<SonoraTrack> pool,
    List<HistoryEntry> history,
    Set<String> likes, {
    Set<String> preferredLanguages = const {},
    int maxTracks = 24,
  }) {
    final profile = analyze(history, likes, pool, preferredLanguages: preferredLanguages);
    final rng = math.Random();
    final candidates = pool.where((t) => t.id != seed.id && t.sourceType != SonoraSourceType.direct).toList();

    final scored = candidates.map((t) {
      double score = 0;
      if (t.languageTag == seed.languageTag) score += 4.2;
      if (seed.languageTag == 'hindi' && t.languageTag == 'punjabi') score += 2.2;
      if (seed.languageTag == 'punjabi' && t.languageTag == 'hindi') score += 2.0;
      if (t.genre.toLowerCase() == seed.genre.toLowerCase()) score += 2.8;
      final eDiff = (t.energy - seed.energy).abs();
      final vDiff = (t.valence - seed.valence).abs();
      score += (1.0 - eDiff) * 2.2 + (1.0 - vDiff) * 1.1;
      score += (profile.languageScores[t.languageTag] ?? 0).clamp(-1.0, 4.0) * 0.2;
      score += likes.contains(t.id) ? 1.1 : 0.0;
      score -= (profile.trackPenalty[t.id] ?? 0) * 0.9;
      score += rng.nextDouble() * 2.1;

      final reason = t.languageTag == seed.languageTag
          ? 'Same ${_langLabel(t.languageTag)} vibe'
          : (t.genre == seed.genre ? 'Matching ${t.genre} feel' : 'Smooth vibe transition');
      return MapEntry(t.copyWith(reason: reason), score);
    }).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topPool = scored.take(math.min(maxTracks * 2, scored.length)).map((e) => e.key).toList();
    return [seed, ..._diversifyArtists(topPool, maxTracks - 1)];
  }

  static String _langLabel(String tag) {
    switch (tag) {
      case 'hindi':
        return 'Bollywood';
      case 'punjabi':
        return 'Punjabi';
      case 'tamil':
        return 'Tamil';
      case 'telugu':
        return 'Telugu';
      case 'malayalam':
        return 'Malayalam';
      case 'kannada':
        return 'Kannada';
      case 'bengali':
        return 'Bengali';
      case 'marathi':
        return 'Marathi';
      case 'bhojpuri':
        return 'Bhojpuri';
      case 'haryanvi':
        return 'Haryanvi';
      case 'gujarati':
        return 'Gujarati';
      case 'kpop':
        return 'K-Pop';
      case 'chill':
        return 'chill';
      default:
        return 'global';
    }
  }

  static List<SonoraTrack> _diversifyArtists(List<SonoraTrack> ordered, int limit) {
    final result = <SonoraTrack>[];
    final pool = List<SonoraTrack>.from(ordered);
    while (pool.isNotEmpty && result.length < limit) {
      final prevArtist = result.isNotEmpty ? result.last.artist.toLowerCase() : null;
      final idx = pool.indexWhere((t) => t.artist.toLowerCase() != prevArtist);
      result.add(pool.removeAt(idx >= 0 ? idx : 0));
    }
    return result;
  }
}
