import 'package:customer_directory/app.dart';
import 'package:customer_directory/core/network/api_exception.dart';
import 'package:customer_directory/features/customers/data/models/customer.dart';
import 'package:customer_directory/features/customers/data/models/customer_page.dart';
import 'package:customer_directory/features/customers/data/repositories/customer_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _WidgetFakeRepository extends CustomerRepository {
  _WidgetFakeRepository({required this.listHandler, this.detailHandler});

  final Future<CustomerPage> Function(int skip, int limit, String query)
  listHandler;
  final Future<Customer> Function(int id)? detailHandler;

  @override
  Future<CustomerPage> getCustomers({
    required int skip,
    int limit = 20,
    String query = '',
  }) => listHandler(skip, limit, query);

  @override
  Future<Customer> getCustomerById(int id) async {
    if (detailHandler != null) return detailHandler!(id);
    return _sampleCustomer;
  }
}

const _sampleCustomer = Customer(
  id: 1,
  firstName: 'Emily',
  lastName: 'Johnson',
  email: 'emily.johnson@example.com',
  phone: '+1 555-0199',
  address: CustomerAddress(
    address: '626 Main Street',
    city: 'Phoenix',
    state: 'Arizona',
    postalCode: '85001',
    country: 'United States',
  ),
  company: CustomerCompany(
    name: 'Dooley, Kozey and Cronin',
    title: 'Sales Manager',
  ),
);

void main() {
  testWidgets(
    'renders customer name, email, and company with initials avatar',
    (tester) async {
      final repo = _WidgetFakeRepository(
        listHandler: (skip, limit, query) async {
          return const CustomerPage(
            customers: [_sampleCustomer],
            total: 1,
            skip: 0,
            limit: 20,
          );
        },
      );

      await tester.pumpWidget(CustomerDirectoryApp(repository: repo));
      await tester.pumpAndSettle();

      expect(find.text('Customer Directory'), findsOneWidget);
      expect(find.text('Emily Johnson'), findsOneWidget);
      expect(find.text('emily.johnson@example.com'), findsOneWidget);
      expect(find.text('Dooley, Kozey and Cronin'), findsOneWidget);
      expect(find.text('EJ'), findsOneWidget);
    },
  );

  testWidgets('shows error state and Retry button, then recovers on Retry', (
    tester,
  ) async {
    var shouldFail = true;
    final repo = _WidgetFakeRepository(
      listHandler: (skip, limit, query) async {
        if (shouldFail) {
          throw ApiException.noInternet();
        }
        return const CustomerPage(
          customers: [_sampleCustomer],
          total: 1,
          skip: 0,
          limit: 20,
        );
      },
    );

    await tester.pumpWidget(CustomerDirectoryApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.text('No internet connection'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Emily Johnson'), findsOneWidget);
    expect(find.text('emily.johnson@example.com'), findsOneWidget);
    expect(find.text('Dooley, Kozey and Cronin'), findsOneWidget);
  });

  testWidgets('tapping customer opens detail screen with fresh API details', (
    tester,
  ) async {
    final repo = _WidgetFakeRepository(
      listHandler: (skip, limit, query) async {
        return const CustomerPage(
          customers: [_sampleCustomer],
          total: 1,
          skip: 0,
          limit: 20,
        );
      },
      detailHandler: (id) async {
        return const Customer(
          id: 1,
          firstName: 'Emily',
          lastName: 'Johnson',
          email: 'emily.updated@example.com',
          phone: '+1 555-0199',
          address: CustomerAddress(
            address: '626 Main Street',
            city: 'Phoenix',
            state: 'Arizona',
            postalCode: '85001',
            country: 'United States',
          ),
          company: CustomerCompany(
            name: 'Dooley, Kozey and Cronin',
            title: 'VP of Sales',
          ),
        );
      },
    );

    await tester.pumpWidget(CustomerDirectoryApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Emily Johnson'));
    await tester.pumpAndSettle();

    expect(find.text('Customer Profile'), findsOneWidget);
    expect(find.text('emily.updated@example.com'), findsOneWidget);
    expect(find.text('VP of Sales'), findsWidgets);
    expect(find.text('+1 555-0199'), findsOneWidget);
    expect(find.textContaining('626 Main Street'), findsOneWidget);
  });

  testWidgets(
    'empty search shows No customers found and Clear search restores list',
    (tester) async {
      final repo = _WidgetFakeRepository(
        listHandler: (skip, limit, query) async {
          if (query == 'zzzz') {
            return const CustomerPage(
              customers: [],
              total: 0,
              skip: 0,
              limit: 20,
            );
          }
          return const CustomerPage(
            customers: [_sampleCustomer],
            total: 1,
            skip: 0,
            limit: 20,
          );
        },
      );

      await tester.pumpWidget(CustomerDirectoryApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.text('No customers found'), findsOneWidget);
      expect(find.text('Clear search'), findsOneWidget);

      await tester.tap(find.text('Clear search'));
      await tester.pumpAndSettle();

      expect(find.text('Emily Johnson'), findsOneWidget);
    },
  );

  testWidgets('dark mode toggle button switches between light and dark theme', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repo = _WidgetFakeRepository(
      listHandler: (skip, limit, query) async {
        return const CustomerPage(
          customers: [_sampleCustomer],
          total: 1,
          skip: 0,
          limit: 20,
        );
      },
    );

    await tester.pumpWidget(CustomerDirectoryApp(repository: repo));
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );

    await tester.tap(find.byTooltip('Switch to dark mode'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );

    await tester.tap(find.byTooltip('Switch to light mode'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
  });

  testWidgets('displays page indicator and Load more button for pagination', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final repo = _WidgetFakeRepository(
      listHandler: (skip, limit, query) async {
        if (skip == 0) {
          return const CustomerPage(
            customers: [_sampleCustomer],
            total: 21,
            skip: 0,
            limit: 20,
          );
        }
        return const CustomerPage(
          customers: [
            Customer(
              id: 2,
              firstName: 'Michael',
              lastName: 'Williams',
              email: 'michael@example.com',
              company: CustomerCompany(name: 'Spinka Inc'),
            ),
          ],
          total: 21,
          skip: 1,
          limit: 20,
        );
      },
    );

    await tester.pumpWidget(CustomerDirectoryApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.text('Page 1 / 2'), findsOneWidget);
    expect(find.text('Load more (20)'), findsOneWidget);

    await tester.tap(find.text('Load more (20)'));
    await tester.pumpAndSettle();

    expect(find.text('Michael Williams'), findsOneWidget);
  });
}
