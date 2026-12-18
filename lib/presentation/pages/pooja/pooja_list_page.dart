import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../data/models/lookup_models.dart';
import '../../../data/models/pooja_detail_model.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/lookup/lookup_bloc.dart';
import '../../bloc/pooja/pooja_list_bloc.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_shimmer.dart';

/// Settings > Poojas: the mobile version of the web Poojas screen.
/// Search, filter by deity and frequency, add, edit and delete poojas.
class PoojaListPage extends StatefulWidget {
  const PoojaListPage({super.key});

  @override
  State<PoojaListPage> createState() => _PoojaListPageState();
}

class _PoojaListPageState extends State<PoojaListPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;
  int _seenDeletedCount = 0;

  @override
  void initState() {
    super.initState();
    context.read<PoojaListBloc>().add(const LoadPoojas());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<PoojaListBloc>().add(const LoadMorePoojas());
    }
  }

  void _onSearchChanged(String value) {
    setState(() {}); // show/hide the clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context.read<PoojaListBloc>().add(SearchPoojas(value));
    });
  }

  /// The booking form picks poojas from the shared lookup list, so reload
  /// it after any change here.
  void _refreshLookups() => context.read<LookupBloc>().add(RefreshLookups());

  Future<void> _openForm({PoojaDetailModel? pooja}) async {
    final path = pooja == null
        ? '/settings/poojas/new'
        : '/settings/poojas/${pooja.id}/edit';
    final saved = await context.push<bool>(path);
    if (saved == true && mounted) {
      context.read<PoojaListBloc>().add(const LoadPoojas(silent: true));
      _refreshLookups();
    }
  }

  Future<void> _confirmDelete(PoojaDetailModel pooja) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Pooja'),
        content: Text(
          'Are you sure you want to delete ${pooja.name}? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context.read<PoojaListBloc>().add(DeletePooja(pooja));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;
    final canCreate = user?.hasPermission('poojas.create') ?? false;
    final canUpdate = user?.hasPermission('poojas.update') ?? false;
    final canDelete = user?.hasPermission('poojas.delete') ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Poojas')),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Add Pooja'),
            )
          : null,
      body: Column(
        children: [
          _buildSearchBar(),
          _buildFilters(),
          Expanded(
            child: BlocConsumer<PoojaListBloc, PoojaListState>(
              listenWhen: (previous, current) =>
                  (current.message != null &&
                      current.message != previous.message) ||
                  current.deletedCount != previous.deletedCount,
              listener: (context, state) {
                if (state.message != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.message!)),
                  );
                }
                if (state.deletedCount != _seenDeletedCount) {
                  _seenDeletedCount = state.deletedCount;
                  _refreshLookups();
                }
              },
              builder: (context, state) => _buildList(
                state,
                canUpdate: canUpdate,
                canDelete: canDelete,
                canCreate: canCreate,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search poojas...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                  },
                ),
        ),
        onChanged: _onSearchChanged,
      ),
    );
  }

  /// Deity and frequency dropdowns, side by side as on the web page.
  Widget _buildFilters() {
    return BlocBuilder<PoojaListBloc, PoojaListState>(
      buildWhen: (previous, current) =>
          previous.deityId != current.deityId ||
          previous.frequency != current.frequency,
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Expanded(child: _buildDeityFilter(state.deityId)),
              const SizedBox(width: 12),
              Expanded(child: _buildFrequencyFilter(state.frequency)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDeityFilter(int? selectedId) {
    return BlocBuilder<LookupBloc, LookupState>(
      builder: (context, lookup) {
        final deities =
            lookup is LookupLoaded ? lookup.deities : const <DeityModel>[];
        // Keep the current choice valid while the deity list (re)loads.
        final value =
            deities.any((d) => d.id == selectedId) ? selectedId : null;

        return DropdownButtonFormField<int?>(
          value: value,
          isExpanded: true,
          decoration: const InputDecoration(
            isDense: true,
            prefixIcon: Icon(Icons.auto_awesome_outlined, size: 20),
          ),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('All Deities'),
            ),
            ...deities.map(
              (d) => DropdownMenuItem<int?>(
                value: d.id,
                child: Text(d.name, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: (id) =>
              context.read<PoojaListBloc>().add(FilterPoojaDeity(id)),
        );
      },
    );
  }

  Widget _buildFrequencyFilter(PoojaFrequency? selected) {
    return DropdownButtonFormField<PoojaFrequency?>(
      value: selected,
      isExpanded: true,
      decoration: const InputDecoration(
        isDense: true,
        prefixIcon: Icon(Icons.repeat, size: 20),
      ),
      items: [
        const DropdownMenuItem<PoojaFrequency?>(
          value: null,
          child: Text('All Frequencies'),
        ),
        ...PoojaFrequency.values.map(
          (f) => DropdownMenuItem<PoojaFrequency?>(
            value: f,
            child: Text(f.label),
          ),
        ),
      ],
      onChanged: (f) =>
          context.read<PoojaListBloc>().add(FilterPoojaFrequency(f)),
    );
  }

  Widget _buildList(
    PoojaListState state, {
    required bool canUpdate,
    required bool canDelete,
    required bool canCreate,
  }) {
    switch (state.status) {
      case PoojaListStatus.initial:
      case PoojaListStatus.loading:
        return const ListShimmer();
      case PoojaListStatus.failure:
        return ErrorState(
          message: state.error ?? 'Failed to fetch poojas',
          onRetry: () => context.read<PoojaListBloc>().add(const LoadPoojas()),
        );
      case PoojaListStatus.loaded:
        break;
    }

    if (state.poojas.isEmpty) {
      return EmptyState(
        icon: Icons.temple_hindu_outlined,
        title: 'No poojas found',
        subtitle: state.isFiltered
            ? 'Try a different search or filter'
            : (canCreate ? 'Add the temple\'s first pooja' : null),
        actionLabel: !state.isFiltered && canCreate ? 'Add Pooja' : null,
        onAction: !state.isFiltered && canCreate ? () => _openForm() : null,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        final bloc = context.read<PoojaListBloc>();
        final before = bloc.state.loadCount;
        bloc.add(const LoadPoojas(silent: true));
        await bloc.stream.firstWhere((s) => s.loadCount > before);
      },
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: state.poojas.length + (state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          if (index >= state.poojas.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final pooja = state.poojas[index];
          return _PoojaTile(
            pooja: pooja,
            onTap: canUpdate ? () => _openForm(pooja: pooja) : null,
            onEdit: canUpdate ? () => _openForm(pooja: pooja) : null,
            onDelete: canDelete ? () => _confirmDelete(pooja) : null,
          );
        },
      ),
    );
  }
}

class _PoojaTile extends StatelessWidget {
  final PoojaDetailModel pooja;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _PoojaTile({
    required this.pooja,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  static const _purple = Color(0xFF7E22CE);

  @override
  Widget build(BuildContext context) {
    final hasActions = onEdit != null || onDelete != null;
    final details = [
      pooja.deityName ?? 'No specific deity',
      if (pooja.nextPoojaDateFormatted != null)
        'Next: ${pooja.nextPoojaDateFormatted}',
    ].join('  •  ');

    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.fromLTRB(16, 4, hasActions ? 4 : 16, 4),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: AppColors.primary.withOpacity(0.1),
        child: const Icon(Icons.temple_hindu, color: AppColors.primary),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              pooja.name,
              style: AppTextStyles.subtitle1,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            pooja.amountFormatted,
            style: AppTextStyles.subtitle1.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(details, style: AppTextStyles.caption),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _Badge(label: pooja.frequencyLabel, color: AppColors.info),
              if (pooja.devoteeRequired)
                const _Badge(label: 'Devotee required', color: _purple),
              _Badge(
                label: pooja.isActive ? 'Active' : 'Inactive',
                color: pooja.isActive ? AppColors.success : AppColors.textHint,
              ),
            ],
          ),
        ],
      ),
      trailing: hasActions
          ? PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') onEdit?.call();
                if (value == 'delete') onDelete?.call();
              },
              itemBuilder: (_) => [
                if (onEdit != null)
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Edit'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                if (onDelete != null)
                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading:
                          Icon(Icons.delete_outline, color: AppColors.error),
                      title: Text(
                        'Delete',
                        style: TextStyle(color: AppColors.error),
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
              ],
            )
          : null,
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
