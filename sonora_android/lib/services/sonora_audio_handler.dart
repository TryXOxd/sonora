import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import '../models/sonora_models.dart';

/// Centralized Android background audio handler backed by `just_audio` + hardware
/// `AndroidEqualizer` + `audio_service` lock-screen & notification media controls.
/// Handles Audius HTTP streams, phone local audio files, and bundled studio WAVs.
/// (Official YouTube IFrame playback stays strictly in the visible WebView dock.)
class SonoraAudioHandler extends BaseAudioHandler with SeekHandler {
  final AndroidEqualizer equalizer = AndroidEqualizer();
  late final AudioPlayer player;

  Future<void> Function()? onSkipNext;
  Future<void> Function()? onSkipPrevious;
  void Function()? onCompleted;

  bool _sessionReady = false;
  bool _eqLoaded = false;
  StreamSubscription<PlaybackEvent>? _eventSub;
  StreamSubscription<ProcessingState>? _procSub;

  SonoraAudioHandler() {
    player = AudioPlayer(
      audioPipeline: AudioPipeline(androidAudioEffects: [equalizer]),
    );
    _eventSub = player.playbackEventStream.listen(_broadcastState);
    _procSub = player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        onCompleted?.call();
      }
    });
  }

  Future<void> _ensureAudioSession() async {
    if (_sessionReady) return;
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    _sessionReady = true;
  }

  Future<void> loadAndPlay(SonoraTrack track, {int startMs = 0, double volume = 0.85, double speed = 1.0}) async {
    await _ensureAudioSession();
    final artUri = track.isNetworkCover ? Uri.tryParse(track.coverPath) : null;
    mediaItem.add(
      MediaItem(
        id: track.id,
        title: track.title,
        artist: track.artist,
        album: track.album,
        duration: Duration(milliseconds: track.durationMs),
        artUri: artUri,
      ),
    );

    AudioSource source;
    if (track.isPreview && track.streamUrl != null) {
      source = AudioSource.uri(Uri.parse(track.streamUrl!));
    } else if (track.isLocal && track.localFilePath != null) {
      source = AudioSource.file(track.localFilePath!);
    } else if (track.assetAudioPath != null) {
      source = AudioSource.asset('assets/${track.assetAudioPath!}');
    } else {
      throw Exception('No playable audio source on this track.');
    }

    await player.setAudioSource(source, initialPosition: Duration(milliseconds: startMs));
    await player.setVolume(volume.clamp(0.0, 1.0));
    await player.setSpeed(speed.clamp(0.5, 2.0));
    if (!_eqLoaded) {
      _eqLoaded = true;
      unawaited(equalizer.setEnabled(false));
    }
    unawaited(player.play());
  }

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> stop() => player.stop();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToNext() async {
    if (onSkipNext != null) await onSkipNext!();
  }

  @override
  Future<void> skipToPrevious() async {
    if (onSkipPrevious != null) await onSkipPrevious!();
  }

  void _broadcastState(PlaybackEvent event) {
    final playing = player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[player.processingState]!,
        playing: playing,
        updatePosition: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
        queueIndex: event.currentIndex,
      ),
    );
  }

  Future<void> disposeHandler() async {
    await _eventSub?.cancel();
    await _procSub?.cancel();
    await player.dispose();
  }
}
