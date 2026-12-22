import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/expense_model.dart';
import '../../../data/models/spend_shared.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/common/paged_list_cubit.dart';
import '../../bloc/common/spend_overview_cubit.dart';
import '../../bloc/expense/expense_cubits.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_shimmer.dart';
import '../../widgets/spend/spend_widgets.dart';

/// Expense Management: the mobile version of the web Expenses screen.
/// Stats cards, search and filters, record payments, add and edit.
class ExpenseListPage extends StatefulWidget {
  const ExpenseListPage({super.key});

  @override
  State<ExpenseListPage> createState() => _ExpenseListPageState();
}

class _ExpenseListPageState extends State<ExpenseListPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  ExpenseListCubit get _list => context.read<ExpenseListCubit>();
  SpendOverviewCubit get _overview => context.read<SpendOverviewCubit>();

  @override
  void initState() {
    super.initState();
    _list.load();
    _overview.load();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        _list.loadMore();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      final query = value.trim();
      _list.applyFilters(
        _list.state.filters.withSearch(query.isEmpty ? null : query),
      );
    });
  }

  Future<void> _open(String path) async {
    final changed = await context.push<bool>(path);
    if (changed == true && mounted) {
      _list.load(silent: true);
      _overview.refreshStats();
    }
  }

  Future<void> _recordPayment(ExpenseModel expense) async {
    await _overview.refreshAccounts();
    if (!mounted) return;
    final accounts = _overview.state.accounts;
    final recorded = await showRecordPaymentDialog(
      context: context,
      number: expense.expenseNumber,
      description: expense.description,
      due: expense.balanceAmount,
      accounts: accounts,
      methods: spendPaymentMethods(
        accounts,
        extra: const [SpendPaymentMethod.bankTransfer, SpendPaymentMethod.cheque],
      ),
      onSubmit: (request) => _list.recordPayment(expense, request),
    );
    if (recorded == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment recorded successfully')),
      );
      _overview.refreshStats();
    }
  }

  void _showFilters() {
    final categories = _overview.state.lookup(expenseCategoriesKey);
    var draft = _list.state.filters;
    showSpendFilterSheet(
      context: context,
      onClear: () => _list.applyFilters(
        ExpenseFilters(search: _list.state.filters.search),
      ),
      onApply: () => _list.applyFilters(draft),
      builder: (context, setSheet) {
        ExpenseFilters edit({
          Object? categoryId = _keep,
          Object? status = _keep,
          Object? dateFrom = _keep,
          Object? dateTo = _keep,
        }) {
          return ExpenseFilters(
            search: draft.search,
            categoryId:
                categoryId == _keep ? draft.categoryId : categoryId as int?,
            paymentStatus:
                status == _keep ? draft.paymentStatus : status as String?,
            dateFrom: dateFrom == _keep ? draft.dateFrom : dateFrom as DateTime?,
            dateTo: dateTo == _keep ? draft.dateTo : dateTo as DateTime?,
          );
        }

        void update(ExpenseFilters next) => setSheet(() => draft = next);

        return Column(
          children: [
            LookupDropdown(
              label: 'Category',
              allLabel: 'All Categories',
              items: categories,
              value: draft.categoryId,
              onChanged: (id) => update(edit(categoryId: id)),
            ),
            const SizedBox(height: 12),
            PaymentStatusDropdown(
              value: draft.paymentStatus,
              onChanged: (s) => update(edit(status: s)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SpendDateField(
                    label: 'From',
                    value: draft.dateFrom,
                    onChanged: (d) => update(edit(dateFrom: d)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SpendDateField(
                    label: 'To',
                    value: draft.dateTo,
                    onChanged: (d) => update(edit(dateTo: d)),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;
    final canCreate = user?.hasPermission('expenses.create') ?? false;
    final canUpdate = user?.hasPermission('expenses.update') ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/expenses/categories'),
            icon: const Icon(Icons.category_outlined),
            label: const Text('Categories'),
          ),
          if (canCreate)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton.icon(
                onPressed: () => _open('/expenses/new'),
                icon: const Icon(Icons.add),
                label: const Text('New'),
              ),
            ),
        ],
      ),
      body: BlocConsumer<ExpenseListCubit,
          PagedListState<ExpenseModel, ExpenseFilters>>(
        listenWhen: (p, c) => c.message != null && c.message != p.message,
        listener: (context, state) => ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(state.message!))),
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: () async {
              final before = state.loadCount;
              _overview.refreshStats();
              _list.load(silent: true);
              await _list.stream.firstWhere((s) => s.loadCount > before);
            },
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: BlocBuilder<SpendOverviewCubit, SpendOverviewState>(
                    buildWhen: (p, c) => p.stats != c.stats,
                    builder: (context, overview) => overview.stats == null
                        ? const SizedBox.shrink()
                        : SpendStatsRow(
                            stats: overview.stats!,
                            noun: 'Expenses',
                          ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SpendSearchBar(
                    controller: _searchController,
                    hint: 'Search expenses...',
                    onChanged: _onSearchChanged,
                    activeFilters: state.filters.activeCount,
                    onFilters: _showFilters,
                  ),
                ),
                ..._buildList(state, canCreate: canCreate, canUpdate: canUpdate),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildList(
    PagedListState<ExpenseModel, ExpenseFilters> state, {
    required bool canCreate,
    required bool canUpdate,
  }) {
    switch (state.status) {
      case PagedListStatus.initial:
      case PagedListStatus.loading:
        return const [SliverToBoxAdapter(child: ListShimmer())];
      case PagedListStatus.failure:
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: ErrorState(
              message: state.error ?? 'Failed to fetch expenses',
              onRetry: _list.load,
            ),
          ),
        ];
      case PagedListStatus.loaded:
        break;
    }

    if (state.items.isEmpty) {
      final filtered = !state.filters.isEmpty;
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No expenses found',
            subtitle: filtered
                ? 'Try a different search or filter'
                : (canCreate ? 'Record the temple\'s first expense' : null),
            actionLabel: !filtered && canCreate ? 'New Expense' : null,
            onAction:
                !filtered && canCreate ? () => _open('/expenses/new') : null,
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        sliver: SliverList.builder(
          itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index >= state.items.length) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final expense = state.items[index];
            return _ExpenseCard(
              expense: expense,
              onEdit: canUpdate
                  ? () => _open('/expenses/${expense.id}/edit')
                  : null,
              onPay: canUpdate && !expense.isPaid
                  ? () => _recordPayment(expense)
                  : null,
            );
          },
        ),
      ),
    ];
  }
}

