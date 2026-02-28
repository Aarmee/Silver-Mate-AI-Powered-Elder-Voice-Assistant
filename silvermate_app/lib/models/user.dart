class UserModel {
  final int id;
  final String email;
  final String name;
  final String token;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.token,
  });

  factory UserModel.fromJson(Map<String, dynamic> json, String token) {
    return UserModel(
      id: json['user_id'] ?? json['id'],
      email: json['email'] ?? '',
      name: json['user_name'] ?? json['name'] ?? '',
      token: token,
    );
  }
}