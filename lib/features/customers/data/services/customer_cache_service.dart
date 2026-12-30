import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/customer_page.dart';

/// Snapshot of the last successfully fetched unfiltered customer list.
class CachedCustomerPage {
  const CachedCustomerPage({required this.page, required this.savedAt});

  final CustomerPage page;
  final DateTime savedAt;
}

/// Persists the last unfiltered first page of customers using SharedPreferences.
///
/// Storage errors are swallowed intentionally because caching is a graceful
/// offline enhancement and must never break primary API flows.
class CustomerCacheService {
  static const String _payloadKey = 'cached_unfiltered_customers_v1';
  static const String _savedAtKey = 'cached_unfiltered_customers_at_v1';

  Future<void> saveFirstPage(CustomerPage page) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_payloadKey, jsonEncode(page.toJson()));
      await prefs.setString(_savedAtKey, DateTime.now().toIso8601String());
    } catch (_) {
      // Ignore cache write errors so the app continues operating normally.
    }
  }

  Future<CachedCustomerPage?> readFirstPage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawJson = prefs.getString(_payloadKey);
      if (rawJson == null || rawJson.isEmpty) return null;

      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return null;

      final page = CustomerPage.fromJson(decoded);
      final rawDate = prefs.getString(_savedAtKey);
      final savedAt = DateTime.tryParse(rawDate ?? '') ?? DateTime.now();

      return CachedCustomerPage(page: page, savedAt: savedAt);
    } catch (_) {
      return null;
    }
  }
}
