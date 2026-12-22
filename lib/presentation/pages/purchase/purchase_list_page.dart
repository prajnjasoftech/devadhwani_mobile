import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/purchase_model.dart';
import '../../../data/models/spend_shared.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/common/paged_list_cubit.dart';
import '../../bloc/common/spend_overview_cubit.dart';
import '../../bloc/purchase/purchase_cubits.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_shimmer.dart';
import '../../widgets/spend/spend_widgets.dart';

/// Purchase Management: the mobile version of the web Purchases screen.
/// Stats cards, search and filters, record payments, add and edit.
class PurchaseListPage extends StatefulWidget {
  const PurchaseListPage({super.key});

  @override
  State<PurchaseListPage> createState() => _PurchaseListPageState();
}

class _PurchaseListPageState extends State<PurchaseListPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  PurchaseListCubit get _list => context.read<PurchaseListCubit>();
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

  Future<void> _recordPayment(PurchaseModel purchase) async {
    await _overview.refreshAccounts();
    if (!mounted) return;
    final accounts = _overview.state.accounts;
    final recorded = await showRecordPaymentDialog(
      context: context,
      number: purchase.purchaseNumber,
      description: purchase.itemDescription,
      due: purchase.balanceAmount,
      accounts: accounts,
      methods: spendPaymentMethods(
        accounts,
        extra: const [SpendPaymentMethod.bankTransfer],
      ),
      onSubmit: (request) => _list.recordPayment(purchase, request),
    );
    if (recorded == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment recorded successfully')),
      );
      _overview.refreshStats();
    }
  }

  void _showFilters() {
    final lookups = _overview.state;
    var draft = _list.state.filters;
    showSpendFilterSheet(
      context: context,
      onClear: () => _list.applyFilters(
        PurchaseFilters(search: _list.state.filters.search),
      ),
      onApply: () => _list.applyFilters(draft),
      builder: (context, setSheet) {
        PurchaseFilters edit({
          Object? vendorId = _keep,
          Object? categoryId = _keep,
          Object? purposeId = _keep,
          Object? status = _keep,
          Object? dateFrom = _keep,
          Object? dateTo = _keep,
        }) {
          return PurchaseFilters(
            search: draft.search,
            vendorId: vendorId == _keep ? draft.vendorId : vendorId as int?,
            categoryId:
                categoryId == _keep ? draft.categoryId : categoryId as int?,
            purposeId: purposeId == _keep ? draft.purposeId : purposeId as int?,
            paymentStatus:
                status == _keep ? draft.paymentStatus : status as String?,
            dateFrom: dateFrom == _keep ? draft.dateFrom : dateFrom as DateTime?,
            dateTo: dateTo == _keep ? draft.dateTo : dateTo as DateTime?,
          );
        }

        void update(PurchaseFilters next) => setSheet(() => draft = next);

        return Column(
          children: [
            LookupDropdown(
              label: 'Vendor',
              allLabel: 'All Vendors',
              items: lookups.lookup(PurchaseLookups.vendors),
              value: draft.vendorId,
              onChanged: (id) => update(edit(vendorId: id)),
            ),
            const SizedBox(height: 12),
            LookupDropdown(
              label: 'Category',
              allLabel: 'All Categories',
              items: lookups.lookup(PurchaseLookups.categories),
              value: draft.categoryId,
              onChanged: (id) => update(edit(categoryId: id)),
            ),
            const SizedBox(height: 12),
            LookupDropdown(
              label: 'Purpose',
              allLabel: 'All Purposes',
              items: lookups.lookup(PurchaseLookups.purposes),
              value: draft.purposeId,
              onChanged: (id) => update(edit(purposeId: id)),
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
    final canCreate = user?.hasPermission('purchases.create') ?? false;
    final canUpdate = user?.hasPermission('purchases.update') ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Purchases'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/purchases/vendors'),
            icon: const Icon(Icons.storefront_outlined),
            label: const Text('Vendors'),
          ),
          if (canCreate)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton.icon(
                onPressed: () => _open('/purchases/new'),
                icon: const Icon(Icons.add),
                label: const Text('New'),
              ),
            ),
        ],
      ),
      body: BlocConsumer<PurchaseListCubit,
          PagedListState<PurchaseModel, PurchaseFilters>>(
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
                            noun: 'Purchases',
                          ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SpendSearchBar(
                    controller: _searchController,
                    hint: 'Search purchases...',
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
    PagedListState<PurchaseModel, PurchaseFilters> state, {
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
              message: state.error ?? 'Failed to fetch purchases',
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
            icon: Icons.shopping_cart_outlined,
            title: 'No purchases found',
            subtitle: filtered
                ? 'Try a different search or filter'
                : (canCreate ? 'Record the temple\'s first purchase' : null),
            actionLabel: !filtered && canCreate ? 'New Purchase' : null,
            onAction:
                !filtered && canCreate ? () => _open('/purchases/new') : null,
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
            final purchase = state.items[index];
            return _PurchaseCard(
              purchase: purchase,
              onEdit: canUpdate
                  ? () => _open('/purchases/${purchase.id}/edit')
                  : null,
              onPay: canUpdate && !purchase.isPaid
                  ? () => _recordPayment(purchase)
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

class _PurchaseCard extends StatelessWidget {
  final PurchaseModel purchase;
  final VoidCallback? onEdit;
  final VoidCallback? onPay;

  const _PurchaseCard({required this.purchase, this.onEdit, this.onPay});

  @override
  Widget build(BuildContext context) {
    final quantity =
        '${plainAmount(purchase.quantity)} ${purchase.unit ?? ''}'.trim();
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
                      purchase.purchaseNumber,
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    formatSpendDate(purchase.purchaseDate),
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
                          purchase.itemDescription,
                          style: AppTextStyles.subtitle1,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.storefront_outlined,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${purchase.vendorName ?? '-'}  •  $quantity'
                                ' @ ${Formatters.currency(purchase.unitPrice)}',
                                style: AppTextStyles.caption,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Formatters.currency(purchase.totalAmount),
                        style: AppTextStyles.subtitle1.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (!purchase.isPaid)
                        Text(
                          'Due: ${Formatters.currency(purchase.balanceAmount)}',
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
                        SpendStatusBadge(purchase.paymentStatus),
                        if (purchase.categoryName != null)
                          SpendChip(
                            purchase.categoryName!,
                            color: AppColors.info,
                          ),
                        if (purchase.purposeName != null)
                          SpendChip(purchase.purposeName!),
                        if (purchase.accountName != null &&
                            purchase.paidAmount > 0)
                          Text(
                            'via ${purchase.accountName}',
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
