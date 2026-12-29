import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/catalog.dart';
import '../models/sonora_models.dart';
import '../theme/sonora_theme.dart';
import 'audius_service.dart';
import 'download_manager.dart';
import 'sonora_audio_handler.dart';
import 'vibe_engine.dart';

typedef YouTubeCommandCallback = void Function(String action, dynamic value);

class SonoraController extends ChangeNotifier {
  final SonoraAudioHandler _audioHandler;
  final AudiusService _audius = AudiusService();
  final DownloadManager downloads = DownloadManager();

  static const MethodChannel _shareChannel = MethodChannel('com.sonora.sonora_android/share');
  static const MethodChannel _displayChannel = MethodChannel('com.sonora.sonora_android/display');

  /// Dedicated notifier for high-frequency position ticks so seek bars & progress lines
  /// animate at 120-160fps WITHOUT rebuilding the whole app tree every 200ms!
  final ValueNotifier<int> positionMsNotifier = ValueNotifier<int>(0);

  YouTubeCommandCallback? onYouTubeCommand;
  void Function(String message)? onToast;

  // Catalog pools
  List<SonoraTrack> _localTracks = [];
  List<SonoraTrack> _importedTracks = [];
  List<SonoraTrack> _hindiTrending = [];
  List<SonoraTrack> _englishTrending = [];
  List<SonoraTrack> _punjabiTrending = [];
  List<SonoraTrack> _chillTrending = [];
  List<SonoraTrack> _freeDownloadTracks = [];
  List<SonoraTrack> _tracks = List<SonoraTrack>.from(kStudioTracks);
  List<SonoraTrack> _queue = List<SonoraTrack>.from(kStudioTracks);
  SonoraTrack? _currentTrack = kStudioTracks.first;
  int _queueIndex = 0;

  bool _feedsLoading = false;
  String? _feedsError;
  double _refreshRateHz = 60.0;

  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _shuffle = false;
  bool _autoVibeQueue = true;
  SonoraRepeatMode _repeat = SonoraRepeatMode.off;
  double _volume = 0.85;
  double _speed = 1.0;
  int _positionMs = 0;
  int _durationMs = kStudioTracks.first.durationMs;
  int? _loopA;
  int? _loopB;
  Timer? _sleepTimer;
  DateTime? _sleepEndsAt;
  String? _errorMessage;

  bool _ytMinimized = false;
  bool _pauseHistory = false;
  bool _youtubeSearchEnabled = false;
  String _assistantMode = 'rule_based';

  // Theme personalization
  String _accentPresetId = kSonoraPresets.first.id;
  bool _amoledBlack = false;

  // Real 5-band Android Equalizer
  bool _eqEnabled = false;
  String _eqPresetId = 'flat';
  List<double> _eqNormalized = [0.5, 0.5, 0.5, 0.5, 0.5];

  Set<String> _likedIds = {};
  List<SonoraPlaylist> _playlists = [];
  List<HistoryEntry> _history = [];
  List<BookmarkEntry> _bookmarks = [];
  List<JournalEntry> _journals = [];

  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;
  int _playStartMs = 0;
  String? _activeHistoryTrackId;

  // Getters
  SonoraAudioHandler get audioHandler => _audioHandler;
  List<SonoraTrack> get tracks => List.unmodifiable(_tracks);
  List<SonoraTrack> get localTracks => List.unmodifiable(_localTracks);
  List<SonoraTrack> get importedYouTubeTracks => List.unmodifiable(_importedTracks);
  List<SonoraTrack> get hindiTrending => List.unmodifiable(_hindiTrending);
  List<SonoraTrack> get englishTrending => List.unmodifiable(_englishTrending);
  List<SonoraTrack> get punjabiTrending => List.unmodifiable(_punjabiTrending);
  List<SonoraTrack> get chillTrending => List.unmodifiable(_chillTrending);
  List<SonoraTrack> get freeDownloadTracks => List.unmodifiable(_freeDownloadTracks);
  List<SonoraTrack> get forYouTracks => VibeEngine.recommendForUser(_tracks, _history, _likedIds, limit: 14);
  bool get feedsLoading => _feedsLoading;
  String? get feedsError => _feedsError;
  double get refreshRateHz => _refreshRateHz;
  bool get autoVibeQueue => _autoVibeQueue;
  List<SonoraTrack> get queue => List.unmodifiable(_queue);
  SonoraTrack? get currentTrack => _currentTrack;
  int get queueIndex => _queueIndex;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  bool get shuffle => _shuffle;
  SonoraRepeatMode get repeat => _repeat;
  double get volume => _volume;
  double get speed => _speed;
  int get positionMs => _positionMs;
  int get durationMs => math.max(1000, _durationMs);
  int? get loopA => _loopA;
  int? get loopB => _loopB;
  DateTime? get sleepEndsAt => _sleepEndsAt;
  String? get errorMessage => _errorMessage;
  bool get ytMinimized => _ytMinimized;
  bool get pauseHistory => _pauseHistory;
  bool get youtubeSearchEnabled => _youtubeSearchEnabled;
  String get assistantMode => _assistantMode;
  String get accentPresetId => _accentPresetId;
  bool get amoledBlack => _amoledBlack;
  SonoraAccentPreset get preset => resolvePreset(_accentPresetId);
  bool get eqEnabled => _eqEnabled;
  String get eqPresetId => _eqPresetId;
  List<double> get eqNormalized => List.unmodifiable(_eqNormalized);
  Set<String> get likedIds => _likedIds;
  List<SonoraPlaylist> get playlists => List.unmodifiable(_playlists);
  List<HistoryEntry> get history => List.unmodifiable(_history);
  List<BookmarkEntry> get bookmarks => List.unmodifiable(_bookmarks);
  List<JournalEntry> get journals => List.unmodifiable(_journals);

