import '../models/customer.dart';
import '../models/customer_page.dart';
import '../services/customer_api_service.dart';
import '../services/customer_cache_service.dart';

/// Abstract contract for retrieving customer data.
///
/// Depending on this interface allows tests to inject fake repositories
/// without hitting the network or device storage.
abstract class CustomerRepository {
  Future<CustomerPage> getCustomers({
    required int skip,
    int limit = CustomerApiService.defaultLimit,
    String query = '',
  });

  Future<Customer> getCustomerById(int id);

  Future<CachedCustomerPage?> getCachedCustomers() async => null;
}

/// Default repository backed by DummyJSON and an optional local cache.
class ApiCustomerRepository extends CustomerRepository {
  ApiCustomerRepository({
    required CustomerApiService apiService,
    CustomerCacheService? cacheService,
  }) : _apiService = apiService,
       _cacheService = cacheService;

  final CustomerApiService _apiService;
  final CustomerCacheService? _cacheService;

  @override
  Future<CustomerPage> getCustomers({
    required int skip,
    int limit = CustomerApiService.defaultLimit,
    String query = '',
  }) async {
    final trimmedQuery = query.trim();
    final page = await _apiService.fetchCustomers(
      skip: skip,
      limit: limit,
      query: trimmedQuery,
    );

    // Cache only the fresh first page of the unfiltered directory.
    if (trimmedQuery.isEmpty && skip == 0 && _cacheService != null) {
      await _cacheService.saveFirstPage(page);
    }

    return page;
  }

  @override
  Future<Customer> getCustomerById(int id) {
    return _apiService.fetchCustomerById(id);
  }

  @override
  Future<CachedCustomerPage?> getCachedCustomers() async {
    return _cacheService?.readFirstPage();
  }
}
