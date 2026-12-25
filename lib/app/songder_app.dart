import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../ui/deck/deck_screen.dart';
import '../ui/theme/app_theme.dart';

class SongderApp extends StatefulWidget {
  const SongderApp({super.key, required this.controller});
  final AppController controller;

  @override
  State<SongderApp> createState() => _SongderAppState();
}

/// Links into the app arrive as routes: the first one as the default route name,
/// the rest through [didPushRouteInformation].
class _SongderAppState extends State<SongderApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    // Registered before MaterialApp's own observer, which would push the link as a page.
    WidgetsBinding.instance.addObserver(this);
    widget.controller.begin(Uri.tryParse(WidgetsBinding.instance.platformDispatcher.defaultRouteName));
  }

  @override
  Future<bool> didPushRouteInformation(RouteInformation info) async {
    await widget.controller.handleLink(info.uri);
    return true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Route<void> home([_]) => MaterialPageRoute(builder: (_) => const DeckScreen());
    return AppScope(
      controller: widget.controller,
      child: MaterialApp(
        title: 'Songder',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        onGenerateRoute: home,
        onGenerateInitialRoutes: (_) => [home()],
        builder: (context, child) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.35, child: child!),
      ),
    );
  }
}
