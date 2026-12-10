import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../models/drug.dart';
import '../models/verification.dart';
import 'history_store.dart';
import 'tag_payload.dart';

/// Thrown when a check could not reach the database at all.
class VerifyFailure implements Exception {
  const VerifyFailure({required this.offline, this.detail});

  final bool offline;
  final String? detail;
}

/// Thrown when creating a product whose ID is already taken.
class DuplicateIdException implements Exception {
  const DuplicateIdException(this.id);
  final String id;
}

/// All Firestore access for products and scan logs.
class DrugRepository {
  DrugRepository({
    required this.deviceId,
    required this.history,
    FirebaseFirestore? firestore,
  }) : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  final String deviceId;
  final HistoryStore history;

  CollectionReference<Map<String, dynamic>> get _drugs =>
      _db.collection(kDrugsCollection);
  CollectionReference<Map<String, dynamic>> get _scans =>
      _db.collection(kScansCollection);

  // ---------------------------------------------------------------------------
  // Public: verifying a pack
  // ---------------------------------------------------------------------------

  /// Checks [rawValue] (from a tag, QR code or typed in), records the scan,
  /// saves the result to the history and returns it.
  Future<VerificationResult> verify(String rawValue, ScanMethod method) async {
    final now = DateTime.now();
    final id = TagPayload.normalizeId(rawValue);
    if (id == null) {
      final result = VerificationResult(
        scannedId: rawValue.trim(),
        status: VerificationStatus.invalid,
        method: method,
        checkedAt: now,
      );
      await history.add(result);
      return result;
    }

    final DocumentSnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await _drugs.doc(id).get();
    } on FirebaseException catch (e) {
      throw VerifyFailure(
        offline: e.code == 'unavailable' || e.code == 'deadline-exceeded',
        detail: e.message,
      );
    }

    final fromCache = snapshot.metadata.isFromCache;
    VerificationResult result;
    if (!snapshot.exists) {
      result = VerificationResult(
        scannedId: id,
        status: VerificationStatus.notFound,
        method: method,
        checkedAt: now,
        fromCache: fromCache,
      );
    } else {
      var drug = Drug.fromFirestore(snapshot);
      if (!fromCache) drug = _recordScanOnDrug(drug);
      result = VerificationResult(
        scannedId: id,
        status: evaluateDrug(drug, now: now),
        method: method,
        checkedAt: now,
        drug: drug,
        fromCache: fromCache,
      );
    }

    if (!fromCache) _logScan(id, result.status, method);
    await history.add(result);
    return result;
  }

  /// Counts this scan on the product and remembers this phone's anonymous ID.
  /// Returns the product as it will look after the update, so cloning is
  /// detected on the scan that crosses the limit.
  ///
  /// The write is not awaited: it must never block or fail a check.
  Drug _recordScanOnDrug(Drug drug) {
    final isNewDevice = !drug.devices.contains(deviceId);
    final canStoreDevice = drug.devices.length < kMaxStoredDevices;
    final update = <String, dynamic>{
      'scanCount': FieldValue.increment(1),
      'lastScanAt': FieldValue.serverTimestamp(),
      if (isNewDevice && canStoreDevice)
        'devices': FieldValue.arrayUnion([deviceId]),
    };
    _fireAndForget(_drugs.doc(drug.id).update(update), 'record scan');

    return drug.copyWith(
      scanCount: drug.scanCount + 1,
      devices: isNewDevice && canStoreDevice
          ? [...drug.devices, deviceId]
          : drug.devices,
      lastScanAt: DateTime.now(),
    );
  }

  void _logScan(String id, VerificationStatus status, ScanMethod method) {
    _fireAndForget(
      _scans.add({
        'drugId': id,
        'deviceId': deviceId,
        'result': status.name,
        'method': method.name,
        'at': FieldValue.serverTimestamp(),
      }),
      'log scan',
    );
  }

  // ---------------------------------------------------------------------------
  // Admin: managing products
  // ---------------------------------------------------------------------------

  /// All products, sorted by name. Admin only (see firestore.rules).
  Stream<List<Drug>> watchDrugs() {
    return _drugs.snapshots().map((query) {
      final drugs = query.docs.map(Drug.fromFirestore).toList();
      drugs.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return drugs;
    });
  }

  /// One product; emits null if it is deleted.
  Stream<Drug?> watchDrug(String id) {
    return _drugs
        .doc(id)
        .snapshots()
        .map((doc) => doc.exists ? Drug.fromFirestore(doc) : null);
  }

  /// Creates a product. Fails with [DuplicateIdException] if the ID is taken.
  Future<void> createDrug(Drug drug, {required String createdBy}) async {
    final ref = _drugs.doc(drug.id);
    await _db.runTransaction((tx) async {
      final existing = await tx.get(ref);
      if (existing.exists) throw DuplicateIdException(drug.id);
      tx.set(ref, {
        'id': drug.id,
        ...drug.toEditableFields(),
        'recalled': false,
        'scanCount': 0,
        'devices': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': createdBy,
      });
    });
  }

  Future<void> updateDrug(Drug drug) {
    return _drugs.doc(drug.id).update(drug.toEditableFields());
  }

  Future<void> setRecalled(String id, {required bool recalled, String? reason}) {
    return _drugs.doc(id).update({
      'recalled': recalled,
      'recallReason': recalled ? (reason?.trim() ?? '') : null,
    });
  }

  /// Clears the list of phones after the admin has checked a flagged product.
  Future<void> clearCloneFlag(String id) {
    return _drugs.doc(id).update({'devices': <String>[]});
  }

  Future<void> deleteDrug(String id) => _drugs.doc(id).delete();

  /// Scan logs from the last [days] days, oldest first. Admin only.
  Future<List<ScanLog>> recentScans({int days = 7, int limit = 2000}) async {
    final since = DateTime.now().subtract(Duration(days: days));
    final query = await _scans
        .where('at', isGreaterThanOrEqualTo: Timestamp.fromDate(since))
        .orderBy('at')
        .limit(limit)
        .get();
    return query.docs
        .map((doc) {
          final data = doc.data();
          final at = Drug.parseDate(data['at']);
          if (at == null) return null;
          return ScanLog(
            drugId: data['drugId'] as String? ?? '',
            status: VerificationStatus.fromName(data['result'] as String?),
            method: ScanMethod.fromName(data['method'] as String?),
            at: at,
          );
        })
        .whereType<ScanLog>()
        .toList();
  }

  /// Lets a write finish in the background (or sync later when offline).
  /// `then(onError:)` is used rather than `catchError` because the latter
  /// throws a type error at runtime on futures with a non-void value.
  void _fireAndForget(Future<Object?> future, String what) {
    unawaited(future.then<void>(
      (_) {},
      onError: (Object e) => debugPrint('Could not $what: $e'),
    ));
  }
}
