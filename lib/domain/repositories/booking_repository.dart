import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/booking_model.dart';
import '../../data/models/booking_stats_model.dart';
import '../../data/models/paginated_response.dart';

abstract class BookingRepository {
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

  Future<Either<Failure, BookingModel>> createBooking(Map<String, dynamic> data);

  Future<Either<Failure, BookingModel>> updateBooking(
      int id, Map<String, dynamic> data);

  Future<Either<Failure, BookingPaymentModel>> addPayment(
    int bookingId,
    Map<String, dynamic> data,
  );
}
