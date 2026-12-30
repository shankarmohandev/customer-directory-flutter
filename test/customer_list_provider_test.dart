import 'dart:async';

import 'package:customer_directory/core/network/api_exception.dart';
import 'package:customer_directory/features/customers/data/models/customer.dart';
import 'package:customer_directory/features/customers/data/models/customer_page.dart';
import 'package:customer_directory/features/customers/data/repositories/customer_repository.dart';
import 'package:customer_directory/features/customers/data/services/customer_cache_service.dart';
import 'package:customer_directory/features/customers/presentation/providers/customer_list_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordedCall {
  _RecordedCall({required this.skip, required this.limit, required this.query});

  final int skip;
  final int limit;
  final String query;
}

class _FakeCustomerRepository extends CustomerRepository {
  _FakeCustomerRepository({required this.handler, this.cached});

  final Future<CustomerPage> Function(int skip, int limit, String query)
  handler;
  CachedCustomerPage? cached;
  final List<_RecordedCall> calls = [];

  @override
  Future<CustomerPage> getCustomers({
    required int skip,
    int limit = 20,
    String query = '',
  }) {
    calls.add(_RecordedCall(skip: skip, limit: limit, query: query));
    return handler(skip, limit, query);
  }

  @override
  Future<Customer> getCustomerById(int id) async {
    return _customer(id);
  }

  @override
  Future<CachedCustomerPage?> getCachedCustomers() async => cached;
}

Customer _customer(int id, {String? firstName, String? lastName}) {
  return Customer(
    id: id,
    firstName: firstName ?? 'Customer',
    lastName: lastName ?? '$id',
    email: 'customer$id@example.com',
    company: CustomerCompany(name: 'Acme $id', title: 'Engineer'),
  );
}

CustomerPage _page({
  required List<Customer> customers,
  required int total,
  required int skip,
  int limit = 20,
}) {
  return CustomerPage(
    customers: customers,
    total: total,
    skip: skip,
    limit: limit,
  );
}

