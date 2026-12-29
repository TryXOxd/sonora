import 'dart:math' as math;
import '../models/sonora_models.dart';

/// Silent on-device listening behavior & taste analyzer.
/// Never displays "DNA" or "mood plane" screens — quietly learns what the user
/// listens to (language, genre, artist) and how they listen (completions, skips,
/// likes, time-of-day) to power "Made for Your Vibe" & same-vibe Up Next radio.
class VibeProfile {
  final Map<String, double> languageScores;
  final Map<String, double> genreScores;
  final Map<String, double> artistScores;
  final Map<String, double> trackPenalty; // skips lower score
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

class VibeEngine {
  static VibeProfile analyze(List<HistoryEntry> history, Set<String> likes, List<SonoraTrack> catalog) {
    final byId = {for (final t in catalog) t.id: t};
    final langScores = <String, double>{};
    final genreScores = <String, double>{};
    final artistScores = <String, double>{};
    final penalties = <String, double>{};
    double energySum = 0;
    double energyWeight = 0;

    final nowHour = DateTime.now().hour;

    for (final h in history) {
      final playedAt = DateTime.tryParse(h.playedAt);
      final recency = playedAt == null
          ? 0.6
          : math.max(0.25, 1.0 - (DateTime.now().difference(playedAt).inDays / 30.0));
      final sameTimeBonus = playedAt != null && (playedAt.hour - nowHour).abs() <= 3 ? 1.25 : 1.0;

      // How they listen: full completion rewards strongly, quick skip penalizes
      final ratio = h.completionRatio;
      final behaviorWeight = h.skipped || ratio < 0.20
          ? -0.85
          : ratio >= 0.70
              ? 1.85
              : 0.90;

      final w = behaviorWeight * recency * sameTimeBonus;
      final lang = h.languageTag.isNotEmpty ? h.languageTag : (byId[h.trackId]?.languageTag ?? 'english');
      langScores[lang] = (langScores[lang] ?? 0) + w;
      genreScores[h.genre] = (genreScores[h.genre] ?? 0) + w;
      artistScores[h.artist.toLowerCase()] = (artistScores[h.artist.toLowerCase()] ?? 0) + w;

      if (behaviorWeight < 0) {
        penalties[h.trackId] = (penalties[h.trackId] ?? 0) + 1.4;
      }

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

    final targetEnergy = energyWeight > 0 ? (energySum / energyWeight).clamp(0.20, 0.85) : 0.52;
    return VibeProfile(
      languageScores: langScores,
      genreScores: genreScores,
      artistScores: artistScores,
      trackPenalty: penalties,
      preferredEnergy: targetEnergy,
      totalSessions: history.length,
    );
  }

  /// Personalized "Made for Your Vibe" recommendations shown on Home.
  static List<SonoraTrack> recommendForUser(
    List<SonoraTrack> pool,
    List<HistoryEntry> history,
    Set<String> likes, {
    int limit = 14,
  }) {
    final profile = analyze(history, likes, pool);
    final rng = math.Random();
    final scored = pool.map((t) {
      final langW = (profile.languageScores[t.languageTag] ?? 0).clamp(-2.0, 12.0) * 0.45;
      final genW = (profile.genreScores[t.genre] ?? 0).clamp(-2.0, 10.0) * 0.40;
      final artW = (profile.artistScores[t.artist.toLowerCase()] ?? 0).clamp(-2.0, 10.0) * 0.35;
      final energyFit = (1.0 - (t.energy - profile.preferredEnergy).abs()) * 2.0;
      final likeBonus = likes.contains(t.id) ? 1.5 : 0.0;
      final skipPenalty = profile.trackPenalty[t.id] ?? 0.0;
      final bollywoodBoost = history.isEmpty && (t.languageTag == 'hindi' || t.languageTag == 'punjabi') ? 1.2 : 0.0;
      final jitter = rng.nextDouble() * 0.65;
      final score = energyFit + langW + genW + artW + likeBonus + bollywoodBoost - skipPenalty + jitter;

      String reason;
      if (likes.contains(t.id)) {
        reason = 'Because you loved it';
      } else if ((profile.artistScores[t.artist.toLowerCase()] ?? 0) > 1.5) {
        reason = 'More from ${t.artist}';
      } else if (t.languageTag == 'hindi') {
        reason = 'Hindi vibe match';
      } else if (t.languageTag == 'punjabi') {
        reason = 'Desi energy pick';
      } else if (t.languageTag == 'chill') {
        reason = 'Matches your chill feel';
      } else if (profile.totalSessions > 0) {
        reason = 'Picked for your listening feel';
      } else {
        reason = 'Popular right now';
      }
      return MapEntry(t.copyWith(reason: reason), score);
    }).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return _diversifyArtists(scored.map((e) => e.key).toList(), limit);
  }

  /// Generates a randomized "Same-Vibe" Up Next radio queue whenever the user
  /// taps ANY song — keeps the feel, language, genre & energy coherent!
  static List<SonoraTrack> buildSameVibeQueue(
    SonoraTrack seed,
    List<SonoraTrack> pool,
    List<HistoryEntry> history,
    Set<String> likes, {
    int maxTracks = 24,
  }) {
    final profile = analyze(history, likes, pool);
    final rng = math.Random();
    final candidates = pool.where((t) => t.id != seed.id).toList();

    final scored = candidates.map((t) {
      double score = 0;
      // 1. Language & regional feel match (keeps Hindi after Hindi, English after English!)
      if (t.languageTag == seed.languageTag) score += 4.2;
      if (seed.languageTag == 'hindi' && t.languageTag == 'punjabi') score += 2.2;
      if (seed.languageTag == 'punjabi' && t.languageTag == 'hindi') score += 2.0;
      if (seed.languageTag == 'chill' && t.energy < 0.50) score += 2.2;

      // 2. Genre & acoustic/energy feel match
      if (t.genre.toLowerCase() == seed.genre.toLowerCase()) score += 2.8;
      final eDiff = (t.energy - seed.energy).abs();
      final vDiff = (t.valence - seed.valence).abs();
      score += (1.0 - eDiff) * 2.4 + (1.0 - vDiff) * 1.2;

      // 3. Same source slight smoothness bonus (avoids jumping to YouTube IFrame unless seed is YT)
      if (seed.isYouTube == t.isYouTube) score += 0.9;
      if (!seed.isYouTube && t.isYouTube) score -= 2.2;

      // 4. User taste & skip penalty
      score += (profile.genreScores[t.genre] ?? 0).clamp(-1.5, 4.0) * 0.25;
      score += likes.contains(t.id) ? 1.1 : 0.0;
      score -= (profile.trackPenalty[t.id] ?? 0) * 0.9;

      // 5. Controlled randomness so every session creates a fresh random same-vibe playlist!
      score += rng.nextDouble() * 2.2;

      String reason = t.languageTag == seed.languageTag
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
