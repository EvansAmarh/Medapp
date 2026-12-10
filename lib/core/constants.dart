/// App-wide tuning values. Change them here, not in the screens.
library;

const String kAppName = 'PODA';

/// A genuine pack is normally scanned by a few phones (pharmacist, patient,
/// family). When more distinct devices than this have scanned the same ID,
/// the tag is treated as a probable clone.
const int kMaxDevicesBeforeFlag = 5;

/// The most device IDs stored on one product. Must match firestore.rules.
const int kMaxStoredDevices = 50;

/// Packs that expire within this many days get an "expiring soon" warning.
const int kExpiringSoonDays = 90;

/// How many past checks the history screen keeps on the phone.
const int kMaxHistoryEntries = 50;

/// How long an NFC read or write waits for a tag before giving up.
const Duration kNfcTimeout = Duration(seconds: 45);

/// Firestore collection names.
const String kDrugsCollection = 'drugs';
const String kScansCollection = 'scans';
const String kAdminCollection = 'admin';
