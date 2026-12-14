import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../data/models/deity_detail_model.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/deity/deity_list_bloc.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_shimmer.dart';

/// Settings > Deities: the mobile version of the web Deities screen.
/// Search, filter by type, add, edit and delete deities.
class DeityListPage extends StatefulWidget {
  const DeityListPage({super.key});

  @override
  State<DeityListPage> createState() => _DeityListPageState();
}

class _DeityListPageState extends State<DeityListPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    context.read<DeityListBloc>().add(const LoadDeities());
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
      context.read<DeityListBloc>().add(const LoadMoreDeities());
    }
  }

  void _onSearchChanged(String value) {
    setState(() {}); // show/hide the clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context.read<DeityListBloc>().add(SearchDeities(value));
    });
  }

  Future<void> _openForm({DeityDetailModel? deity}) async {
    final path = deity == null
        ? '/settings/deities/new'
        : '/settings/deities/${deity.id}/edit';
    final saved = await context.push<bool>(path);
    if (saved == true && mounted) {
      context.read<DeityListBloc>().add(const LoadDeities(silent: true));
    }
  }

  Future<void> _confirmDelete(DeityDetailModel deity) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Deity'),
        content: Text(
          'Are you sure you want to delete ${deity.name}? '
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
      context.read<DeityListBloc>().add(DeleteDeity(deity));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;
    final canCreate = user?.hasPermission('deities.create') ?? false;
    final canUpdate = user?.hasPermission('deities.update') ?? false;
    final canDelete = user?.hasPermission('deities.delete') ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Deities')),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Add Deity'),
            )
          : null,
      body: Column(
        children: [
          _buildSearchBar(),
          _buildTypeFilter(),
          Expanded(
            child: BlocConsumer<DeityListBloc, DeityListState>(
              listenWhen: (previous, current) =>
                  current.message != null &&
                  current.message != previous.message,
              listener: (context, state) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.message!)),
                );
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
          hintText: 'Search deities...',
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

  Widget _buildTypeFilter() {
    return BlocBuilder<DeityListBloc, DeityListState>(
      buildWhen: (previous, current) => previous.deityType != current.deityType,
      builder: (context, state) {
        final options = <DeityType?>[null, ...DeityType.values];
        return SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: options.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final type = options[index];
              return Center(
                child: ChoiceChip(
                  label: Text(type?.label ?? 'All Types'),
                  selected: state.deityType == type,
                  onSelected: (_) =>
                      context.read<DeityListBloc>().add(FilterDeityType(type)),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildList(
    DeityListState state, {
    required bool canUpdate,
    required bool canDelete,
    required bool canCreate,
  }) {
    switch (state.status) {
      case DeityListStatus.initial:
      case DeityListStatus.loading:
        return const ListShimmer();
      case DeityListStatus.failure:
        return ErrorState(
          message: state.error ?? 'Failed to fetch deities',
          onRetry: () => context.read<DeityListBloc>().add(const LoadDeities()),
        );
      case DeityListStatus.loaded:
        break;
    }

    if (state.deities.isEmpty) {
      return EmptyState(
        icon: Icons.auto_awesome_outlined,
        title: 'No deities found',
        subtitle: state.isFiltered
            ? 'Try a different search or type'
            : (canCreate ? 'Add the temple\'s first deity' : null),
        actionLabel: !state.isFiltered && canCreate ? 'Add Deity' : null,
        onAction: !state.isFiltered && canCreate ? () => _openForm() : null,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        final bloc = context.read<DeityListBloc>();
        final before = bloc.state.loadCount;
        bloc.add(const LoadDeities(silent: true));
        await bloc.stream.firstWhere((s) => s.loadCount > before);
      },
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: state.deities.length + (state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          if (index >= state.deities.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final deity = state.deities[index];
          return _DeityTile(
            deity: deity,
            onTap: canUpdate ? () => _openForm(deity: deity) : null,
            onEdit: canUpdate ? () => _openForm(deity: deity) : null,
            onDelete: canDelete ? () => _confirmDelete(deity) : null,
          );
        },
      ),
    );
  }
}

class _DeityTile extends StatelessWidget {
  final DeityDetailModel deity;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _DeityTile({
    required this.deity,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final hasActions = onEdit != null || onDelete != null;

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      leading: DeityAvatar(deity: deity),
      title: Text(deity.name, style: AppTextStyles.subtitle1),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (deity.sanskritName != null && deity.sanskritName!.isNotEmpty)
            Text(deity.sanskritName!, style: AppTextStyles.caption),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Badge(
                label: deity.deityTypeLabel,
                color: deity.deityType == DeityType.main
                    ? AppColors.primary
                    : AppColors.secondary,
              ),
              _Badge(
                label: deity.isActive ? 'Active' : 'Inactive',
                color: deity.isActive ? AppColors.success : AppColors.textHint,
              ),
              Text('Order ${deity.displayOrder}', style: AppTextStyles.caption),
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

/// Round deity image, or the first letter of the name when there is none.
class DeityAvatar extends StatelessWidget {
  final DeityDetailModel deity;
  final double radius;

  const DeityAvatar({super.key, required this.deity, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    final initial = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary.withOpacity(0.1),
      child: Text(
        deity.name.isNotEmpty ? deity.name[0].toUpperCase() : '?',
        style: TextStyle(
          fontSize: radius * 0.8,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
      ),
    );

    final url = deity.imageUrl;
    if (url == null || url.isEmpty) return initial;

    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: url,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        placeholder: (_, __) => initial,
        errorWidget: (_, __, ___) => initial,
      ),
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
