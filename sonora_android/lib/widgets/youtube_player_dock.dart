import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';
import 'glass_widgets.dart';

/// Official visible YouTube IFrame Player Dock.
/// Compliant with YouTube API Services Required Minimum Functionality (Dec 2026):
/// - Sends valid Android app identity Referer via loadDataWithBaseURL (`https://com.sonora.sonora_android`)
/// - Uses `<meta name="referrer" content="strict-origin-when-cross-origin">` + `referrerpolicy` on the iframe
/// - Viewport stays >= 216dp tall with zero overlays obscuring player controls
/// - Pauses and unmounts WebView whenever collapsed (no hidden background playback)
class YouTubePlayerDock extends StatelessWidget {
  final SonoraController controller;
  const YouTubePlayerDock({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final track = c.currentTrack;
    final show = track != null && track.isYouTube && track.youtubeVideoId != null;
    if (!show) return const SizedBox.shrink();
    final minimized = c.ytMinimized;
    final hasErr = c.errorMessage != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: GlassSurface(
        radius: 18,
        blur: 18,
        opacity: 0.14,
        border: Border.all(
          color: hasErr ? const Color(0x99F38B97) : c.preset.accentHover.withValues(alpha: 0.35),
          width: 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 5, 6, 5),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: hasErr ? const Color(0xFFF38B97) : c.preset.accentHover,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      minimized ? 'PAUSED · SHOW FULL PLAYER' : 'FULL ORIGINAL · ${track.title.toUpperCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: monoFont(size: 9.2, color: SonoraColors.textIvory, letterSpacing: 0.7),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.skip_previous_rounded, size: 18, color: SonoraColors.textSand),
                    onPressed: c.prevTrack,
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.skip_next_rounded, size: 18, color: SonoraColors.textSand),
                    onPressed: c.nextTrack,
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      minimized ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      color: SonoraColors.textIvory,
                      size: 20,
                    ),
                    onPressed: () {
                      final nextMin = !minimized;
                      if (nextMin && c.isPlaying) c.togglePlay();
                      c.setYtMinimized(nextMin);
                    },
                  ),
                ],
              ),
            ),

            // Non-overlay error banner positioned ABOVE the iframe so YouTube controls stay 100% unobstructed.
            if (hasErr && !minimized)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                color: const Color(0x33D94E64),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 15, color: Color(0xFFF6B7BE)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        c.errorMessage!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: Color(0xFFF6B7BE), height: 1.25),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => c.openFullSongOnYouTubeMusic(track),
                      child: const Text('YT Music', style: TextStyle(fontSize: 11, color: SonoraColors.textIvory, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),

            if (!minimized)
              SizedBox(
                height: 216,
                width: double.infinity,
                child: _YouTubeWebViewSurface(
                  controller: c,
                  initialVideoId: track.youtubeVideoId!,
                  initialStartSeconds: c.positionMs / 1000.0,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _YouTubeWebViewSurface extends StatefulWidget {
  final SonoraController controller;
  final String initialVideoId;
  final double initialStartSeconds;

  const _YouTubeWebViewSurface({
    required this.controller,
    required this.initialVideoId,
    required this.initialStartSeconds,
  });

  @override
  State<_YouTubeWebViewSurface> createState() => _YouTubeWebViewSurfaceState();
}

class _YouTubeWebViewSurfaceState extends State<_YouTubeWebViewSurface> {
  static const String _appOrigin = 'https://com.sonora.sonora_android';

  late final WebViewController _web;
  bool _ready = false;
  final List<String> _pendingJs = [];

  String _buildHtml(String videoId, double startSeconds) {
    final safeId = jsonEncode(videoId);
    final safeOrigin = jsonEncode(_appOrigin);
    final safeStart = startSeconds.isFinite && startSeconds > 0 ? startSeconds.floor() : 0;
    return '''
<!doctype html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
<meta name="referrer" content="strict-origin-when-cross-origin">
<style>
  html,body { margin:0; padding:0; background:#050508; width:100%; height:100%; overflow:hidden; }
  #player { width:100%; height:100%; border:0; }
</style>
</head>
<body>
<div id="player"></div>
<script>
  var player = null;
  var pendingVideo = null;
  var initialVideoId = $safeId;
  var initialStart = $safeStart;
  var appOrigin = $safeOrigin;
  var pollTimer = null;

  var tag = document.createElement('script');
  tag.src = 'https://www.youtube.com/iframe_api';
  tag.referrerPolicy = 'strict-origin-when-cross-origin';
  document.head.appendChild(tag);

  function post(obj) {
    try {
      if (window.SonoraBridge) window.SonoraBridge.postMessage(JSON.stringify(obj));
    } catch (e) {}
  }

  function hardenIframe() {
    try {
      var f = (player && player.getIframe) ? player.getIframe() : document.querySelector('#player iframe, iframe#player');
      if (f) {
        f.setAttribute('referrerpolicy', 'strict-origin-when-cross-origin');
        f.setAttribute('allow', 'autoplay; encrypted-media; picture-in-picture; fullscreen');
        f.setAttribute('allowfullscreen', 'true');
      }
    } catch (e) {}
  }

  function onYouTubeIframeAPIReady() {
    player = new YT.Player('player', {
      width: '100%',
      height: '100%',
      host: 'https://www.youtube.com',
      videoId: initialVideoId,
      playerVars: {
        autoplay: 1,
        controls: 1,
        rel: 0,
        playsinline: 1,
        enablejsapi: 1,
        start: initialStart,
        origin: appOrigin,
        widget_referrer: appOrigin
      },
      events: {
        onReady: function() {
          hardenIframe();
          post({ type: 'ready' });
          if (pendingVideo) {
            player.loadVideoById(pendingVideo);
            pendingVideo = null;
          } else {
            try { player.playVideo(); } catch (e) {}
          }
          if (pollTimer) clearInterval(pollTimer);
          pollTimer = setInterval(function() {
            if (player && player.getCurrentTime) {
              try {
                post({
                  type: 'progress',
                  currentTime: player.getCurrentTime() || 0,
                  duration: player.getDuration() || 0
                });
              } catch (e) {}
            }
          }, 450);
        },
        onStateChange: function(e) {
          post({ type: 'state', state: e.data });
        },
        onError: function(e) {
          post({ type: 'error', code: e.data });
        }
      }
    });
    hardenIframe();
  }

  window.sonoraCmd = function(action, value) {
    if (action === 'load') {
      if (player && player.loadVideoById) {
        player.loadVideoById({ videoId: value.videoId, startSeconds: value.startSeconds || 0 });
      } else {
        pendingVideo = { videoId: value.videoId, startSeconds: value.startSeconds || 0 };
      }
      return;
    }
    if (!player) return;
    if (action === 'play') player.playVideo();
    else if (action === 'pause') player.pauseVideo();
    else if (action === 'seek') player.seekTo(value, true);
    else if (action === 'volume') player.setVolume(value);
    else if (action === 'rate') player.setPlaybackRate(value);
  };
</script>
</body>
</html>
''';
  }

  void _sendCommand(String action, dynamic value) {
    final js = 'window.sonoraCmd(${jsonEncode(action)}, ${jsonEncode(value)});';
    if (_ready) {
      _web.runJavaScript(js);
    } else {
      _pendingJs.add(js);
    }
  }

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF050508))
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (req) {
            final uri = Uri.tryParse(req.url);
            if (uri == null) return NavigationDecision.prevent;
            if (req.url == 'about:blank' || req.url.startsWith('data:')) {
              return NavigationDecision.navigate;
            }
            // Allow YouTube embed/API frames & app origin inside the WebView; open external taps outside.
            if (req.url.startsWith(_appOrigin) ||
                uri.host.endsWith('youtube.com') ||
                uri.host.endsWith('youtube-nocookie.com') ||
                uri.host.endsWith('googlevideo.com') ||
                uri.host.endsWith('ytimg.com') ||
                uri.host.endsWith('gstatic.com') ||
                uri.host.endsWith('google.com')) {
              return NavigationDecision.navigate;
            }
            if (uri.scheme == 'https') {
              widget.controller.openExternalUrl(req.url);
            }
            return NavigationDecision.prevent;
          },
        ),
      )
      ..addJavaScriptChannel(
        'SonoraBridge',
        onMessageReceived: (m) {
          if (!mounted) return;
          if (m.message.contains('"ready"')) {
            _ready = true;
            for (final js in _pendingJs) {
              _web.runJavaScript(js);
            }
            _pendingJs.clear();
          }
          widget.controller.handleYouTubeBridgeMessage(m.message);
        },
      );

    if (_web.platform is AndroidWebViewController) {
      (_web.platform as AndroidWebViewController).setMediaPlaybackRequiresUserGesture(false);
    }

    widget.controller.onYouTubeCommand = _sendCommand;
    _web.loadHtmlString(
      _buildHtml(widget.initialVideoId, widget.initialStartSeconds),
      baseUrl: _appOrigin,
    );
  }

  @override
  void dispose() {
    if (widget.controller.onYouTubeCommand == _sendCommand) {
      widget.controller.onYouTubeCommand = null;
    }
    _pendingJs.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _web);
  }
}
