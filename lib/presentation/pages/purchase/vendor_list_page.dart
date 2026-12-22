import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../data/models/purchase_model.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/common/paged_list_cubit.dart';
import '../../bloc/purchase/purchase_cubits.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_shimmer.dart';
import '../../widgets/spend/spend_widgets.dart';

/// Vendor Management: search, add, edit, activate and deactivate vendors.
class VendorListPage extends StatefulWidget {
  const VendorListPage({super.key});

  @override
  State<VendorListPage> createState() => _VendorListPageState();
}

class _VendorListPageState extends State<VendorListPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  VendorListCubit get _cubit => context.read<VendorListCubit>();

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
    final canCreate = user?.hasPermission('purchases.create') ?? false;
    final canUpdate = user?.hasPermission('purchases.update') ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vendors'),
        actions: [
          if (canCreate)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton.icon(
                onPressed: () => _open('/purchases/vendors/new'),
                icon: const Icon(Icons.add),
                label: const Text('Add Vendor'),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          SpendSearchBar(
            controller: _searchController,
            hint: 'Search vendors...',
            onChanged: _onSearchChanged,
          ),
          Expanded(
            child: BlocConsumer<VendorListCubit,
                PagedListState<VendorModel, String?>>(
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
    PagedListState<VendorModel, String?> state, {
    required bool canCreate,
    required bool canUpdate,
  }) {
    switch (state.status) {
      case PagedListStatus.initial:
      case PagedListStatus.loading:
        return const ListShimmer();
      case PagedListStatus.failure:
        return ErrorState(
          message: state.error ?? 'Failed to fetch vendors',
          onRetry: _cubit.load,
        );
      case PagedListStatus.loaded:
        break;
    }

    if (state.items.isEmpty) {
      final filtered = state.filters != null;
      return EmptyState(
        icon: Icons.storefront_outlined,
        title: 'No vendors found',
        subtitle: filtered ? 'Try a different search' : null,
        actionLabel: !filtered && canCreate ? 'Add Vendor' : null,
        onAction: !filtered && canCreate
            ? () => _open('/purchases/vendors/new')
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
          final vendor = state.items[index];
          return _VendorTile(
            vendor: vendor,
            onEdit: canUpdate
                ? () => _open('/purchases/vendors/${vendor.id}/edit')
                : null,
            onToggle: canUpdate ? () => _cubit.toggleActive(vendor) : null,
          );
        },
      ),
    );
  }
}

class _VendorTile extends StatelessWidget {
  final VendorModel vendor;
  final VoidCallback? onEdit;
  final VoidCallback? onToggle;

  const _VendorTile({required this.vendor, this.onEdit, this.onToggle});

  @override
  Widget build(BuildContext context) {
    final contact = [
      if (vendor.contactPerson != null) vendor.contactPerson!,
      if (vendor.contactNumber != null) vendor.contactNumber!,
    ].join('  •  ');
    final secondLine = vendor.description ?? vendor.email;

    return ListTile(
      onTap: onEdit,
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: AppColors.primary.withOpacity(0.1),
        child: const Icon(Icons.storefront, color: AppColors.primary),
      ),
      title: Text(vendor.name, style: AppTextStyles.subtitle1),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (secondLine != null)
            Text(
              secondLine,
              style: AppTextStyles.caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (contact.isNotEmpty) Text(contact, style: AppTextStyles.caption),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              SpendChip('${vendor.purchasesCount} purchases'),
              SpendChip(
                vendor.isActive ? 'Active' : 'Inactive',
                color: vendor.isActive ? AppColors.success : AppColors.error,
              ),
            ],
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onEdit != null)
            IconButton(
              tooltip: 'Edit',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
          if (onToggle != null)
            IconButton(
              tooltip: vendor.isActive ? 'Deactivate' : 'Activate',
              onPressed: onToggle,
              icon: Icon(
                vendor.isActive
                    ? Icons.block_outlined
                    : Icons.check_circle_outline,
                color: vendor.isActive ? AppColors.error : AppColors.success,
              ),
            ),
        ],
      ),
    );
  }
}
