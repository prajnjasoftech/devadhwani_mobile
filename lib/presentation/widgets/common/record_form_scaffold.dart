import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../bloc/common/entity_form_cubit.dart';
import '../../bloc/common/spend_form_cubit.dart';
import 'error_state.dart';

/// Frame of an add/edit screen driven by a [SpendFormCubit]: loading and
/// error states, a snackbar for a failed save, and [onSaved] on success.
class RecordFormScaffold<T> extends StatelessWidget {
  final String title;
  final WidgetBuilder formBuilder;
  final void Function(BuildContext context, T? saved) onSaved;

  const RecordFormScaffold({
    super.key,
    required this.title,
    required this.formBuilder,
    required this.onSaved,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: BlocConsumer<SpendFormCubit<T>, SpendFormState<T>>(
        listenWhen: (p, c) => p.status == EntityFormStatus.saving,
        listener: (context, state) {
          if (state.status == EntityFormStatus.saved) {
            onSaved(context, state.entity);
          } else if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.error!),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) => switch (state.status) {
          EntityFormStatus.loading =>
            const Center(child: CircularProgressIndicator()),
          EntityFormStatus.loadFailed => ErrorState(
              message: state.error ?? 'Failed to load',
              onRetry: context.read<SpendFormCubit<T>>().load,
            ),
          _ => formBuilder(context),
        },
      ),
    );
  }
}
