import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../config/api_config.dart';
import '../error/exceptions.dart';
import '../error/failures.dart';
import '../network/network_info.dart';
import 'api_interceptors.dart';

class ApiClient {
  final Dio _dio;
  final NetworkInfo _networkInfo;

  ApiClient({
    required NetworkInfo networkInfo,
    required AuthInterceptor authInterceptor,
    Dio? dio,
  }) : _networkInfo = networkInfo,
       _dio = dio ?? Dio() {
    _dio.options = BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    _dio.interceptors.addAll([
      authInterceptor,
      LoggingInterceptor(),
    ]);
  }

  Dio get dio => _dio;

  Future<Either<Failure, T>> request<T>({
    required String path,
    required String method,
    // A JSON map, or FormData for multipart uploads.
    Object? data,
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic json) fromJson,
  }) async {
    // Check network connectivity
    final isConnected = await _networkInfo.isConnected;
    print('DEBUG: Network connected: $isConnected');
    if (!isConnected) {
      print('DEBUG: Returning NetworkFailure');
      return const Left(NetworkFailure());
    }

    try {
      print('DEBUG: Making $method request to $path');
      print('DEBUG: Data: $data');
      final response = await _dio.request(
        path,
        data: data,
        queryParameters: queryParameters,
        options: Options(method: method),
      );
      print('DEBUG: Response status: ${response.statusCode}');
      print('DEBUG: Response data: ${response.data}');

      return Right(fromJson(response.data));
    } on DioException catch (e) {
      print('DEBUG: DioException: ${e.type} - ${e.message}');
      print('DEBUG: Response: ${e.response?.data}');
      return Left(_handleDioError(e));
    } catch (e) {
      print('DEBUG: Unknown error: $e');
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  Future<Either<Failure, T>> get<T>({
    required String path,
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic json) fromJson,
  }) async {
    return request(
      path: path,
      method: 'GET',
      queryParameters: queryParameters,
      fromJson: fromJson,
    );
  }

  Future<Either<Failure, T>> post<T>({
    required String path,
    Map<String, dynamic>? data,
    required T Function(dynamic json) fromJson,
  }) async {
    return request(
      path: path,
      method: 'POST',
      data: data,
      fromJson: fromJson,
    );
  }

  /// POST a multipart body (e.g. a form with an image). Dio sets the
  /// multipart Content-Type and boundary for FormData itself.
  Future<Either<Failure, T>> postMultipart<T>({
    required String path,
    required FormData data,
    required T Function(dynamic json) fromJson,
  }) async {
    return request(
      path: path,
      method: 'POST',
      data: data,
      fromJson: fromJson,
    );
  }

  Future<Either<Failure, T>> put<T>({
    required String path,
    Map<String, dynamic>? data,
    required T Function(dynamic json) fromJson,
  }) async {
    return request(
      path: path,
      method: 'PUT',
      data: data,
      fromJson: fromJson,
    );
  }

  Future<Either<Failure, T>> delete<T>({
    required String path,
    required T Function(dynamic json) fromJson,
  }) async {
    return request(
      path: path,
      method: 'DELETE',
      fromJson: fromJson,
    );
  }

  Failure _handleDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkFailure(
          message: 'Connection timed out. Please try again.',
        );

      case DioExceptionType.badResponse:
        return _handleBadResponse(error.response);

      case DioExceptionType.connectionError:
        return const NetworkFailure(
          message: 'Unable to connect to server. Please check your connection.',
        );

      case DioExceptionType.cancel:
        return const ServerFailure(message: 'Request was cancelled.');

      default:
        return UnknownFailure(
          message: error.message ?? 'An unexpected error occurred.',
        );
    }
  }

  Failure _handleBadResponse(Response? response) {
    if (response == null) {
      return const UnknownFailure();
    }

    final statusCode = response.statusCode ?? 500;
    final data = response.data;

    String message = 'An error occurred';
    if (data is Map<String, dynamic>) {
      message = data['message'] ?? message;
    }

    switch (statusCode) {
      case 400:
        return ServerFailure(message: message, code: statusCode);

      case 401:
        return UnauthorizedFailure(message: message);

      case 403:
        return ForbiddenFailure(message: message);

      case 404:
        return NotFoundFailure(message: message);

      case 422:
        Map<String, List<String>>? errors;
        if (data is Map<String, dynamic> && data['errors'] != null) {
          errors = (data['errors'] as Map<String, dynamic>).map(
            (key, value) => MapEntry(
              key,
              (value as List).map((e) => e.toString()).toList(),
            ),
          );
        }
        return ValidationFailure(message: message, errors: errors);

      case 500:
      case 502:
      case 503:
        return ServerFailure(
          message: 'Server error. Please try again later.',
          code: statusCode,
        );

      default:
        return ServerFailure(message: message, code: statusCode);
    }
  }
}
