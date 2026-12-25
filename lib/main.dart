import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'app/songder_app.dart';
import 'app/system_bars.dart';
import 'data/preferences.dart';
import 'data/spotify/spotify_api.dart';
import 'data/spotify/spotify_auth.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(systemBars);
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final client = http.Client();
  final auth = SpotifyAuth(client);
  final controller = AppController(
    auth: auth,
    api: SpotifyApi(client, auth),
    prefs: await Preferences.load(),
    // The real browser, not a tab inside the app: its redirect comes back to this same activity.
    openUrl: (url) => launchUrl(url, mode: LaunchMode.externalApplication),
  );
  runApp(SongderApp(controller: controller));
}
