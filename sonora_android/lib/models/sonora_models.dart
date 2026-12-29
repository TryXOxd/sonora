enum SonoraSourceType { direct, youtubeEmbed }

enum SonoraRepeatMode { off, all, one }

class LyricLine {
  final int startMs;
  final String text;
  const LyricLine({required this.startMs, required this.text});
}

class SonoraTrack {
  final String id;
  final String title;
  final String artist;
  final String album;
  final SonoraSourceType sourceType;
  final String? assetAudioPath;
  final String? youtubeVideoId;
  final String coverPath;
  final bool isNetworkCover;
  final int durationMs;
  final String genre;
  final String mood;
  final int bpm;
  final String musicalKey;
  final double energy;
  final double valence;
  final double acousticness;
  final double warmth;
  final bool isHiddenGem;
  final String attribution;
  final List<LyricLine> lyrics;
  final String? reason;

  const SonoraTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.sourceType,
    this.assetAudioPath,
    this.youtubeVideoId,
    required this.coverPath,
    this.isNetworkCover = false,
    required this.durationMs,
    required this.genre,
    required this.mood,
    this.bpm = 84,
    this.musicalKey = 'Auto',
    this.energy = 0.5,
    this.valence = 0.5,
    this.acousticness = 0.5,
    this.warmth = 0.7,
    this.isHiddenGem = false,
    required this.attribution,
    this.lyrics = const [],
    this.reason,
  });

  bool get isYouTube => sourceType == SonoraSourceType.youtubeEmbed;

  SonoraTrack copyWith({String? reason, int? durationMs}) => SonoraTrack(
        id: id,
        title: title,
        artist: artist,
        album: album,
        sourceType: sourceType,
        assetAudioPath: assetAudioPath,
        youtubeVideoId: youtubeVideoId,
        coverPath: coverPath,
        isNetworkCover: isNetworkCover,
        durationMs: durationMs ?? this.durationMs,
        genre: genre,
        mood: mood,
        bpm: bpm,
        musicalKey: musicalKey,
        energy: energy,
        valence: valence,
        acousticness: acousticness,
        warmth: warmth,
        isHiddenGem: isHiddenGem,
        attribution: attribution,
        lyrics: lyrics,
        reason: reason ?? this.reason,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'sourceType': sourceType.name,
        'youtubeVideoId': youtubeVideoId,
        'coverPath': coverPath,
        'isNetworkCover': isNetworkCover,
        'durationMs': durationMs,
        'genre': genre,
        'mood': mood,
        'attribution': attribution,
      };

  factory SonoraTrack.fromYouTubeJson(Map<String, dynamic> j) => SonoraTrack(
        id: j['id'] as String? ?? 'yt-${j['youtubeVideoId']}',
        title: j['title'] as String? ?? 'YouTube Song',
        artist: j['artist'] as String? ?? 'YouTube Artist',
        album: j['album'] as String? ?? 'YouTube Official',
        sourceType: SonoraSourceType.youtubeEmbed,
        youtubeVideoId: j['youtubeVideoId'] as String?,
        coverPath: j['coverPath'] as String? ??
            j['coverUrl'] as String? ??
            'https://i.ytimg.com/vi/${j['youtubeVideoId']}/hqdefault.jpg',
        isNetworkCover: true,
        durationMs: (j['durationMs'] as num?)?.toInt() ?? 210000,
        genre: j['genre'] as String? ?? 'YouTube Discovery',
        mood: j['mood'] as String? ?? 'Nocturnal',
        attribution: j['attribution'] as String? ?? 'Official YouTube Player stream',
      );
}

class SonoraPlaylist {
  final String id;
  final String title;
  final String description;
  final List<String> trackIds;
  final String createdAt;

