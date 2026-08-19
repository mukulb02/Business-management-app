class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String? photoUrl;
  final bool isAdmin;
  final List<Address> addresses;
  final DateTime createdAt;

  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.phone = '',
    this.photoUrl,
    this.isAdmin = false,
    this.addresses = const [],
    required this.createdAt,
  });

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      photoUrl: map['photoUrl'],
      isAdmin: map['isAdmin'] ?? false,
      addresses: (map['addresses'] as List<dynamic>? ?? [])
          .map((a) => Address.fromMap(Map<String, dynamic>.from(a)))
          .toList(),
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'photoUrl': photoUrl,
      'isAdmin': isAdmin,
      'addresses': addresses.map((a) => a.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  AppUser copyWith({
    String? name,
    String? phone,
    String? photoUrl,
    List<Address>? addresses,
  }) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      isAdmin: isAdmin,
      addresses: addresses ?? this.addresses,
      createdAt: createdAt,
    );
  }
}

class Address {
  final String label; // Home, Work, etc.
  final String line1;
  final String line2;
  final String city;
  final String state;
  final String pincode;

  Address({
    required this.label,
    required this.line1,
    this.line2 = '',
    required this.city,
    required this.state,
    required this.pincode,
  });

  factory Address.fromMap(Map<String, dynamic> map) {
    return Address(
      label: map['label'] ?? '',
      line1: map['line1'] ?? '',
      line2: map['line2'] ?? '',
      city: map['city'] ?? '',
      state: map['state'] ?? '',
      pincode: map['pincode'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'label': label,
      'line1': line1,
      'line2': line2,
      'city': city,
      'state': state,
      'pincode': pincode,
    };
  }

  String get formatted => '$line1${line2.isNotEmpty ? ', $line2' : ''}, $city, $state - $pincode';
}
