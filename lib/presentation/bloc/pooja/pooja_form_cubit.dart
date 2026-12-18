import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../data/models/pooja_detail_model.dart';
import '../../../domain/repositories/pooja_repository.dart';

enum PoojaFormStatus { loading, ready, loadFailed, saving, saved }

class PoojaFormState extends Equatable {
  final PoojaFormStatus status;

  /// The pooja being edited; null when adding.
  final PoojaDetailModel? pooja;

  /// Error for the whole form (load failure or non-validation save error).
  final String? error;

  /// Per-field messages from a 422 response, keyed by API field name.
  final Map<String, String> fieldErrors;

  const PoojaFormState({
    required this.status,
    this.pooja,
    this.error,
    this.fieldErrors = const {},
  });

  @override
  List<Object?> get props => [status, pooja, error, fieldErrors];
}

class PoojaFormCubit extends Cubit<PoojaFormState> {
  final PoojaRepository repository;
  final int? poojaId;

  PoojaFormCubit({required this.repository, this.poojaId})
      : super(
          PoojaFormState(
            status: poojaId == null
                ? PoojaFormStatus.ready
                : PoojaFormStatus.loading,
          ),
        );

  bool get isEdit => poojaId != null;

  Future<void> load() async {
    if (poojaId == null) return;
    emit(const PoojaFormState(status: PoojaFormStatus.loading));

    final result = await repository.getPooja(poojaId!);
    result.fold(
      (failure) => emit(
        PoojaFormState(
          status: PoojaFormStatus.loadFailed,
          error: failure.message,
        ),
      ),
      (pooja) =>
          emit(PoojaFormState(status: PoojaFormStatus.ready, pooja: pooja)),
    );
  }

  Future<void> save(PoojaRequest request) async {
    if (state.status == PoojaFormStatus.saving) return;
    final pooja = state.pooja;
    emit(PoojaFormState(status: PoojaFormStatus.saving, pooja: pooja));

    final result = isEdit
        ? await repository.updatePooja(poojaId!, request)
        : await repository.createPooja(request);

    result.fold(
      (failure) {
        final fieldErrors = <String, String>{};
        if (failure is ValidationFailure) {
          failure.errors?.forEach((field, messages) {
            if (messages.isNotEmpty) fieldErrors[field] = messages.first;
          });
        }
        emit(
          PoojaFormState(
            status: PoojaFormStatus.ready,
            pooja: pooja,
            error: failure.message,
            fieldErrors: fieldErrors,
          ),
        );
      },
      (saved) =>
          emit(PoojaFormState(status: PoojaFormStatus.saved, pooja: saved)),
    );
  }
}
