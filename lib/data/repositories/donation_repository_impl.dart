import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/donation_repository.dart';
import '../datasources/remote/donation_remote_datasource.dart';
import '../models/donation_model.dart';
import '../models/paginated_response.dart';

class DonationRepositoryImpl implements DonationRepository {
  final DonationRemoteDataSource _remoteDataSource;

  DonationRepositoryImpl({required DonationRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, PaginatedResponse<DonationModel>>> getDonations({
    int page = 1,
    int perPage = 20,
    String? search,
    String? startDate,
    String? endDate,
  }) {
    return _remoteDataSource.getDonations(
      page: page,
      perPage: perPage,
      search: search,
      startDate: startDate,
      endDate: endDate,
    );
  }

  @override
  Future<Either<Failure, DonationModel>> getDonation(int id) {
    return _remoteDataSource.getDonation(id);
  }

  @override
  Future<Either<Failure, DonationModel>> createDonation(CreateDonationRequest request) {
    return _remoteDataSource.createDonation(request);
  }

  @override
  Future<Either<Failure, List<DonationHeadModel>>> getDonationHeads() {
    return _remoteDataSource.getDonationHeads();
  }

  @override
  Future<Either<Failure, List<AssetTypeModel>>> getAssetTypes() {
    return _remoteDataSource.getAssetTypes();
  }
}
