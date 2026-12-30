import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../data/models/customer.dart';
import '../../data/repositories/customer_repository.dart';
import '../providers/customer_detail_provider.dart';
import '../providers/customer_list_provider.dart';
import '../widgets/customer_empty_view.dart';
import '../widgets/customer_error_view.dart';
import '../widgets/customer_search_field.dart';
import '../widgets/customer_tile.dart';
import 'customer_detail_screen.dart';

/// Main SaaS-style directory screen showing searchable, paginated customers.
class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  static const double _paginationScrollThreshold = 280;
  static const double _maxContentWidth = 840;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >=
        position.maxScrollExtent - _paginationScrollThreshold) {
      context.read<CustomerListProvider>().loadMore();
    }
  }

  Future<void> _handleRefresh() async {
    final provider = context.read<CustomerListProvider>();
    final error = await provider.refresh();
    if (!mounted || error == null) return;

    // Show a Snackbar only when existing content was preserved.
    if (provider.customers.isNotEmpty) {
      _showSnackBar(error);
    }
  }

  Future<void> _handleRetry() async {
    final provider = context.read<CustomerListProvider>();
    final error = await provider.retry();
    if (!mounted || error == null) return;
    _showSnackBar(error);
  }

  void _handleClearSearch() {
    _searchController.clear();
    FocusScope.of(context).unfocus();
    context.read<CustomerListProvider>().clearSearch();
  }

  void _openCustomerDetail(Customer customer) {
    final repository = context.read<CustomerRepository>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => CustomerDetailProvider(
            repository: repository,
            customerId: customer.id,
          )..loadCustomer(),
          child: const CustomerDetailScreen(),
        ),
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomerListProvider>();
    final colors = context.appColors;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = screenWidth >= 640 ? 24.0 : 16.0;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Directory'),
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: () =>
                context.read<ThemeProvider>().toggleTheme(brightness),
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 21,
            ),
          ),
          IconButton(
            tooltip: 'Refresh customers',
            onPressed: provider.isInitialLoading || provider.isRefreshing
                ? null
                : _handleRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 22),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Search & summary header anchored above the scrollable list.
          DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.black
                  : Theme.of(context).colorScheme.surface,
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    14,
                    horizontalPadding,
                    12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CustomerSearchField(
                        controller: _searchController,
                        onChanged: provider.onSearchChanged,
                        onClear: _handleClearSearch,
                        isSearching:
                            provider.isSearchPending ||
                            (provider.isInitialLoading && provider.isSearching),
                      ),
                      const SizedBox(height: 10),
                      _DirectorySummaryRow(provider: provider),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                child: _buildBody(provider, horizontalPadding),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(CustomerListProvider provider, double horizontalPadding) {
    if (provider.isInitialLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading customers...'),
            ],
          ),
        ),
      );
    }

    if (provider.errorMessage != null && provider.customers.isEmpty) {
      return CustomerErrorView(
        message: provider.errorMessage!,
        errorType: provider.errorType,
        onRetry: _handleRetry,
      );
    }

    if (provider.customers.isEmpty) {
      return RefreshIndicator(
        onRefresh: _handleRefresh,
        child: CustomerEmptyView(
          query: provider.activeQuery,
          onClearSearch: provider.isSearching ? _handleClearSearch : null,
          onRefresh: provider.isSearching ? null : _handleRefresh,
        ),
      );
    }

    final showOfflineBanner = provider.isOfflineCache;
    final showFooter =
        !provider.isOfflineCache && provider.customers.isNotEmpty;

    final headerCount = showOfflineBanner ? 1 : 0;
    final totalItemCount =
        headerCount + provider.customers.length + (showFooter ? 1 : 0);

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          16,
          horizontalPadding,
          24,
        ),
        itemCount: totalItemCount,
        itemBuilder: (context, index) {
          if (showOfflineBanner && index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _OfflineBanner(
                savedAt: provider.cachedAt,
                isRetrying: provider.isRefreshing,
                onRetry: _handleRetry,
              ),
            );
          }

          final customerIndex = index - headerCount;
          if (customerIndex < provider.customers.length) {
            final customer = provider.customers[customerIndex];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CustomerTile(
                customer: customer,
                onTap: () => _openCustomerDetail(customer),
              ),
            );
          }

          return _PaginationFooter(
            isLoadingMore: provider.isLoadingMore,
            hasMore: provider.hasMore,
            remainingCount: provider.remainingCount,
            pageSize: provider.pageSize,
            errorMessage: provider.paginationErrorMessage,
            totalCount: provider.total,
            onLoadMore: provider.loadMore,
            onRetry: provider.retryLoadMore,
          );
        },
      ),
    );
  }
}

