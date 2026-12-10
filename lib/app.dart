import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_scope.dart';
import 'core/constants.dart';
import 'core/strings.dart';
import 'core/theme.dart';
import 'widgets/common.dart';
import 'features/admin/admin_shell.dart';
import 'features/public/public_shell.dart';
import 'services/auth_service.dart';

class PodaApp extends StatelessWidget {
  const PodaApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: services,
      child: ListenableBuilder(
        listenable: services.settings,
        builder: (context, _) => MaterialApp(
          title: kAppName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: services.settings.themeMode,
          locale: services.settings.locale,
          supportedLocales: S.supportedLocales,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: AuthGate(auth: services.auth),
        ),
      ),
    );
  }
}

/// Shows the admin app to signed-in admins and the public app to everyone
/// else. A signed-in account that is not in the `admin` collection is
/// signed out, so being able to log in is not enough to manage products.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.auth});

  final AuthService auth;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<User?>? _subscription;
  bool _loading = true;
  AdminProfile? _admin;

  @override
  void initState() {
    super.initState();
    _subscription = widget.auth.userChanges.listen(_onUserChanged);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _onUserChanged(User? user) async {
    if (user == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _admin = null;
        });
      }
      return;
    }

    AdminProfile? profile;
    var failed = false;
    try {
      profile = await widget.auth.loadAdminProfile(user);
    } catch (e) {
      debugPrint('Could not load admin profile: $e');
      failed = true;
    }

    // Ignore the answer if someone else signed in or out meanwhile.
    if (!mounted || widget.auth.currentUser?.uid != user.uid) return;

    if (profile == null && !failed) {
      await widget.auth.signOut(); // Not an admin.
      return; // The stream will fire again with null.
    }
    setState(() {
      _loading = false;
      _admin = profile; // Null when offline: fall back to the public app.
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const _Splash();
    final admin = _admin;
    if (admin != null) {
      return AdminShell(key: ValueKey(admin.email), profile: admin);
    }
    return const PublicShell(key: ValueKey('public'));
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogo(size: 96),
            const SizedBox(height: Insets.lg),
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                semanticsLabel: S.of(context).loading,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
