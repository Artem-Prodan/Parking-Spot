class User {
  final String id;
  final String email;
  final String role;

  const User({required this.id, required this.email, required this.role});

  bool get isAdmin => role == 'ADMIN';

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
    );
  }
}
