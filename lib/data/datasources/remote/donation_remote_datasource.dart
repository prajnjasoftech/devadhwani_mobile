import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/donation_model.dart';
import '../../models/paginated_response.dart';

abstract class DonationRemoteDataSource {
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

class DonationRemoteDataSourceImpl implements DonationRemoteDataSource {
  final ApiClient _apiClient;

  DonationRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<Either<Failure, PaginatedResponse<DonationModel>>> getDonations({
    int page = 1,
    int perPage = 20,
    String? search,
    String? startDate,
    String? endDate,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (search != null && search.isNotEmpty) 'search': search,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
    };

    return _apiClient.get(
      path: ApiConfig.donations,
      queryParameters: queryParams,
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        (item) => DonationModel.fromJson(item),
      ),
    );
  }

  @override
  Future<Either<Failure, DonationModel>> getDonation(int id) async {
    return _apiClient.get(
      path: ApiConfig.donation(id),
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final donationData = data['data'] ?? data;
        return DonationModel.fromJson(donationData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, DonationModel>> createDonation(CreateDonationRequest request) async {
    return _apiClient.post(
      path: ApiConfig.donations,
      data: request.toJson(),
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final donationData = data['data'] ?? data;
        return DonationModel.fromJson(donationData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, List<DonationHeadModel>>> getDonationHeads() async {
    return _apiClient.get(
      path: ApiConfig.donationHeads,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? json as List<dynamic>;
        return items
            .map((item) => DonationHeadModel.fromJson(item as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<Either<Failure, List<AssetTypeModel>>> getAssetTypes() async {
    return _apiClient.get(
      path: ApiConfig.assetTypes,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? json as List<dynamic>;
        return items
            .map((item) => AssetTypeModel.fromJson(item as Map<String, dynamic>))
            .toList();
      },
    );
  }
}
