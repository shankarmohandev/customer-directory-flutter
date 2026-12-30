import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/models/customer.dart';
import '../../data/models/customer_page.dart';
import '../../data/repositories/customer_repository.dart';
import '../../data/services/customer_api_service.dart';

/// Holds list, search, pagination, refresh, and offline-cache state for the
/// Customer Directory screen.
class CustomerListProvider extends ChangeNotifier {
  CustomerListProvider({
    required CustomerRepository repository,
    this.pageSize = CustomerApiService.defaultLimit,
    this.debounceDuration = const Duration(milliseconds: 350),
  }) : _repository = repository;

  final CustomerRepository _repository;
  final int pageSize;
  final Duration debounceDuration;

  final List<Customer> _customers = [];
  final Set<int> _seenIds = {};

  bool _isInitialLoading = false;
  bool _isLoadingMore = false;
  bool _isRefreshing = false;
  bool _isSearchPending = false;
  bool _isOfflineCache = false;
  bool _hasCompletedInitialLoad = false;
  bool _disposed = false;
  bool _endReachedByEmptyPage = false;

  int _total = 0;
  int _nextSkip = 0;
  int _requestVersion = 0;

  String _activeQuery = '';
  String? _errorMessage;
  ApiErrorType? _errorType;
  String? _paginationErrorMessage;
  DateTime? _cachedAt;

  Timer? _debounceTimer;

  /// Read-only list of loaded customers in display order (no duplicate IDs).
  List<Customer> get customers => List.unmodifiable(_customers);

  bool get isInitialLoading => _isInitialLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isRefreshing => _isRefreshing;
  bool get isSearchPending => _isSearchPending;
  bool get isOfflineCache => _isOfflineCache;
  bool get hasCompletedInitialLoad => _hasCompletedInitialLoad;

  int get total => _total;
  int get nextSkip => _nextSkip;
  String get activeQuery => _activeQuery;
  bool get isSearching => _activeQuery.isNotEmpty;

  String? get errorMessage => _errorMessage;
  ApiErrorType? get errorType => _errorType;
  String? get paginationErrorMessage => _paginationErrorMessage;
  DateTime? get cachedAt => _cachedAt;

  bool get hasMore {
    if (_isOfflineCache || _endReachedByEmptyPage) return false;
    return _customers.length < _total && _nextSkip < _total;
  }

  /// Current 1-based page number based on loaded records and [pageSize].
  int get currentPage {
    if (_customers.isEmpty) return 0;
    return ((_customers.length - 1) ~/ pageSize) + 1;
  }

  /// Total number of pages reported by the API [total] and [pageSize].
  int get totalPages {
    if (_total <= 0) return 0;
    return (_total / pageSize).ceil();
  }

  /// Number of records remaining on the server beyond what is loaded.
  int get remainingCount => (_total - _customers.length).clamp(0, _total);

  /// Loads the first page of customers when the screen launches.
  Future<void> loadInitial() async {
    if (_isInitialLoading) return;
    await _loadFirstPage(query: _activeQuery, allowOfflineCache: true);
  }

  /// Retries the active query from scratch (used on error and offline states).
  ///
  /// Returns an error message only if existing cached customers were preserved.
  Future<String?> retry() async {
    _debounceTimer?.cancel();
    _isSearchPending = false;

    if (_isOfflineCache && _customers.isNotEmpty) {
      return refresh();
    }

    await _loadFirstPage(query: _activeQuery, allowOfflineCache: false);
    return null;
  }

  /// Called whenever the search input text changes.
  ///
  /// Trims whitespace, debounces requests by [debounceDuration], and avoids
  /// repeating an identical query.
  void onSearchChanged(String rawQuery) {
    final trimmed = rawQuery.trim();
    _debounceTimer?.cancel();

    // Avoid firing duplicate API requests for the exact same active query.
    if (trimmed == _activeQuery &&
        _hasCompletedInitialLoad &&
        !_isOfflineCache) {
      if (_isSearchPending) {
        _isSearchPending = false;
        _safeNotify();
      }
      return;
    }

    _isSearchPending = true;
    _safeNotify();

    _debounceTimer = Timer(debounceDuration, () {
      _isSearchPending = false;
      _activeQuery = trimmed;
      _loadFirstPage(query: trimmed, allowOfflineCache: false);
    });
  }

  /// Immediately clears the active search query and restores the default list.
  Future<void> clearSearch() async {
    _debounceTimer?.cancel();
    _isSearchPending = false;

    if (_activeQuery.isEmpty && _hasCompletedInitialLoad && !_isOfflineCache) {
      _safeNotify();
      return;
    }

    _activeQuery = '';
    await _loadFirstPage(query: '', allowOfflineCache: true);
  }