void main() {
  group('CustomerListProvider', () {
    test('initial load requests offset 0 and limit 20', () async {
      final repo = _FakeCustomerRepository(
        handler: (skip, limit, query) async {
          return _page(
            customers: [_customer(1), _customer(2)],
            total: 40,
            skip: skip,
            limit: limit,
          );
        },
      );

      final provider = CustomerListProvider(repository: repo);
      addTearDown(provider.dispose);

      await provider.loadInitial();

      expect(repo.calls.length, 1);
      expect(repo.calls.first.skip, 0);
      expect(repo.calls.first.limit, 20);
      expect(repo.calls.first.query, '');
      expect(provider.customers.length, 2);
      expect(provider.total, 40);
      expect(provider.hasMore, isTrue);
      expect(provider.errorMessage, isNull);
    });

    test(
      'pagination appends data without duplicate IDs and avoids overlap',
      () async {
        final pageTwoCompleter = Completer<CustomerPage>();

        final repo = _FakeCustomerRepository(
          handler: (skip, limit, query) {
            if (skip == 0) {
              return Future.value(
                _page(
                  customers: [_customer(1), _customer(2)],
                  total: 3,
                  skip: 0,
                ),
              );
            }
            return pageTwoCompleter.future;
          },
        );

        final provider = CustomerListProvider(repository: repo);
        addTearDown(provider.dispose);

        await provider.loadInitial();

        // Trigger two overlapping loadMore calls while page 2 is still running.
        final firstLoadMore = provider.loadMore();
        final secondLoadMore = provider.loadMore();

        expect(repo.calls.length, 2);
        expect(repo.calls[1].skip, 2);

        // Return duplicate ID 2 alongside new ID 3.
        pageTwoCompleter.complete(
          _page(customers: [_customer(2), _customer(3)], total: 3, skip: 2),
        );

        await Future.wait([firstLoadMore, secondLoadMore]);

        expect(provider.customers.map((c) => c.id).toList(), [1, 2, 3]);
        expect(provider.hasMore, isFalse);
      },
    );

    test(
      'pagination failure preserves loaded rows and retries the same offset',
      () async {
        var failSecondPage = true;
        final repo = _FakeCustomerRepository(
          handler: (skip, limit, query) async {
            if (skip == 0) {
              return _page(
                customers: [_customer(1), _customer(2)],
                total: 4,
                skip: 0,
              );
            }
            if (failSecondPage) {
              throw ApiException.noInternet();
            }
            return _page(
              customers: [_customer(3), _customer(4)],
              total: 4,
              skip: skip,
            );
          },
        );

        final provider = CustomerListProvider(repository: repo);
        addTearDown(provider.dispose);

        await provider.loadInitial();
        await provider.loadMore();

        expect(provider.customers.map((c) => c.id).toList(), [1, 2]);
        expect(provider.paginationErrorMessage, isNotNull);
        expect(provider.nextSkip, 2);

        // Retrying should request skip 2 again and append the missing rows.
        failSecondPage = false;
        await provider.retryLoadMore();

        expect(repo.calls.last.skip, 2);
        expect(provider.paginationErrorMessage, isNull);
        expect(provider.customers.map((c) => c.id).toList(), [1, 2, 3, 4]);
      },
    );

    test(
      'search trims input, debounces, resets offset, and ignores stale responses',
      () async {
        final olderSearchCompleter = Completer<CustomerPage>();
        final newerSearchCompleter = Completer<CustomerPage>();

        final repo = _FakeCustomerRepository(
          handler: (skip, limit, query) {
            if (query.isEmpty) {
              return Future.value(
                _page(customers: [_customer(1)], total: 100, skip: skip),
              );
            }
            if (query == 'jo') {
              return olderSearchCompleter.future;
            }
            if (query == 'john') {
              return newerSearchCompleter.future;
            }
            return Future.value(_page(customers: [], total: 0, skip: 0));
          },
        );

        final provider = CustomerListProvider(
          repository: repo,
          debounceDuration: const Duration(milliseconds: 30),
        );
        addTearDown(provider.dispose);

        await provider.loadInitial();

        // Start older search "jo" and let debounce fire.
        provider.onSearchChanged('  jo  ');
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(repo.calls.last.query, 'jo');
        expect(repo.calls.last.skip, 0);

        // Start newer search "john" before "jo" finishes.
        provider.onSearchChanged('john');
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(repo.calls.last.query, 'john');
        expect(repo.calls.last.skip, 0);

        // Identical trimmed query should not trigger another request.
        final callsBeforeDuplicate = repo.calls.length;
        provider.onSearchChanged('  john  ');
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(repo.calls.length, callsBeforeDuplicate);

        // Newer search resolves first.
        newerSearchCompleter.complete(
          _page(
            customers: [_customer(102, firstName: 'John', lastName: 'Doe')],
            total: 1,
            skip: 0,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(provider.customers.map((c) => c.id).toList(), [102]);

        // Obsolete response for "jo" arrives late and must be ignored.
        olderSearchCompleter.complete(
          _page(
            customers: [_customer(99, firstName: 'Joseph', lastName: 'Old')],
            total: 1,
            skip: 0,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(provider.customers.map((c) => c.id).toList(), [102]);
        expect(provider.activeQuery, 'john');
      },
    );

    test('API error exposes error state and retry recovers', () async {
      var shouldFail = true;
      final repo = _FakeCustomerRepository(
        handler: (skip, limit, query) async {
          if (shouldFail) {
            throw ApiException.server(statusCode: 500);
          }
          return _page(
            customers: [_customer(7, firstName: 'Priya', lastName: 'Nair')],
            total: 1,
            skip: 0,
          );
        },
      );

      final provider = CustomerListProvider(repository: repo);
      addTearDown(provider.dispose);

      await provider.loadInitial();

      expect(provider.customers, isEmpty);
      expect(provider.errorMessage, isNotNull);
      expect(provider.errorType, ApiErrorType.server);

      shouldFail = false;
      await provider.retry();

      expect(provider.errorMessage, isNull);
      expect(provider.customers.length, 1);
      expect(provider.customers.first.fullName, 'Priya Nair');
    });

    test(
      'shows cached unfiltered customers on network error and retry fetches fresh data',
      () async {
        var shouldFail = true;
        final cachedPage = _page(
          customers: [_customer(11, firstName: 'Cached', lastName: 'User')],
          total: 1,
          skip: 0,
        );
        final repo = _FakeCustomerRepository(
          cached: CachedCustomerPage(
            page: cachedPage,
            savedAt: DateTime.now().subtract(const Duration(minutes: 5)),
          ),
          handler: (skip, limit, query) async {
            if (shouldFail) {
              throw ApiException.noInternet();
            }
            return _page(
              customers: [_customer(12, firstName: 'Fresh', lastName: 'User')],
              total: 1,
              skip: 0,
            );
          },
        );

        final provider = CustomerListProvider(repository: repo);
        addTearDown(provider.dispose);

        await provider.loadInitial();

        expect(provider.isOfflineCache, isTrue);
        expect(provider.customers.first.fullName, 'Cached User');

        shouldFail = false;
        final error = await provider.retry();

        expect(error, isNull);
        expect(provider.isOfflineCache, isFalse);
        expect(provider.customers.first.fullName, 'Fresh User');
      },
    );
  });
}
