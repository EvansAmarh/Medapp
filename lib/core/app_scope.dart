import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';
import '../services/drug_repository.dart';
import '../services/history_store.dart';
import '../services/nfc_service.dart';
import '../services/settings_controller.dart';

/// The app's long-lived services, created once at startup.
class AppServices {
  AppServices({
    required this.settings,
    required this.history,
    required this.drugs,
    required this.auth,
    required this.nfc,
  });

  factory AppServices.create(SharedPreferences prefs) {
    final settings = SettingsController(prefs);
    final history = HistoryStore(prefs);
    return AppServices(
      settings: settings,
      history: history,
      drugs: DrugRepository(deviceId: settings.deviceId(), history: history),
      auth: AuthService(),
      nfc: NfcService(),
    );
  }

  final SettingsController settings;
  final HistoryStore history;
  final DrugRepository drugs;
  final AuthService auth;
  final NfcService nfc;
}

/// Makes [AppServices] available to every screen via `AppScope.of(context)`.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this widget.');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}
