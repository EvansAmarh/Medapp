import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/verification.dart';
import '../../services/drug_repository.dart';
import '../../services/nfc_service.dart';
import '../../widgets/common.dart';
import 'qr_scan_screen.dart';
import 'result_screen.dart';

enum _Phase { idle, scanning, checking }

/// The main screen: check a pack by NFC, QR code or typed code.
class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key, this.onShowHistory, this.showHeader = true});

  /// Opens the history tab, if the shell has one.
  final VoidCallback? onShowHistory;
  final bool showHeader;

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen>
    with WidgetsBindingObserver {
  _Phase _phase = _Phase.idle;
  bool _nfcAvailable = true;
  late final NfcService _nfc;

  @override
  void initState() {
    super.initState();
    _nfc = AppScope.of(context).nfc;
    WidgetsBinding.instance.addObserver(this);
    _refreshNfcAvailability();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_phase == _Phase.scanning) _nfc.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The user may have switched NFC on in the phone's settings.
    if (state == AppLifecycleState.resumed) _refreshNfcAvailability();
  }

  Future<void> _refreshNfcAvailability() async {
    final available = await _nfc.isAvailable();
    if (mounted) setState(() => _nfcAvailable = available);
  }

  Future<void> _scanNfc() async {
    final s = S.of(context);
    setState(() => _phase = _Phase.scanning);
    String text;
    try {
      text = await _nfc.readText(iosPrompt: s.verifyScanningTitle);
    } on NfcFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.idle;
        if (e.code == NfcFailureCode.unavailable) _nfcAvailable = false;
      });
      if (e.code != NfcFailureCode.cancelled) _showError(s.nfcFailure(e.code));
      return;
    }
    if (!mounted) return;
    await _check(text, ScanMethod.nfc);
  }

  Future<void> _scanQr() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const QrScanScreen()),
    );
    if (code != null && mounted) await _check(code, ScanMethod.qr);
  }

  Future<void> _enterCode() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _ManualCodeDialog(),
    );
    if (code != null && code.trim().isNotEmpty && mounted) {
      await _check(code, ScanMethod.manual);
    }
  }

  Future<void> _check(String raw, ScanMethod method) async {
    final services = AppScope.of(context);
    final s = S.of(context);
    setState(() => _phase = _Phase.checking);
    VerificationResult result;
    try {
      result = await services.drugs.verify(raw, method);
    } on VerifyFailure catch (e) {
      if (!mounted) return;
      setState(() => _phase = _Phase.idle);
      _showError(e.offline ? s.errorOffline : s.errorGeneric);
      return;
    } catch (e) {
      debugPrint('Verification failed: $e');
      if (!mounted) return;
      setState(() => _phase = _Phase.idle);
      _showError(s.errorGeneric);
      return;
    }
    if (!mounted) return;
    setState(() => _phase = _Phase.idle);

    final next = await Navigator.of(context).push<ResultAction>(
      MaterialPageRoute(builder: (_) => ResultScreen(result: result)),
    );
    if (next == ResultAction.scanAgain && mounted) {
      switch (method) {
        case ScanMethod.nfc:
          await _scanNfc();
        case ScanMethod.qr:
          await _scanQr();
        case ScanMethod.manual:
          await _enterCode();
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final busy = _phase != _Phase.idle;

    final String title;
    final String body;
    switch (_phase) {
      case _Phase.idle:
        title = s.verifyIdleTitle;
        body = s.verifyIdleBody;
      case _Phase.scanning:
        title = s.verifyScanningTitle;
        body = s.verifyScanningBody;
      case _Phase.checking:
        title = s.verifyCheckingTitle;
        body = '';
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.md, Insets.lg, Insets.lg),
          children: [
            if (widget.showHeader)
              Row(
                children: [
                  const AppLogo(size: 44),
                  const SizedBox(width: Insets.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.appName,
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          s.tagline,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            const SizedBox(height: Insets.lg),
            if (!_nfcAvailable) ...[
              NoticeBanner(
                icon: Icons.nfc,
                color: StatusColors.of(context).warning,
                message: s.nfcUnavailableBanner,
              ),
              const SizedBox(height: Insets.md),
            ],
            Center(
              child: PulsingIcon(
                icon: _phase == _Phase.checking ? Icons.cloud_sync : Icons.nfc,
                active: busy,
                size: 230,
              ),
            ),
            const SizedBox(height: Insets.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (body.isNotEmpty) ...[
              const SizedBox(height: Insets.sm),
              Text(
                body,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: Insets.lg),
            if (_phase == _Phase.scanning)
              OutlinedButton(
                onPressed: _nfc.cancel,
                child: Text(s.cancel),
              )
            else if (_phase == _Phase.checking)
              const Center(child: CircularProgressIndicator())
            else ...[
              FilledButton.icon(
                onPressed: _nfcAvailable ? _scanNfc : _refreshNfcAndScan,
                icon: const Icon(Icons.nfc),
                label: Text(s.scanNfcButton),
              ),
              const SizedBox(height: Insets.sm),
              OutlinedButton.icon(
                onPressed: _scanQr,
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(s.scanQrButton),
              ),
              TextButton(
                onPressed: _enterCode,
                child: Text(s.enterCodeButton),
              ),
            ],
            _LastCheck(onShowHistory: widget.onShowHistory),
          ],
        ),
      ),
    );
  }

  /// NFC looked unavailable: check again (it may have been switched on)
  /// before telling the user.
  Future<void> _refreshNfcAndScan() async {
    await _refreshNfcAvailability();
    if (!mounted) return;
    if (_nfcAvailable) {
      await _scanNfc();
    } else {
      _showError(S.of(context).nfcFailure(NfcFailureCode.unavailable));
    }
  }
}

class _LastCheck extends StatelessWidget {
  const _LastCheck({this.onShowHistory});

  final VoidCallback? onShowHistory;

  @override
  Widget build(BuildContext context) {
    final history = AppScope.of(context).history;
    final s = S.of(context);
    return ListenableBuilder(
      listenable: history,
      builder: (context, _) {
        final latest = history.latest;
        if (latest == null) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(
              s.lastCheck,
              trailing: onShowHistory == null
                  ? null
                  : TextButton(onPressed: onShowHistory, child: Text(s.seeAll)),
            ),
            HistoryTile(result: latest),
          ],
        );
      },
    );
  }
}

/// One past check; opens the result screen when tapped.
class HistoryTile extends StatelessWidget {
  const HistoryTile({super.key, required this.result});

  final VerificationResult result;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final color = StatusColors.of(context).forStatus(result.status);
    final name = result.drug?.name;
    return SectionCard(
      padding: const EdgeInsets.symmetric(horizontal: Insets.md, vertical: 12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ResultScreen(result: result, fromHistory: true),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withAlpha(30),
            child: Icon(statusIcon(result.status), color: color),
          ),
          const SizedBox(width: Insets.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (name == null || name.isEmpty) ? s.unknownProduct : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  formatDateTime(context, result.checkedAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          StatusBadge(status: result.status),
        ],
      ),
    );
  }
}

class _ManualCodeDialog extends StatefulWidget {
  const _ManualCodeDialog();

  @override
  State<_ManualCodeDialog> createState() => _ManualCodeDialogState();
}

class _ManualCodeDialogState extends State<_ManualCodeDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AlertDialog(
      title: Text(s.enterCodeTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        decoration: fieldDecoration(
          context,
          label: s.productCode,
          hint: 'PD-XXXX-XXXX-XXXX',
          helper: s.enterCodeHelp,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(s.check)),
      ],
    );
  }
}
