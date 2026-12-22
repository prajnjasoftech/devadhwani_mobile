import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';

enum EntityFormStatus { loading, ready, loadFailed, saving, saved }

/// Per-field messages from a 422 response, keyed by API field name.
Map<String, String> fieldErrorsOf(Failure failure) {
  final errors = <String, String>{};
  if (failure is ValidationFailure) {
    failure.errors?.forEach((field, messages) {
      if (messages.isNotEmpty) errors[field] = messages.first;
    });
  }
  return errors;
}

class EntityFormState<T> extends Equatable {
  final EntityFormStatus status;

  /// The record being edited (null when adding), or the saved record.
  final T? entity;
  final String? error;
  final Map<String, String> fieldErrors;

  const EntityFormState({
    required this.status,
    this.entity,
    this.error,
    this.fieldErrors = const {},
  });

  @override
  List<Object?> get props => [status, entity, error, fieldErrors];
}

/// Add/edit form for a single record with no extra lookups (vendor,
/// expense category). Pass [loader] when editing.
class EntityFormCubit<T> extends Cubit<EntityFormState<T>> {
  final Future<Either<Failure, T>> Function()? loader;

  EntityFormCubit({this.loader})
      : super(
          EntityFormState<T>(
            status: loader == null
                ? EntityFormStatus.ready
                : EntityFormStatus.loading,
          ),
        );

  bool get isEdit => loader != null;

  Future<void> load() async {
    if (loader == null) return;
    emit(EntityFormState<T>(status: EntityFormStatus.loading));
    final result = await loader!();
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        EntityFormState<T>(
          status: EntityFormStatus.loadFailed,
          error: failure.message,
        ),
      ),
      (entity) => emit(
        EntityFormState<T>(status: EntityFormStatus.ready, entity: entity),
      ),
    );
  }

  Future<void> save(Future<Either<Failure, T>> Function() action) async {
    if (state.status == EntityFormStatus.saving) return;
    final current = state.entity;
    emit(EntityFormState<T>(status: EntityFormStatus.saving, entity: current));
    final result = await action();
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        EntityFormState<T>(
          status: EntityFormStatus.ready,
          entity: current,
          error: failure.message,
          fieldErrors: fieldErrorsOf(failure),
        ),
      ),
      (saved) => emit(
        EntityFormState<T>(status: EntityFormStatus.saved, entity: saved),
      ),
    );
  }
}