  const SonoraPlaylist({
    required this.id,
    required this.title,
    required this.description,
    required this.trackIds,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'trackIds': trackIds,
        'createdAt': createdAt,
      };

  factory SonoraPlaylist.fromJson(Map<String, dynamic> j) => SonoraPlaylist(
        id: j['id'] as String,
        title: j['title'] as String,
        description: j['description'] as String? ?? '',
        trackIds: (j['trackIds'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        createdAt: j['createdAt'] as String? ?? DateTime.now().toIso8601String(),
      );
}

class CollectionBlock {
  final String type; // 'chapter' | 'note' | 'track'
  final String? title;
  final String? text;
  final String? trackId;
  const CollectionBlock({required this.type, this.title, this.text, this.trackId});
}

class SonicCollection {
  final String id;
  final String title;
  final String subtitle;
  final String story;
  final String seasonTag;
  final String coverPath;
  final List<CollectionBlock> items;

  const SonicCollection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.story,
    required this.seasonTag,
    required this.coverPath,
    required this.items,
  });
}

class HistoryEntry {
  final String trackId;
  final String trackTitle;
  final String artist;
  final String genre;
  final String mood;
  final int msPlayed;
  final String playedAt;

  const HistoryEntry({
    required this.trackId,
    required this.trackTitle,
    required this.artist,
    required this.genre,
    required this.mood,
    required this.msPlayed,
    required this.playedAt,
  });

  Map<String, dynamic> toJson() => {
        'trackId': trackId,
        'trackTitle': trackTitle,
        'artist': artist,
        'genre': genre,
        'mood': mood,
        'msPlayed': msPlayed,
        'playedAt': playedAt,
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> j) => HistoryEntry(
        trackId: j['trackId'] as String,
        trackTitle: j['trackTitle'] as String,
        artist: j['artist'] as String,
        genre: j['genre'] as String? ?? 'Ambient',
        mood: j['mood'] as String? ?? 'Calm',
        msPlayed: (j['msPlayed'] as num?)?.toInt() ?? 0,
        playedAt: j['playedAt'] as String,
      );
}

class BookmarkEntry {
  final String id;
  final String trackId;
  final String trackTitle;
  final int positionMs;
  final String label;
  final String createdAt;

  const BookmarkEntry({
    required this.id,
    required this.trackId,
    required this.trackTitle,
    required this.positionMs,
    required this.label,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'trackId': trackId,
        'trackTitle': trackTitle,
        'positionMs': positionMs,
        'label': label,
        'createdAt': createdAt,
      };

  factory BookmarkEntry.fromJson(Map<String, dynamic> j) => BookmarkEntry(
        id: j['id'] as String,
        trackId: j['trackId'] as String,
        trackTitle: j['trackTitle'] as String,
        positionMs: (j['positionMs'] as num?)?.toInt() ?? 0,
        label: j['label'] as String,
        createdAt: j['createdAt'] as String,
      );
}

class JournalEntry {
  final String id;
  final String title;
  final String body;
  final String moodTag;
  final String? trackTitle;
  final String entryDate;

  const JournalEntry({
    required this.id,
    required this.title,
    required this.body,
    required this.moodTag,
    this.trackTitle,
    required this.entryDate,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'moodTag': moodTag,
        'trackTitle': trackTitle,
        'entryDate': entryDate,
      };

  factory JournalEntry.fromJson(Map<String, dynamic> j) => JournalEntry(
        id: j['id'] as String,
        title: j['title'] as String,
        body: j['body'] as String,
        moodTag: j['moodTag'] as String? ?? 'Nocturnal',
        trackTitle: j['trackTitle'] as String?,
        entryDate: j['entryDate'] as String,
      );
}

class SoundDnaSummary {
  final String archetype;
  final String subtitle;
  final int totalPlays;
  final int totalMinutes;
  final double avgEnergy;
  final double avgWarmth;
  final double avgAcoustic;
  final double avgValence;
  final double discoveryIndex;
  final double nocturnalRatio;
  final List<MapEntry<String, int>> topGenres;

  const SoundDnaSummary({
    required this.archetype,
    required this.subtitle,
    required this.totalPlays,
    required this.totalMinutes,
    required this.avgEnergy,
    required this.avgWarmth,
    required this.avgAcoustic,
    required this.avgValence,
    required this.discoveryIndex,
    required this.nocturnalRatio,
    required this.topGenres,
  });
}