/// Marks a filter field the sheet's edit() call leaves unchanged.
const _keep = Object();

class _ExpenseCard extends StatelessWidget {
  final ExpenseModel expense;
  final VoidCallback? onEdit;
  final VoidCallback? onPay;

  const _ExpenseCard({required this.expense, this.onEdit, this.onPay});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      expense.expenseNumber,
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    formatSpendDate(expense.expenseDate),
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(width: 8),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          expense.description,
                          style: AppTextStyles.subtitle1,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (expense.paidTo != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Paid to ${expense.paidTo}',
                            style: AppTextStyles.caption,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Formatters.currency(expense.amount),
                        style: AppTextStyles.subtitle1.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (!expense.isPaid)
                        Text(
                          'Due: ${Formatters.currency(expense.balanceAmount)}',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 8),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SpendStatusBadge(expense.paymentStatus),
                        if (expense.categoryName != null)
                          SpendChip(
                            expense.categoryName!,
                            color: AppColors.info,
                          ),
                        if (expense.accountName != null &&
                            expense.paidAmount > 0)
                          Text(
                            'via ${expense.accountName}',
                            style: AppTextStyles.caption,
                          ),
                      ],
                    ),
                  ),
                  if (onPay != null)
                    IconButton(
                      tooltip: 'Add Payment',
                      onPressed: onPay,
                      icon: const Icon(
                        Icons.currency_rupee,
                        color: AppColors.success,
                      ),
                    ),
                  if (onEdit != null)
                    IconButton(
                      tooltip: 'Edit',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
