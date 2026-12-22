import '../../../data/models/expense_model.dart';
import '../../../data/models/spend_shared.dart';
import '../../../domain/repositories/expense_repository.dart';
import '../../../domain/repositories/lookup_repository.dart';
import '../common/entity_form_cubit.dart';
import '../common/paged_list_cubit.dart';
import '../common/spend_form_cubit.dart';
import '../common/spend_overview_cubit.dart';

/// Dropdown key used by the expense screens.
const expenseCategoriesKey = 'categories';

/// The Expenses list, with "Record Payment".
class ExpenseListCubit extends PagedListCubit<ExpenseModel, ExpenseFilters> {
  final ExpenseRepository repository;

  ExpenseListCubit(ExpenseRepository repository)
      : repository = repository,
        super(
          (page, filters) =>
              repository.getExpenses(page: page, filters: filters),
          const ExpenseFilters(),
        );

  /// Returns an error message, or null when the payment was recorded.
  Future<String?> recordPayment(
    ExpenseModel expense,
    SpendPaymentRequest request,
  ) async {
    final result = await repository.addPayment(expense.id, request);
    return result.fold(
      (failure) => failure.message,
      (updated) {
        if (!isClosed) {
          replaceWhere((e) => e.id == expense.id, updated);
          load(silent: true);
        }
        return null;
      },
    );
  }
}

SpendOverviewCubit expenseOverviewCubit(
  ExpenseRepository repository,
  LookupRepository lookupRepository,
) {
  return SpendOverviewCubit(
    statsLoader: repository.getStats,
    lookupLoaders: {expenseCategoriesKey: repository.getActiveCategories},
    accountsLoader: lookupRepository.getAccounts,
  );
}

SpendFormCubit<ExpenseModel> expenseFormCubit(
  ExpenseRepository repository,
  LookupRepository lookupRepository, {
  int? expenseId,
}) {
  return SpendFormCubit<ExpenseModel>(
    loader: expenseId == null ? null : () => repository.getExpense(expenseId),
    lookupLoaders: {expenseCategoriesKey: repository.getActiveCategories},
    accountsLoader: lookupRepository.getAccounts,
  )..load();
}

/// Expense Categories list, with activate/deactivate.
class ExpenseCategoryListCubit extends PagedListCubit<NamedLookup, String?> {
  final ExpenseRepository repository;

  ExpenseCategoryListCubit(ExpenseRepository repository)
      : repository = repository,
        super(
          (page, search) =>
              repository.getCategories(page: page, search: search),
          null,
        );

  Future<void> toggleActive(NamedLookup category) async {
    final active = !category.isActive;
    final result = await repository.setCategoryActive(category.id, active);
    if (isClosed) return;
    result.fold(
      (failure) => showMessage(failure.message),
      (_) {
        replaceWhere(
          (c) => c.id == category.id,
          category.copyWith(isActive: active),
        );
        showMessage('Category ${active ? 'activated' : 'deactivated'}');
      },
    );
  }
}

EntityFormCubit<NamedLookup> expenseCategoryFormCubit(
  ExpenseRepository repository, {
  int? categoryId,
}) {
  final cubit = EntityFormCubit<NamedLookup>(
    loader:
        categoryId == null ? null : () => repository.getCategory(categoryId),
  );
  cubit.load();
  return cubit;
}
