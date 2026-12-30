import 'package:flutter/foundation.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/models/customer.dart';
import '../../data/repositories/customer_repository.dart';

/// Holds loading, data, and error state for a single customer detail view.
class CustomerDetailProvider extends ChangeNotifier {
  CustomerDetailProvider({
    required CustomerRepository repository,
    required this.customerId,
  }) : _repository = repository;

  final CustomerRepository _repository;
  final int customerId;

  Customer? _customer;
  bool _isLoading = false;
  bool _disposed = false;
  String? _errorMessage;
  ApiErrorType? _errorType;

  Customer? get customer => _customer;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  ApiErrorType? get errorType => _errorType;

  /// Fetches the latest details from `/users/{id}`.
  Future<void> loadCustomer() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    _errorType = null;
    _safeNotify();

    try {
      final fetched = await _repository.getCustomerById(customerId);
      if (_disposed) return;
      _customer = fetched;
    } on ApiException catch (e) {
      if (_disposed) return;
      _errorMessage = e.message;
      _errorType = e.type;
    } catch (_) {
      if (_disposed) return;
      final fallback = ApiException.unknown();
      _errorMessage = fallback.message;
      _errorType = fallback.type;
    } finally {
      if (!_disposed) {
        _isLoading = false;
        _safeNotify();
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
    super.dispose();
  }
}
