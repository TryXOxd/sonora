import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../services/sonora_controller.dart';
import '../theme/sonora_theme.dart';

class YouTubePlayerDock extends StatefulWidget {
  final SonoraController controller;
  const YouTubePlayerDock({super.key, required this.controller});

  @override
  State<YouTubePlayerDock> createState() => _YouTubePlayerDockState();
}

class _YouTubePlayerDockState extends State<YouTubePlayerDock> {
  late final WebViewController _web;
  bool _ready = false;
  final List<String> _pendingJs = [];

  static const String _playerHtml = '''
<!doctype html>
<html>
<head>
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
<style>
  html,body { margin:0; padding:0; background:#000; width:100%; height:100%; overflow:hidden; }
  #player { width:100%; height:100%; }
</style>
</head>
<body>
<div id="player"></div>
<script>
  var player = null;
  var pendingVideo = null;
  var tag = document.createElement('script');
  tag.src = 'https://www.youtube.com/iframe_api';
  document.head.appendChild(tag);

  function post(obj) {
    if (window.SonoraBridge) window.SonoraBridge.postMessage(JSON.stringify(obj));
  }

  function onYouTubeIframeAPIReady() {
    player = new YT.Player('player', {
      width: '100%',
      height: '100%',
      playerVars: { autoplay: 1, controls: 1, rel: 0, playsinline: 1, modestbranding: 1 },
      events: {
        onReady: function() {
          post({ type: 'ready' });
          if (pendingVideo) {
            player.loadVideoById(pendingVideo);
            pendingVideo = null;
          }
          setInterval(function() {
            if (player && player.getCurrentTime) {
              try {
                post({ type: 'progress', currentTime: player.getCurrentTime() || 0, duration: player.getDuration() || 0 });
              } catch(e) {}
            }
          }, 400);
        },
        onStateChange: function(e) { post({ type: 'state', state: e.data }); },
        onError: function(e) { post({ type: 'error', code: e.data }); }
      }
    });
  }

  window.sonoraCmd = function(action, value) {
    if (action === 'load') {
      if (player && player.loadVideoById) player.loadVideoById({ videoId: value.videoId, startSeconds: value.startSeconds || 0 });
      else pendingVideo = { videoId: value.videoId, startSeconds: value.startSeconds || 0 };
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

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel(
        'SonoraBridge',
        onMessageReceived: (m) {
          if (m.message.contains('"ready"')) {
            _ready = true;
            for (final js in _pendingJs) {
              _web.runJavaScript(js);
            }
            _pendingJs.clear();
          }
          widget.controller.handleYouTubeBridgeMessage(m.message);
        },
      )
      ..loadHtmlString(_playerHtml, baseUrl: 'https://www.youtube.com');

    if (_web.platform is AndroidWebViewController) {
      (_web.platform as AndroidWebViewController).setMediaPlaybackRequiresUserGesture(false);
    }

    widget.controller.onYouTubeCommand = (action, value) {
      final js = 'window.sonoraCmd(${jsonEncode(action)}, ${jsonEncode(value)});';
      if (_ready) {
        _web.runJavaScript(js);
      } else {
        _pendingJs.add(js);
      }
    };
  }

  @override
  Widget build(BuildContext context) {
    final track = widget.controller.currentTrack;
    final show = track != null && track.isYouTube;
    if (!show) return const SizedBox.shrink();
    final minimized = widget.controller.ytMinimized;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      decoration: BoxDecoration(
        color: SonoraColors.bgAbyss,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SonoraColors.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Text(
                  minimized ? 'YOUTUBE PAUSED · TAP TO SHOW VIDEO' : 'YOUTUBE OFFICIAL · ADAPTIVE',
                  style: monoFont(size: 10, color: SonoraColors.textSand),
                ),
                const Spacer(),
                InkWell(
                  onTap: () {
                    final nextMin = !minimized;
                    if (nextMin && widget.controller.isPlaying) {
                      widget.controller.togglePlay();
                    }
                    widget.controller.setYtMinimized(nextMin);
                  },
                  child: Icon(
                    minimized ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: SonoraColors.textMuted,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          // Official YouTube viewport stays >= 200dp tall whenever active (ToS compliant).
          // Offstage only when paused/collapsed so audio never streams invisibly.
          if (!minimized)
            SizedBox(
              height: 204,
              width: double.infinity,
              child: WebViewWidget(controller: _web),
            ),
        ],
      ),
    );
  }
}