  SonoraController(this._audioHandler) {
    downloads.onChanged = () {
      _rebuildCatalog();
      notifyListeners();
    };
    _audioHandler.onSkipNext = nextTrack;
    _audioHandler.onSkipPrevious = prevTrack;
    _audioHandler.onCompleted = () {
      if (_currentTrack?.isYouTube != true) _onTrackFinished();
    };
    _bindAudioStreams();
    _initShareIntentChannel();
    unawaited(_queryRefreshRate());
    unawaited(_loadPersisted().then((_) async {
      await downloads.init();
      _rebuildCatalog();
      await loadAllHomeFeeds();
    }));
    unawaited(_fetchCapabilities());
  }

  Future<void> _queryRefreshRate() async {
    try {
      final hz = await _displayChannel.invokeMethod<double>('getRefreshRate');
      if (hz != null && hz > 0) {
        _refreshRateHz = hz;
        notifyListeners();
      }
    } catch (_) {}
  }

  void _rebuildCatalog() {
    final seen = <String>{};
    final merged = <SonoraTrack>[];
    final downloadedTracks = downloads.downloads.map((d) => d.track);
    for (final t in [
      ...downloadedTracks,
      ..._localTracks,
      ..._importedTracks,
      ..._hindiTrending,
      ..._punjabiTrending,
      ..._englishTrending,
      ..._chillTrending,
      ..._freeDownloadTracks,
      ...kStudioTracks,
    ]) {
      if (seen.add(t.id)) merged.add(t);
    }
    _tracks = merged;
  }

  void _bindAudioStreams() {
    final p = _audioHandler.player;
    _posSub = p.positionStream.listen((d) {
      if (_currentTrack?.isYouTube == true) return;
      _positionMs = d.inMilliseconds;
      positionMsNotifier.value = _positionMs;
      if (_loopA != null && _loopB != null && _loopB! > _loopA! + 300 && _positionMs >= _loopB!) {
        unawaited(p.seek(Duration(milliseconds: _loopA!)));
      }
    });
    _durSub = p.durationStream.listen((d) {
      if (_currentTrack?.isYouTube == true || d == null) return;
      if (d.inMilliseconds > 0 && d.inMilliseconds != _durationMs) {
        _durationMs = d.inMilliseconds;
        notifyListeners();
      }
    });
    _stateSub = p.playerStateStream.listen((st) {
      if (_currentTrack?.isYouTube == true) return;
      final nextPlay = st.playing;
      final nextBuf = st.processingState == ProcessingState.loading || st.processingState == ProcessingState.buffering;
      if (nextPlay != _isPlaying || nextBuf != _isBuffering) {
        _isPlaying = nextPlay;
        _isBuffering = nextBuf;
        notifyListeners();
      }
    });
  }

  void _initShareIntentChannel() {
    _shareChannel.setMethodCallHandler((call) async {
      if (call.method == 'onSharedText' && call.arguments is String) {
        await _handleSharedText(call.arguments as String);
      }
    });
    unawaited(_checkInitialSharedText());
  }

  Future<void> _checkInitialSharedText() async {
    try {
      final initial = await _shareChannel.invokeMethod<String>('getInitialSharedText');
      if (initial != null && initial.trim().isNotEmpty) {
        await _handleSharedText(initial);
      }
    } catch (_) {}
  }

  Future<void> _handleSharedText(String shared) async {
    final urlMatch = RegExp(r'https?://\S+').firstMatch(shared);
    final candidate = urlMatch?.group(0) ?? shared.trim();
    if (extractYouTubeId(candidate) != null) {
      try {
        final track = await resolveYouTubeLink(candidate);
        addImportedAndPlay(track);
        onToast?.call('Playing "${track.title}" from Share');
      } catch (e) {
        onToast?.call(e.toString().replaceFirst('Exception: ', ''));
      }
    } else {
      onToast?.call('Share a YouTube / YouTube Music song link to play in SONORA.');
    }
  }

