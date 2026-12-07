part of 'donation_bloc.dart';

abstract class DonationState extends Equatable {
  const DonationState();

  @override
  List<Object?> get props => [];
}

class DonationInitial extends DonationState {}

class DonationLoading extends DonationState {}

class DonationLoaded extends DonationState {
  final List<DonationModel> donations;
  final bool hasMore;
  final int currentPage;
  final bool isLoadingMore;
  final bool isCreating;
  final String? message;
  final DonationModel? selectedDonation;
  final DonationModel? createdDonation;
  final List<DonationHeadModel> donationHeads;
  final List<AssetTypeModel> assetTypes;

  const DonationLoaded({
    required this.donations,
    this.hasMore = true,
    this.currentPage = 1,
    this.isLoadingMore = false,
    this.isCreating = false,
    this.message,
    this.selectedDonation,
    this.createdDonation,
    this.donationHeads = const [],
    this.assetTypes = const [],
  });

  DonationLoaded copyWith({
    List<DonationModel>? donations,
    bool? hasMore,
    int? currentPage,
    bool? isLoadingMore,
    bool? isCreating,
    String? message,
    DonationModel? selectedDonation,
    DonationModel? createdDonation,
    List<DonationHeadModel>? donationHeads,
    List<AssetTypeModel>? assetTypes,
    bool clearMessage = false,
    bool clearCreatedDonation = false,
  }) {
    return DonationLoaded(
      donations: donations ?? this.donations,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isCreating: isCreating ?? this.isCreating,
      message: clearMessage ? null : (message ?? this.message),
      selectedDonation: selectedDonation ?? this.selectedDonation,
      createdDonation: clearCreatedDonation ? null : (createdDonation ?? this.createdDonation),
      donationHeads: donationHeads ?? this.donationHeads,
      assetTypes: assetTypes ?? this.assetTypes,
    );
  }

  @override
  List<Object?> get props => [
        donations,
        hasMore,
        currentPage,
        isLoadingMore,
        isCreating,
        message,
        selectedDonation,
        createdDonation,
        donationHeads,
        assetTypes,
      ];
}

class DonationError extends DonationState {
  final String message;

  const DonationError(this.message);

  @override
  List<Object?> get props => [message];
}
