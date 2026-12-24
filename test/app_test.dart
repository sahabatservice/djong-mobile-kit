import 'package:djong_mobile_kit/src/app.dart';
import 'package:djong_mobile_kit/src/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Verifies end-to-end widget flows and controller state transitions for
/// [DjongMobileApp] and [AppController].
void main() {
  group('DjongMobileApp widget flows', () {
    testWidgets(
      'renders AuthScreen, validates input, signs in, manages workspaces, '
      'enqueues/flushes offline mutations, toggles theme, and logs out',
      (WidgetTester tester) async {
        final controller = AppController(
          baseUrl: 'http://localhost:3000',
          startOfflineFallback: true,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(DjongMobileApp(controller: controller));
        await tester.pumpAndSettle();

        // 1. AuthScreen is displayed initially.
        expect(find.text('Djong Mobile Kit'), findsOneWidget);
        expect(find.byKey(const Key('auth_email_field')), findsOneWidget);
        expect(find.byKey(const Key('auth_password_field')), findsOneWidget);

        // 2. Submitting empty form triggers client-side validation.
        await tester.tap(find.byKey(const Key('auth_submit_button')));
        await tester.pump();
        expect(find.byKey(const Key('auth_validation_error')), findsOneWidget);

        // 3. Enter valid credentials and sign in -> transitions to DashboardScreen.
        await tester.enterText(
          find.byKey(const Key('auth_email_field')),
          'dev@djong.dev',
        );
        await tester.enterText(
          find.byKey(const Key('auth_password_field')),
          'secret123',
        );
        await tester.tap(find.byKey(const Key('auth_submit_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('dashboard_user_email')), findsOneWidget);
        expect(find.text('dev@djong.dev'), findsOneWidget);
        expect(find.text('Core Platform (Active)'), findsOneWidget);
        expect(find.text('Mobile Ops'), findsOneWidget);

        // 4. Switch workspace to Mobile Ops.
        await tester.tap(find.byKey(const Key('workspace_item_ws-mobile')));
        await tester.pumpAndSettle();
        expect(controller.activeWorkspaceId.value, 'ws-mobile');
        expect(find.text('Mobile Ops (Active)'), findsOneWidget);

        // 5. Create a new workspace (also enqueues offline mutation).
        await tester.enterText(
          find.byKey(const Key('workspace_name_field')),
          'Release Engineering',
        );
        await tester.tap(find.byKey(const Key('create_workspace_button')));
        await tester.pumpAndSettle();

        expect(find.text('Release Engineering (Active)'), findsOneWidget);
        expect(controller.offlineQueue.pendingCount.value, 1);

        // 6. Enqueue another offline action and verify pending count increments.
        await tester.ensureVisible(
          find.byKey(const Key('enqueue_action_button')),
        );
        await tester.tap(find.byKey(const Key('enqueue_action_button')));
        await tester.pumpAndSettle();
        expect(controller.offlineQueue.pendingCount.value, 2);
        expect(find.text('2 PENDING'), findsOneWidget);

        // 7. Flush offline mutation queue and verify count resets to 0.
        await tester.ensureVisible(find.byKey(const Key('flush_queue_button')));
        await tester.tap(find.byKey(const Key('flush_queue_button')));
        await tester.pumpAndSettle();
        expect(controller.offlineQueue.pendingCount.value, 0);
        expect(find.text('0 PENDING'), findsOneWidget);

        // 8. Toggle dark/light theme via signal.
        expect(controller.theme.isDarkMode.value, isFalse);
        await tester.ensureVisible(
          find.byKey(const Key('theme_toggle_button')),
        );
        await tester.tap(find.byKey(const Key('theme_toggle_button')));
        await tester.pumpAndSettle();
        expect(controller.theme.isDarkMode.value, isTrue);
        expect(find.text('Light Mode'), findsOneWidget);

        // 9. Logout transitions cleanly back to AuthScreen.
        await tester.ensureVisible(find.byKey(const Key('logout_button')));
        await tester.tap(find.byKey(const Key('logout_button')));
        await tester.pumpAndSettle();

        expect(controller.auth.session.value, isNull);
        expect(find.byKey(const Key('auth_email_field')), findsOneWidget);
      },
    );

    testWidgets(
      'supports TOTP two-factor challenge flow before entering dashboard',
      (WidgetTester tester) async {
        final controller = AppController(
          baseUrl: 'http://localhost:3000',
          startOfflineFallback: true,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(DjongMobileApp(controller: controller));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('auth_email_field')),
          'admin+2fa@djong.dev',
        );
        await tester.enterText(
          find.byKey(const Key('auth_password_field')),
          'secret123',
        );
        await tester.tap(find.byKey(const Key('auth_submit_button')));
        await tester.pumpAndSettle();

        expect(controller.requiresTotp.value, isTrue);
        expect(find.byKey(const Key('auth_totp_field')), findsOneWidget);
        expect(find.text('Verify TOTP'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('auth_totp_field')),
          '654321',
        );
        await tester.tap(find.byKey(const Key('auth_submit_button')));
        await tester.pumpAndSettle();

        expect(controller.requiresTotp.value, isFalse);
        expect(find.byKey(const Key('dashboard_user_email')), findsOneWidget);
        expect(find.text('admin+2fa@djong.dev'), findsOneWidget);
      },
    );
  });

  group('AppController unit tests', () {
    test('rejects invalid credentials and empty workspace names', () async {
      final controller = AppController(startOfflineFallback: true);
      addTearDown(controller.dispose);

      final badEmail = await controller.login(
        email: 'invalid-email',
        password: 'password123',
      );
      expect(badEmail, isFalse);

      final shortPassword = await controller.login(
        email: 'user@djong.dev',
        password: '123',
      );
      expect(shortPassword, isFalse);

      final emptyWorkspace = await controller.createWorkspace('   ');
      expect(emptyWorkspace, isNull);
    });
  });
}
