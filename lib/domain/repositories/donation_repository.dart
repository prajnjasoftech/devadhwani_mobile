import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/donation_model.dart';
import '../../data/models/paginated_response.dart';

abstract class DonationRepository {
  Future<Either<Failure, PaginatedResponse<DonationModel>>> getDonations({
    int page = 1,
    int perPage = 20,
    String? search,
    String? startDate,
    String? endDate,
  });

  Future<Either<Failure, DonationModel>> getDonation(int id);

  Future<Either<Failure, DonationModel>> createDonation(CreateDonationRequest request);

  Future<Either<Failure, List<DonationHeadModel>>> getDonationHeads();

  Future<Either<Failure, List<AssetTypeModel>>> getAssetTypes();
}
