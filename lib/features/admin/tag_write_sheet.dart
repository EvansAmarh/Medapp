import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../services/nfc_service.dart';
import '../../widgets/common.dart';

/// Asks the admin to hold a tag to the phone and writes [id] to it.
/// Returns true only when the tag was written.
Future<bool> showTagWriteSheet(
  BuildContext context, {
  required String id,
  bool lock = false,
}) async {
  final written = await showModalBottomSheet<bool>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    useSafeArea: true,
    builder: (_) => _TagWriteSheet(id: id, lock: lock),
  );
  return written ?? false;
}

enum _Phase { writing, success, error }

class _TagWriteSheet extends StatefulWidget {
  const _TagWriteSheet({required this.id, required this.lock});

  final String id;
  final bool lock;

  @override
  State<_TagWriteSheet> createState() => _TagWriteSheetState();
}

class _TagWriteSheetState extends State<_TagWriteSheet> {
  late final NfcService _nfc;
  _Phase _phase = _Phase.writing;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nfc = AppScope.of(context).nfc;
    // S.of needs a dependency on Localizations, which initState cannot take.
    WidgetsBinding.instance.addPostFrameCallback((_) => _write());
  }

  @override
  void dispose() {
    if (_phase == _Phase.writing) _nfc.cancel();
    super.dispose();
  }

  Future<void> _write() async {
    if (!mounted) return;
    final s = S.of(context);
    setState(() {
      _phase = _Phase.writing;
      _error = null;
    });
    try {
      await _nfc.writeText(
        widget.id,
        lock: widget.lock,
        iosPrompt: s.writeHoldNear,
      );
    } on NfcFailure catch (e) {
      if (!mounted) return;
      if (e.code == NfcFailureCode.cancelled) {
        Navigator.of(context).pop(false);
        return;
      }
      setState(() {
        _phase = _Phase.error;
        _error = s.nfcFailure(e.code);
      });
      return;
    }
    if (!mounted) return;
    setState(() => _phase = _Phase.success);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);

    final (IconData icon, Color color, String title, String body) = switch (_phase) {
      _Phase.writing => (
          Icons.nfc,
          theme.colorScheme.primary,
          s.writeHoldNear,
          widget.lock ? s.writeLockNote : s.writeKeepStill,
        ),
      _Phase.success => (Icons.check, colors.success, s.writeSuccess, widget.id),
      _Phase.error => (Icons.error_outline, colors.danger, s.writeFailed, _error ?? ''),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.lg, Insets.lg, Insets.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: PulsingIcon(
              icon: icon,
              color: color,
              active: _phase == _Phase.writing,
              size: 170,
            ),
          ),
          const SizedBox(height: Insets.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: Insets.sm),
          Text(
            body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: Insets.lg),
          if (_phase == _Phase.writing)
            OutlinedButton(onPressed: _nfc.cancel, child: Text(s.cancel))
          else if (_phase == _Phase.error) ...[
            FilledButton(onPressed: _write, child: Text(s.tryAgain)),
            const SizedBox(height: Insets.sm),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(s.cancel),
            ),
          ],
        ],
      ),
    );
  }
}
