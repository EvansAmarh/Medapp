import 'package:flutter_test/flutter_test.dart';
import 'package:poda/core/constants.dart';
import 'package:poda/models/verification.dart';
import 'package:poda/services/history_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

VerificationResult result(int i) => VerificationResult(
      scannedId: 'PD-$i',
      status: VerificationStatus.genuine,
      method: ScanMethod.nfc,
      checkedAt: DateTime(2026, 1, 1).add(Duration(minutes: i)),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('newest check comes first and survives a restart', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = HistoryStore(prefs);
    await store.add(result(1));
    await store.add(result(2));
    expect(store.latest?.scannedId, 'PD-2');

    final reloaded = HistoryStore(prefs);
    expect(reloaded.items.map((r) => r.scannedId), ['PD-2', 'PD-1']);
  });

  test('keeps at most kMaxHistoryEntries checks', () async {
    final store = HistoryStore(await SharedPreferences.getInstance());
    for (var i = 0; i < kMaxHistoryEntries + 10; i++) {
      await store.add(result(i));
    }
    expect(store.items.length, kMaxHistoryEntries);
    expect(store.items.first.scannedId, 'PD-${kMaxHistoryEntries + 9}');
  });

  test('clear empties the store', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = HistoryStore(prefs);
    await store.add(result(1));
    await store.clear();
    expect(store.items, isEmpty);
    expect(HistoryStore(prefs).items, isEmpty);
  });

  test('corrupt data is discarded instead of crashing', () async {
    SharedPreferences.setMockInitialValues({'scan_history_v1': 'not json'});
    final store = HistoryStore(await SharedPreferences.getInstance());
    expect(store.items, isEmpty);
  });
}
