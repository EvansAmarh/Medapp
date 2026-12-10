import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../models/verification.dart';

/// The phone's own list of past checks. Works offline.
class HistoryStore extends ChangeNotifier {
  HistoryStore(this._prefs) : _items = _load(_prefs);

  static const String _key = 'scan_history_v1';

  final SharedPreferences _prefs;
  final List<VerificationResult> _items;

  List<VerificationResult> get items => List.unmodifiable(_items);

  VerificationResult? get latest => _items.isEmpty ? null : _items.first;

  Future<void> add(VerificationResult result) async {
    _items.insert(0, result);
    if (_items.length > kMaxHistoryEntries) {
      _items.removeRange(kMaxHistoryEntries, _items.length);
    }
    notifyListeners();
    await _save();
  }

  Future<void> clear() async {
    _items.clear();
    notifyListeners();
    await _prefs.remove(_key);
  }

  Future<void> _save() async {
    final encoded = jsonEncode(_items.map((r) => r.toJson()).toList());
    await _prefs.setString(_key, encoded);
  }

  static List<VerificationResult> _load(SharedPreferences prefs) {
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map(VerificationResult.fromJson)
          .toList();
    } catch (e) {
      debugPrint('Scan history was unreadable and has been reset: $e');
      return [];
    }
  }
}
