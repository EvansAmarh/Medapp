import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/app_scope.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/drug.dart';
import '../../models/verification.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import 'product_detail_screen.dart';
import 'product_filter.dart';
import 'product_form_screen.dart';

/// Admin overview: stock health, recent checks and what needs attention.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.profile,
    required this.onOpenProducts,
  });

  final AdminProfile profile;
  final ValueChanged<ProductFilter> onOpenProducts;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final Stream<List<Drug>> _drugs;
  late Future<List<ScanLog>> _scans;

  @override
  void initState() {
    super.initState();
    final repo = AppScope.of(context).drugs;
    _drugs = repo.watchDrugs();
    _scans = repo.recentScans(days: 7);
  }

  Future<void> _refresh() async {
    final future = AppScope.of(context).drugs.recentScans(days: 7);
    setState(() => _scans = future);
    try {
      await future;
    } catch (_) {
      // Shown by the FutureBuilder.
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.greeting(widget.profile.firstName)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'dashboard-fab',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProductFormScreen(profile: widget.profile),
          ),
        ),
        icon: const Icon(Icons.add),
        label: Text(s.newProduct),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: StreamBuilder<List<Drug>>(
          stream: _drugs,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ListView(children: [
                EmptyState(
                  icon: Icons.cloud_off,
                  title: s.loadFailed,
                  message: s.loadFailedBody,
                ),
              ]);
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final drugs = snapshot.data!;
            final now = DateTime.now();
            final flagged =
                drugs.where((d) => ProductFilter.flagged.matches(d, now)).toList();
            final expired =
                drugs.where((d) => ProductFilter.expired.matches(d, now)).toList();
            final attention = [
              ...flagged,
              ...expired.where((d) => !flagged.contains(d)),
            ];

            return ListView(
              padding: const EdgeInsets.fromLTRB(Insets.md, 0, Insets.md, 96),
              children: [
                // ---- Stock ----
                SectionTitle(s.stockOverview),
                _StatGrid(
                  tiles: [
                    _StatTile(
                      label: s.filterAll,
                      value: drugs.length,
                      icon: Icons.inventory_2,
                      color: theme.colorScheme.primary,
                      onTap: () => widget.onOpenProducts(ProductFilter.all),
                    ),
                    _StatTile(
                      label: s.filterExpiringSoon,
                      value: ProductFilter.expiringSoon.count(drugs, now),
                      icon: Icons.schedule,
                      color: colors.warning,
                      onTap: () =>
                          widget.onOpenProducts(ProductFilter.expiringSoon),
                    ),
                    _StatTile(
                      label: s.filterExpired,
                      value: expired.length,
                      icon: Icons.event_busy,
                      color: colors.danger,
                      onTap: () => widget.onOpenProducts(ProductFilter.expired),
                    ),
                    _StatTile(
                      label: s.filterRecalled,
                      value: ProductFilter.recalled.count(drugs, now),
                      icon: Icons.report,
                      color: colors.danger,
                      onTap: () => widget.onOpenProducts(ProductFilter.recalled),
                    ),
                    _StatTile(
                      label: s.filterFlagged,
                      value: flagged.length,
                      icon: Icons.warning_amber,
                      color: colors.suspicious,
                      onTap: () => widget.onOpenProducts(ProductFilter.flagged),
                    ),
                    _StatTile(
                      label: s.totalChecks,
                      value: drugs.fold<int>(0, (sum, d) => sum + d.scanCount),
                      icon: Icons.nfc,
                      color: colors.success,
                    ),
                  ],
                ),

                // ---- Checks this week ----
                SectionTitle(s.checksThisWeek),
                FutureBuilder<List<ScanLog>>(
                  future: _scans,
                  builder: (context, scanSnapshot) =>
                      _WeeklyChecks(snapshot: scanSnapshot),
                ),

                // ---- Attention ----
                SectionTitle(s.needsAttention),
                if (attention.isEmpty)
                  SectionCard(
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, color: colors.success),
                        const SizedBox(width: Insets.md),
                        Expanded(child: Text(s.allClear)),
                      ],
                    ),
                  )
                else
                  for (final drug in attention.take(6)) ...[
                    _AttentionTile(drug: drug, profile: widget.profile, now: now),
                    const SizedBox(height: Insets.sm),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += 2) {
      rows.add(Row(
        children: [
          Expanded(child: tiles[i]),
          const SizedBox(width: Insets.sm),
          Expanded(child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox()),
        ],
      ));
      if (i + 2 < tiles.length) rows.add(const SizedBox(height: Insets.sm));
    }
    return Column(children: rows);
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: Insets.sm),
          Text(
            '$value',
            style: theme.textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _WeeklyChecks extends StatelessWidget {
  const _WeeklyChecks({required this.snapshot});

  final AsyncSnapshot<List<ScanLog>> snapshot;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);

    if (snapshot.hasError) {
      return SectionCard(child: Text(s.loadFailedBody));
    }
    if (!snapshot.hasData) {
      return const SectionCard(
        child: SizedBox(
          height: 160,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final scans = snapshot.data!;
    final today = DateTime.now();
    final days = [
      for (var i = 6; i >= 0; i--)
        DateTime(today.year, today.month, today.day).subtract(Duration(days: i)),
    ];
    final counts = List<int>.filled(7, 0);
    for (final scan in scans) {
      final day = DateTime(scan.at.year, scan.at.month, scan.at.day);
      final index = days.indexOf(day);
      if (index >= 0) counts[index]++;
    }
    final problems = scans.where((x) => x.status.isProblem).length;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final labels = [for (final d in days) DateFormat.E(locale).format(d)];

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.checksCount(scans.length),
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (problems > 0)
                Pill(
                  label: s.problemsCount(problems),
                  color: colors.danger,
                  icon: Icons.error_outline,
                ),
            ],
          ),
          const SizedBox(height: Insets.md),
          MiniBarChart(
            values: counts,
            labels: labels,
            semanticLabel: s.checksCount(scans.length),
          ),
        ],
      ),
    );
  }
}

class _AttentionTile extends StatelessWidget {
  const _AttentionTile({
    required this.drug,
    required this.profile,
    required this.now,
  });

  final Drug drug;
  final AdminProfile profile;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final status = evaluateDrug(drug, now: now);
    final color = StatusColors.of(context).forStatus(status);
    return SectionCard(
      padding: const EdgeInsets.symmetric(horizontal: Insets.md, vertical: 12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProductDetailScreen(drugId: drug.id, profile: profile),
        ),
      ),
      child: Row(
        children: [
          Icon(statusIcon(status), color: color),
          const SizedBox(width: Insets.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  drug.name.isEmpty ? s.unknownProduct : drug.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  drug.isSuspicious
                      ? s.phonesScanned(drug.deviceCount)
                      : s.expiredOn(formatDate(context, drug.expiry)),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
