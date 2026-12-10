import 'package:flutter_test/flutter_test.dart';
import 'package:poda/core/constants.dart';
import 'package:poda/features/admin/product_filter.dart';
import 'package:poda/models/drug.dart';
import 'package:poda/models/verification.dart';

void main() {
  final now = DateTime(2026, 6, 15, 14, 30);

  Drug drug({
    DateTime? expiry,
    bool recalled = false,
    int devices = 0,
  }) =>
      Drug(
        id: 'PD-TEST',
        name: 'Amoxicillin 500mg',
        manufacturer: 'Acme',
        expiry: expiry ?? DateTime(2027, 1, 1),
        recalled: recalled,
        devices: [for (var i = 0; i < devices; i++) 'device$i'],
      );

  group('evaluateDrug', () {
    test('in-date, unrecalled, few phones is genuine', () {
      expect(evaluateDrug(drug(devices: 2), now: now), VerificationStatus.genuine);
    });

    test('a pack is still valid on its expiry day', () {
      expect(evaluateDrug(drug(expiry: DateTime(2026, 6, 15)), now: now),
          VerificationStatus.genuine);
    });

    test('a pack is expired the day after', () {
      expect(evaluateDrug(drug(expiry: DateTime(2026, 6, 14)), now: now),
          VerificationStatus.expired);
    });

    test('too many phones is suspicious', () {
      expect(evaluateDrug(drug(devices: kMaxDevicesBeforeFlag), now: now),
          VerificationStatus.genuine);
      expect(evaluateDrug(drug(devices: kMaxDevicesBeforeFlag + 1), now: now),
          VerificationStatus.suspicious);
    });

    test('recall outranks expiry and cloning', () {
      final d = drug(
        recalled: true,
        expiry: DateTime(2020, 1, 1),
        devices: kMaxDevicesBeforeFlag + 5,
      );
      expect(evaluateDrug(d, now: now), VerificationStatus.recalled);
    });

    test('expiry outranks cloning', () {
      final d = drug(expiry: DateTime(2020, 1, 1), devices: kMaxDevicesBeforeFlag + 5);
      expect(evaluateDrug(d, now: now), VerificationStatus.expired);
    });
  });

  group('Drug dates', () {
    test('daysUntilExpiry ignores the time of day', () {
      expect(drug(expiry: DateTime(2026, 6, 16)).daysUntilExpiry(now), 1);
      expect(drug(expiry: DateTime(2026, 6, 15)).daysUntilExpiry(now), 0);
      expect(drug(expiry: DateTime(2026, 6, 10)).daysUntilExpiry(now), -5);
    });

    test('expiring soon window', () {
      expect(drug(expiry: now.add(const Duration(days: 30))).isExpiringSoonOn(now), isTrue);
      expect(drug(expiry: now.add(const Duration(days: 400))).isExpiringSoonOn(now), isFalse);
      expect(drug(expiry: DateTime(2026, 6, 1)).isExpiringSoonOn(now), isFalse);
    });

    test('reads legacy Firestore documents', () {
      final d = Drug.fromMap('12345', {
        'name': 'Paracetamol',
        'id': '12345',
        'manufacturer': 'Old Pharma',
        'expiry': '2025-03-01',
      });
      expect(d.name, 'Paracetamol');
      expect(d.expiry, DateTime(2025, 3, 1));
      expect(d.batch, '');
      expect(d.recalled, isFalse);
      expect(d.scanCount, 0);
      expect(d.devices, isEmpty);
    });

    test('formatDate writes yyyy-MM-dd like the original app', () {
      expect(Drug.formatDate(DateTime(2027, 3, 9)), '2027-03-09');
    });
  });

  group('ProductFilter', () {
    final drugs = [
      drug(), // active
      drug(expiry: now.add(const Duration(days: 10))), // active, expiring soon
      drug(expiry: DateTime(2020, 1, 1)), // expired
      drug(recalled: true), // recalled
      drug(devices: kMaxDevicesBeforeFlag + 1), // active but flagged
    ];

    test('counts match each rule', () {
      expect(ProductFilter.all.count(drugs, now), 5);
      expect(ProductFilter.active.count(drugs, now), 3);
      expect(ProductFilter.expiringSoon.count(drugs, now), 1);
      expect(ProductFilter.expired.count(drugs, now), 1);
      expect(ProductFilter.recalled.count(drugs, now), 1);
      expect(ProductFilter.flagged.count(drugs, now), 1);
    });
  });

  group('VerificationResult JSON', () {
    test('round-trips through history storage', () {
      final original = VerificationResult(
        scannedId: 'PD-TEST',
        status: VerificationStatus.expired,
        method: ScanMethod.qr,
        checkedAt: now,
        fromCache: true,
        drug: drug(expiry: DateTime(2026, 1, 1)),
      );
      final copy = VerificationResult.fromJson(original.toJson());
      expect(copy.scannedId, 'PD-TEST');
      expect(copy.status, VerificationStatus.expired);
      expect(copy.method, ScanMethod.qr);
      expect(copy.checkedAt, now);
      expect(copy.fromCache, isTrue);
      expect(copy.drug?.name, 'Amoxicillin 500mg');
      expect(copy.drug?.expiry, DateTime(2026, 1, 1));
    });

    test('unknown values fall back safely', () {
      final copy = VerificationResult.fromJson({'status': 'bogus', 'method': 'x'});
      expect(copy.status, VerificationStatus.invalid);
      expect(copy.method, ScanMethod.manual);
      expect(copy.drug, isNull);
    });
  });
}
