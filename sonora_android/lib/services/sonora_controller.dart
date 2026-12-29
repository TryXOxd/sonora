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
import 'download_manager.dart';
import 'official_catalog_service.dart';
import 'sonora_audio_handler.dart';
import 'vibe_engine.dart';
import 'youtube_api_service.dart';

typedef YouTubeCommandCallback = void Function(String action, dynamic value);

class SonoraController extends ChangeNotifier {
  final SonoraAudioHandler _audioHandler;
  final OfficialCatalogService _catalog = OfficialCatalogService();
  final YouTubeApiService _ytApi = YouTubeApiService();
  final DownloadManager downloads = DownloadManager();

  static const MethodChannel _displayChannel = MethodChannel('com.sonora.sonora_android/display');

  /// High-frequency position notifier for locked 120-160fps seek bars & progress lines.
  final ValueNotifier<int> positionMsNotifier = ValueNotifier<int>(0);

  YouTubeCommandCallback? onYouTubeCommand;
  void Function(String message)? onToast;

  // Original verified catalog pools
  List<SonoraTrack> _localTracks = [];
  List<SonoraTrack> _indiaTop = [];
  List<SonoraTrack> _bollywoodHits = [];
  List<SonoraTrack> _hollywoodHits = [];
  List<SonoraTrack> _internationalHits = [];
  List<SonoraTrack> _punjabiHits = [];
  List<SonoraTrack> _southHits = [];
  List<SonoraTrack> _regionalMore = [];
  List<SonoraTrack> _kpopHits = [];
  List<SonoraTrack> _activeCategoryTracks = [];
  String _selectedCategoryId = 'all';

  List<SonoraTrack> _tracks = List<SonoraTrack>.from(kStudioTracks);
  List<SonoraTrack> _queue = List<SonoraTrack>.from(kStudioTracks);
  SonoraTrack? _currentTrack;
  int _queueIndex = 0;

  bool _feedsLoading = false;
  bool _categoryLoading = false;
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
  int _durationMs = 30000;
  int? _loopA;
  int? _loopB;
  Timer? _sleepTimer;
  DateTime? _sleepEndsAt;
  String? _errorMessage;

  bool _ytMinimized = false;
  bool _pauseHistory = false;
  bool _serverYoutubeEnabled = false;
  String _userYouTubeApiKey = ''; // BYOK — stored strictly on this phone!
  List<String> _ytCandidateIds = [];
  int _ytCandidateIndex = 0;
  SonoraTrack? _ytSourceTrack;
  int _playRequestSeq = 0;
  int _lastPreviewHintMs = 0;

  // Theme & Taste personalization
  String _accentPresetId = kSonoraPresets.first.id;
  bool _amoledBlack = false;
  Set<String> _preferredLanguages = {'hindi', 'english', 'punjabi'};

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
  List<SonoraTrack> get indiaTop => List.unmodifiable(_indiaTop);
  List<SonoraTrack> get bollywoodHits => List.unmodifiable(_bollywoodHits);
  List<SonoraTrack> get hollywoodHits => List.unmodifiable(_hollywoodHits);
  List<SonoraTrack> get internationalHits => List.unmodifiable(_internationalHits);
  List<SonoraTrack> get punjabiHits => List.unmodifiable(_punjabiHits);
  List<SonoraTrack> get southHits => List.unmodifiable(_southHits);
  List<SonoraTrack> get regionalMore => List.unmodifiable(_regionalMore);
  List<SonoraTrack> get kpopHits => List.unmodifiable(_kpopHits);
  List<SonoraTrack> get activeCategoryTracks => List.unmodifiable(_activeCategoryTracks);
  String get selectedCategoryId => _selectedCategoryId;

  List<SonoraTrack> get forYouTracks => VibeEngine.recommendForUser(
        _tracks,
        _history,
        _likedIds,
        preferredLanguages: _preferredLanguages,
        limit: 16,
      );

