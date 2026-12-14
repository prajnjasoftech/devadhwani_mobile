import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/booking_repository.dart';
import '../datasources/remote/booking_remote_datasource.dart';
import '../models/booking_model.dart';
import '../models/booking_stats_model.dart';
import '../models/paginated_response.dart';

class BookingRepositoryImpl implements BookingRepository {
  final BookingRemoteDataSource _remoteDataSource;

  BookingRepositoryImpl({required BookingRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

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
    return _remoteDataSource.getBookings(
      page: page,
      perPage: perPage,
      search: search,
      status: status,
      paymentStatus: paymentStatus,
      dateFrom: dateFrom,
      dateTo: dateTo,
    );
  }

  @override
  Future<Either<Failure, BookingModel>> getBooking(int id) async {
    return _remoteDataSource.getBooking(id);
  }

  @override
  Future<Either<Failure, BookingStatsModel>> getBookingStats() async {
    return _remoteDataSource.getBookingStats();
  }

  @override
  Future<Either<Failure, BookingModel>> createBooking(
      Map<String, dynamic> data) async {
    return _remoteDataSource.createBooking(data);
  }

  @override
  Future<Either<Failure, BookingModel>> updateBooking(
      int id, Map<String, dynamic> data) async {
    return _remoteDataSource.updateBooking(id, data);
  }

  @override
  Future<Either<Failure, BookingPaymentModel>> addPayment(
    int bookingId,
    Map<String, dynamic> data,
  ) async {
    return _remoteDataSource.addPayment(bookingId, data);
  }
}
