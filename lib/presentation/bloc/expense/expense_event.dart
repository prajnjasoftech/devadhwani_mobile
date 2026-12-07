part of 'expense_bloc.dart';

abstract class ExpenseEvent extends Equatable {
  const ExpenseEvent();

  @override
  List<Object?> get props => [];
}

class LoadExpenses extends ExpenseEvent {}

class RefreshExpenses extends ExpenseEvent {}

class LoadMoreExpenses extends ExpenseEvent {}

class LoadExpenseCategories extends ExpenseEvent {}

class CreateExpense extends ExpenseEvent {
  final CreateExpenseRequest request;

  const CreateExpense(this.request);

  @override
  List<Object?> get props => [request];
}

class SelectExpense extends ExpenseEvent {
  final ExpenseModel expense;

  const SelectExpense(this.expense);

  @override
  List<Object?> get props => [expense];
}
