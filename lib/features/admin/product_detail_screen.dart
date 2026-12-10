import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/app_scope.dart';
import '../../core/constants.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/drug.dart';
import '../../models/verification.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import 'product_form_screen.dart';
import 'tag_write_sheet.dart';

/// Everything about one product, with live updates and admin actions.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    super.key,
    required this.drugId,
    required this.profile,
  });

  final String drugId;
  final AdminProfile profile;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late final Stream<Drug?> _drug;

  @override
  void initState() {
    super.initState();
    _drug = AppScope.of(context).drugs.watchDrug(widget.drugId);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    final s = S.of(context);
    try {
      await action();
      if (mounted) _toast(success);
    } catch (e) {
      debugPrint('Product action failed: $e');
      if (mounted) _toast(s.actionFailed);
    }
  }

  Future<void> _writeTag(Drug drug) async {
    final s = S.of(context);
    final ok = await showTagWriteSheet(context, id: drug.id);
    if (ok && mounted) _toast(s.writeSuccess);
  }

  Future<void> _toggleRecall(Drug drug) async {
    final s = S.of(context);
    final repo = AppScope.of(context).drugs;
    if (drug.recalled) {
      final ok = await _confirm(s.cancelRecallTitle, s.cancelRecallBody, s.cancelRecall);
      if (ok) {
        await _run(() => repo.setRecalled(drug.id, recalled: false), s.recallCancelled);
      }
      return;
    }
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RecallDialog(),
    );
    if (reason != null) {
      await _run(
        () => repo.setRecalled(drug.id, recalled: true, reason: reason),
        s.recallDone,
      );
    }
  }

  Future<void> _clearFlag(Drug drug) async {
    final s = S.of(context);
    final repo = AppScope.of(context).drugs;
    final ok = await _confirm(s.clearFlagTitle, s.clearFlagBody, s.clearFlag);
    if (ok) await _run(() => repo.clearCloneFlag(drug.id), s.flagCleared);
  }

  Future<void> _delete(Drug drug) async {
    final s = S.of(context);
    final repo = AppScope.of(context).drugs;
    final navigator = Navigator.of(context);
    final ok = await _confirm(
      s.deleteTitle,
      s.deleteBody(drug.name),
      s.delete,
      destructive: true,
    );
    if (!ok) return;
    try {
      await repo.deleteDrug(drug.id);
      if (mounted) {
        _toast(s.productDeleted);
        navigator.pop();
      }
    } catch (e) {
      debugPrint('Delete failed: $e');
      if (mounted) _toast(s.actionFailed);
    }
  }

  Future<bool> _confirm(
    String title,
    String body,
    String confirmLabel, {
    bool destructive = false,
  }) async {
    final s = S.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        final error = Theme.of(context).colorScheme.error;
        return AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(s.cancel),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(backgroundColor: error)
                  : null,
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return StreamBuilder<Drug?>(
      stream: _drug,
      builder: (context, snapshot) {
        Widget body;
        Drug? drug;
        if (snapshot.hasError) {
          body = EmptyState(
            icon: Icons.cloud_off,
            title: s.loadFailed,
            message: s.loadFailedBody,
          );
        } else if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          body = const Center(child: CircularProgressIndicator());
        } else if (snapshot.data == null) {
          body = EmptyState(icon: Icons.delete_outline, title: s.productGone);
        } else {
          drug = snapshot.data!;
          body = _buildContent(context, drug);
        }
        final current = drug;
        return Scaffold(
          appBar: AppBar(
            title: Text(s.productDetails),
            actions: [
              if (current != null)
                IconButton(
                  tooltip: s.editProduct,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProductFormScreen(
                        profile: widget.profile,
                        existing: current,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: body,
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, Drug drug) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);
    final now = DateTime.now();
    final status = evaluateDrug(drug, now: now);
    final days = drug.daysUntilExpiry(now);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(Insets.lg),
        children: [
          // ---- Header ----
          Text(
            drug.name.isEmpty ? s.unknownProduct : drug.name,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (drug.manufacturer.isNotEmpty)
            Text(
              drug.manufacturer,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          const SizedBox(height: Insets.sm),
          Wrap(
            spacing: Insets.sm,
            runSpacing: Insets.xs,
            children: [
              StatusBadge(
                status: status,
                label: status == VerificationStatus.genuine ? s.statusActive : null,
              ),
              if (drug.isSuspicious && status != VerificationStatus.suspicious)
                const StatusBadge(status: VerificationStatus.suspicious),
              if (!drug.recalled && drug.isExpiringSoonOn(now))
                Pill(label: s.filterExpiringSoon, color: colors.warning),
            ],
          ),

          // ---- Alerts ----
          if (drug.recalled) ...[
            const SizedBox(height: Insets.md),
            NoticeBanner(
              icon: Icons.report,
              color: colors.danger,
              message: (drug.recallReason ?? '').isEmpty
                  ? s.recalledBanner
                  : s.recallReasonLabel(drug.recallReason!),
            ),
          ],
          if (drug.isSuspicious) ...[
            const SizedBox(height: Insets.md),
            NoticeBanner(
              icon: Icons.warning_amber,
              color: colors.suspicious,
              message: s.cloneWarning(drug.deviceCount),
              action: TextButton(
                onPressed: () => _clearFlag(drug),
                child: Text(s.clearFlag),
              ),
            ),
          ],

          // ---- Details ----
          SectionTitle(s.productDetails),
          SectionCard(
            child: Column(
              children: [
                InfoRow(label: s.productCode, value: drug.id, selectable: true),
                InfoRow(
                  label: s.fieldBatch,
                  value: drug.batch.isEmpty ? '—' : drug.batch,
                ),
                InfoRow(
                  label: s.fieldExpiry,
                  value: days == null
                      ? '—'
                      : '${formatDate(context, drug.expiry)}\n${s.expiryRelative(days)}',
                  valueColor: days == null
                      ? null
                      : days < 0
                          ? colors.danger
                          : days <= kExpiringSoonDays
                              ? colors.warning
                              : null,
                ),
                if (drug.createdAt != null)
                  InfoRow(label: s.registered, value: formatDate(context, drug.createdAt)),
                if ((drug.createdBy ?? '').isNotEmpty)
                  InfoRow(label: s.registeredBy, value: drug.createdBy!),
              ],
            ),
          ),

          // ---- Activity ----
          SectionTitle(s.activity),
          SectionCard(
            child: Column(
              children: [
                InfoRow(label: s.totalChecks, value: '${drug.scanCount}'),
                InfoRow(
                  label: s.distinctPhones,
                  value: '${drug.deviceCount} / $kMaxDevicesBeforeFlag',
                  valueColor: drug.isSuspicious ? colors.suspicious : null,
                ),
                InfoRow(
                  label: s.lastChecked,
                  value: drug.lastScanAt == null
                      ? s.never
                      : formatDateTime(context, drug.lastScanAt!),
                ),
              ],
            ),
          ),

          // ---- QR code ----
          SectionTitle(s.qrCode),
          SectionCard(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(Insets.md),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(Insets.radius),
                  ),
                  child: QrImageView(
                    data: drug.id,
                    size: 180,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: Insets.sm),
                Text(
                  s.qrCodeHelp,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),

          // ---- Actions ----
          const SizedBox(height: Insets.xl),
          FilledButton.icon(
            onPressed: () => _writeTag(drug),
            icon: const Icon(Icons.nfc),
            label: Text(s.writeAnotherTag),
          ),
          const SizedBox(height: Insets.sm),
          OutlinedButton.icon(
            onPressed: () => _toggleRecall(drug),
            icon: Icon(drug.recalled ? Icons.undo : Icons.report_outlined),
            label: Text(drug.recalled ? s.cancelRecall : s.recallProduct),
          ),
          const SizedBox(height: Insets.sm),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
            onPressed: () => _delete(drug),
            icon: const Icon(Icons.delete_outline),
            label: Text(s.delete),
          ),
        ],
      ),
    );
  }
}

class _RecallDialog extends StatefulWidget {
  const _RecallDialog();

  @override
  State<_RecallDialog> createState() => _RecallDialogState();
}

class _RecallDialogState extends State<_RecallDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AlertDialog(
      title: Text(s.recallProduct),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.recallBody),
          const SizedBox(height: Insets.md),
          TextField(
            controller: _reason,
            autofocus: true,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: fieldDecoration(context, label: s.recallReasonField),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.of(context).pop(_reason.text.trim()),
          child: Text(s.recallProduct),
        ),
      ],
    );
  }
}
