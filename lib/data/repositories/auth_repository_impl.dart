import 'dart:convert';

import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../core/storage/secure_storage.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/remote/auth_remote_datasource.dart';
import '../models/auth_response_model.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final SecureStorageService _storage;

  AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required SecureStorageService storage,
  })  : _remoteDataSource = remoteDataSource,
        _storage = storage;

  @override
  Future<Either<Failure, AuthResponseModel>> login({
    required String phone,
    required String password,
  }) async {
    final result = await _remoteDataSource.login(
      phone: phone,
      password: password,
    );

    return result.fold(
      (failure) => Left(failure),
      (authResponse) async {
        // Save token and user data
        await _storage.saveToken(authResponse.token);
        await _storage.saveUserData(jsonEncode(authResponse.user.toJson()));
        return Right(authResponse);
      },
    );
  }

  @override
  Future<Either<Failure, void>> logout() async {
    // Try to logout on server, but clear local data regardless
    await _remoteDataSource.logout();
    await _storage.clearAll();
    return const Right(null);
  }

  @override
  Future<Either<Failure, UserModel>> getCurrentUser() async {
    final result = await _remoteDataSource.getCurrentUser();

    return result.fold(
      (failure) => Left(failure),
      (user) async {
        // Update cached user data
        await _storage.saveUserData(jsonEncode(user.toJson()));
        return Right(user);
      },
    );
  }

  @override
  Future<Either<Failure, UserModel>> resetPassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final result = await _remoteDataSource.resetPassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );

    return result.fold(
      (failure) => Left(failure),
      (user) async {
        // Update cached user data (must_reset_password should now be false)
        await _storage.saveUserData(jsonEncode(user.toJson()));
        return Right(user);
      },
    );
  }

  @override
  Future<bool> isAuthenticated() async {
    return await _storage.hasToken();
  }

  @override
  Future<UserModel?> getCachedUser() async {
    final userData = await _storage.getUserData();
    if (userData == null) return null;

    try {
      final json = jsonDecode(userData) as Map<String, dynamic>;
      return UserModel.fromJson(json);
    } catch (_) {
      return null;
    }
  }
}
