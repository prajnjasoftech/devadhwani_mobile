part of 'purchase_bloc.dart';

abstract class PurchaseState extends Equatable {
  const PurchaseState();

  @override
  List<Object?> get props => [];
}

class PurchaseInitial extends PurchaseState {}

class PurchaseLoading extends PurchaseState {}

class PurchaseLoaded extends PurchaseState {
  final List<PurchaseModel> purchases;
  final bool hasMore;
  final int currentPage;
  final bool isLoadingMore;
  final bool isCreating;
  final String? message;
  final PurchaseModel? selectedPurchase;
  final PurchaseModel? createdPurchase;
  final List<VendorModel> vendors;
  final List<PurchaseCategoryModel> categories;
  final List<PurchasePurposeModel> purposes;

  const PurchaseLoaded({
    required this.purchases,
    this.hasMore = true,
    this.currentPage = 1,
    this.isLoadingMore = false,
    this.isCreating = false,
    this.message,
    this.selectedPurchase,
    this.createdPurchase,
    this.vendors = const [],
    this.categories = const [],
    this.purposes = const [],
  });

  PurchaseLoaded copyWith({
    List<PurchaseModel>? purchases,
    bool? hasMore,
    int? currentPage,
    bool? isLoadingMore,
    bool? isCreating,
    String? message,
    PurchaseModel? selectedPurchase,
    PurchaseModel? createdPurchase,
    List<VendorModel>? vendors,
    List<PurchaseCategoryModel>? categories,
    List<PurchasePurposeModel>? purposes,
    bool clearMessage = false,
    bool clearCreatedPurchase = false,
  }) {
    return PurchaseLoaded(
      purchases: purchases ?? this.purchases,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isCreating: isCreating ?? this.isCreating,
      message: clearMessage ? null : (message ?? this.message),
      selectedPurchase: selectedPurchase ?? this.selectedPurchase,
      createdPurchase: clearCreatedPurchase ? null : (createdPurchase ?? this.createdPurchase),
      vendors: vendors ?? this.vendors,
      categories: categories ?? this.categories,
      purposes: purposes ?? this.purposes,
    );
  }

  @override
  List<Object?> get props => [
        purchases,
        hasMore,
        currentPage,
        isLoadingMore,
        isCreating,
        message,
        selectedPurchase,
        createdPurchase,
        vendors,
        categories,
        purposes,
      ];
}

class PurchaseError extends PurchaseState {
  final String message;

  const PurchaseError(this.message);

  @override
  List<Object?> get props => [message];
}
