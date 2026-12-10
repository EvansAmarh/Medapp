import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/verification.dart';
import '../../widgets/common.dart';

enum ResultAction { scanAgain }

/// Shows the outcome of one check. Pops with [ResultAction.scanAgain] when
/// the user wants to check another pack.
class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.result, this.fromHistory = false});

  final VerificationResult result;

  /// Opened from the history list rather than straight after a scan.
  final bool fromHistory;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);
    final color = colors.forStatus(result.status);
    final drug = result.drug;
    final days = drug?.daysUntilExpiry(result.checkedAt);
    final recallReason = drug?.recallReason;

    return Scaffold(
      appBar: AppBar(title: Text(s.resultTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Insets.lg),
          children: [
            // ---- Verdict ----
            Semantics(
              liveRegion: !fromHistory,
              child: Container(
                padding: const EdgeInsets.all(Insets.lg),
                decoration: BoxDecoration(
                  color: color.withAlpha(26),
                  borderRadius: BorderRadius.circular(Insets.radius + 8),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
                      child: Icon(statusIcon(result.status),
                          color: Colors.white, size: 52),
                    ),
                    const SizedBox(height: Insets.md),
                    Text(
                      s.statusTitle(result.status),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: Insets.sm),
                    Text(
                      s.statusMessage(result.status),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),

            // ---- Warnings ----
            if (result.status == VerificationStatus.recalled &&
                recallReason != null &&
                recallReason.isNotEmpty) ...[
              const SizedBox(height: Insets.md),
              NoticeBanner(
                icon: Icons.report,
                color: colors.danger,
                message: s.recallReasonLabel(recallReason),
              ),
            ],
            if (result.status == VerificationStatus.genuine &&
                result.expiringSoon &&
                days != null) ...[
              const SizedBox(height: Insets.md),
              NoticeBanner(
                icon: Icons.schedule,
                color: colors.warning,
                message: s.expiringSoonWarning(days),
              ),
            ],
            if (result.fromCache) ...[
              const SizedBox(height: Insets.md),
              NoticeBanner(
                icon: Icons.cloud_off,
                color: colors.neutral,
                message: s.resultFromCache,
              ),
            ],

            // ---- Product ----
            SectionTitle(drug != null ? s.productDetails : s.scannedCode),
            SectionCard(
              child: Column(
                children: [
                  if (drug != null) ...[
                    InfoRow(label: s.fieldName, value: drug.name.isEmpty ? '—' : drug.name),
                    if (drug.manufacturer.isNotEmpty)
                      InfoRow(label: s.fieldManufacturer, value: drug.manufacturer),
                    if (drug.batch.isNotEmpty)
                      InfoRow(label: s.fieldBatch, value: drug.batch),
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
                  ],
                  InfoRow(
                    label: s.productCode,
                    value: result.scannedId.isEmpty ? '—' : result.scannedId,
                    selectable: true,
                  ),
                  InfoRow(
                    label: s.checkedAt,
                    value: formatDateTime(context, result.checkedAt),
                  ),
                  InfoRow(label: s.checkedWith, value: s.methodLabel(result.method)),
                ],
              ),
            ),

            // ---- Advice ----
            if (result.status.isProblem) ...[
              SectionTitle(s.whatToDo),
              SectionCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lightbulb_outline, color: color),
                    const SizedBox(width: Insets.md),
                    Expanded(child: Text(s.statusAdvice(result.status))),
                  ],
                ),
              ),
            ],

            const SizedBox(height: Insets.xl),
            if (!fromHistory) ...[
              FilledButton.icon(
                onPressed: () =>
                    Navigator.of(context).pop(ResultAction.scanAgain),
                icon: const Icon(Icons.refresh),
                label: Text(s.scanAnother),
              ),
              const SizedBox(height: Insets.sm),
            ],
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(s.done),
            ),
          ],
        ),
      ),
    );
  }
}
