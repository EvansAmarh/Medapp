import 'package:flutter/material.dart';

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

/// Searchable, filterable list of every registered product.
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key, required this.profile, required this.filter});

  final AdminProfile profile;

  /// Shared with the dashboard, so its tiles can open a filtered list.
  final ValueNotifier<ProductFilter> filter;

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  late final Stream<List<Drug>> _drugs;
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _drugs = AppScope.of(context).drugs.watchDrugs();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matchesQuery(Drug d) {
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return d.name.toLowerCase().contains(q) ||
        d.manufacturer.toLowerCase().contains(q) ||
        d.batch.toLowerCase().contains(q) ||
        d.id.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.navProducts)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'products-fab',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProductFormScreen(profile: widget.profile),
          ),
        ),
        icon: const Icon(Icons.add),
        label: Text(s.newProduct),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Insets.md, 0, Insets.md, Insets.sm),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v.trim()),
              textInputAction: TextInputAction.search,
              decoration: fieldDecoration(
                context,
                label: s.searchProducts,
                icon: Icons.search,
                suffix: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: s.clear,
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          ValueListenableBuilder<ProductFilter>(
            valueListenable: widget.filter,
            builder: (context, selected, _) => SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Insets.md),
                children: [
                  for (final f in ProductFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: Insets.sm),
                      child: FilterChip(
                        label: Text(s.filterLabel(f)),
                        selected: selected == f,
                        onSelected: (_) => widget.filter.value = f,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Drug>>(
              stream: _drugs,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off,
                    title: s.loadFailed,
                    message: s.loadFailedBody,
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ValueListenableBuilder<ProductFilter>(
                  valueListenable: widget.filter,
                  builder: (context, filter, _) {
                    final now = DateTime.now();
                    final items = snapshot.data!
                        .where((d) => filter.matches(d, now) && _matchesQuery(d))
                        .toList();
                    if (items.isEmpty) {
                      return EmptyState(
                        icon: Icons.inventory_2_outlined,
                        title: snapshot.data!.isEmpty
                            ? s.noProductsTitle
                            : s.noMatchesTitle,
                        message: snapshot.data!.isEmpty
                            ? s.noProductsBody
                            : s.noMatchesBody,
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                          Insets.md, Insets.sm, Insets.md, 96),
                      itemCount: items.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: Insets.sm),
                      itemBuilder: (context, i) => ProductTile(
                        drug: items[i],
                        now: now,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProductDetailScreen(
                              drugId: items[i].id,
                              profile: widget.profile,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ProductTile extends StatelessWidget {
  const ProductTile({
    super.key,
    required this.drug,
    required this.now,
    this.onTap,
  });

  final Drug drug;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final status = evaluateDrug(drug, now: now);
    final details = [
      if (drug.manufacturer.isNotEmpty) drug.manufacturer,
      if (drug.batch.isNotEmpty) '${s.fieldBatch} ${drug.batch}',
      '${s.fieldExpiry} ${formatDate(context, drug.expiry)}',
    ].join(' · ');

    return SectionCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: Insets.md, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  drug.name.isEmpty ? s.unknownProduct : drug.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  details,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: Insets.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusBadge(
                status: status,
                label: status == VerificationStatus.genuine ? s.statusActive : null,
              ),
              if (status == VerificationStatus.genuine &&
                  drug.isExpiringSoonOn(now)) ...[
                const SizedBox(height: 4),
                Pill(
                  label: s.filterExpiringSoon,
                  color: StatusColors.of(context).warning,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
