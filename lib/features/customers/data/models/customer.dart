/// Physical mailing address for a customer.
class CustomerAddress {
  const CustomerAddress({
    this.address,
    this.city,
    this.state,
    this.postalCode,
    this.country,
  });

  final String? address;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? country;

  factory CustomerAddress.fromJson(Map<String, dynamic> json) {
    return CustomerAddress(
      address: _readString(json['address']),
      city: _readString(json['city']),
      state: _readString(json['state']),
      postalCode: _readString(json['postalCode']),
      country: _readString(json['country']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'address': address,
      'city': city,
      'state': state,
      'postalCode': postalCode,
      'country': country,
    };
  }

  /// Combines available address parts into a readable multi-part string.
  String? get formatted {
    final cityLine = [
      city,
      state,
      postalCode,
    ].where((part) => part != null && part.isNotEmpty).join(', ');

    final parts = [
      address,
      cityLine.isEmpty ? null : cityLine,
      country,
    ].where((part) => part != null && part.isNotEmpty).toList();

    if (parts.isEmpty) return null;
    return parts.join('\n');
  }
}

/// Employment information mapped from DummyJSON's `company` object.
class CustomerCompany {
  const CustomerCompany({this.name, this.title});

  final String? name;
  final String? title;

  factory CustomerCompany.fromJson(Map<String, dynamic> json) {
    return CustomerCompany(
      name: _readString(json['name']),
      title: _readString(json['title']),
    );
  }

  Map<String, dynamic> toJson() {
    return {'name': name, 'title': title};
  }
}

/// Typed domain model containing only the customer fields used by the app.
class Customer {
  const Customer({
    required this.id,
    this.firstName,
    this.lastName,
    this.email,
    this.image,
    this.phone,
    this.address,
    this.company,
  });

  final int id;
  final String? firstName;
  final String? lastName;
  final String? email;
  final String? image;
  final String? phone;
  final CustomerAddress? address;
  final CustomerCompany? company;

  factory Customer.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is int
        ? rawId
        : (rawId is num
              ? rawId.toInt()
              : int.tryParse(rawId?.toString() ?? ''));

    if (parsedId == null) {
      throw const FormatException('Customer JSON is missing a valid id.');
    }

    final addressJson = json['address'];
    final companyJson = json['company'];

    return Customer(
      id: parsedId,
      firstName: _readString(json['firstName']),
      lastName: _readString(json['lastName']),
      email: _readString(json['email']),
      image: _readString(json['image']),
      phone: _readString(json['phone']),
      address: addressJson is Map<String, dynamic>
          ? CustomerAddress.fromJson(addressJson)
          : null,
      company: companyJson is Map<String, dynamic>
          ? CustomerCompany.fromJson(companyJson)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'image': image,
      'phone': phone,
      'address': address?.toJson(),
      'company': company?.toJson(),
    };
  }

  String get fullName {
    final parts = [
      firstName,
      lastName,
    ].where((part) => part != null && part.isNotEmpty).toList();
    if (parts.isEmpty) return 'Customer #$id';
    return parts.join(' ');
  }

  /// Two-letter initials used as a fallback when no avatar image is available.
  String get initials {
    final first = firstName?.isNotEmpty == true ? firstName![0] : '';
    final last = lastName?.isNotEmpty == true ? lastName![0] : '';
    final combined = '$first$last'.toUpperCase();
    if (combined.isNotEmpty) return combined;
    if (email?.isNotEmpty == true) return email![0].toUpperCase();
    return '?';
  }

  String get displayEmail => email ?? 'No email provided';
  String get displayCompany => company?.name ?? 'Independent';
  String? get jobTitle => company?.title;
  bool get hasImage => image != null && image!.isNotEmpty;
}

String? _readString(Object? value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
