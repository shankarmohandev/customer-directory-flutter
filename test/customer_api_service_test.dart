import 'dart:convert';

import 'package:customer_directory/core/network/api_exception.dart';
import 'package:customer_directory/features/customers/data/services/customer_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('CustomerApiService', () {
    test(
      'builds paginated search URI and parses nullable fields safely',
      () async {
        Uri? capturedUri;
        final client = MockClient((request) async {
          capturedUri = request.url;
          return http.Response(
            jsonEncode({
              'users': [
                {
                  'id': 42,
                  'firstName': 'Aarav',
                  'lastName': null,
                  'email': '  ',
                  'address': {'city': 'Bengaluru', 'country': 'India'},
                  'company': {'name': 'Teammity'},
                },
              ],
              'total': 1,
              'skip': 20,
              'limit': 20,
            }),
            200,
          );
        });

        final service = CustomerApiService(client: client);
        final page = await service.fetchCustomers(skip: 20, query: ' aarav ');

        expect(capturedUri?.host, 'dummyjson.com');
        expect(capturedUri?.path, '/users/search');
        expect(capturedUri?.queryParameters, {
          'limit': '20',
          'skip': '20',
          'q': 'aarav',
        });
        expect(page.total, 1);
        expect(page.customers.first.fullName, 'Aarav');
        expect(page.customers.first.email, isNull);
        expect(page.customers.first.initials, 'A');
        expect(page.customers.first.address?.formatted, 'Bengaluru\nIndia');
        expect(page.customers.first.company?.title, isNull);
      },
    );

    test('maps non-200 response to ApiException.server', () async {
      final client = MockClient((_) async => http.Response('Error', 503));
      final service = CustomerApiService(client: client);

      expect(
        () => service.fetchCustomers(skip: 0),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.server,
          ),
        ),
      );
    });

    test('maps invalid JSON to ApiException.invalidResponse', () async {
      final client = MockClient((_) async => http.Response('{not-json', 200));
      final service = CustomerApiService(client: client);

      expect(
        () => service.fetchCustomerById(1),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.invalidResponse,
          ),
        ),
      );
    });
  });
}
