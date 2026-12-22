import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../data/models/spend_shared.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/common/paged_list_cubit.dart';
import '../../bloc/expense/expense_cubits.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_shimmer.dart';
import '../../widgets/spend/spend_widgets.dart';

/// Expense Categories: search, add, edit, activate and deactivate.
class ExpenseCategoryListPage extends StatefulWidget {
  const ExpenseCategoryListPage({super.key});

  @override
  State<ExpenseCategoryListPage> createState() =>
      _ExpenseCategoryListPageState();
}

class _ExpenseCategoryListPageState extends State<ExpenseCategoryListPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  ExpenseCategoryListCubit get _cubit =>
      context.read<ExpenseCategoryListCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        _cubit.loadMore();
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
      _cubit.applyFilters(query.isEmpty ? null : query);
    });
  }

  Future<void> _open(String path) async {
    final saved = await context.push<bool>(path);
    if (saved == true && mounted) _cubit.load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;
    final canCreate = user?.hasPermission('expenses.create') ?? false;
    final canUpdate = user?.hasPermission('expenses.update') ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Categories'),
        actions: [
          if (canCreate)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton.icon(
                onPressed: () => _open('/expenses/categories/new'),
                icon: const Icon(Icons.add),
                label: const Text('New'),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          SpendSearchBar(
            controller: _searchController,
            hint: 'Search categories...',
            onChanged: _onSearchChanged,
          ),
          Expanded(
            child: BlocConsumer<ExpenseCategoryListCubit,
                PagedListState<NamedLookup, String?>>(
              listenWhen: (p, c) => c.message != null && c.message != p.message,
              listener: (context, state) => ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(state.message!))),
              builder: (context, state) =>
                  _buildList(state, canCreate: canCreate, canUpdate: canUpdate),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(
    PagedListState<NamedLookup, String?> state, {
    required bool canCreate,
    required bool canUpdate,
  }) {
    switch (state.status) {
      case PagedListStatus.initial:
      case PagedListStatus.loading:
        return const ListShimmer();
      case PagedListStatus.failure:
        return ErrorState(
          message: state.error ?? 'Failed to fetch categories',
          onRetry: _cubit.load,
        );
      case PagedListStatus.loaded:
        break;
    }

    if (state.items.isEmpty) {
      final filtered = state.filters != null;
      return EmptyState(
        icon: Icons.category_outlined,
        title: 'No categories found',
        subtitle: filtered ? 'Try a different search' : null,
        actionLabel: !filtered && canCreate ? 'New Category' : null,
        onAction: !filtered && canCreate
            ? () => _open('/expenses/categories/new')
            : null,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        final before = state.loadCount;
        _cubit.load(silent: true);
        await _cubit.stream.firstWhere((s) => s.loadCount > before);
      },
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          if (index >= state.items.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final category = state.items[index];
          return ListTile(
            onTap: canUpdate
                ? () => _open('/expenses/categories/${category.id}/edit')
                : null,
            contentPadding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
            leading: CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.info.withOpacity(0.1),
              child: const Icon(Icons.category, color: AppColors.info),
            ),
            title: Text(category.name, style: AppTextStyles.subtitle1),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.description ?? '-',
                  style: AppTextStyles.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    SpendChip('${category.usageCount} expenses'),
                    SpendChip(
                      category.isActive ? 'Active' : 'Inactive',
                      color: category.isActive
                          ? AppColors.success
                          : AppColors.textHint,
                    ),
                  ],
                ),
              ],
            ),
            trailing: canUpdate
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        onPressed: () => _open(
                          '/expenses/categories/${category.id}/edit',
                        ),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: category.isActive ? 'Deactivate' : 'Activate',
                        onPressed: () => _cubit.toggleActive(category),
                        icon: Icon(
                          category.isActive
                              ? Icons.block_outlined
                              : Icons.check_circle_outline,
                          color: category.isActive
                              ? AppColors.error
                              : AppColors.success,
                        ),
                      ),
                    ],
                  )
                : null,
          );
        },
      ),
    );
  }
}
