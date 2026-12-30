import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Empty state displayed when a search or directory request returns zero users.
class CustomerEmptyView extends StatelessWidget {
  const CustomerEmptyView({
    super.key,
    required this.query,
    this.onClearSearch,
    this.onRefresh,
  });

  final String query;
  final VoidCallback? onClearSearch;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final hasQuery = query.trim().isNotEmpty;

    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.border),
              boxShadow: [
                BoxShadow(
                  color: colors.cardShadow,
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    hasQuery
                        ? Icons.search_off_rounded
                        : Icons.people_outline_rounded,
                    size: 28,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'No customers found',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 8),
                Text(
                  hasQuery
                      ? 'No customers matched "${query.trim()}". Check the spelling or clear the search to view all customers.'
                      : 'There are no customers available right now. Pull down or tap refresh to try again.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.mutedText,
                  ),
                ),
                const SizedBox(height: 24),
                if (hasQuery && onClearSearch != null)
                  OutlinedButton.icon(
                    onPressed: onClearSearch,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Clear search'),
                  )
                else if (onRefresh != null)
                  FilledButton.icon(
                    onPressed: onRefresh,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Refresh'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
