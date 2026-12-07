import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/purchase_model.dart';
import '../../../domain/repositories/purchase_repository.dart';

part 'purchase_event.dart';
part 'purchase_state.dart';

class PurchaseBloc extends Bloc<PurchaseEvent, PurchaseState> {
  final PurchaseRepository repository;

  PurchaseBloc({required this.repository}) : super(PurchaseInitial()) {
    on<LoadPurchases>(_onLoadPurchases);
    on<RefreshPurchases>(_onRefreshPurchases);
    on<LoadMorePurchases>(_onLoadMorePurchases);
    on<LoadPurchaseLookups>(_onLoadPurchaseLookups);
    on<CreatePurchase>(_onCreatePurchase);
    on<SelectPurchase>(_onSelectPurchase);
  }

  Future<void> _onLoadPurchases(
    LoadPurchases event,
    Emitter<PurchaseState> emit,
  ) async {
    emit(PurchaseLoading());

    final result = await repository.getPurchases();

    result.fold(
      (failure) => emit(PurchaseError(failure.message)),
      (response) => emit(PurchaseLoaded(
        purchases: response.data,
        hasMore: response.hasMore,
        currentPage: response.currentPage,
      )),
    );
  }

  Future<void> _onRefreshPurchases(
    RefreshPurchases event,
    Emitter<PurchaseState> emit,
  ) async {
    final result = await repository.getPurchases();

    result.fold(
      (failure) => emit(PurchaseError(failure.message)),
      (response) => emit(PurchaseLoaded(
        purchases: response.data,
        hasMore: response.hasMore,
        currentPage: response.currentPage,
      )),
    );
  }

  Future<void> _onLoadMorePurchases(
    LoadMorePurchases event,
    Emitter<PurchaseState> emit,
  ) async {
    final currentState = state;
    if (currentState is! PurchaseLoaded || !currentState.hasMore) return;

    emit(currentState.copyWith(isLoadingMore: true));

    final result = await repository.getPurchases(
      page: currentState.currentPage + 1,
    );

    result.fold(
      (failure) => emit(currentState.copyWith(
        isLoadingMore: false,
        message: failure.message,
      )),
      (response) => emit(currentState.copyWith(
        purchases: [...currentState.purchases, ...response.data],
        hasMore: response.hasMore,
        currentPage: response.currentPage,
        isLoadingMore: false,
      )),
    );
  }

  Future<void> _onLoadPurchaseLookups(
    LoadPurchaseLookups event,
    Emitter<PurchaseState> emit,
  ) async {
    final currentState = state;

    final vendorsResult = await repository.getVendors();
    final categoriesResult = await repository.getCategories();
    final purposesResult = await repository.getPurposes();

    List<VendorModel> vendors = [];
    List<PurchaseCategoryModel> categories = [];
    List<PurchasePurposeModel> purposes = [];

    vendorsResult.fold(
      (failure) {},
      (data) => vendors = data,
    );

    categoriesResult.fold(
      (failure) {},
      (data) => categories = data,
    );

    purposesResult.fold(
      (failure) {},
      (data) => purposes = data,
    );

    if (currentState is PurchaseLoaded) {
      emit(currentState.copyWith(
        vendors: vendors,
        categories: categories,
        purposes: purposes,
      ));
    } else {
      emit(PurchaseLoaded(
        purchases: [],
        vendors: vendors,
        categories: categories,
        purposes: purposes,
      ));
    }
  }

  Future<void> _onCreatePurchase(
    CreatePurchase event,
    Emitter<PurchaseState> emit,
  ) async {
    final currentState = state;
    if (currentState is! PurchaseLoaded) return;

    emit(currentState.copyWith(isCreating: true));

    final result = await repository.createPurchase(event.request);

    result.fold(
      (failure) => emit(currentState.copyWith(
        isCreating: false,
        message: failure.message,
      )),
      (purchase) {
        emit(currentState.copyWith(
          purchases: [purchase, ...currentState.purchases],
          isCreating: false,
          message: 'Purchase recorded successfully',
          createdPurchase: purchase,
        ));
      },
    );
  }

  void _onSelectPurchase(
    SelectPurchase event,
    Emitter<PurchaseState> emit,
  ) {
    final currentState = state;
    if (currentState is PurchaseLoaded) {
      emit(currentState.copyWith(selectedPurchase: event.purchase));
    }
  }
}
