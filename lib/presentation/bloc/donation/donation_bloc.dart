import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/donation_model.dart';
import '../../../domain/repositories/donation_repository.dart';

part 'donation_event.dart';
part 'donation_state.dart';

class DonationBloc extends Bloc<DonationEvent, DonationState> {
  final DonationRepository repository;

  DonationBloc({required this.repository}) : super(DonationInitial()) {
    on<LoadDonations>(_onLoadDonations);
    on<RefreshDonations>(_onRefreshDonations);
    on<LoadMoreDonations>(_onLoadMoreDonations);
    on<LoadDonationLookups>(_onLoadDonationLookups);
    on<CreateDonation>(_onCreateDonation);
    on<SelectDonation>(_onSelectDonation);
  }

  Future<void> _onLoadDonations(
    LoadDonations event,
    Emitter<DonationState> emit,
  ) async {
    emit(DonationLoading());

    final result = await repository.getDonations();

    result.fold(
      (failure) => emit(DonationError(failure.message)),
      (response) => emit(DonationLoaded(
        donations: response.data,
        hasMore: response.hasMore,
        currentPage: response.currentPage,
      )),
    );
  }

  Future<void> _onRefreshDonations(
    RefreshDonations event,
    Emitter<DonationState> emit,
  ) async {
    final result = await repository.getDonations();

    result.fold(
      (failure) => emit(DonationError(failure.message)),
      (response) => emit(DonationLoaded(
        donations: response.data,
        hasMore: response.hasMore,
        currentPage: response.currentPage,
      )),
    );
  }

  Future<void> _onLoadMoreDonations(
    LoadMoreDonations event,
    Emitter<DonationState> emit,
  ) async {
    final currentState = state;
    if (currentState is! DonationLoaded || !currentState.hasMore) return;

    emit(currentState.copyWith(isLoadingMore: true));

    final result = await repository.getDonations(
      page: currentState.currentPage + 1,
    );

    result.fold(
      (failure) => emit(currentState.copyWith(
        isLoadingMore: false,
        message: failure.message,
      )),
      (response) => emit(currentState.copyWith(
        donations: [...currentState.donations, ...response.data],
        hasMore: response.hasMore,
        currentPage: response.currentPage,
        isLoadingMore: false,
      )),
    );
  }

  Future<void> _onLoadDonationLookups(
    LoadDonationLookups event,
    Emitter<DonationState> emit,
  ) async {
    final currentState = state;

    final headsResult = await repository.getDonationHeads();
    final assetTypesResult = await repository.getAssetTypes();

    List<DonationHeadModel> heads = [];
    List<AssetTypeModel> assetTypes = [];

    headsResult.fold(
      (failure) {},
      (data) => heads = data,
    );

    assetTypesResult.fold(
      (failure) {},
      (data) => assetTypes = data,
    );

    if (currentState is DonationLoaded) {
      emit(currentState.copyWith(
        donationHeads: heads,
        assetTypes: assetTypes,
      ));
    } else {
      emit(DonationLoaded(
        donations: [],
        donationHeads: heads,
        assetTypes: assetTypes,
      ));
    }
  }

  Future<void> _onCreateDonation(
    CreateDonation event,
    Emitter<DonationState> emit,
  ) async {
    final currentState = state;
    if (currentState is! DonationLoaded) return;

    emit(currentState.copyWith(isCreating: true));

    final result = await repository.createDonation(event.request);

    result.fold(
      (failure) => emit(currentState.copyWith(
        isCreating: false,
        message: failure.message,
      )),
      (donation) {
        emit(currentState.copyWith(
          donations: [donation, ...currentState.donations],
          isCreating: false,
          message: 'Donation recorded successfully',
          createdDonation: donation,
        ));
      },
    );
  }

  void _onSelectDonation(
    SelectDonation event,
    Emitter<DonationState> emit,
  ) {
    final currentState = state;
    if (currentState is DonationLoaded) {
      emit(currentState.copyWith(selectedDonation: event.donation));
    }
  }
}
