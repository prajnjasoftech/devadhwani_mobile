import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../data/models/spend_shared.dart';
import '../../../domain/repositories/expense_repository.dart';
import '../../../injection_container.dart';
import '../../bloc/common/entity_form_cubit.dart';
import '../../widgets/common/error_state.dart';

typedef _Cubit = EntityFormCubit<NamedLookup>;
typedef _State = EntityFormState<NamedLookup>;

/// New / Edit Expense Category: name and description, as on the web form.
class ExpenseCategoryFormPage extends StatelessWidget {
  const ExpenseCategoryFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<_Cubit>();
    return BlocConsumer<_Cubit, _State>(
      listenWhen: (p, c) =>
          c.status == EntityFormStatus.saved ||
          (c.error != null &&
              c.status == EntityFormStatus.ready &&
              p.status == EntityFormStatus.saving),
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        if (state.status == EntityFormStatus.saved) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                cubit.isEdit
                    ? 'Expense category updated successfully'
                    : 'Expense category created successfully',
              ),
            ),
          );
          Navigator.of(context).pop(true);
        } else {
          messenger.showSnackBar(
            SnackBar(
              content: Text(state.error!),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      buildWhen: (p, c) =>
          (p.status == EntityFormStatus.loading) !=
              (c.status == EntityFormStatus.loading) ||
          (p.status == EntityFormStatus.loadFailed) !=
              (c.status == EntityFormStatus.loadFailed),
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: Text(cubit.isEdit ? 'Edit Category' : 'New Category'),
        ),
        body: switch (state.status) {
          EntityFormStatus.loading =>
            const Center(child: CircularProgressIndicator()),
          EntityFormStatus.loadFailed => ErrorState(
              message: state.error ?? 'Failed to fetch category',
              onRetry: cubit.load,
            ),
          _ => _CategoryForm(category: state.entity),
        },
      ),
    );
  }
}

class _CategoryForm extends StatefulWidget {
  final NamedLookup? category;

  const _CategoryForm({this.category});

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.category?.name);
  late final _description =
      TextEditingController(text: widget.category?.description);

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final name = _name.text.trim();
    final description = _description.text.trim();
    final repository = sl<ExpenseRepository>();
    final category = widget.category;
    context.read<_Cubit>().save(
          () => category == null
              ? repository.createCategory(
                  name,
                  description.isEmpty ? null : description,
                )
              : repository.updateCategory(
                  category.id,
                  name,
                  description.isEmpty ? null : description,
                ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<_Cubit, _State>(
      builder: (context, state) {
        final saving = state.status == EntityFormStatus.saving;
        return Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _name,
                enabled: !saving,
                autofocus: widget.category == null,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Category Name *',
                  hintText: 'e.g., Electricity, Salary, etc.',
                  prefixIcon: const Icon(Icons.category_outlined),
                  errorText: state.fieldErrors['name'],
                ),
                validator: (v) => (v?.trim() ?? '').isEmpty
                    ? 'Category name is required'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                enabled: !saving,
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: 'Description',
                  hintText: 'Brief description of this category',
                  alignLabelWithHint: true,
                  errorText: state.fieldErrors['description'],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: saving ? null : _submit,
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          widget.category == null
                              ? 'Save Category'
                              : 'Update Category',
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
