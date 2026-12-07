import 'package:equatable/equatable.dart';

import 'user_model.dart';

class AuthResponseModel extends Equatable {
  final String token;
  final UserModel user;

  const AuthResponseModel({
    required this.token,
    required this.user,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    // Inject permissions into user data since API returns them at data level
    final userData = Map<String, dynamic>.from(json['user'] as Map<String, dynamic>);
    if (json['permissions'] != null && userData['permissions'] == null) {
      userData['permissions'] = json['permissions'];
    }

    return AuthResponseModel(
      token: json['token'] as String,
      user: UserModel.fromJson(userData),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'user': user.toJson(),
    };
  }

  @override
  List<Object?> get props => [token, user];
}
