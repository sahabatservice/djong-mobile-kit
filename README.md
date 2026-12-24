# Djong Mobile Kit

Clean, multi-platform Flutter starter application (Android, iOS, Web, Desktop) built on [`djong_flutter`](https://pub.dev/packages/djong_flutter) (`^0.1.0`) and pure `package:flutter/widgets.dart`.

Connects directly to `djong-saas-kit` or any Djong backend via Zero-API RPC (`/__djong/rpc/<action>`) and Server-Sent Events (`/__djong/live`), with an automatic offline-first fallback when no local server is running.

[Baca dalam Bahasa Indonesia (README.id.md)](README.id.md)

## Features

- **Zero Third-Party Bloat**: Depends solely on `flutter` SDK and `djong_flutter: ^0.1.0`.
- **Pure `flutter/widgets.dart` UI**: Avoids `material.dart` and `cupertino.dart` for minimal footprint and forward compatibility across Flutter 3.19 through 3.50+.
- **Reactive Signals Architecture**: Uses `DjongSignal`, `DjongComputed`, and `DjongBuilder` for fine-grained rebuilds without external state packages.
- **Authentication & Optional TOTP 2FA**: Built on `DjongAuth` with email/password validation and 6-digit TOTP verification flow.
- **Workspace Switcher & Creation**: Switch active tenants or create new workspaces with automatic offline queueing when disconnected.
- **Offline-First FIFO Mutation Queue**: Powered by `DjongOfflineQueue` with enqueue and flush controls.
- **Live SSE Activity Feed**: Subscribes to `/__djong/live` via `DjongLiveStream` with connection state badges.
- **Light & Dark Design Tokens**: Reactive `DjongPalette` theme switcher backed by `DjongThemeController`.

## Project Structure

```text
lib/
  main.dart                       # Application entry point
  src/
    app.dart                      # Root WidgetsApp switching AuthScreen / DashboardScreen
    state.dart                    # AppController integrating DjongClient, DjongAuth, DjongLiveStream, DjongOfflineQueue
    theme.dart                    # Light/dark DjongPalette tokens and DjongThemeController
    screens/
      auth_screen.dart            # Login and optional TOTP 2FA screen
      dashboard_screen.dart       # Workspaces, Offline Queue, Live Activity Feed, Theme toggle, Logout
    widgets/
      ui_kit.dart                 # Accessible pure-widgets buttons, text fields, cards, and badges
test/
  app_test.dart                   # Widget and controller test suite
```

## Quick Start

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

To point the client at a running `djong-saas-kit` instance, pass `baseUrl` when constructing `DjongMobileApp` in `lib/main.dart`:

```dart
runApp(const DjongMobileApp(baseUrl: 'https://api.example.com'));
```

When no backend is reachable on `http://localhost:3000`, signing in automatically activates offline-first demo fallback mode so every workflow (workspace switching, offline queue enqueue/flush, TOTP challenge using any email containing `+2fa`, theme toggle, and logout) can be exercised locally.

## License

MIT License. See [LICENSE](LICENSE).
