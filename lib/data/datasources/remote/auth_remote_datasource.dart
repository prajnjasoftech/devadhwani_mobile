import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/auth_response_model.dart';
import '../../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<Either<Failure, AuthResponseModel>> login({
    required String phone,
    required String password,
  });

  Future<Either<Failure, void>> logout();

  Future<Either<Failure, UserModel>> getCurrentUser();

  Future<Either<Failure, UserModel>> resetPassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  });
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClient _apiClient;

  AuthRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<Either<Failure, AuthResponseModel>> login({
    required String phone,
    required String password,
  }) async {
    return _apiClient.post(
      path: ApiConfig.login,
      data: {
        'contact_number': phone,
        'password': password,
      },
      fromJson: (json) {
        final data = (json as Map<String, dynamic>)['data'] as Map<String, dynamic>;
        return AuthResponseModel.fromJson(data);
      },
    );
  }

  @override
  Future<Either<Failure, void>> logout() async {
    return _apiClient.post(
      path: ApiConfig.logout,
      fromJson: (_) {},
    );
  }

  @override
  Future<Either<Failure, UserModel>> getCurrentUser() async {
    return _apiClient.get(
      path: ApiConfig.me,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        // Handle both direct user object and wrapped in 'data' key
        final userData = data['data'] ?? data;
        return UserModel.fromJson(userData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, UserModel>> resetPassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    return _apiClient.post(
      path: ApiConfig.resetPassword,
      data: {
        'current_password': currentPassword,
        'password': newPassword,
        'password_confirmation': confirmPassword,
      },
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final userData = data['user'] ?? data['data'] ?? data;
        return UserModel.fromJson(userData as Map<String, dynamic>);
      },
    );
  }
}
