import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/lookup_models.dart';
import '../../../domain/repositories/lookup_repository.dart';
import '../../../shared/enums/payment_method.dart';

part 'lookup_event.dart';
part 'lookup_state.dart';

class LookupBloc extends Bloc<LookupEvent, LookupState> {
  final LookupRepository _repository;

  LookupBloc({required LookupRepository repository})
      : _repository = repository,
        super(LookupInitial()) {
    on<LoadLookups>(_onLoadLookups);
    on<RefreshLookups>(_onRefreshLookups);
  }

  Future<void> _onLoadLookups(
    LoadLookups event,
    Emitter<LookupState> emit,
  ) async {
    emit(LookupLoading());
    await _fetchLookups(emit);
  }

  Future<void> _onRefreshLookups(
    RefreshLookups event,
    Emitter<LookupState> emit,
  ) async {
    await _fetchLookups(emit);
  }

  Future<void> _fetchLookups(Emitter<LookupState> emit) async {
    // Fetch all lookups in parallel
    final results = await Future.wait([
      _repository.getDeities(),
      _repository.getPoojas(),
      _repository.getNakshatras(),
      _repository.getAccounts(),
    ]);

    final deitiesResult = results[0];
    final poojasResult = results[1];
    final nakshatrasResult = results[2];
    final accountsResult = results[3];

    List<DeityModel> deities = [];
    List<PoojaModel> poojas = [];
    List<NakshatraModel> nakshatras = [];
    List<AccountModel> accounts = [];
    String? error;

    deitiesResult.fold(
      (failure) => error = failure.message,
      (data) => deities = data as List<DeityModel>,
    );

    poojasResult.fold(
      (failure) => error ??= failure.message,
      (data) => poojas = data as List<PoojaModel>,
    );

    nakshatrasResult.fold(
      (failure) => error ??= failure.message,
      (data) => nakshatras = data as List<NakshatraModel>,
    );

    accountsResult.fold(
      (failure) => error ??= failure.message,
      (data) => accounts = data as List<AccountModel>,
    );

    if (error != null && deities.isEmpty && poojas.isEmpty) {
      emit(LookupError(error!));
    } else {
      emit(LookupLoaded(
        deities: deities,
        poojas: poojas,
        nakshatras: nakshatras,
        accounts: accounts,
        loadedAt: DateTime.now(),
      ));
    }
  }
}
