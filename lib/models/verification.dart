import 'drug.dart';

/// Outcome of checking a pack.
enum VerificationStatus {
  /// Registered, in date, not recalled, not cloned.
  genuine,

  /// The ID is not in the database: likely counterfeit.
  notFound,

  /// Registered but past its expiry date.
  expired,

  /// Registered but recalled by the admin.
  recalled,

  /// Registered, but scanned by too many phones: likely a cloned tag.
  suspicious,

  /// The tag or code does not contain a valid ID.
  invalid;

  bool get isProblem => this != genuine;

  static VerificationStatus fromName(String? name) {
    return VerificationStatus.values.firstWhere(
      (s) => s.name == name,
      orElse: () => VerificationStatus.invalid,
    );
  }
}

enum ScanMethod {
  nfc,
  qr,
  manual;

  static ScanMethod fromName(String? name) => ScanMethod.values
      .firstWhere((m) => m.name == name, orElse: () => ScanMethod.manual);
}

/// Decides the status of a registered pack. The order matters: a recall is
/// the most important thing to tell the user, then expiry, then cloning.
VerificationStatus evaluateDrug(Drug drug, {required DateTime now}) {
  if (drug.recalled) return VerificationStatus.recalled;
  if (drug.isExpiredOn(now)) return VerificationStatus.expired;
  if (drug.isSuspicious) return VerificationStatus.suspicious;
  return VerificationStatus.genuine;
}

/// One check, as shown on the result screen and kept in the history.
class VerificationResult {
  const VerificationResult({
    required this.scannedId,
    required this.status,
    required this.method,
    required this.checkedAt,
    this.drug,
    this.fromCache = false,
  });

  final String scannedId;
  final VerificationStatus status;
  final ScanMethod method;
  final DateTime checkedAt;
  final Drug? drug;

  /// True when the phone was offline and the answer came from its cache.
  final bool fromCache;

  bool get expiringSoon => drug?.isExpiringSoonOn(checkedAt) ?? false;

  Map<String, dynamic> toJson() => {
        'scannedId': scannedId,
        'status': status.name,
        'method': method.name,
        'checkedAt': checkedAt.toIso8601String(),
        'fromCache': fromCache,
        'drug': drug?.toJson(),
      };

  factory VerificationResult.fromJson(Map<String, dynamic> json) {
    final drugJson = json['drug'];
    return VerificationResult(
      scannedId: json['scannedId'] as String? ?? '',
      status: VerificationStatus.fromName(json['status'] as String?),
      method: ScanMethod.fromName(json['method'] as String?),
      checkedAt: DateTime.tryParse(json['checkedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      fromCache: json['fromCache'] == true,
      drug: drugJson is Map<String, dynamic> ? Drug.fromJson(drugJson) : null,
    );
  }
}

/// A scan log entry from the `scans` collection (admin analytics).
class ScanLog {
  const ScanLog({
    required this.drugId,
    required this.status,
    required this.method,
    required this.at,
  });

  final String drugId;
  final VerificationStatus status;
  final ScanMethod method;
  final DateTime at;
}
