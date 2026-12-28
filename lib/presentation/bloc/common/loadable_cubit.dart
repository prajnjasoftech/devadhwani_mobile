import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';

/// Extra data beside a list (stats cards, filter options). The state is
/// null until loaded; a failed refresh keeps the last value, because the
/// list itself reports errors.
class LoadableCubit<T extends Object> extends Cubit<T?> {
  final Future<Either<Failure, T>> Function() _loader;

  LoadableCubit(this._loader) : super(null);

  Future<void> refresh() async {
    final result = await _loader();
    if (isClosed) return;
    result.fold((_) {}, emit);
  }
}
