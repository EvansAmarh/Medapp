import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

/// A registered medicine pack, stored in the `drugs` collection.
class Drug {
  const Drug({
    required this.id,
    required this.name,
    this.manufacturer = '',
    this.batch = '',
    this.expiry,
    this.recalled = false,
    this.recallReason,
    this.scanCount = 0,
    this.devices = const [],
    this.lastScanAt,
    this.createdAt,
    this.createdBy,
  });

  final String id;
  final String name;
  final String manufacturer;
  final String batch;

  /// Expiry date (day precision). Null only for malformed legacy records.
  final DateTime? expiry;

  final bool recalled;
  final String? recallReason;

  /// Total number of checks, from any phone.
  final int scanCount;

  /// Anonymous IDs of the phones that have checked this pack.
  final List<String> devices;

  final DateTime? lastScanAt;
  final DateTime? createdAt;
  final String? createdBy;

  int get deviceCount => devices.length;

  /// True when more phones than expected have scanned this ID.
  bool get isSuspicious => devices.length > kMaxDevicesBeforeFlag;

  /// Days from [now]'s date to the expiry date. Negative once expired.
  int? daysUntilExpiry(DateTime now) {
    final e = expiry;
    if (e == null) return null;
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(e.year, e.month, e.day);
    return day.difference(today).inDays;
  }

  /// A pack is still usable on its expiry date and expired the day after.
  bool isExpiredOn(DateTime now) {
    final days = daysUntilExpiry(now);
    return days != null && days < 0;
  }

  bool isExpiringSoonOn(DateTime now) {
    final days = daysUntilExpiry(now);
    return days != null && days >= 0 && days <= kExpiringSoonDays;
  }

  Drug copyWith({
    String? name,
    String? manufacturer,
    String? batch,
    DateTime? expiry,
    bool? recalled,
    String? recallReason,
    int? scanCount,
    List<String>? devices,
    DateTime? lastScanAt,
  }) {
    return Drug(
      id: id,
      name: name ?? this.name,
      manufacturer: manufacturer ?? this.manufacturer,
      batch: batch ?? this.batch,
      expiry: expiry ?? this.expiry,
      recalled: recalled ?? this.recalled,
      recallReason: recallReason ?? this.recallReason,
      scanCount: scanCount ?? this.scanCount,
      devices: devices ?? this.devices,
      lastScanAt: lastScanAt ?? this.lastScanAt,
      createdAt: createdAt,
      createdBy: createdBy,
    );
  }

  // ---- Firestore ----

  factory Drug.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Drug.fromMap(doc.id, doc.data() ?? const {});
  }

  factory Drug.fromMap(String id, Map<String, dynamic> data) {
    return Drug(
      id: id,
      name: _string(data['name']),
      manufacturer: _string(data['manufacturer']),
      batch: _string(data['batch']),
      expiry: parseDate(data['expiry']),
      recalled: data['recalled'] == true,
      recallReason: data['recallReason'] as String?,
      scanCount: (data['scanCount'] as num?)?.toInt() ?? 0,
      devices: (data['devices'] as List?)?.whereType<String>().toList() ??
          const [],
      lastScanAt: parseDate(data['lastScanAt']),
      createdAt: parseDate(data['createdAt']),
      createdBy: data['createdBy'] as String?,
    );
  }

  /// Fields an admin edits. Scan counters are managed separately.
  Map<String, dynamic> toEditableFields() => {
        'name': name.trim(),
        'manufacturer': manufacturer.trim(),
        'batch': batch.trim(),
        'expiry': expiry == null ? null : formatDate(expiry!),
      };

  // ---- Local storage (scan history) ----

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'manufacturer': manufacturer,
        'batch': batch,
        'expiry': expiry == null ? null : formatDate(expiry!),
        'recalled': recalled,
        'recallReason': recallReason,
        'scanCount': scanCount,
        'deviceCount': devices.length,
      };

  factory Drug.fromJson(Map<String, dynamic> json) {
    return Drug(
      id: _string(json['id']),
      name: _string(json['name']),
      manufacturer: _string(json['manufacturer']),
      batch: _string(json['batch']),
      expiry: parseDate(json['expiry']),
      recalled: json['recalled'] == true,
      recallReason: json['recallReason'] as String?,
      scanCount: (json['scanCount'] as num?)?.toInt() ?? 0,
    );
  }

  // ---- Helpers ----

  /// Expiry dates are stored as "yyyy-MM-dd" strings, as the original app did.
  static String formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static DateTime? parseDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }

  static String _string(Object? value) => value is String ? value : '';
}
