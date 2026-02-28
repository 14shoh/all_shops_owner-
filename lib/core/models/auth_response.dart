import 'user_model.dart';

class AuthResponse {
  final String accessToken;
  final UserModel user;
  
  AuthResponse({
    required this.accessToken,
    required this.user,
  });
  
  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    try {
      final token = json['access_token'] ?? json['accessToken'];
      if (token == null) {
        throw Exception('Токен не найден в ответе');
      }
      
      if (json['user'] == null) {
        throw Exception('Данные пользователя не найдены в ответе');
      }
      
      return AuthResponse(
        accessToken: token.toString(),
        user: UserModel.fromJson(json['user']),
      );
    } catch (e) {
      rethrow;
    }
  }
}