  BecauseYouPlayedShelf? get becauseYouPlayedShelf => VibeEngine.buildBecauseYouPlayed(
        _tracks,
        _history,
        _likedIds,
        preferredLanguages: _preferredLanguages,
      );

  bool get feedsLoading => _feedsLoading;
  bool get categoryLoading => _categoryLoading;
  String? get feedsError => _feedsError;
  double get refreshRateHz => _refreshRateHz;
  bool get autoVibeQueue => _autoVibeQueue;
  bool get fullModeActive => _userYouTubeApiKey.trim().isNotEmpty || _serverYoutubeEnabled;
  bool get hasUserApiKey => _userYouTubeApiKey.trim().isNotEmpty;
  String get userApiKeyMasked => _userYouTubeApiKey.trim().length > 8
      ? '${_userYouTubeApiKey.substring(0, 4)}••••••${_userYouTubeApiKey.substring(_userYouTubeApiKey.length - 4)}'
      : '';
  Set<String> get preferredLanguages => Set.unmodifiable(_preferredLanguages);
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
    unawaited(_queryRefreshRate());
    unawaited(_fetchCapabilities());
    unawaited(_loadPersisted().then((_) async {
      await downloads.init();
      _rebuildCatalog();
      await loadAllHomeFeeds();
    }));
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

  Future<void> openExternalUrl(String url) async {
    try {
      final ok = await _displayChannel.invokeMethod<bool>('openUrl', {'url': url});
      if (ok != true) onToast?.call('Could not open external app.');
    } catch (_) {
      onToast?.call('Could not open external app.');
    }
  }

  Future<void> openFullSongOnYouTubeMusic(SonoraTrack track) async {
    final q = Uri.encodeQueryComponent('${track.title} ${track.artist}');
    await openExternalUrl('https://music.youtube.com/search?q=$q');
  }

  Future<void> openFullSongOnSpotify(SonoraTrack track) async {
    final q = Uri.encodeQueryComponent('${track.title} ${track.artist}');
    await openExternalUrl('https://open.spotify.com/search/$q');
  }

  /// Validates and saves the user's personal YouTube Data API v3 key locally on device.
  Future<String?> saveAndVerifyYouTubeKey(String rawKey) async {
    final cleaned = rawKey.trim();
    if (cleaned.isEmpty) {
      _userYouTubeApiKey = '';
      await _savePersisted();
      notifyListeners();
      return null;
    }
    final err = await _ytApi.validateKey(cleaned);
    if (err != null) return err;
    _userYouTubeApiKey = cleaned;
    await _savePersisted();
    notifyListeners();
    return null;
  }

  Future<void> clearYouTubeKey() async {
    _userYouTubeApiKey = '';
    await _ytApi.clearCache();
    await _savePersisted();
    notifyListeners();
  }

  void togglePreferredLanguage(String lang) {
    if (_preferredLanguages.contains(lang)) {
      if (_preferredLanguages.length > 1) _preferredLanguages.remove(lang);
    } else {
      _preferredLanguages.add(lang);
    }
    unawaited(_savePersisted());
    notifyListeners();
  }

  Future<void> playTasteMix(String mixId, String label) async {
    final mix = VibeEngine.buildTasteMix(mixId, _tracks, _likedIds);
    if (mix.isEmpty) {
      onToast?.call('Charts still loading — try again in a moment.');
      return;
    }
    onToast?.call('Playing $label (${mix.length} songs)');
    await playTrack(mix.first, contextQueue: mix);
  }

