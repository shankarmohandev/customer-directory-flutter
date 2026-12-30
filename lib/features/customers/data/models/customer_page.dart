import 'customer.dart';

/// Represents a single paginated response from `/users` or `/users/search`.
class CustomerPage {
  const CustomerPage({
    required this.customers,
    required this.total,
    required this.skip,
    required this.limit,
  });

  final List<Customer> customers;
  final int total;
  final int skip;
  final int limit;

  factory CustomerPage.fromJson(Map<String, dynamic> json) {
    final rawUsers = json['users'];
    if (rawUsers is! List) {
      throw const FormatException('Response JSON is missing a users list.');
    }

    final customers = <Customer>[];
    for (final item in rawUsers) {
      if (item is Map<String, dynamic>) {
        customers.add(Customer.fromJson(item));
      } else {
        throw const FormatException('User entry is not a JSON object.');
      }
    }

    final total = _readInt(json['total']) ?? customers.length;
    final skip = _readInt(json['skip']) ?? 0;
    final limit = _readInt(json['limit']) ?? customers.length;

    return CustomerPage(
      customers: customers,
      total: total,
      skip: skip,
      limit: limit,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'users': customers.map((customer) => customer.toJson()).toList(),
      'total': total,
      'skip': skip,
      'limit': limit,
    };
  }
}

int? _readInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}
