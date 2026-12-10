import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:poda/core/strings.dart';
import 'package:poda/core/theme.dart';
import 'package:poda/features/verify/result_screen.dart';
import 'package:poda/models/drug.dart';
import 'package:poda/models/verification.dart';

Widget wrap(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: S.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    );

VerificationResult make(VerificationStatus status, {Drug? drug}) => VerificationResult(
      scannedId: 'PD-ABCD-EFGH-JKLM',
      status: status,
      method: ScanMethod.nfc,
      checkedAt: DateTime.now(),
      drug: drug,
    );

/// A tall phone-sized screen, so the whole result list is built.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() => initializeDateFormatting());

  final drug = Drug(
    id: 'PD-ABCD-EFGH-JKLM',
    name: 'Amoxicillin 500mg',
    manufacturer: 'Acme Pharma',
    batch: 'B-42',
    expiry: DateTime.now().add(const Duration(days: 400)),
  );

  testWidgets('genuine result shows product details and no advice', (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(wrap(ResultScreen(result: make(VerificationStatus.genuine, drug: drug))));
    expect(find.text('Genuine product'), findsOneWidget);
    expect(find.text('Amoxicillin 500mg'), findsOneWidget);
    expect(find.text('Acme Pharma'), findsOneWidget);
    expect(find.text('What to do'), findsNothing);
    expect(find.text('Check another pack'), findsOneWidget);
  });

  testWidgets('not-registered result warns the user', (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(wrap(ResultScreen(result: make(VerificationStatus.notFound))));
    expect(find.text('Not registered'), findsOneWidget);
    expect(find.text('What to do'), findsOneWidget);
  });

  testWidgets('recall reason is shown', (tester) async {
    useTallScreen(tester);
    final recalled = drug.copyWith(recalled: true, recallReason: 'Contaminated batch');
    await tester.pumpWidget(wrap(ResultScreen(result: make(VerificationStatus.recalled, drug: recalled))));
    expect(find.text('Recall reason: Contaminated batch'), findsOneWidget);
  });

  testWidgets('history view hides "check another"', (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(wrap(ResultScreen(
      result: make(VerificationStatus.genuine, drug: drug),
      fromHistory: true,
    )));
    expect(find.text('Check another pack'), findsNothing);
  });

  testWidgets('French locale is used', (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(wrap(
      ResultScreen(result: make(VerificationStatus.genuine, drug: drug)),
      locale: const Locale('fr'),
    ));
    expect(find.text('Produit authentique'), findsOneWidget);
  });
}
