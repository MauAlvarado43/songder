import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../data/song.dart';

/// Spotify's embedded player. It plays previews without needing a playback API,
/// which Spotify does not offer for song clips anymore.
class SongPlayer extends StatefulWidget {
  const SongPlayer({super.key, required this.song, required this.autoplay});

  final Song? song;
  final bool autoplay;

  static const height = 80.0;

  @override
  State<SongPlayer> createState() => _SongPlayerState();
}

class _SongPlayerState extends State<SongPlayer> with WidgetsBindingObserver {
  static const _origin = 'https://songder.app/';
  late final WebViewController _web;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel('Songder', onMessageReceived: (_) => _onReady())
      ..setNavigationDelegate(NavigationDelegate(onNavigationRequest: _onNavigate));
    if (_web.platform case final AndroidWebViewController android) {
      android.setMediaPlaybackRequiresUserGesture(false);
    }
    _web.loadHtmlString(_page, baseUrl: _origin);
  }

  void _onReady() {
    _ready = true;
    _sync();
  }

  /// Links in the player open Spotify; the page itself never leaves the player.
  NavigationDecision _onNavigate(NavigationRequest r) {
    if (!r.isMainFrame || r.url == _origin || r.url.startsWith('data:') || r.url == 'about:blank') {
      return NavigationDecision.navigate;
    }
    launchUrl(Uri.parse(r.url), mode: LaunchMode.externalApplication);
    return NavigationDecision.prevent;
  }

  void _sync() {
    if (!_ready) return;
    final song = widget.song;
    _web.runJavaScript(song == null ? 'pause()' : 'show(${jsonEncode(song.uri)}, ${widget.autoplay})');
  }

  @override
  void didUpdateWidget(SongPlayer old) {
    super.didUpdateWidget(old);
    if (old.song?.id != widget.song?.id) _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _ready) _web.runJavaScript('pause()');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Visibility(
    visible: widget.song != null,
    maintainState: true,
    maintainAnimation: true,
    maintainSize: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: SongPlayer.height,
        child: WebViewWidget(controller: _web),
      ),
    ),
  );
}

// The controller is created with the first song: the embed needs one to start.
const _page = '''
<!DOCTYPE html>
<meta name="viewport" content="width=device-width,initial-scale=1">
<style>html,body{margin:0;overflow:hidden;background:transparent}iframe{display:block;border:0}</style>
<div id="player"></div>
<script>
let api, player, creating = false, wanted = null;
window.onSpotifyIframeApiReady = a => { api = a; Songder.postMessage('ready') };
function show(uri, play) {
  wanted = { uri, play };
  if (player) return apply();
  if (creating) return;
  creating = true;
  api.createController(document.getElementById('player'), { uri, width: '100%', height: 80 }, c =>
    c.addListener('ready', () => { if (!player) { player = c; if (wanted.uri !== uri) apply(); else if (wanted.play) c.play() } }));
}
function apply() { player.loadUri(wanted.uri); if (wanted.play) player.play() }
function pause() { if (player) player.pause() }
</script>
<script src="https://open.spotify.com/embed/iframe-api/v1" async></script>
''';
