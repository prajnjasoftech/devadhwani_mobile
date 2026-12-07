import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/expense_model.dart';
import '../../../domain/repositories/expense_repository.dart';

part 'expense_event.dart';
part 'expense_state.dart';

class ExpenseBloc extends Bloc<ExpenseEvent, ExpenseState> {
  final ExpenseRepository repository;

  ExpenseBloc({required this.repository}) : super(ExpenseInitial()) {
    on<LoadExpenses>(_onLoadExpenses);
    on<RefreshExpenses>(_onRefreshExpenses);
    on<LoadMoreExpenses>(_onLoadMoreExpenses);
    on<LoadExpenseCategories>(_onLoadExpenseCategories);
    on<CreateExpense>(_onCreateExpense);
    on<SelectExpense>(_onSelectExpense);
  }

  Future<void> _onLoadExpenses(
    LoadExpenses event,
    Emitter<ExpenseState> emit,
  ) async {
    emit(ExpenseLoading());

    final result = await repository.getExpenses();

    result.fold(
      (failure) => emit(ExpenseError(failure.message)),
      (response) => emit(ExpenseLoaded(
        expenses: response.data,
        hasMore: response.hasMore,
        currentPage: response.currentPage,
      )),
    );
  }

  Future<void> _onRefreshExpenses(
    RefreshExpenses event,
    Emitter<ExpenseState> emit,
  ) async {
    final result = await repository.getExpenses();

    result.fold(
      (failure) => emit(ExpenseError(failure.message)),
      (response) => emit(ExpenseLoaded(
        expenses: response.data,
        hasMore: response.hasMore,
        currentPage: response.currentPage,
      )),
    );
  }

  Future<void> _onLoadMoreExpenses(
    LoadMoreExpenses event,
    Emitter<ExpenseState> emit,
  ) async {
    final currentState = state;
    if (currentState is! ExpenseLoaded || !currentState.hasMore) return;

    emit(currentState.copyWith(isLoadingMore: true));

    final result = await repository.getExpenses(
      page: currentState.currentPage + 1,
    );

    result.fold(
      (failure) => emit(currentState.copyWith(
        isLoadingMore: false,
        message: failure.message,
      )),
      (response) => emit(currentState.copyWith(
        expenses: [...currentState.expenses, ...response.data],
        hasMore: response.hasMore,
        currentPage: response.currentPage,
        isLoadingMore: false,
      )),
    );
  }

  Future<void> _onLoadExpenseCategories(
    LoadExpenseCategories event,
    Emitter<ExpenseState> emit,
  ) async {
    final currentState = state;

    final result = await repository.getCategories();

    List<ExpenseCategoryModel> categories = [];

    result.fold(
      (failure) {},
      (data) => categories = data,
    );

    if (currentState is ExpenseLoaded) {
      emit(currentState.copyWith(categories: categories));
    } else {
      emit(ExpenseLoaded(
        expenses: [],
        categories: categories,
      ));
    }
  }

  Future<void> _onCreateExpense(
    CreateExpense event,
    Emitter<ExpenseState> emit,
  ) async {
    final currentState = state;
    if (currentState is! ExpenseLoaded) return;

    emit(currentState.copyWith(isCreating: true));

    final result = await repository.createExpense(event.request);

    result.fold(
      (failure) => emit(currentState.copyWith(
        isCreating: false,
        message: failure.message,
      )),
      (expense) {
        emit(currentState.copyWith(
          expenses: [expense, ...currentState.expenses],
          isCreating: false,
          message: 'Expense recorded successfully',
          createdExpense: expense,
        ));
      },
    );
  }

  void _onSelectExpense(
    SelectExpense event,
    Emitter<ExpenseState> emit,
  ) {
    final currentState = state;
    if (currentState is ExpenseLoaded) {
      emit(currentState.copyWith(selectedExpense: event.expense));
    }
  }
}
