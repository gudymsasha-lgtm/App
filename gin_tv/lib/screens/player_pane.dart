import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../config.dart';
import '../tv_controller.dart';

/// Грає одне відео YouTube через звичайний WebView і YouTube IFrame API.
/// Повідомляє, коли відео закінчилось або не зіграло.
/// Для кожного треку створюється новий екземпляр (див. key у TvScreen).
class PlayerPane extends StatefulWidget {
  const PlayerPane({
    super.key,
    required this.track,
    required this.onEnded,
    required this.onFailed,
  });

  final NowPlaying track;
  final VoidCallback onEnded;
  final void Function(String reason) onFailed;

  @override
  State<PlayerPane> createState() => _PlayerPaneState();
}

class _PlayerPaneState extends State<PlayerPane> {
  late final WebViewController _web;
  Timer? _startWatchdog;
  bool _started = false;
  bool _done = false;
  final List<String> _log = ['плеєр v5: старт…'];

  String _html(String id) => '''
<!DOCTYPE html><html><head>
<meta name="viewport" content="width=device-width,initial-scale=1">
<style>html,body{margin:0;height:100%;background:#000;overflow:hidden}
#p{width:100%;height:100%}</style></head>
<body><div id="p"></div>
<script>
function send(m){ try { Gin.postMessage(m); } catch(e) {} }
send('js_ok');
var tag = document.createElement('script');
tag.src = 'https://www.youtube.com/iframe_api';
tag.onerror = function(){ send('err:api_load'); };
document.head.appendChild(tag);
function onYouTubeIframeAPIReady(){
  send('api_ready');
  setTimeout(function(){
    if (!window.__ready) {
      var f = document.querySelector('iframe');
      send('no_ready iframe=' + (f ? (f.src || '').substring(0, 90) : 'немає'));
    }
  }, 8000);
  new YT.Player('p', {
    width: '100%', height: '100%', videoId: '$id',
    host: 'https://www.youtube-nocookie.com',
    playerVars: {autoplay:1, controls:0, rel:0, fs:0, playsinline:1,
                 disablekb:1, iv_load_policy:3, modestbranding:1,
                 origin: location.origin},
    events: {
      onReady: function(e){
        window.__ready = true;
        send('ready');
        e.target.mute();
        e.target.playVideo();
        setInterval(function(){
          try { send('ps:' + e.target.getPlayerState() + ' t:' + Math.round(e.target.getCurrentTime())); } catch(x) {}
        }, 3000);
      },
      onStateChange: function(e){
        send('state:' + e.data);
        if (e.data == 1) { try { e.target.unMute(); e.target.setVolume(100); } catch(x) {} }
      },
      onError: function(e){ send('err:' + e.data); }
    }
  });
}
</script></body></html>''';

  @override
  void initState() {
    super.initState();

    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel('Gin',
          onMessageReceived: (m) => _onMessage(m.message))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => _note('сторінка завантажена'),
        onWebResourceError: (e) => _note('веб-помилка: ${e.description}'),
      ));

    final platform = _web.platform;
    if (platform is AndroidWebViewController) {
      platform.setMediaPlaybackRequiresUserGesture(false);
      platform.setOnConsoleMessage((m) {
        final t = m.message;
        _note('консоль: ${t.length > 90 ? t.substring(0, 90) : t}');
      });
    }
    _web.loadHtmlString(_html(widget.track.youtubeId),
        baseUrl: 'https://www.youtube-nocookie.com');

    // якщо відео так і не почало грати, не тримаємо чергу
    _startWatchdog = Timer(AppConfig.startTimeout, () {
      if (!_started) _finish(() => widget.onFailed('start_timeout'));
    });
  }

  void _note(String text) {
    if (!mounted) return;
    setState(() {
      _log.add(text);
      if (_log.length > 10) _log.removeAt(0);
    });
  }

  void _onMessage(String m) {
    _note(m);
    if (_done) return;
    if (m.startsWith('err:')) {
      _finish(() => widget.onFailed('video_unavailable'));
    } else if (m == 'state:1' || m.startsWith('ps:1 ')) {
      _started = true; // грає
    } else if (m == 'state:0') {
      _finish(widget.onEnded); // закінчилось
    }
  }

  void _finish(VoidCallback callback) {
    if (_done) return;
    _done = true;
    _startWatchdog?.cancel();
    callback();
  }

  @override
  void dispose() {
    _startWatchdog?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        alignment: Alignment.bottomLeft,
        children: [
          WebViewWidget.fromPlatformCreationParams(
            params: AndroidWebViewWidgetCreationParams(
              controller: _web.platform,
              displayWithHybridComposition: true,
            ),
          ),
          // тимчасова діагностика: що відбувається всередині плеєра
          IgnorePointer(
            child: Container(
              color: Colors.black54,
              padding: const EdgeInsets.all(6),
              child: Text(_log.join('\n'),
                  style: const TextStyle(fontSize: 13, color: Colors.amber)),
            ),
          ),
        ],
      ),
    );
  }
}
