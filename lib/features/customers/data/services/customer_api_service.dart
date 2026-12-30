import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../../core/network/api_exception.dart';
import '../models/customer.dart';
import '../models/customer_page.dart';

/// Handles all HTTP requests to the DummyJSON Users API.
class CustomerApiService {
  CustomerApiService({
    http.Client? client,
    this.timeout = const Duration(seconds: 12),
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null;

  static const String baseHost = 'dummyjson.com';
  static const int defaultLimit = 20;

  final http.Client _client;
  final Duration timeout;
  final bool _ownsClient;

  /// Fetches a page of customers from `/users` or `/users/search`.
  Future<CustomerPage> fetchCustomers({
    required int skip,
    int limit = defaultLimit,
    String query = '',
  }) async {
    final trimmedQuery = query.trim();
    final isSearching = trimmedQuery.isNotEmpty;

    final queryParams = <String, String>{
      'limit': '$limit',
      'skip': '$skip',
      if (isSearching) 'q': trimmedQuery,
    };

    final uri = Uri.https(
      baseHost,
      isSearching ? '/users/search' : '/users',
      queryParams,
    );

    final json = await _getJsonObject(uri);
    try {
      return CustomerPage.fromJson(json);
    } on FormatException {
      throw ApiException.invalidResponse();
    }
  }

  /// Fetches the latest full details for a single customer via `/users/{id}`.
  Future<Customer> fetchCustomerById(int id) async {
    final uri = Uri.https(baseHost, '/users/$id');
    final json = await _getJsonObject(uri);
    try {
      return Customer.fromJson(json);
    } on FormatException {
      throw ApiException.invalidResponse();
    }
  }

  Future<Map<String, dynamic>> _getJsonObject(Uri uri) async {
    http.Response response;
    try {
      response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(timeout);
    } on TimeoutException {
      throw ApiException.timeout();
    } on SocketException {
      throw ApiException.noInternet();
    } on http.ClientException {
      throw ApiException.noInternet();
    } catch (_) {
      throw ApiException.unknown();
    }

    if (response.statusCode == 404) {
      throw ApiException.notFound();
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException.server(statusCode: response.statusCode);
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw ApiException.invalidResponse();
      }
      return decoded;
    } on FormatException {
      throw ApiException.invalidResponse();
    }
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