  Future<void> _fetchCapabilities() async {
    try {
      final resp = await http.get(Uri.parse('$kSonoraApiBase/api/capabilities')).timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final data = (jsonDecode(resp.body) as Map<String, dynamic>)['data'] as Map<String, dynamic>?;
        if (data != null) {
          _youtubeSearchEnabled = data['youtubeApiEnabled'] == true;
          _assistantMode = (data['aiAssistantMode'] as String?) ?? 'rule_based';
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  /// Parallel loader for Bollywood/Hindi, English/Global, Punjabi, Chill Lo-Fi, and Free Downloads.
  Future<void> loadAllHomeFeeds() async {
    _feedsLoading = true;
    _feedsError = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _audius.fetchHindiBollywood().catchError((_) => <SonoraTrack>[]),
        _audius.fetchEnglishGlobal().catchError((_) => <SonoraTrack>[]),
        _audius.fetchPunjabiHits().catchError((_) => <SonoraTrack>[]),
        _audius.fetchChillLofi().catchError((_) => <SonoraTrack>[]),
        _audius.fetchFreeDownloads().catchError((_) => <SonoraTrack>[]),
      ]);
      _hindiTrending = results[0];
      _englishTrending = results[1];
      _punjabiTrending = results[2];
      _chillTrending = results[3];
      _freeDownloadTracks = results[4];
      _rebuildCatalog();
      if (_hindiTrending.isEmpty && _englishTrending.isEmpty) {
        _feedsError = 'Online charts unreachable — offline downloads & studio tracks stay ready.';
      }
    } catch (_) {
      _feedsError = 'Online charts unreachable — offline mode active.';
    } finally {
      _feedsLoading = false;
      notifyListeners();
    }
  }

  Future<List<SonoraTrack>> searchAudius(String query, {bool freeDownloadsOnly = false}) async {
    final hits = await _audius.searchTracks(query, limit: 30);
    if (!freeDownloadsOnly) return hits;
    return hits.where((t) => t.isDownloadable && t.downloadUrl != null).toList();
  }

