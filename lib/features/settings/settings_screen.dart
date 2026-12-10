import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import '../auth/login_screen.dart';

/// Appearance, language, data and account. Shared by both apps.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.admin});

  /// The signed-in admin, or null in the public app.
  final AdminProfile? admin;

  static const String appVersion = '2.0.0';

  Future<void> _confirmSignOut(BuildContext context) async {
    final s = S.of(context);
    final auth = AppScope.of(context).auth;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.signOutTitle),
        content: Text(s.signOutBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.signOut),
          ),
        ],
      ),
    );
    if (ok == true) await auth.signOut();
  }

  Future<void> _confirmClearHistory(BuildContext context) async {
    final s = S.of(context);
    final history = AppScope.of(context).history;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.clearHistoryTitle),
        content: Text(s.clearHistoryBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.clear),
          ),
        ],
      ),
    );
    if (ok == true) {
      await history.clear();
      messenger.showSnackBar(SnackBar(content: Text(s.historyCleared)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final settings = AppScope.of(context).settings;
    final profile = admin;

    return Scaffold(
      appBar: AppBar(title: Text(s.settingsTitle)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(Insets.md, 0, Insets.md, Insets.xl),
          children: [
            // ---- Account ----
            SectionTitle(s.account),
            SectionCard(
              padding: EdgeInsets.zero,
              child: profile != null
                  ? Column(
                      children: [
                        ListTile(
                          leading: CircleAvatar(child: Text(profile.initials)),
                          title: Text(profile.displayName),
                          subtitle: Text('${profile.email} · ${s.adminRole}'),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.logout),
                          title: Text(s.signOut),
                          onTap: () => _confirmSignOut(context),
                        ),
                      ],
                    )
                  : ListTile(
                      leading: const Icon(Icons.badge_outlined),
                      title: Text(s.staffSignIn),
                      subtitle: Text(s.staffSignInSubtitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      ),
                    ),
            ),

            // ---- Appearance ----
            SectionTitle(s.appearance),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(s.theme, style: theme.textTheme.labelLarge),
                  const SizedBox(height: Insets.sm),
                  SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text(s.themeSystem),
                        icon: const Icon(Icons.brightness_auto),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text(s.themeLight),
                        icon: const Icon(Icons.light_mode),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text(s.themeDark),
                        icon: const Icon(Icons.dark_mode),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (v) => settings.setThemeMode(v.first),
                  ),
                  const SizedBox(height: Insets.lg),
                  Text(s.language, style: theme.textTheme.labelLarge),
                  const SizedBox(height: Insets.sm),
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: 'system', label: Text(s.languageSystem)),
                      const ButtonSegment(value: 'en', label: Text('English')),
                      const ButtonSegment(value: 'fr', label: Text('Français')),
                    ],
                    selected: {settings.languageCode ?? 'system'},
                    onSelectionChanged: (v) => settings
                        .setLanguage(v.first == 'system' ? null : v.first),
                  ),
                ],
              ),
            ),

            // ---- Data ----
            SectionTitle(s.privacyAndData),
            SectionCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.delete_sweep_outlined),
                    title: Text(s.clearHistoryTitle),
                    onTap: () => _confirmClearHistory(context),
                  ),
                  const Divider(height: 1),
                  ExpansionTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text(s.privacyTitle),
                    shape: const Border(),
                    childrenPadding:
                        const EdgeInsets.fromLTRB(Insets.md, 0, Insets.md, Insets.md),
                    children: [Text(s.privacyBody)],
                  ),
                ],
              ),
            ),

            // ---- About ----
            SectionTitle(s.about),
            SectionCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ExpansionTile(
                    leading: const Icon(Icons.help_outline),
                    title: Text(s.howItWorksTitle),
                    shape: const Border(),
                    childrenPadding:
                        const EdgeInsets.fromLTRB(Insets.md, 0, Insets.md, Insets.md),
                    children: [Text(s.howItWorksBody)],
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const AppLogo(size: 32),
                    title: const Text(kAppName),
                    subtitle: Text(s.versionLabel(appVersion)),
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
