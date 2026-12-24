import 'dart:async';

import 'package:djong_flutter/djong_flutter.dart';
import 'package:flutter/widgets.dart';

import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'state.dart';
import 'theme.dart';

/// Root multi-platform Flutter application powered by `djong_flutter`.
class DjongMobileApp extends StatefulWidget {
  /// Optional external [AppController] for dependency injection or testing.
  final AppController? controller;

  /// Base URL used when creating a default [AppController].
  final String baseUrl;

  /// Creates a [DjongMobileApp].
  const DjongMobileApp({
    super.key,
    this.controller,
    this.baseUrl = 'http://localhost:3000',
  });

  @override
  State<DjongMobileApp> createState() => _DjongMobileAppState();
}

class _DjongMobileAppState extends State<DjongMobileApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AppController(baseUrl: widget.baseUrl);
    unawaited(_controller.initialize());
  }

  @override
  void dispose() {
    if (_ownsController) {
      unawaited(_controller.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DjongBuilder<DjongPalette>(
      signal: _controller.theme.palette,
      builder: (BuildContext context, DjongPalette palette, Widget? _) {
        return WidgetsApp(
          title: 'Djong Mobile Kit',
          color: palette.accent,
          debugShowCheckedModeBanner: false,
          pageRouteBuilder: <T>(
            RouteSettings settings,
            WidgetBuilder builder,
          ) {
            return PageRouteBuilder<T>(
              settings: settings,
              pageBuilder: (
                BuildContext context,
                Animation<double> animation,
                Animation<double> secondaryAnimation,
              ) {
                return builder(context);
              },
            );
          },
          home: DefaultTextStyle(
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 14,
              fontFamily: 'sans-serif',
            ),
            child: DjongBuilder<Map<String, dynamic>?>(
              signal: _controller.auth.session,
              builder: (
                BuildContext context,
                Map<String, dynamic>? session,
                Widget? _,
              ) {
                if (session == null) {
                  return AuthScreen(
                    controller: _controller,
                    palette: palette,
                  );
                }
                return DashboardScreen(
                  controller: _controller,
                  palette: palette,
                );
              },
            ),
          ),
        );
      },
    );
  }
}
