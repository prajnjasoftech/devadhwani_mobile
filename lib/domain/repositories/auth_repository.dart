import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/auth_response_model.dart';
import '../../data/models/user_model.dart';

abstract class AuthRepository {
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

  Future<bool> isAuthenticated();

  Future<UserModel?> getCachedUser();
}
