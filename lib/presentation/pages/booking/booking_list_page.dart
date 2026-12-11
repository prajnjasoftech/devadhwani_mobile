import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/booking_model.dart';
import '../../../shared/constants/app_constants.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/booking/booking_list_bloc.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_shimmer.dart';
import '../../widgets/common/status_badge.dart';

class BookingListPage extends StatefulWidget {
  const BookingListPage({super.key});

  @override
  State<BookingListPage> createState() => _BookingListPageState();
}

class _BookingListPageState extends State<BookingListPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadBookings();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _loadBookings() {
    context.read<BookingListBloc>().add(const LoadBookings());
  }

  void _onScroll() {
    if (_isBottom) {
      context.read<BookingListBloc>().add(LoadMoreBookings());
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll * 0.9);
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(AppConstants.searchDebounce, () {
      context.read<BookingListBloc>().add(SearchBookings(query));
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;
    final canCreate = user?.hasPermission('booking.create') ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bookings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterBottomSheet(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name, phone, or reference...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          context
                              .read<BookingListBloc>()
                              .add(const SearchBookings(''));
                        },
                      )
                    : null,
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          // Booking list
          Expanded(
            child: BlocBuilder<BookingListBloc, BookingListState>(
              builder: (context, state) {
                if (state is BookingListLoading) {
                  return const ListShimmer();
                }

                if (state is BookingListError) {
                  return ErrorState(
                    message: state.message,
                    onRetry: _loadBookings,
                  );
                }

                if (state is BookingListLoaded) {
                  if (state.bookings.isEmpty) {
                    return EmptyState(
                      icon: Icons.book_outlined,
                      title: state.hasFilters
                          ? 'No bookings found'
                          : 'No bookings yet',
                      subtitle: state.hasFilters
                          ? 'Try adjusting your filters'
                          : 'Create your first booking to get started',
                      actionLabel: canCreate ? 'Create Booking' : null,
                      onAction:
                          canCreate ? () => context.push('/bookings/create') : null,
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      context.read<BookingListBloc>().add(RefreshBookings());
                      await context.read<BookingListBloc>().stream.firstWhere(
                            (s) =>
                                s is BookingListLoaded ||
                                s is BookingListError,
                          );
                    },
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: state.bookings.data.length +
                          (state.isLoadingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= state.bookings.data.length) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }

                        return _BookingCard(
                          booking: state.bookings.data[index],
                          onTap: () => context.push(
                            '/bookings/${state.bookings.data[index].id}',
                          ),
                        );
                      },
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/bookings/create'),
              icon: const Icon(Icons.add),
              label: const Text('New Booking'),
            )
          : null,
    );
  }

  void _showFilterBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => const _FilterBottomSheet(),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingModel booking;
  final VoidCallback onTap;

  const _BookingCard({
    required this.booking,
    required this.onTap,
  });

  String get _poojaNames {
    if (booking.items.isEmpty) return '-';
    return booking.items.map((item) => item.poojaName ?? 'Pooja').join(', ');
  }

  int get _totalDevotees {
    if (booking.items.isEmpty) return 0;
    return booking.items.fold(0, (sum, item) => sum + item.beneficiaryCount);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Date and Status
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      booking.bookingDateFormatted ?? booking.bookingDate ?? '-',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      booking.bookingNumber,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textHint,
                      ),
                    ),
                  ),
                  StatusBadge.paymentStatus(booking.paymentStatus, small: true),
                ],
              ),
              const SizedBox(height: 10),
              // Row 2: Pooja Name
              Text(
                _poojaNames,
                style: AppTextStyles.subtitle2.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              // Row 3: Qty/Devotees and Contact
              Row(
                children: [
                  // Qty / Devotees
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.people_outline, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          '$_totalDevotees',
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Contact
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(Icons.person_outline, size: 14, color: AppColors.textHint),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${booking.displayContactName}${booking.contactNumber != null ? ' • ${Formatters.phone(booking.contactNumber)}' : ''}',
                            style: AppTextStyles.body2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 16),
              // Row 4: Amount and Balance
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Text('Amount: ', style: AppTextStyles.caption),
                        Text(
                          Formatters.currency(booking.totalAmount),
                          style: AppTextStyles.subtitle2.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Text('Balance: ', style: AppTextStyles.caption),
                      Text(
                        Formatters.currency(booking.balanceAmount),
                        style: AppTextStyles.subtitle2.copyWith(
                          fontWeight: FontWeight.w600,
                          color: booking.balanceAmount > 0
                              ? AppColors.error
                              : AppColors.success,
                        ),
                      ),
                    ],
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

class _FilterBottomSheet extends StatefulWidget {
  const _FilterBottomSheet();

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  String? _selectedStatus;
  String? _selectedPaymentStatus;

  @override
  void initState() {
    super.initState();
    // Start from the filters already applied, so changing one filter
    // doesn't silently reset the other.
    final current = context.read<BookingListBloc>().state;
    if (current is BookingListLoaded) {
      _selectedStatus = current.status;
      _selectedPaymentStatus = current.paymentStatus;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Filters', style: AppTextStyles.headline3),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedStatus = null;
                    _selectedPaymentStatus = null;
                  });
                },
                child: const Text('Clear All'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Booking Status', style: AppTextStyles.subtitle2),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _FilterChip(
                label: 'All',
                selected: _selectedStatus == null,
                onSelected: (_) => setState(() => _selectedStatus = null),
              ),
              // Backend booking statuses: confirmed / completed / cancelled
              _FilterChip(
                label: 'Confirmed',
                selected: _selectedStatus == 'confirmed',
                onSelected: (_) =>
                    setState(() => _selectedStatus = 'confirmed'),
              ),
              _FilterChip(
                label: 'Completed',
                selected: _selectedStatus == 'completed',
                onSelected: (_) =>
                    setState(() => _selectedStatus = 'completed'),
              ),
              _FilterChip(
                label: 'Cancelled',
                selected: _selectedStatus == 'cancelled',
                onSelected: (_) =>
                    setState(() => _selectedStatus = 'cancelled'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Payment Status', style: AppTextStyles.subtitle2),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _FilterChip(
                label: 'All',
                selected: _selectedPaymentStatus == null,
                onSelected: (_) =>
                    setState(() => _selectedPaymentStatus = null),
              ),
              _FilterChip(
                label: 'Unpaid',
                selected: _selectedPaymentStatus == 'pending',
                onSelected: (_) =>
                    setState(() => _selectedPaymentStatus = 'pending'),
              ),
              _FilterChip(
                label: 'Partial',
                selected: _selectedPaymentStatus == 'partial',
                onSelected: (_) =>
                    setState(() => _selectedPaymentStatus = 'partial'),
              ),
              _FilterChip(
                label: 'Paid',
                selected: _selectedPaymentStatus == 'paid',
                onSelected: (_) =>
                    setState(() => _selectedPaymentStatus = 'paid'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                context.read<BookingListBloc>().add(FilterBookings(
                      status: _selectedStatus,
                      paymentStatus: _selectedPaymentStatus,
                    ));
                Navigator.pop(context);
              },
              child: const Text('Apply Filters'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      selectedColor: AppColors.primary.withOpacity(0.2),
      checkmarkColor: AppColors.primary,
    );
  }
}