  // Legal Offline Downloads
  Future<void> downloadTrack(SonoraTrack track) async {
    try {
      if (track.sourceType == SonoraSourceType.direct) {
        onToast?.call('"${track.title}" is already bundled offline inside SONORA.');
        return;
      }
      onToast?.call('Downloading "${track.title}"…');
      await downloads.startDownload(track);
      onToast?.call('Saved "${track.title}" for offline playback!');
    } catch (e) {
      onToast?.call(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // Local Phone Music Picker
  Future<int> importLocalAudioFiles() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowMultiple: true,
      allowedExtensions: ['mp3', 'm4a', 'wav', 'flac', 'ogg', 'aac'],
    );
    if (res == null || res.files.isEmpty) return 0;
    int added = 0;
    for (final f in res.files) {
      final path = f.path;
      if (path == null || path.isEmpty) continue;
      final cleanName = f.name.replaceFirst(RegExp(r'\.[^.]+$'), '').replaceAll('_', ' ').trim();
      final parts = cleanName.split(' - ');
      final title = parts.length >= 2 ? parts.sublist(1).join(' - ').trim() : cleanName;
      final artist = parts.length >= 2 ? parts.first.trim() : 'Local Storage';
      final id = 'loc-${path.hashCode.abs()}';
      if (_localTracks.any((t) => t.id == id)) continue;
      _localTracks.insert(
        0,
        SonoraTrack(
          id: id,
          title: title.isEmpty ? f.name : title,
          artist: artist.isEmpty ? 'Local Storage' : artist,
          album: 'On This Phone',
          sourceType: SonoraSourceType.localFile,
          localFilePath: path,
          coverPath: 'assets/images/dawn_acoustic.jpg',
          durationMs: 180000,
          genre: 'Local Music',
          mood: 'Warm',
          languageTag: inferLanguageTag(title, artist, 'local'),
          attribution: 'Local audio file on your Android device',
        ),
      );
      added++;
    }
    if (added > 0) {
      _rebuildCatalog();
      unawaited(_savePersisted());
      notifyListeners();
    }
    return added;
  }

  void removeLocalTrack(String trackId) {
    _localTracks.removeWhere((t) => t.id == trackId);
    _rebuildCatalog();
    unawaited(_savePersisted());
    notifyListeners();
  }

  // Persistence
  Future<void> _loadPersisted() async {
    final prefs = await SharedPreferences.getInstance();
    _pauseHistory = prefs.getBool('pause_history') ?? false;
    _autoVibeQueue = prefs.getBool('auto_vibe_queue') ?? true;
    _accentPresetId = prefs.getString('accent_preset') ?? kSonoraPresets.first.id;
    _amoledBlack = prefs.getBool('amoled_black') ?? false;
    _likedIds = (prefs.getStringList('liked_ids') ?? []).toSet();
    _eqEnabled = prefs.getBool('eq_enabled') ?? false;
    _eqPresetId = prefs.getString('eq_preset') ?? 'flat';
    final rawEq = prefs.getStringList('eq_gains');
    if (rawEq != null && rawEq.length >= 5) {
      _eqNormalized = rawEq.map((e) => double.tryParse(e) ?? 0.5).toList();
    }

    final rawLocal = prefs.getString('local_tracks');
    if (rawLocal != null) {
      try {
        _localTracks = (jsonDecode(rawLocal) as List<dynamic>)
            .map((e) => SonoraTrack.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    final rawImported = prefs.getString('imported_yt_tracks');
    if (rawImported != null) {
      try {
        _importedTracks = (jsonDecode(rawImported) as List<dynamic>)
            .map((e) => SonoraTrack.fromYouTubeJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    final rawPl = prefs.getString('playlists');
    if (rawPl != null) {
      try {
        _playlists = (jsonDecode(rawPl) as List<dynamic>)
            .map((e) => SonoraPlaylist.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    final rawHist = prefs.getString('history');
    if (rawHist != null) {
      try {
        _history = (jsonDecode(rawHist) as List<dynamic>)
            .map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    final rawBm = prefs.getString('bookmarks');
    if (rawBm != null) {
      try {
        _bookmarks = (jsonDecode(rawBm) as List<dynamic>)
            .map((e) => BookmarkEntry.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    final rawJr = prefs.getString('journals');
    if (rawJr != null) {
      try {
        _journals = (jsonDecode(rawJr) as List<dynamic>)
            .map((e) => JournalEntry.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    _rebuildCatalog();
    _queue = List<SonoraTrack>.from(_tracks);
    notifyListeners();
  }

  Future<void> _savePersisted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pause_history', _pauseHistory);
    await prefs.setBool('auto_vibe_queue', _autoVibeQueue);
    await prefs.setString('accent_preset', _accentPresetId);
    await prefs.setBool('amoled_black', _amoledBlack);
    await prefs.setStringList('liked_ids', _likedIds.toList());
    await prefs.setBool('eq_enabled', _eqEnabled);
    await prefs.setString('eq_preset', _eqPresetId);
    await prefs.setStringList('eq_gains', _eqNormalized.map((v) => v.toStringAsFixed(3)).toList());
    await prefs.setString('local_tracks', jsonEncode(_localTracks.map((t) => t.toJson()).toList()));
    await prefs.setString('imported_yt_tracks', jsonEncode(_importedTracks.map((t) => t.toJson()).toList()));
    await prefs.setString('playlists', jsonEncode(_playlists.map((p) => p.toJson()).toList()));
    await prefs.setString('history', jsonEncode(_history.take(250).map((h) => h.toJson()).toList()));
    await prefs.setString('bookmarks', jsonEncode(_bookmarks.map((b) => b.toJson()).toList()));
    await prefs.setString('journals', jsonEncode(_journals.map((j) => j.toJson()).toList()));
  }

  void setAccentPreset(String id) {
    _accentPresetId = id;
    unawaited(_savePersisted());
    notifyListeners();
  }

  void setAmoledBlack(bool val) {
    _amoledBlack = val;
    unawaited(_savePersisted());
    notifyListeners();
  }

  void setAutoVibeQueue(bool val) {
    _autoVibeQueue = val;
    unawaited(_savePersisted());
    notifyListeners();
  }

  // Real 5-band Android Equalizer
  Future<void> setEqEnabled(bool enabled) async {
    _eqEnabled = enabled;
    try {
      await _audioHandler.equalizer.setEnabled(enabled);
      if (enabled) await _pushEqGainsToHardware();
    } catch (_) {}
    unawaited(_savePersisted());
    notifyListeners();
  }

  Future<void> applyEqPreset(EqPreset preset) async {
    _eqPresetId = preset.id;
    _eqNormalized = List<double>.from(preset.normalizedGains);
    _eqEnabled = true;
    try {
      await _audioHandler.equalizer.setEnabled(true);
      await _pushEqGainsToHardware();
    } catch (_) {}
    unawaited(_savePersisted());
    notifyListeners();
  }

  Future<void> setEqBandGain(int index, double normalized) async {
    if (index < 0 || index >= _eqNormalized.length) return;
    _eqNormalized[index] = normalized.clamp(0.0, 1.0);
    _eqPresetId = 'custom';
    _eqEnabled = true;
    try {
      await _audioHandler.equalizer.setEnabled(true);
      await _pushEqGainsToHardware();
    } catch (_) {}
    unawaited(_savePersisted());
    notifyListeners();
  }

  Future<void> _pushEqGainsToHardware() async {
    try {
      final params = await _audioHandler.equalizer.parameters;
      final minDb = params.minDecibels;
      final maxDb = params.maxDecibels;
      final bands = params.bands;
      for (int i = 0; i < bands.length && i < _eqNormalized.length; i++) {
        await bands[i].setGain(minDb + (maxDb - minDb) * _eqNormalized[i]);
      }
    } catch (_) {}
  }

  // YouTube IFrame Bridge
  void handleYouTubeBridgeMessage(String raw) {
    if (_currentTrack?.isYouTube != true) return;
    try {
      final msg = jsonDecode(raw) as Map<String, dynamic>;
      final type = msg['type'] as String?;
      if (type == 'state') {
        final code = (msg['state'] as num?)?.toInt() ?? -1;
        if (code == 1) {
          _isPlaying = true;
          _isBuffering = false;
          _errorMessage = null;
          notifyListeners();
        } else if (code == 2) {
          _isPlaying = false;
          _isBuffering = false;
          notifyListeners();
        } else if (code == 3) {
          _isBuffering = true;
          notifyListeners();
        } else if (code == 0) {
          _onTrackFinished();
        }
      } else if (type == 'progress') {
        _positionMs = (((msg['currentTime'] as num?)?.toDouble() ?? 0) * 1000).round();
        positionMsNotifier.value = _positionMs;
        final durSec = (msg['duration'] as num?)?.toDouble() ?? 0;
        if (durSec > 0) {
          final nextDur = (durSec * 1000).round();
          if ((nextDur - _durationMs).abs() > 1000) {
            _durationMs = nextDur;
            notifyListeners();
          }
        }
        if (_loopA != null && _loopB != null && _loopB! > _loopA! + 300 && _positionMs >= _loopB!) {
          onYouTubeCommand?.call('seek', _loopA! / 1000.0);
        }
      } else if (type == 'error') {
        final code = (msg['code'] as num?)?.toInt() ?? -1;
        _isPlaying = false;
        _isBuffering = false;
        _errorMessage = (code == 101 || code == 150)
            ? 'Owner disabled embedded playback for this YouTube video.'
            : 'This YouTube song could not load. Check network or video availability.';
        notifyListeners();
      }
    } catch (_) {}
  }

  void _recordCurrentHistory({bool skipped = false}) {
    final t = _currentTrack;
    if (t == null || _pauseHistory || _activeHistoryTrackId != t.id) return;
    final elapsed = math.max(_positionMs, DateTime.now().millisecondsSinceEpoch - _playStartMs);
    if (!skipped && elapsed < 4000) return;
    final clampedMs = math.min(elapsed, _durationMs);
    final wasSkip = skipped || (_durationMs > 20000 && clampedMs / _durationMs < 0.20);
    _history.insert(
      0,
      HistoryEntry(
        trackId: t.id,
        trackTitle: t.title,
        artist: t.artist,
        genre: t.genre,
        mood: t.mood,
        languageTag: t.languageTag,
        msPlayed: clampedMs,
        totalMs: _durationMs,
        skipped: wasSkip,
        playedAt: DateTime.now().toIso8601String(),
      ),
    );
    _activeHistoryTrackId = null;
    unawaited(_savePersisted());
  }

  Future<void> playTrack(
    SonoraTrack rawTrack, {
    List<SonoraTrack>? contextQueue,
    int startMs = 0,
    bool userSkippedPrevious = false,
  }) async {
    if (_currentTrack != null && _currentTrack!.id != rawTrack.id) {
      _recordCurrentHistory(skipped: userSkippedPrevious);
    }

    // Automatically use offline downloaded file if already saved on device!
    final dlRec = downloads.getRecord(rawTrack.id);
    final track = (dlRec != null && File(dlRec.localPath).existsSync()) ? dlRec.track : rawTrack;

    // Smart Same-Vibe Auto-Queue ("ek gaana bajane ke baad same vibe tracks!")
    if (contextQueue != null && contextQueue.isNotEmpty) {
      _queue = List<SonoraTrack>.from(contextQueue);
    } else if (_autoVibeQueue && !track.isYouTube) {
      _queue = VibeEngine.buildSameVibeQueue(track, _tracks, _history, _likedIds, maxTracks: 24);
      onToast?.call('Smart Vibe Queue ready · Matching ${track.languageTag == 'hindi' ? 'Hindi' : track.languageTag == 'punjabi' ? 'Punjabi' : track.languageTag == 'chill' ? 'Chill' : track.genre} feel');
    } else if (!_queue.any((t) => t.id == track.id)) {
      _queue.insert(0, track);
    }

    _currentTrack = track;
    _queueIndex = math.max(0, _queue.indexWhere((t) => t.id == track.id));
    _positionMs = startMs;
    positionMsNotifier.value = startMs;
    _durationMs = track.durationMs;
    _loopA = null;
    _loopB = null;
    _errorMessage = null;
    _isBuffering = true;
    _playStartMs = DateTime.now().millisecondsSinceEpoch;
    _activeHistoryTrackId = track.id;
    notifyListeners();

    if (track.isYouTube && track.youtubeVideoId != null) {
      _ytMinimized = false;
      try {
        await _audioHandler.pause();
      } catch (_) {}
      onYouTubeCommand?.call('load', {'videoId': track.youtubeVideoId, 'startSeconds': startMs / 1000.0});
      onYouTubeCommand?.call('volume', (_volume * 100).round());
      if (_speed != 1.0) onYouTubeCommand?.call('rate', _speed);
      notifyListeners();
      return;
    }

    onYouTubeCommand?.call('pause', null);
    try {
      await _audioHandler.loadAndPlay(track, startMs: startMs, volume: _volume, speed: _speed);
      if (_eqEnabled) await _pushEqGainsToHardware();
      _isPlaying = true;
      _isBuffering = false;
    } catch (e) {
      _isPlaying = false;
      _isBuffering = false;
      _errorMessage = 'Could not play audio: ${e.toString().replaceFirst('Exception: ', '')}';
    }
    notifyListeners();
    unawaited(_topUpVibeQueueIfNeeded());
  }

  /// Play a track explicitly preserving a playlist/album order instead of auto-vibe.
  Future<void> playPlaylistOrder(List<SonoraTrack> items, int index) async {
    if (items.isEmpty) return;
    final safeIdx = index.clamp(0, items.length - 1);
    await playTrack(items[safeIdx], contextQueue: items);
  }

  /// Silently fetches extra matching Audius songs when approaching the end of the queue.
  Future<void> _topUpVibeQueueIfNeeded() async {
    if (!_autoVibeQueue || _currentTrack == null || _currentTrack!.isYouTube) return;
    if (_queue.length - _queueIndex > 3) return;
    final seed = _currentTrack!;
    final q = seed.languageTag == 'hindi'
        ? 'hindi'
        : seed.languageTag == 'punjabi'
            ? 'punjabi'
            : seed.languageTag == 'chill'
                ? 'lofi chill'
                : seed.genre;
    try {
      final fetched = await _audius.searchTracks(q, limit: 15);
      final existingIds = _queue.map((e) => e.id).toSet();
      final extras = fetched.where((t) => !existingIds.contains(t.id) && !'${t.title} ${t.artist}'.toLowerCase().contains('hindia')).take(8).toList();
      if (extras.isNotEmpty) {
        _queue.addAll(extras);
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> togglePlay() async {
    final t = _currentTrack;
    if (t == null) {
      if (_queue.isNotEmpty) await playTrack(_queue.first);
      return;
    }
    if (t.isYouTube) {
      if (_isPlaying) {
        onYouTubeCommand?.call('pause', null);
        _isPlaying = false;
      } else {
        _ytMinimized = false;
        onYouTubeCommand?.call('play', null);
        _isPlaying = true;
      }
      notifyListeners();
      return;
    }
    final p = _audioHandler.player;
    if (_isPlaying) {
      await _audioHandler.pause();
    } else {
      if (p.audioSource != null && p.processingState != ProcessingState.idle && p.processingState != ProcessingState.completed) {
        await _audioHandler.play();
      } else {
        await playTrack(t, startMs: _positionMs);
      }
    }
  }

  Future<void> seekTo(int ms) async {
    final clamped = ms.clamp(0, durationMs);
    _positionMs = clamped;
    positionMsNotifier.value = clamped;
    if (_currentTrack?.isYouTube == true) {
      onYouTubeCommand?.call('seek', clamped / 1000.0);
    } else {
      await _audioHandler.seek(Duration(milliseconds: clamped));
    }
  }

  Future<void> setVolume(double v) async {
    _volume = v.clamp(0.0, 1.0);
    await _audioHandler.player.setVolume(_volume);
    onYouTubeCommand?.call('volume', (_volume * 100).round());
    notifyListeners();
  }

  Future<void> setSpeed(double s) async {
    _speed = s.clamp(0.5, 2.0);
    await _audioHandler.player.setSpeed(_speed);
    onYouTubeCommand?.call('rate', _speed);
    notifyListeners();
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void cycleRepeat() {
    _repeat = SonoraRepeatMode.values[(_repeat.index + 1) % SonoraRepeatMode.values.length];
    notifyListeners();
  }

  void setYtMinimized(bool val) {
    _ytMinimized = val;
    notifyListeners();
  }

  void setLoopA() {
    _loopA = _positionMs;
    notifyListeners();
  }

  void setLoopB() {
    _loopB = _positionMs;
    notifyListeners();
  }

  void clearLoop() {
    _loopA = null;
    _loopB = null;
    notifyListeners();
  }

  void setSleepTimer(int? minutes) {
    _sleepTimer?.cancel();
    if (minutes == null) {
      _sleepEndsAt = null;
      notifyListeners();
      return;
    }
    _sleepEndsAt = DateTime.now().add(Duration(minutes: minutes));
    _sleepTimer = Timer(Duration(minutes: minutes), () {
      if (_isPlaying) unawaited(togglePlay());
      _sleepEndsAt = null;
      notifyListeners();
    });
    notifyListeners();
  }

  SonoraTrack? _pickNext() {
    if (_queue.isEmpty) return null;
    if (_shuffle && _queue.length > 1) {
      final pool = _queue.where((t) => t.id != _currentTrack?.id).toList();
      return pool[math.Random().nextInt(pool.length)];
    }
    final nextIdx = _queueIndex + 1;
    if (nextIdx < _queue.length) return _queue[nextIdx];
    if (_repeat == SonoraRepeatMode.all) return _queue.first;
    return null;
  }

  void _onTrackFinished() {
    _recordCurrentHistory(skipped: false);
    if (_repeat == SonoraRepeatMode.one && _currentTrack != null) {
      unawaited(playTrack(_currentTrack!, contextQueue: _queue, startMs: 0));
      return;
    }
    final n = _pickNext();
    if (n != null) {
      unawaited(playTrack(n, contextQueue: _queue, startMs: 0));
    } else {
      _isPlaying = false;
      _positionMs = 0;
      positionMsNotifier.value = 0;
      notifyListeners();
    }
  }

  Future<void> nextTrack() async {
    final n = _pickNext();
    if (n != null) {
      await playTrack(n, contextQueue: _queue, userSkippedPrevious: true);
    }
  }

  Future<void> prevTrack() async {
    if (_positionMs > 4000) {
      await seekTo(0);
      return;
    }
    if (_queue.isEmpty) return;
    final idx = (_queueIndex - 1 + _queue.length) % _queue.length;
    await playTrack(_queue[idx], contextQueue: _queue);
  }

  void playNextInQueue(SonoraTrack t) {
    _queue.removeWhere((x) => x.id == t.id);
    final insertAt = (_queueIndex + 1).clamp(0, _queue.length);
    _queue.insert(insertAt, t);
    notifyListeners();
  }

  void addToQueue(SonoraTrack t) {
    if (!_queue.any((x) => x.id == t.id)) {
      _queue.add(t);
      notifyListeners();
    }
  }

  void reorderQueue(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, item);
    if (_currentTrack != null) {
      _queueIndex = _queue.indexWhere((t) => t.id == _currentTrack!.id);
    }
    notifyListeners();
  }

  void removeFromQueue(int idx) {
    if (idx < 0 || idx >= _queue.length) return;
    _queue.removeAt(idx);
    if (_currentTrack != null) {
      _queueIndex = _queue.indexWhere((t) => t.id == _currentTrack!.id);
    }
    notifyListeners();
  }

  // Official YouTube oEmbed Resolver
  Future<SonoraTrack> resolveYouTubeLink(String input) async {
    final videoId = extractYouTubeId(input);
    if (videoId == null) {
      throw Exception('Enter a valid YouTube song URL or 11-character Video ID.');
    }
    final watchUrl = 'https://www.youtube.com/watch?v=$videoId';
    final uri = Uri.parse('https://www.youtube.com/oembed?url=${Uri.encodeQueryComponent(watchUrl)}&format=json');
    final resp = await http.get(uri).timeout(const Duration(seconds: 8));
    if (resp.statusCode != 200) {
      throw Exception('This YouTube video is unavailable or embedding is disabled by its owner.');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final title = (data['title'] as String? ?? 'YouTube Song').trim();
    final artist = (data['author_name'] as String? ?? 'YouTube Artist').trim();
    final track = SonoraTrack(
      id: 'yt-$videoId',
      title: title,
      artist: artist,
      album: 'YouTube Official',
      sourceType: SonoraSourceType.youtubeEmbed,
      youtubeVideoId: videoId,
      coverPath: 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg',
      isNetworkCover: true,
      durationMs: 210000,
      genre: 'YouTube Discovery',
      mood: 'Warm',
      languageTag: inferLanguageTag(title, artist, ''),
      attribution: 'Streamed legally via official YouTube IFrame Player · $artist',
    );
    _addImportedTrack(track);
    return track;
  }

  Future<List<SonoraTrack>> searchYouTube(String query) async {
    final resp = await http
        .get(Uri.parse('$kSonoraApiBase/api/youtube/search?q=${Uri.encodeQueryComponent(query)}'))
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode != 200) {
      final err = body['error'] as Map<String, dynamic>?;
      throw Exception(err?['message'] ?? 'YouTube keyword search needs server API key configuration. Paste any YouTube link or search Audius above!');
    }
    return (body['data'] as List<dynamic>? ?? [])
        .map((e) => SonoraTrack.fromYouTubeJson(e as Map<String, dynamic>))
        .toList();
  }

  void addImportedAndPlay(SonoraTrack track, {List<SonoraTrack>? queueList}) {
    _addImportedTrack(track);
    unawaited(playTrack(track, contextQueue: queueList));
  }

  void _addImportedTrack(SonoraTrack track) {
    _importedTracks.removeWhere((t) => t.id == track.id);
    _importedTracks.insert(0, track);
    _rebuildCatalog();
    unawaited(_savePersisted());
    notifyListeners();
  }

  Future<void> shareTrack(SonoraTrack track) async {
    String msg = 'Listening to "${track.title}" by ${track.artist} on SONORA';
    if (track.isYouTube && track.youtubeVideoId != null) {
      msg = '$msg\nhttps://www.youtube.com/watch?v=${track.youtubeVideoId}';
    } else if (track.isAudius) {
      msg = '$msg (Audius Open Music)';
    }
    await SharePlus.instance.share(ShareParams(text: msg, subject: track.title));
  }

  Future<void> exportLibraryBackup() async {
    final payload = {
      'app': 'SONORA',
      'version': '2.2.0',
      'exportedAt': DateTime.now().toIso8601String(),
      'likedIds': _likedIds.toList(),
      'playlists': _playlists.map((p) => p.toJson()).toList(),
      'bookmarks': _bookmarks.map((b) => b.toJson()).toList(),
      'journals': _journals.map((j) => j.toJson()).toList(),
      'importedYouTubeTracks': _importedTracks.map((t) => t.toJson()).toList(),
    };
    final bytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(payload));
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            Uint8List.fromList(bytes),
            name: 'sonora_backup_${DateTime.now().millisecondsSinceEpoch}.json',
            mimeType: 'application/json',
          ),
        ],
        subject: 'SONORA Library Backup',
      ),
    );
  }

  Future<String> importLibraryBackup() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );
    if (res == null || res.files.isEmpty) return 'Backup restore cancelled.';
    final rawBytes = res.files.first.bytes;
    if (rawBytes == null) return 'Could not read selected backup file.';
    final data = jsonDecode(utf8.decode(rawBytes)) as Map<String, dynamic>;
    if (data['likedIds'] is List) {
      _likedIds.addAll((data['likedIds'] as List<dynamic>).map((e) => e.toString()));
    }
    if (data['playlists'] is List) {
      for (final p in data['playlists'] as List<dynamic>) {
        final pl = SonoraPlaylist.fromJson(p as Map<String, dynamic>);
        if (!_playlists.any((existing) => existing.id == pl.id)) _playlists.add(pl);
      }
    }
    if (data['bookmarks'] is List) {
      for (final b in data['bookmarks'] as List<dynamic>) {
        final bm = BookmarkEntry.fromJson(b as Map<String, dynamic>);
        if (!_bookmarks.any((existing) => existing.id == bm.id)) _bookmarks.add(bm);
      }
    }
    if (data['journals'] is List) {
      for (final j in data['journals'] as List<dynamic>) {
        final jr = JournalEntry.fromJson(j as Map<String, dynamic>);
        if (!_journals.any((existing) => existing.id == jr.id)) _journals.add(jr);
      }
    }
    if (data['importedYouTubeTracks'] is List) {
      for (final t in data['importedYouTubeTracks'] as List<dynamic>) {
        final yt = SonoraTrack.fromYouTubeJson(t as Map<String, dynamic>);
        if (!_importedTracks.any((existing) => existing.id == yt.id)) _importedTracks.add(yt);
      }
    }
    _rebuildCatalog();
    await _savePersisted();
    notifyListeners();
    return 'Backup restored (${_playlists.length} playlists, ${_likedIds.length} liked tracks).';
  }

  // Library Mutations
  void toggleLike(String trackId) {
    if (_likedIds.contains(trackId)) {
      _likedIds.remove(trackId);
    } else {
      _likedIds.add(trackId);
    }
    unawaited(_savePersisted());
    notifyListeners();
  }

  void createPlaylist(String title, String description, {List<String>? initialTrackIds}) {
    _playlists.insert(
      0,
      SonoraPlaylist(
        id: 'pl-${DateTime.now().millisecondsSinceEpoch}',
        title: title.trim(),
        description: description.trim(),
        trackIds: initialTrackIds ?? [],
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    unawaited(_savePersisted());
    notifyListeners();
  }

  void deletePlaylist(String id) {
    _playlists.removeWhere((p) => p.id == id);
    unawaited(_savePersisted());
    notifyListeners();
  }

  void addTrackToPlaylist(String playlistId, String trackId) {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx < 0) return;
    final pl = _playlists[idx];
    if (pl.trackIds.contains(trackId)) return;
    _playlists[idx] = SonoraPlaylist(
      id: pl.id,
      title: pl.title,
      description: pl.description,
      trackIds: [...pl.trackIds, trackId],
      createdAt: pl.createdAt,
    );
    unawaited(_savePersisted());
    notifyListeners();
  }

  void addBookmark(SonoraTrack track, String label) {
    _bookmarks.insert(
      0,
      BookmarkEntry(
        id: 'bm-${DateTime.now().millisecondsSinceEpoch}',
        trackId: track.id,
        trackTitle: track.title,
        positionMs: _positionMs,
        label: label.trim().isEmpty ? 'Saved moment' : label.trim(),
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    unawaited(_savePersisted());
    notifyListeners();
  }

  void deleteBookmark(String id) {
    _bookmarks.removeWhere((b) => b.id == id);
    unawaited(_savePersisted());
    notifyListeners();
  }

  void setPauseHistory(bool val) {
    _pauseHistory = val;
    unawaited(_savePersisted());
    notifyListeners();
  }

  void resetPersonalization() {
    _history.clear();
    unawaited(_savePersisted());
    notifyListeners();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    positionMsNotifier.dispose();
    unawaited(_audioHandler.disposeHandler());
    super.dispose();
  }
}
