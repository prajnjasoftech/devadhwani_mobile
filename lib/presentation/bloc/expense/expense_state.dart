part of 'expense_bloc.dart';

abstract class ExpenseState extends Equatable {
  const ExpenseState();

  @override
  List<Object?> get props => [];
}

class ExpenseInitial extends ExpenseState {}

class ExpenseLoading extends ExpenseState {}

class ExpenseLoaded extends ExpenseState {
  final List<ExpenseModel> expenses;
  final bool hasMore;
  final int currentPage;
  final bool isLoadingMore;
  final bool isCreating;
  final String? message;
  final ExpenseModel? selectedExpense;
  final ExpenseModel? createdExpense;
  final List<ExpenseCategoryModel> categories;

  const ExpenseLoaded({
    required this.expenses,
    this.hasMore = true,
    this.currentPage = 1,
    this.isLoadingMore = false,
    this.isCreating = false,
    this.message,
    this.selectedExpense,
    this.createdExpense,
    this.categories = const [],
  });

  ExpenseLoaded copyWith({
    List<ExpenseModel>? expenses,
    bool? hasMore,
    int? currentPage,
    bool? isLoadingMore,
    bool? isCreating,
    String? message,
    ExpenseModel? selectedExpense,
    ExpenseModel? createdExpense,
    List<ExpenseCategoryModel>? categories,
    bool clearMessage = false,
    bool clearCreatedExpense = false,
  }) {
    return ExpenseLoaded(
      expenses: expenses ?? this.expenses,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isCreating: isCreating ?? this.isCreating,
      message: clearMessage ? null : (message ?? this.message),
      selectedExpense: selectedExpense ?? this.selectedExpense,
      createdExpense: clearCreatedExpense ? null : (createdExpense ?? this.createdExpense),
      categories: categories ?? this.categories,
    );
  }

  @override
  List<Object?> get props => [
        expenses,
        hasMore,
        currentPage,
        isLoadingMore,
        isCreating,
        message,
        selectedExpense,
        createdExpense,
        categories,
      ];
}

class ExpenseError extends ExpenseState {
  final String message;

  const ExpenseError(this.message);

  @override
  List<Object?> get props => [message];
}