  /// Reloads page 0 for the active query while keeping existing rows visible.
  ///
  /// Returns a user-friendly error message if refresh fails so the UI can show
  /// a Snackbar without wiping the loaded list.
  Future<String?> refresh() async {
    _debounceTimer?.cancel();
    _isSearchPending = false;

    final requestId = ++_requestVersion;
    final query = _activeQuery;

    _isRefreshing = true;
    _isLoadingMore = false;
    _paginationErrorMessage = null;
    _safeNotify();

    try {
      final page = await _repository.getCustomers(
        skip: 0,
        limit: pageSize,
        query: query,
      );

      // Ignore this response if a newer search/refresh started meanwhile.
      if (requestId != _requestVersion || _disposed) return null;

      _replaceWithFirstPage(page);
      _errorMessage = null;
      _errorType = null;
      _isOfflineCache = false;
      _cachedAt = null;
      _hasCompletedInitialLoad = true;
      return null;
    } on ApiException catch (e) {
      if (requestId != _requestVersion || _disposed) return null;
      if (_customers.isEmpty) {
        _errorMessage = e.message;
        _errorType = e.type;
      }
      return e.message;
    } catch (_) {
      if (requestId != _requestVersion || _disposed) return null;
      final fallback = ApiException.unknown();
      if (_customers.isEmpty) {
        _errorMessage = fallback.message;
        _errorType = fallback.type;
      }
      return fallback.message;
    } finally {
      if (requestId == _requestVersion && !_disposed) {
        _isRefreshing = false;
        _safeNotify();
      }
    }
  }

  /// Loads the next page when the user scrolls near the bottom of the list.
  Future<void> loadMore() async {
    if (_isInitialLoading ||
        _isLoadingMore ||
        _isRefreshing ||
        _paginationErrorMessage != null ||
        !hasMore) {
      return;
    }

    await _fetchNextPage();
  }

  /// Retries the failed pagination request using the same `skip` offset.
  Future<void> retryLoadMore() async {
    if (_isInitialLoading || _isLoadingMore || _isRefreshing || !hasMore) {
      return;
    }
    _paginationErrorMessage = null;
    _safeNotify();
    await _fetchNextPage();
  }

  Future<void> _loadFirstPage({
    required String query,
    required bool allowOfflineCache,
  }) async {
    // Incrementing the token invalidates any older in-flight HTTP response.
    final requestId = ++_requestVersion;

    _isInitialLoading = true;
    _isLoadingMore = false;
    _isRefreshing = false;
    _errorMessage = null;
    _errorType = null;
    _paginationErrorMessage = null;
    _isOfflineCache = false;
    _cachedAt = null;
    _endReachedByEmptyPage = false;
    _customers.clear();
    _seenIds.clear();
    _total = 0;
    _nextSkip = 0;
    _safeNotify();

    try {
      final page = await _repository.getCustomers(
        skip: 0,
        limit: pageSize,
        query: query,
      );

      if (requestId != _requestVersion || _disposed) return;

      _replaceWithFirstPage(page);
      _hasCompletedInitialLoad = true;
    } on ApiException catch (e) {
      if (requestId != _requestVersion || _disposed) return;

      if (allowOfflineCache && query.isEmpty && e.isNetworkError) {
        final cached = await _repository.getCachedCustomers();
        if (requestId != _requestVersion || _disposed) return;

        if (cached != null && cached.page.customers.isNotEmpty) {
          _replaceWithFirstPage(cached.page);
          _isOfflineCache = true;
          _cachedAt = cached.savedAt;
          _hasCompletedInitialLoad = true;
          return;
        }
      }

      _errorMessage = e.message;
      _errorType = e.type;
    } catch (_) {
      if (requestId != _requestVersion || _disposed) return;
      final fallback = ApiException.unknown();
      _errorMessage = fallback.message;
      _errorType = fallback.type;
    } finally {
      if (requestId == _requestVersion && !_disposed) {
        _isInitialLoading = false;
        _safeNotify();
      }
    }
  }

  Future<void> _fetchNextPage() async {
    final requestId = _requestVersion;
    final requestedSkip = _nextSkip;
    final query = _activeQuery;

    _isLoadingMore = true;
    _safeNotify();

    try {
      final page = await _repository.getCustomers(
        skip: requestedSkip,
        limit: pageSize,
        query: query,
      );

      // Drop the response if a new search or refresh began while waiting.
      if (requestId != _requestVersion || _disposed) return;

      _appendUniqueCustomers(page.customers);
      _total = page.total;
      _nextSkip = page.skip + page.customers.length;
      if (page.customers.isEmpty) {
        _endReachedByEmptyPage = true;
      }
      _paginationErrorMessage = null;
    } on ApiException catch (e) {
      if (requestId != _requestVersion || _disposed) return;
      _paginationErrorMessage = e.message;
    } catch (_) {
      if (requestId != _requestVersion || _disposed) return;
      _paginationErrorMessage = ApiException.unknown().message;
    } finally {
      if (requestId == _requestVersion && !_disposed) {
        _isLoadingMore = false;
        _safeNotify();
      }
    }
  }

  void _replaceWithFirstPage(CustomerPage page) {
    _customers.clear();
    _seenIds.clear();
    _appendUniqueCustomers(page.customers);
    _total = page.total;
    _nextSkip = page.skip + page.customers.length;
    _endReachedByEmptyPage = page.customers.isEmpty;
  }

  void _appendUniqueCustomers(List<Customer> incoming) {
    for (final customer in incoming) {
      if (_seenIds.add(customer.id)) {
        _customers.add(customer);
      }
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _debounceTimer?.cancel();
    super.dispose();
  }
}
