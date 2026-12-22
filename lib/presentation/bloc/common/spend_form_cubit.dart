import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../data/models/lookup_models.dart';
import '../../../data/models/spend_shared.dart';
import 'entity_form_cubit.dart';

typedef LookupLoader = Future<Either<Failure, List<NamedLookup>>> Function();

class SpendFormState<T> extends Equatable {
  final EntityFormStatus status;

  /// The record being edited, or the one just saved.
  final T? entity;

  /// Dropdown options by key ('vendors', 'categories', 'purposes').
  final Map<String, List<NamedLookup>> lookups;

  /// Temple accounts with their balances, for "Debit From Account".
  final List<AccountModel> accounts;
  final String? error;
  final Map<String, String> fieldErrors;

  const SpendFormState({
    required this.status,
    this.entity,
    this.lookups = const {},
    this.accounts = const [],
    this.error,
    this.fieldErrors = const {},
  });

  List<NamedLookup> lookup(String key) => lookups[key] ?? const [];

  SpendFormState<T> copyWith({
    EntityFormStatus? status,
    T? entity,
    bool clearEntity = false,
    Map<String, List<NamedLookup>>? lookups,
    List<AccountModel>? accounts,
    String? error,
    bool clearError = false,
    Map<String, String>? fieldErrors,
  }) {
    return SpendFormState<T>(
      status: status ?? this.status,
      entity: clearEntity ? null : (entity ?? this.entity),
      lookups: lookups ?? this.lookups,
      accounts: accounts ?? this.accounts,
      error: clearError ? null : (error ?? this.error),
      fieldErrors: fieldErrors ?? this.fieldErrors,
    );
  }

  @override
  List<Object?> get props =>
      [status, entity, lookups, accounts, error, fieldErrors];
}

/// Add/edit form for a purchase or an expense: loads the dropdown lists,
/// the accounts and (when editing) the record, supports the web form's
/// "+ Add New" quick-add, and saves.
class SpendFormCubit<T> extends Cubit<SpendFormState<T>> {
  final Future<Either<Failure, T>> Function()? loader;
  final Map<String, LookupLoader> lookupLoaders;
  final Future<Either<Failure, List<AccountModel>>> Function() accountsLoader;

  SpendFormCubit({
    this.loader,
    required this.lookupLoaders,
    required this.accountsLoader,
  }) : super(SpendFormState<T>(status: EntityFormStatus.loading));

  bool get isEdit => loader != null;

  Future<void> load() async {
    emit(state.copyWith(status: EntityFormStatus.loading, clearError: true));

    final keys = lookupLoaders.keys.toList();
    final results = await Future.wait([
      for (final key in keys) lookupLoaders[key]!(),
    ]);
    final accountsResult = await accountsLoader();
    final entityResult = loader == null ? null : await loader!();
    if (isClosed) return;

    String? error;
    final lookups = <String, List<NamedLookup>>{};
    for (var i = 0; i < keys.length; i++) {
      results[i].fold(
        (failure) => error ??= failure.message,
        (items) => lookups[keys[i]] = items,
      );
    }
    final accounts = accountsResult.fold(
      (failure) {
        error ??= failure.message;
        return <AccountModel>[];
      },
      (items) => items,
    );
    T? entity;
    entityResult?.fold(
      (failure) => error ??= failure.message,
      (value) => entity = value,
    );

    if (error != null) {
      emit(state.copyWith(status: EntityFormStatus.loadFailed, error: error));
      return;
    }
    emit(
      SpendFormState<T>(
        status: EntityFormStatus.ready,
        entity: entity,
        lookups: lookups,
        accounts: accounts,
      ),
    );
  }

  /// Creates a vendor/category/purpose and adds it to the dropdown.
  /// Returns the new item, or an error message on the left.
  Future<Either<String, NamedLookup>> quickAdd(
    String key,
    Future<Either<Failure, NamedLookup>> Function() create,
  ) async {
    final result = await create();
    if (isClosed) return const Left('Closed');
    return result.fold(
      (failure) => Left(failure.message),
      (item) {
        emit(
          state.copyWith(
            lookups: {
              ...state.lookups,
              key: [...state.lookup(key), item],
            },
          ),
        );
        return Right(item);
      },
    );
  }

  Future<void> save(Future<Either<Failure, T>> Function() action) async {
    if (state.status == EntityFormStatus.saving) return;
    emit(
      state.copyWith(
        status: EntityFormStatus.saving,
        clearError: true,
        fieldErrors: const {},
      ),
    );
    final result = await action();
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: EntityFormStatus.ready,
          error: failure.message,
          fieldErrors: fieldErrorsOf(failure),
        ),
      ),
      (saved) => emit(
        state.copyWith(status: EntityFormStatus.saved, entity: saved),
      ),
    );
  }

  /// "Add Another" after a create: back to an empty form. The accounts
  /// are reloaded because the last payment changed a balance.
  Future<void> startAnother() async {
    emit(
      state.copyWith(
        status: EntityFormStatus.ready,
        clearEntity: true,
        clearError: true,
        fieldErrors: const {},
      ),
    );
    final accounts = await accountsLoader();
    if (isClosed) return;
    accounts.fold((_) {}, (items) => emit(state.copyWith(accounts: items)));
  }
}