class _DirectorySummaryRow extends StatelessWidget {
  const _DirectorySummaryRow({required this.provider});

  final CustomerListProvider provider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    String summary;
    if (provider.isInitialLoading && provider.customers.isEmpty) {
      summary = provider.isSearching
          ? 'Searching for "${provider.activeQuery}"...'
          : 'Loading directory...';
    } else if (provider.errorMessage != null && provider.customers.isEmpty) {
      summary = 'Directory unavailable';
    } else if (provider.isOfflineCache) {
      summary = 'Showing ${provider.customers.length} cached customers';
    } else if (provider.isSearching) {
      final label = provider.total == 1 ? 'result' : 'results';
      summary =
          '${provider.customers.length} of ${provider.total} $label for "${provider.activeQuery}"';
    } else {
      summary =
          'Showing ${provider.customers.length} of ${provider.total} customers';
    }

    return Row(
      children: [
        Expanded(
          child: Text(
            summary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
              color: colors.mutedText,
            ),
          ),
        ),
        if (provider.isOfflineCache)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: colors.warningBackground,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: colors.warningBorder),
            ),
            child: Text(
              'Offline',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.warningForeground,
                letterSpacing: 0.2,
              ),
            ),
          )
        else if (provider.isRefreshing)
          Text(
            'Refreshing...',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          )
        else if (provider.totalPages > 0 && provider.customers.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: colors.subtleSurface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: colors.border),
            ),
            child: Text(
              'Page ${provider.currentPage} / ${provider.totalPages}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.secondaryText,
                letterSpacing: 0.1,
              ),
            ),
          ),
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({
    required this.savedAt,
    required this.isRetrying,
    required this.onRetry,
  });

  final DateTime? savedAt;
  final bool isRetrying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    final timeLabel = savedAt == null ? null : _formatRelativeTime(savedAt!);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.warningBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.warningBorder),
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_rounded,
            size: 18,
            color: colors.warningForeground,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              timeLabel == null
                  ? 'Offline mode · Showing saved customers.'
                  : 'Offline mode · Saved $timeLabel.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.warningForeground,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: isRetrying ? null : onRetry,
            style: TextButton.styleFrom(
              foregroundColor: colors.warningForeground,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(0, 36),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  String _formatRelativeTime(DateTime savedAt) {
    final diff = DateTime.now().difference(savedAt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({
    required this.isLoadingMore,
    required this.hasMore,
    required this.remainingCount,
    required this.pageSize,
    required this.errorMessage,
    required this.totalCount,
    required this.onLoadMore,
    required this.onRetry,
  });

  final bool isLoadingMore;
  final bool hasMore;
  final int remainingCount;
  final int pageSize;
  final String? errorMessage;
  final int totalCount;
  final VoidCallback onLoadMore;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    if (isLoadingMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Text(
              'Loading more customers...',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedText,
              ),
            ),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: colors.errorBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.errorBorder),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: colors.errorForeground,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "Couldn't load the next page. Please try again.",
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.errorForeground,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: colors.errorForeground,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: const Size(0, 36),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (hasMore) {
      final nextBatch = remainingCount < pageSize ? remainingCount : pageSize;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: OutlinedButton.icon(
            onPressed: onLoadMore,
            icon: const Icon(Icons.expand_more_rounded, size: 18),
            label: Text('Load more ($nextBatch)'),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Text(
          totalCount == 1
              ? 'All 1 customer loaded'
              : 'All $totalCount customers loaded',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.mutedText),
        ),
      ),
    );
  }
}
