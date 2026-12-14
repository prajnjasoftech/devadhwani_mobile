import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/booking_model.dart';
import '../../models/booking_stats_model.dart';
import '../../models/paginated_response.dart';

abstract class BookingRemoteDataSource {
  Future<Either<Failure, PaginatedResponse<BookingModel>>> getBookings({
    int page = 1,
    int perPage = 20,
    String? search,
    String? status,
    String? paymentStatus,
    String? dateFrom,
    String? dateTo,
  });

  Future<Either<Failure, BookingModel>> getBooking(int id);

  Future<Either<Failure, BookingStatsModel>> getBookingStats();

  Future<Either<Failure, BookingModel>> createBooking(
      Map<String, dynamic> data);

  Future<Either<Failure, BookingModel>> updateBooking(
      int id, Map<String, dynamic> data);

  Future<Either<Failure, BookingPaymentModel>> addPayment(
    int bookingId,
    Map<String, dynamic> data,
  );
}

class BookingRemoteDataSourceImpl implements BookingRemoteDataSource {
  final ApiClient _apiClient;

  BookingRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<Either<Failure, PaginatedResponse<BookingModel>>> getBookings({
    int page = 1,
    int perPage = 20,
    String? search,
    String? status,
    String? paymentStatus,
    String? dateFrom,
    String? dateTo,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
    };

    if (search != null && search.isNotEmpty) {
      queryParams['search'] = search;
    }
    if (status != null && status.isNotEmpty) {
      queryParams['booking_status'] = status;
    }
    if (paymentStatus != null && paymentStatus.isNotEmpty) {
      queryParams['payment_status'] = paymentStatus;
    }
    if (dateFrom != null && dateFrom.isNotEmpty) {
      queryParams['date_from'] = dateFrom;
    }
    if (dateTo != null && dateTo.isNotEmpty) {
      queryParams['date_to'] = dateTo;
    }

    return _apiClient.get(
      path: ApiConfig.bookings,
      queryParameters: queryParams,
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        (item) => BookingModel.fromJson(item),
      ),
    );
  }

  @override
  Future<Either<Failure, BookingModel>> getBooking(int id) async {
    return _apiClient.get(
      path: ApiConfig.booking(id),
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final bookingData = data['data'] ?? data;
        return BookingModel.fromJson(bookingData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, BookingStatsModel>> getBookingStats() async {
    return _apiClient.get(
      path: ApiConfig.bookingStats,
      fromJson: (json) =>
          BookingStatsModel.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<Either<Failure, BookingModel>> createBooking(
      Map<String, dynamic> data) async {
    return _apiClient.post(
      path: ApiConfig.bookings,
      data: data,
      fromJson: (json) {
        final responseData = json as Map<String, dynamic>;
        final bookingData = responseData['data'] ?? responseData;
        return BookingModel.fromJson(bookingData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, BookingModel>> updateBooking(
      int id, Map<String, dynamic> data) async {
    return _apiClient.put(
      path: ApiConfig.booking(id),
      data: data,
      fromJson: (json) {
        final responseData = json as Map<String, dynamic>;
        final bookingData = responseData['data'] ?? responseData;
        return BookingModel.fromJson(bookingData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, BookingPaymentModel>> addPayment(
    int bookingId,
    Map<String, dynamic> data,
  ) async {
    return _apiClient.post(
      path: ApiConfig.bookingPayments(bookingId),
      data: data,
      fromJson: (json) {
        final responseData = json as Map<String, dynamic>;
        final dataObj = responseData['data'] as Map<String, dynamic>?;
        // API returns {data: {payment: {...}, booking: {...}}}
        final paymentData = dataObj?['payment'] ?? dataObj ?? responseData;
        return BookingPaymentModel.fromJson(paymentData as Map<String, dynamic>);
      },
    );
  }
}
