class UserModel {
  final String id;
  final String email;
  final String password;
  final String role;
  final bool isActive;
  final bool firstLogin;
  final String shopName;
  final String address;
  final String profilePhoto;

  const UserModel({
    required this.id,
    required this.email,
    required this.password,
    required this.role,
    required this.isActive,
    required this.firstLogin,
    required this.shopName,
    required this.address,
    required this.profilePhoto,
  });

  UserModel copyWith({
    String? id,
    String? email,
    String? password,
    String? role,
    bool? isActive,
    bool? firstLogin,
    String? shopName,
    String? address,
    String? profilePhoto,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      password: password ?? this.password,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      firstLogin: firstLogin ?? this.firstLogin,
      shopName: shopName ?? this.shopName,
      address: address ?? this.address,
      profilePhoto: profilePhoto ?? this.profilePhoto,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'password': password,
      'role': role,
      'isActive': isActive,
      'firstLogin': firstLogin,
      'shopName': shopName,
      'address': address,
      'profilePhoto': profilePhoto,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      email: map['email'] ?? '',
      password: map['password'] ?? '',
      role: map['role'] ?? '',
      isActive: map['isActive'] ?? false,
      firstLogin: map['firstLogin'] ?? true,
      shopName: map['shopName'] ?? '',
      address: map['address'] ?? '',
      profilePhoto: map['profilePhoto'] ?? '',
    );
  }
}