  void _rebuildCatalog() {
    final seen = <String>{};
    final merged = <SonoraTrack>[];
    for (final t in [
      ..._localTracks,
      ..._indiaTop,
      ..._bollywoodHits,
      ..._hollywoodHits,
      ..._internationalHits,
      ..._punjabiHits,
      ..._southHits,
      ..._regionalMore,
      ..._kpopHits,
      ..._activeCategoryTracks,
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

  Future<void> _fetchCapabilities() async {
    try {
      final resp = await http.get(Uri.parse('$kSonoraApiBase/api/capabilities')).timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final data = (jsonDecode(resp.body) as Map<String, dynamic>)['data'] as Map<String, dynamic>?;
        if (data != null) {
          _serverYoutubeEnabled = data['youtubeApiEnabled'] == true;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  Future<void> loadAllHomeFeeds() async {
    _feedsLoading = true;
    _feedsError = null;
    notifyListeners();
    try {
      final res = await Future.wait([
        _catalog.fetchChartCountry('in', limit: 20).catchError((_) => <SonoraTrack>[]),
        _catalog.searchOriginal('arijit singh pritam bollywood', country: 'IN', limit: 18, forcedLang: 'hindi').catchError((_) => <SonoraTrack>[]),
        _catalog.fetchChartCountry('us', limit: 18, forcedLang: 'english').catchError((_) => <SonoraTrack>[]),
        _catalog.fetchChartCountry('gb', limit: 14, forcedLang: 'english').catchError((_) => <SonoraTrack>[]),
        _catalog.searchOriginal('karan aujla diljit dosanjh', country: 'IN', limit: 16, forcedLang: 'punjabi').catchError((_) => <SonoraTrack>[]),
        _catalog.searchOriginal('anirudh ravichander', country: 'IN', limit: 8, forcedLang: 'tamil').catchError((_) => <SonoraTrack>[]),
        _catalog.searchOriginal('sushin shyam thaman telugu malayalam', country: 'IN', limit: 8, forcedLang: 'telugu').catchError((_) => <SonoraTrack>[]),
        _catalog.searchOriginal('ajay atul marathi bengali haryanvi', country: 'IN', limit: 12, forcedLang: 'marathi').catchError((_) => <SonoraTrack>[]),
        _catalog.fetchChartCountry('kr', limit: 14, forcedLang: 'kpop').catchError((_) => <SonoraTrack>[]),
      ]);
      _indiaTop = res[0];
      _bollywoodHits = res[1];
      _hollywoodHits = res[2];
      _internationalHits = res[3];
      _punjabiHits = res[4];
      _southHits = _dedupe([...res[5], ...res[6]]);
      _regionalMore = res[7];
      _kpopHits = res[8];
      _currentTrack ??= _indiaTop.isNotEmpty ? _indiaTop.first : kStudioTracks.first;
      _rebuildCatalog();
      if (_indiaTop.isEmpty && _bollywoodHits.isEmpty && _hollywoodHits.isEmpty) {
        _feedsError = 'Could not load live original charts. Check internet connection.';
      }
    } catch (_) {
      _feedsError = 'Could not load live original charts.';
    } finally {
      _feedsLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectCategory(String categoryId) async {
    _selectedCategoryId = categoryId;
    if (categoryId == 'all') {
      _activeCategoryTracks = [];
      notifyListeners();
      return;
    }
    _categoryLoading = true;
    notifyListeners();
    try {
      final cat = kMusicCategories.firstWhere((c) => c.id == categoryId, orElse: () => kMusicCategories.first);
      _activeCategoryTracks = await _catalog.fetchCategory(cat);
      _rebuildCatalog();
    } catch (_) {
      _activeCategoryTracks = [];
    } finally {
      _categoryLoading = false;
      notifyListeners();
    }
  }

  Future<List<SonoraTrack>> searchOriginalSongs(String query) async {
    return _catalog.searchOriginal(query, country: 'IN', limit: 28);
  }

  List<SonoraTrack> _dedupe(List<SonoraTrack> items) {
    final seen = <String>{};
    return items.where((t) => seen.add(t.id)).toList();
  }

  Future<YouTubeLookupResult?> _tryResolveFullTrack(SonoraTrack track) async {
    // 1. Prefer user's own local BYOK key (direct phone HTTPS + 7-day cache)
    if (_userYouTubeApiKey.trim().isNotEmpty) {
      try {
        final hit = await _ytApi.resolveTrack(track, _userYouTubeApiKey);
        if (hit != null) return hit;
      } catch (e) {
        onToast?.call(e.toString().replaceFirst('Exception: ', ''));
      }
    }
    // 2. Optional server proxy fallback if configured on backend
    if (_serverYoutubeEnabled) {
      try {
        final q = Uri.encodeQueryComponent('${track.title} ${track.artist} official audio');
        final resp = await http.get(Uri.parse('$kSonoraApiBase/api/youtube/search?q=$q')).timeout(const Duration(seconds: 6));
        if (resp.statusCode == 200) {
          final data = (jsonDecode(resp.body) as Map<String, dynamic>)['data'] as List<dynamic>? ?? const [];
          if (data.isNotEmpty) {
            final row = data.first as Map<String, dynamic>;
            final vid = row['youtubeVideoId']?.toString() ?? '';
            if (vid.length == 11) {
              return YouTubeLookupResult(
                videoId: vid,
                candidateVideoIds: [vid],
                channelTitle: row['artist']?.toString() ?? track.artist,
                durationMs: (row['durationMs'] as num?)?.toInt() ?? track.durationMs,
              );
            }
          }
        }
      } catch (_) {}
    }
    return null;
  }

  Future<void> downloadTrack(SonoraTrack track) async {
    try {
      if (track.sourceType == SonoraSourceType.direct) {
        onToast?.call('"${track.title}" is already available offline.');
        return;
      }
      await downloads.startDownload(track);
    } catch (e) {
      onToast?.call(e.toString().replaceFirst('Exception: ', ''));
    }
  }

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
          attribution: 'Local audio file on your device',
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

  Future<void> _loadPersisted() async {
    final prefs = await SharedPreferences.getInstance();
    _pauseHistory = prefs.getBool('pause_history') ?? false;
    _autoVibeQueue = prefs.getBool('auto_vibe_queue') ?? true;
    _accentPresetId = prefs.getString('accent_preset') ?? kSonoraPresets.first.id;
    _amoledBlack = prefs.getBool('amoled_black') ?? false;
    _userYouTubeApiKey = prefs.getString('user_yt_api_key') ?? '';
    final langs = prefs.getStringList('preferred_languages');
    if (langs != null && langs.isNotEmpty) _preferredLanguages = langs.toSet();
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
    notifyListeners();
  }

  Future<void> _savePersisted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pause_history', _pauseHistory);
    await prefs.setBool('auto_vibe_queue', _autoVibeQueue);
    await prefs.setString('accent_preset', _accentPresetId);
    await prefs.setBool('amoled_black', _amoledBlack);
    await prefs.setString('user_yt_api_key', _userYouTubeApiKey);
    await prefs.setStringList('preferred_languages', _preferredLanguages.toList());
    await prefs.setStringList('liked_ids', _likedIds.toList());
    await prefs.setBool('eq_enabled', _eqEnabled);
    await prefs.setString('eq_preset', _eqPresetId);
    await prefs.setStringList('eq_gains', _eqNormalized.map((v) => v.toStringAsFixed(3)).toList());
    await prefs.setString('local_tracks', jsonEncode(_localTracks.map((t) => t.toJson()).toList()));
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

  String _formatYtError(int code) {
    switch (code) {
      case 153:
        return 'YouTube Error 153 (app referrer blocked). Tap Retry or YT Music.';
      case 150:
      case 101:
      case 152:
        return 'YouTube Error $code — label blocked embed on all uploads. Tap YT Music.';
      case 100:
        return 'YouTube Error 100 — video removed or private.';
      case 5:
        return 'YouTube Error 5 — WebView player error. Try Retry or YT Music.';
      case 2:
        return 'YouTube Error 2 — invalid video ID.';
      default:
        return 'YouTube Error $code — could not play embed. Tap YT Music.';
    }
  }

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
          final activeId = _currentTrack?.youtubeVideoId;
          final src = _ytSourceTrack;
          if (activeId != null && src != null) {
            unawaited(_ytApi.promoteCandidate(src, activeId));
          }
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
      } else if (type == 'error') {
        final code = (msg['code'] as num?)?.toInt() ?? -1;
        if (_ytCandidateIndex + 1 < _ytCandidateIds.length) {
          _ytCandidateIndex += 1;
          final nextVid = _ytCandidateIds[_ytCandidateIndex];
          _currentTrack = _currentTrack!.copyWith(youtubeVideoId: nextVid);
          _isBuffering = true;
          _errorMessage = null;
          notifyListeners();
          onYouTubeCommand?.call('load', {'videoId': nextVid, 'startSeconds': 0});
          onToast?.call('Trying alternate official upload (${_ytCandidateIndex + 1}/${_ytCandidateIds.length})…');
          return;
        }
        _isPlaying = false;
        _isBuffering = false;
        _errorMessage = _formatYtError(code);
        onToast?.call(_errorMessage!);
        notifyListeners();
      }
    } catch (_) {}
  }

  void _recordCurrentHistory({bool skipped = false}) {
    final t = _currentTrack;
    if (t == null || _pauseHistory || _activeHistoryTrackId != t.id) return;
    final elapsed = math.max(_positionMs, DateTime.now().millisecondsSinceEpoch - _playStartMs);
    if (!skipped && elapsed < 3000) return;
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
    final seq = ++_playRequestSeq;
    if (_currentTrack != null && _currentTrack!.id != rawTrack.id) {
      _recordCurrentHistory(skipped: userSkippedPrevious);
    }

    final dlRec = downloads.getRecord(rawTrack.id);
    SonoraTrack track = (dlRec != null && File(dlRec.localPath).existsSync()) ? dlRec.track : rawTrack;

    // Reset previous YouTube candidate list while loading next track
    _ytCandidateIds = [];
    _ytCandidateIndex = 0;
    _ytSourceTrack = null;

    // Show immediate loading feedback while resolving full-length official YouTube stream
    _currentTrack = track;
    _isBuffering = true;
    _errorMessage = null;
    notifyListeners();

    if (track.isPreview && fullModeActive) {
      final hit = await _tryResolveFullTrack(track);
      if (seq != _playRequestSeq) return; // User tapped another track while resolving
      if (hit != null) {
        _ytSourceTrack = track;
        _ytCandidateIds = hit.candidateVideoIds.isNotEmpty ? List<String>.from(hit.candidateVideoIds) : [hit.videoId];
        _ytCandidateIndex = 0;
        track = track.copyWith(
          sourceType: SonoraSourceType.youtubeEmbed,
          youtubeVideoId: _ytCandidateIds.first,
          durationMs: hit.durationMs,
        );
      } else {
        onToast?.call('No embeddable YouTube match found — playing 30s preview.');
      }
    } else if (track.isPreview && !fullModeActive) {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - _lastPreviewHintMs > 60000) {
        _lastPreviewHintMs = now;
        onToast?.call('30s preview — Settings → Unlock Full-Length Songs me free YouTube API key daalo.');
      }
    }

    if (seq != _playRequestSeq) return;

    if (contextQueue != null && contextQueue.isNotEmpty) {
      _queue = List<SonoraTrack>.from(contextQueue);
    } else if (_autoVibeQueue) {
      _queue = VibeEngine.buildSameVibeQueue(
        rawTrack,
        _tracks,
        _history,
        _likedIds,
        preferredLanguages: _preferredLanguages,
        maxTracks: 24,
      );
    } else if (!_queue.any((t) => t.id == rawTrack.id)) {
      _queue.insert(0, rawTrack);
    }

    _currentTrack = track;
    _queueIndex = math.max(0, _queue.indexWhere((t) => t.id == rawTrack.id || t.id == track.id));
    _positionMs = startMs;
    positionMsNotifier.value = startMs;
    _durationMs = track.isPreview ? 30000 : track.durationMs;
    _loopA = null;
    _loopB = null;
    _errorMessage = null;
    _playStartMs = DateTime.now().millisecondsSinceEpoch;
    _activeHistoryTrackId = rawTrack.id;
    notifyListeners();

    if (track.isYouTube && track.youtubeVideoId != null) {
      _ytMinimized = false;
      try {
        await _audioHandler.pause();
      } catch (_) {}
      // If the WebView surface is already mounted, load immediately; otherwise _YouTubeWebViewSurface loads initialVideoId on mount.
      onYouTubeCommand?.call('load', {'videoId': track.youtubeVideoId, 'startSeconds': startMs / 1000.0});
      onYouTubeCommand?.call('volume', (_volume * 100).round());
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
      _errorMessage = 'Playback error: ${e.toString().replaceFirst('Exception: ', '')}';
    }
    notifyListeners();
  }

  Future<void> playPlaylistOrder(List<SonoraTrack> items, int index) async {
    if (items.isEmpty) return;
    await playTrack(items[index.clamp(0, items.length - 1)], contextQueue: items);
  }

  Future<void> togglePlay() async {
    final t = _currentTrack;
    if (t == null) {
      if (_indiaTop.isNotEmpty) {
        await playTrack(_indiaTop.first);
      } else if (_queue.isNotEmpty) {
        await playTrack(_queue.first);
      }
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
    } else if (p.audioSource != null && p.processingState != ProcessingState.idle && p.processingState != ProcessingState.completed) {
      await _audioHandler.play();
    } else {
      await playTrack(t, contextQueue: _queue, startMs: _positionMs);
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
    if (n != null) await playTrack(n, contextQueue: _queue, userSkippedPrevious: true);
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
    if (_currentTrack != null) _queueIndex = _queue.indexWhere((t) => t.id == _currentTrack!.id);
    notifyListeners();
  }

  void removeFromQueue(int idx) {
    if (idx < 0 || idx >= _queue.length) return;
    _queue.removeAt(idx);
    if (_currentTrack != null) _queueIndex = _queue.indexWhere((t) => t.id == _currentTrack!.id);
    notifyListeners();
  }

  Future<void> shareTrack(SonoraTrack track) async {
    final msg = track.externalStoreUrl != null
        ? 'Listening to "${track.title}" by ${track.artist}\n${track.externalStoreUrl}'
        : 'Listening to "${track.title}" by ${track.artist} on SONORA';
    await SharePlus.instance.share(ShareParams(text: msg, subject: track.title));
  }

  Future<void> exportLibraryBackup() async {
    final payload = {
      'app': 'SONORA',
      'version': '2.4.0',
      'exportedAt': DateTime.now().toIso8601String(),
      'preferredLanguages': _preferredLanguages.toList(),
      'likedIds': _likedIds.toList(),
      'playlists': _playlists.map((p) => p.toJson()).toList(),
      'bookmarks': _bookmarks.map((b) => b.toJson()).toList(),
      'journals': _journals.map((j) => j.toJson()).toList(),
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
    if (data['preferredLanguages'] is List) {
      _preferredLanguages.addAll((data['preferredLanguages'] as List<dynamic>).map((e) => e.toString()));
    }
    if (data['playlists'] is List) {
      for (final p in data['playlists'] as List<dynamic>) {
        final pl = SonoraPlaylist.fromJson(p as Map<String, dynamic>);
        if (!_playlists.any((existing) => existing.id == pl.id)) _playlists.add(pl);
      }
    }
    _rebuildCatalog();
    await _savePersisted();
    notifyListeners();
    return 'Backup restored (${_playlists.length} playlists, ${_likedIds.length} liked tracks).';
  }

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
