import 'dart:convert';

class User {
  final String id;
  final String username;
  final String name;
  final String email;
  final String role;

  User({
    required this.id,
    required this.username,
    required this.name,
    required this.email,
    required this.role,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id']?.toString() ?? '',
      username: json['username'] as String? ?? 'Pengguna Tidak Dikenal',
      name: json['nama_lengkap'] as String? ?? 'Guest',
      email: json['email'] as String? ?? 'email@unknown.com',
      role: json['role'] as String? ?? 'user',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'nama_lengkap': name,
      'email': email,
      'role': role,
    };
  }
}
