import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../data/models/deity_detail_model.dart';
import '../../../domain/repositories/deity_repository.dart';

enum DeityFormStatus { loading, ready, loadFailed, saving, saved }

class DeityFormState extends Equatable {
  final DeityFormStatus status;

  /// The deity being edited; null when adding.
  final DeityDetailModel? deity;

  /// Error for the whole form (load failure or non-validation save error).
  final String? error;

  /// Per-field messages from a 422 response, keyed by API field name.
  final Map<String, String> fieldErrors;

  const DeityFormState({
    required this.status,
    this.deity,
    this.error,
    this.fieldErrors = const {},
  });

  @override
  List<Object?> get props => [status, deity, error, fieldErrors];
}

class DeityFormCubit extends Cubit<DeityFormState> {
  final DeityRepository repository;
  final int? deityId;

  DeityFormCubit({required this.repository, this.deityId})
      : super(
          DeityFormState(
            status: deityId == null
                ? DeityFormStatus.ready
                : DeityFormStatus.loading,
          ),
        );

  bool get isEdit => deityId != null;

  Future<void> load() async {
    if (deityId == null) return;
    emit(const DeityFormState(status: DeityFormStatus.loading));

    final result = await repository.getDeity(deityId!);
    result.fold(
      (failure) => emit(
        DeityFormState(
          status: DeityFormStatus.loadFailed,
          error: failure.message,
        ),
      ),
      (deity) =>
          emit(DeityFormState(status: DeityFormStatus.ready, deity: deity)),
    );
  }

  Future<void> save(DeityRequest request) async {
    if (state.status == DeityFormStatus.saving) return;
    final deity = state.deity;
    emit(DeityFormState(status: DeityFormStatus.saving, deity: deity));

    final result = isEdit
        ? await repository.updateDeity(deityId!, request)
        : await repository.createDeity(request);

    result.fold(
      (failure) {
        final fieldErrors = <String, String>{};
        if (failure is ValidationFailure) {
          failure.errors?.forEach((field, messages) {
            if (messages.isNotEmpty) fieldErrors[field] = messages.first;
          });
        }
        emit(
          DeityFormState(
            status: DeityFormStatus.ready,
            deity: deity,
            error: failure.message,
            fieldErrors: fieldErrors,
          ),
        );
      },
      (saved) =>
          emit(DeityFormState(status: DeityFormStatus.saved, deity: saved)),
    );
  }
}
