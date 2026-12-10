import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import 'reset_password_screen.dart';

/// Staff sign-in. Only accounts listed in the `admin` collection get in.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final s = S.of(context);
    final auth = AppScope.of(context).auth;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await auth.signIn(_email.text, _password.text);
      if (!mounted) return;
      // The auth gate below has switched to the admin app; reveal it.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = s.authFailure(e.code);
      });
    } catch (e) {
      debugPrint('Sign-in failed: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = s.authFailure(AuthFailureCode.unknown);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Insets.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: AppLogo(size: 80)),
                      const SizedBox(height: Insets.lg),
                      Text(
                        s.loginTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: Insets.sm),
                      Text(
                        s.loginSubtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: Insets.xl),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        autocorrect: false,
                        decoration: fieldDecoration(
                          context,
                          label: s.email,
                          icon: Icons.mail_outline,
                        ),
                        validator: (v) => (v == null || !v.contains('@'))
                            ? s.emailInvalid
                            : null,
                      ),
                      const SizedBox(height: Insets.md),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) => _submit(),
                        decoration: fieldDecoration(
                          context,
                          label: s.password,
                          icon: Icons.lock_outline,
                          suffix: IconButton(
                            tooltip: _obscure ? s.showPassword : s.hidePassword,
                            icon: Icon(_obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) =>
                            (v == null || v.isEmpty) ? s.passwordRequired : null,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ResetPasswordScreen(initialEmail: _email.text),
                            ),
                          ),
                          child: Text(s.forgotPassword),
                        ),
                      ),
                      if (_error != null) ...[
                        NoticeBanner(
                          icon: Icons.error_outline,
                          color: theme.colorScheme.error,
                          message: _error!,
                        ),
                        const SizedBox(height: Insets.md),
                      ],
                      const SizedBox(height: Insets.sm),
                      FilledButton(
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.5),
                              )
                            : Text(s.signIn),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
