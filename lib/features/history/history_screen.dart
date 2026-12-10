import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../verify/verify_screen.dart';

/// Past checks made on this phone. Stored locally, so it works offline.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Future<void> _confirmClear(BuildContext context) async {
    final s = S.of(context);
    final history = AppScope.of(context).history;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.clearHistoryTitle),
        content: Text(s.clearHistoryBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.clear),
          ),
        ],
      ),
    );
    if (ok == true) await history.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final history = AppScope.of(context).history;
    return ListenableBuilder(
      listenable: history,
      builder: (context, _) {
        final items = history.items;
        return Scaffold(
          appBar: AppBar(
            title: Text(s.historyTitle),
            actions: [
              if (items.isNotEmpty)
                IconButton(
                  tooltip: s.clearHistoryTitle,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: () => _confirmClear(context),
                ),
            ],
          ),
          body: items.isEmpty
              ? EmptyState(
                  icon: Icons.history,
                  title: s.historyEmptyTitle,
                  message: s.historyEmptyBody,
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(Insets.md),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: Insets.sm),
                  itemBuilder: (context, i) => HistoryTile(result: items[i]),
                ),
        );
      },
    );
  }
}
