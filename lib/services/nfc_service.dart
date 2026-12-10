import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:nfc_manager/nfc_manager.dart';

import '../core/constants.dart';
import 'tag_payload.dart';

enum NfcFailureCode {
  /// NFC is switched off or the phone has no NFC.
  unavailable,
  timeout,
  cancelled,

  /// The tag is not NDEF formatted.
  notNdef,

  /// The tag has no text record.
  empty,

  /// The tag is locked or read-only.
  notWritable,
  readFailed,
  writeFailed,
}

class NfcFailure implements Exception {
  const NfcFailure(this.code, [this.detail]);

  final NfcFailureCode code;
  final String? detail;

  @override
  String toString() => 'NfcFailure($code${detail == null ? '' : ': $detail'})';
}

/// Reads and writes the product ID on NFC tags.
///
/// Every call ends its NFC session, whether it succeeds, fails, times out
/// or is cancelled, so a session is never left open.
class NfcService {
  VoidCallback? _cancelActive;

  Future<bool> isAvailable() async {
    try {
      return await NfcManager.instance.isAvailable();
    } catch (e) {
      debugPrint('NFC availability check failed: $e');
      return false;
    }
  }

  /// Waits for a tag and returns the text stored on it.
  Future<String> readText({String? iosPrompt}) {
    return _runSession<String>(
      iosPrompt: iosPrompt,
      fallbackCode: NfcFailureCode.readFailed,
      onTag: (tag) async {
        final ndef = Ndef.from(tag);
        if (ndef == null) throw const NfcFailure(NfcFailureCode.notNdef);
        final message = ndef.cachedMessage ?? await ndef.read();
        for (final record in message.records) {
          final isText =
              record.typeNameFormat == NdefTypeNameFormat.nfcWellknown &&
                  record.type.length == 1 &&
                  record.type[0] == 0x54; // "T"
          if (!isText) continue;
          final text = TagPayload.decodeTextRecord(record.payload);
          if (text != null && text.trim().isNotEmpty) return text.trim();
        }
        throw const NfcFailure(NfcFailureCode.empty);
      },
    );
  }

  /// Waits for a tag and writes [text] to it as a single text record.
  ///
  /// When [lock] is true the tag is made permanently read-only afterwards,
  /// so nobody can overwrite a genuine tag with a different ID.
  Future<void> writeText(String text, {bool lock = false, String? iosPrompt}) {
    return _runSession<void>(
      iosPrompt: iosPrompt,
      fallbackCode: NfcFailureCode.writeFailed,
      onTag: (tag) async {
        final ndef = Ndef.from(tag);
        if (ndef == null) throw const NfcFailure(NfcFailureCode.notNdef);
        if (!ndef.isWritable) {
          throw const NfcFailure(NfcFailureCode.notWritable);
        }
        await ndef.write(NdefMessage([NdefRecord.createText(text)]));
        if (lock) await ndef.writeLock();
      },
    );
  }

  /// Stops the current read or write, if any. Its future fails with
  /// [NfcFailureCode.cancelled].
  void cancel() => _cancelActive?.call();

  Future<T> _runSession<T>({
    required Future<T> Function(NfcTag tag) onTag,
    required NfcFailureCode fallbackCode,
    String? iosPrompt,
  }) async {
    if (!await isAvailable()) {
      throw const NfcFailure(NfcFailureCode.unavailable);
    }
    cancel(); // Only one session at a time.

    final completer = Completer<T>();
    void fail(NfcFailure failure) {
      if (!completer.isCompleted) completer.completeError(failure);
    }

    _cancelActive = () => fail(const NfcFailure(NfcFailureCode.cancelled));
    final timer =
        Timer(kNfcTimeout, () => fail(const NfcFailure(NfcFailureCode.timeout)));

    try {
      await NfcManager.instance.startSession(
        alertMessage: iosPrompt,
        onDiscovered: (tag) async {
          if (completer.isCompleted) return;
          try {
            final value = await onTag(tag);
            if (!completer.isCompleted) completer.complete(value);
          } on NfcFailure catch (e) {
            fail(e);
          } catch (e) {
            fail(NfcFailure(fallbackCode, '$e'));
          }
        },
        onError: (error) async {
          fail(NfcFailure(
            error.type == NfcErrorType.userCanceled
                ? NfcFailureCode.cancelled
                : fallbackCode,
            error.message,
          ));
        },
      );
    } catch (e) {
      timer.cancel();
      _cancelActive = null;
      throw NfcFailure(NfcFailureCode.unavailable, '$e');
    }

    var succeeded = false;
    try {
      final value = await completer.future;
      succeeded = true;
      return value;
    } finally {
      timer.cancel();
      _cancelActive = null;
      try {
        if (succeeded) {
          await NfcManager.instance.stopSession(alertMessage: 'Done');
        } else {
          await NfcManager.instance.stopSession(errorMessage: 'Try again');
        }
      } catch (e) {
        debugPrint('Stopping NFC session failed: $e');
      }
    }
  }
}
