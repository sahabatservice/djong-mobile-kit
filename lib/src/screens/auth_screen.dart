import 'package:djong_flutter/djong_flutter.dart';
import 'package:flutter/widgets.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';

/// Authentication screen supporting email/password sign-in and optional TOTP 2FA.
class AuthScreen extends StatefulWidget {
  /// Application controller handling auth and theme state.
  final AppController controller;

  /// Active design token palette.
  final DjongPalette palette;

  /// Creates an [AuthScreen].
  const AuthScreen({
    super.key,
    required this.controller,
    required this.palette,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _totpController = TextEditingController();

  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _totpFocus = FocusNode();

  bool _showOptionalTotp = false;
  String? _validationError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _totpController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _totpFocus.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final requiresTotp = widget.controller.requiresTotp.value;
    if (requiresTotp) {
      final code = _totpController.text.trim();
      if (code.length != 6 || int.tryParse(code) == null) {
        setState(() {
          _validationError = 'Enter a valid 6-digit TOTP code.';
        });
        return;
      }
      setState(() {
        _validationError = null;
      });
      await widget.controller.verifyTotp(code);
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final totp = _showOptionalTotp ? _totpController.text.trim() : null;

    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _validationError = 'Enter a valid email address.';
      });
      return;
    }
    if (password.length < 6) {
      setState(() {
        _validationError = 'Password must be at least 6 characters.';
      });
      return;
    }
    if (totp != null &&
        totp.isNotEmpty &&
        (totp.length != 6 || int.tryParse(totp) == null)) {
      setState(() {
        _validationError = 'TOTP code must be exactly 6 digits.';
      });
      return;
    }

    setState(() {
      _validationError = null;
    });

    await widget.controller.login(
      email: email,
      password: password,
      totpCode: totp,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;

    return ColoredBox(
      color: palette.background,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: DjongCard(
                palette: palette,
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Djong Mobile Kit',
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Sign in to connect to your Djong workspace.',
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        DjongButton(
                          key: const Key('auth_theme_toggle'),
                          label: palette.isDark ? 'Light' : 'Dark',
                          variant: DjongButtonVariant.secondary,
                          palette: palette,
                          onPressed: widget.controller.theme.toggle,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    DjongTextField(
                      key: const Key('auth_email_field'),
                      label: 'Email',
                      placeholder: 'engineer@djong.dev',
                      controller: _emailController,
                      focusNode: _emailFocus,
                      palette: palette,
                      keyboardType: TextInputType.emailAddress,
                      onSubmitted: (_) => _passwordFocus.requestFocus(),
                    ),
                    const SizedBox(height: 14),
                    DjongTextField(
                      key: const Key('auth_password_field'),
                      label: 'Password',
                      placeholder: 'Minimum 6 characters',
                      controller: _passwordController,
                      focusNode: _passwordFocus,
                      palette: palette,
                      obscureText: true,
                      onSubmitted: (_) => _handleSubmit(),
                    ),
                    const SizedBox(height: 14),
                    DjongBuilder<bool>(
                      signal: widget.controller.requiresTotp,
                      builder: (
                        BuildContext context,
                        bool requiresTotp,
                        Widget? _,
                      ) {
                        final showTotp = requiresTotp || _showOptionalTotp;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (!requiresTotp)
                              DjongButton(
                                key: const Key('auth_totp_toggle'),
                                label: _showOptionalTotp
                                    ? 'Hide TOTP 2FA'
                                    : 'Add TOTP 2FA Code',
                                variant: DjongButtonVariant.secondary,
                                palette: palette,
                                onPressed: () {
                                  setState(() {
                                    _showOptionalTotp = !_showOptionalTotp;
                                  });
                                },
                              ),
                            if (showTotp) ...<Widget>[
                              if (!requiresTotp) const SizedBox(height: 12),
                              DjongTextField(
                                key: const Key('auth_totp_field'),
                                label: 'TOTP 2FA Code',
                                placeholder: '123456',
                                controller: _totpController,
                                focusNode: _totpFocus,
                                palette: palette,
                                keyboardType: TextInputType.number,
                                onSubmitted: (_) => _handleSubmit(),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                    if (_validationError != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        _validationError!,
                        key: const Key('auth_validation_error'),
                        style: TextStyle(
                          color: palette.danger,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    DjongBuilder<String?>(
                      signal: widget.controller.statusMessage,
                      builder: (
                        BuildContext context,
                        String? message,
                        Widget? _,
                      ) {
                        if (message == null || message.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            message,
                            key: const Key('auth_status_message'),
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    DjongBuilder<bool>(
                      signal: widget.controller.auth.isLoading,
                      builder: (
                        BuildContext context,
                        bool isLoading,
                        Widget? _,
                      ) {
                        return DjongBuilder<bool>(
                          signal: widget.controller.requiresTotp,
                          builder: (
                            BuildContext context,
                            bool requiresTotp,
                            Widget? _,
                          ) {
                            final label = isLoading
                                ? 'Authenticating...'
                                : (requiresTotp ? 'Verify TOTP' : 'Sign In');
                            return DjongButton(
                              key: const Key('auth_submit_button'),
                              label: label,
                              palette: palette,
                              expand: true,
                              onPressed: isLoading ? null : _handleSubmit,
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Target server: ${widget.controller.client.config.baseUrl}',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
