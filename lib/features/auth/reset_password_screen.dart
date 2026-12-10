import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _loading = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final s = S.of(context);
    final auth = AppScope.of(context).auth;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await auth.sendPasswordReset(_email.text);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _sent = true;
      });
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = s.authFailure(e.code);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.resetTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Insets.lg),
          children: [
            if (_sent)
              EmptyState(
                icon: Icons.mark_email_read_outlined,
                title: s.resetSentTitle,
                message: s.resetSentBody(_email.text.trim()),
                action: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(s.backToSignIn),
                ),
              )
            else
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.resetBody, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: Insets.lg),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      autocorrect: false,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: fieldDecoration(
                        context,
                        label: s.email,
                        icon: Icons.mail_outline,
                      ),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? s.emailInvalid
                          : null,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: Insets.md),
                      NoticeBanner(
                        icon: Icons.error_outline,
                        color: theme.colorScheme.error,
                        message: _error!,
                      ),
                    ],
                    const SizedBox(height: Insets.lg),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : Text(s.sendResetLink),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
