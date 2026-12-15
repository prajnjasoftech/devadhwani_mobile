import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/booking_model.dart';
import '../../../shared/enums/payment_method.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/booking/booking_detail_bloc.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_shimmer.dart';
import '../../widgets/booking/receipt_printer.dart';
import '../../widgets/common/status_badge.dart';
import 'add_payment_page.dart';
import 'edit_booking_page.dart';

class BookingDetailPage extends StatelessWidget {
  final int bookingId;

  const BookingDetailPage({super.key, required this.bookingId});

  Future<void> _printBookingReceipt(
      BuildContext context, BookingModel booking) async {
    await ReceiptPrinter.printBooking(context, booking);
  }

  Future<void> _printPaymentReceipt(
    BuildContext context,
    BookingModel booking,
    BookingPaymentModel payment,
  ) async {
    await ReceiptPrinter.printPayment(context, booking, payment);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Details'),
        actions: [
          BlocBuilder<BookingDetailBloc, BookingDetailState>(
            builder: (context, state) {
              if (state is BookingDetailLoaded) {
                final canEdit = !state.booking.isCancelled &&
                    (context
                            .read<AuthBloc>()
                            .currentUser
                            ?.hasPermission('bookings.update') ??
                        false);
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (canEdit)
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Edit Booking',
                        onPressed: () => openEditBooking(context),
                      ),
                    IconButton(
                      icon: const Icon(Icons.print),
                      tooltip: 'Print Receipt',
                      onPressed: () =>
                          _printBookingReceipt(context, state.booking),
                    ),
                    IconButton(
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      tooltip: 'Save as PDF',
                      onPressed: () => ReceiptPrinter.saveBookingPdf(
                          context, state.booking),
                    ),
                  ],
                );
              }
              return const SizedBox.shrink();
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<BookingDetailBloc>().add(RefreshBookingDetail());
            },
          ),
        ],
      ),
      body: BlocConsumer<BookingDetailBloc, BookingDetailState>(
        listener: (context, state) {
          if (state is BookingDetailLoaded && state.updateSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Booking updated successfully'),
                backgroundColor: AppColors.success,
              ),
            );
          }
          if (state is BookingDetailLoaded && state.paymentSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Payment recorded successfully'),
                backgroundColor: AppColors.success,
              ),
            );
          }
          if (state is BookingDetailLoaded && state.paymentError != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.paymentError!),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is BookingDetailLoading) {
            return const _BookingDetailShimmer();
          }

          if (state is BookingDetailError) {
            return ErrorState(
              message: state.message,
              onRetry: () {
                context
                    .read<BookingDetailBloc>()
                    .add(LoadBookingDetail(bookingId));
              },
            );
          }

          if (state is BookingDetailLoaded) {
            return _BookingDetailContent(
              booking: state.booking,
              isProcessing: state.isProcessing,
              onPrintBooking: () => _printBookingReceipt(context, state.booking),
              onPrintPayment: (payment) =>
                  _printPaymentReceipt(context, state.booking, payment),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _BookingDetailContent extends StatelessWidget {
  final BookingModel booking;
  final bool isProcessing;
  final VoidCallback? onPrintBooking;
  final void Function(BookingPaymentModel)? onPrintPayment;

  const _BookingDetailContent({
    required this.booking,
    this.isProcessing = false,
    this.onPrintBooking,
    this.onPrintPayment,
  });

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;
    // Show Add Payment button if balance > 0 and user has booking permission
    // The backend refuses payments on cancelled bookings.
    final canAddPayment = !booking.isCancelled &&
        booking.balanceAmount > 0 &&
        (user?.hasPermission('bookings.update') ??
         user?.hasPermission('bookings.create') ??
         user?.hasPermission('booking.payment') ?? true);

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: () async {
            context.read<BookingDetailBloc>().add(RefreshBookingDetail());
            await context.read<BookingDetailBloc>().stream.firstWhere(
                  (s) =>
                      s is BookingDetailLoaded || s is BookingDetailError,
                );
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header card
              _HeaderCard(booking: booking),
              const SizedBox(height: 16),

              // Contact info
              _SectionCard(
                title: 'Contact Information',
                child: Column(
                  children: [
                    _InfoRow(
                      icon: Icons.person,
                      label: 'Name',
                      value: booking.displayContactName,
                    ),
                    _InfoRow(
                      icon: Icons.phone,
                      label: 'Phone',
                      value: Formatters.phone(booking.contactNumber),
                    ),
                    if (booking.contactEmail != null)
                      _InfoRow(
                        icon: Icons.email,
                        label: 'Email',
                        value: booking.contactEmail!,
                      ),
                    if (booking.contactAddress != null)
                      _InfoRow(
                        icon: Icons.location_on,
                        label: 'Address',
                        value: booking.contactAddress!,
                      ),
                    if (booking.prasadamRequired)
                      _InfoRow(
                        icon: Icons.restaurant,
                        label: 'Prasadam',
                        value: 'Required',
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Items
              _SectionCard(
                title: 'Pooja Items (${booking.items.length})',
                child: Column(
                  children: booking.items.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    return Column(
                      children: [
                        if (index > 0) const Divider(),
                        _BookingItemTile(item: item),
                      ],
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // Payment summary
              _SectionCard(
                title: 'Payment Summary',
                child: Column(
                  children: [
                    _PaymentRow(
                      label: 'Total Amount',
                      value: Formatters.currency(booking.totalAmount),
                    ),
                    _PaymentRow(
                      label: 'Paid Amount',
                      value: Formatters.currency(booking.paidAmount),
                      valueColor: AppColors.success,
                    ),
                    const Divider(),
                    _PaymentRow(
                      label: 'Balance Due',
                      value: Formatters.currency(booking.balanceAmount),
                      valueColor: booking.balanceAmount > 0
                          ? AppColors.error
                          : AppColors.success,
                      isBold: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Payment history
              if (booking.payments.isNotEmpty) ...[
                _SectionCard(
                  title: 'Payment History (${booking.payments.length})',
                  child: Column(
                    children:
                        booking.payments.asMap().entries.map((entry) {
                      final index = entry.key;
                      final payment = entry.value;
                      return Column(
                        children: [
                          if (index > 0) const Divider(),
                          _PaymentHistoryTile(
                            payment: payment,
                            onPrint: onPrintPayment != null
                                ? () => onPrintPayment!(payment)
                                : null,
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Action buttons
              Row(
                children: [
                  if (canAddPayment)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          // The add-payment screen has its own bloc; reload
                          // this one and print the receipt, as the web does.
                          final result =
                              await openAddPayment(context, booking.id);
                          if (result != null && context.mounted) {
                            context
                                .read<BookingDetailBloc>()
                                .add(RefreshBookingDetail());
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Payment recorded successfully'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                            await ReceiptPrinter.printPayment(
                                context, result.booking, result.payment,
                                auto: true);
                          }
                        },
                        icon: const Icon(Icons.payment),
                        label: const Text('Add Payment'),
                      ),
                    ),
                  if (canAddPayment && onPrintBooking != null)
                    const SizedBox(width: 12),
                  if (onPrintBooking != null)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onPrintBooking,
                        icon: const Icon(Icons.print),
                        label: const Text('Print Receipt'),
                      ),
                    ),
                ],
              ),
              if (canAddPayment || onPrintBooking != null)
                const SizedBox(height: 16),

              // Notes
              if (booking.notes != null && booking.notes!.isNotEmpty) ...[
                _SectionCard(
                  title: 'Notes',
                  child: Text(
                    booking.notes!,
                    style: AppTextStyles.body2,
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Footer info
              Card(
                color: AppColors.surfaceVariant,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (booking.createdByName != null)
                        Text(
                          'Created by ${booking.createdByName}',
                          style: AppTextStyles.caption,
                        ),
                      if (booking.createdAt != null)
                        Text(
                          'on ${Formatters.dateTime(booking.createdAt!)}',
                          style: AppTextStyles.caption,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
        if (isProcessing)
          Container(
            color: Colors.black26,
            child: const Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final BookingModel booking;

  const _HeaderCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.primary.withOpacity(0.05),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.bookingNumber,
                      style: AppTextStyles.headline3.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      booking.bookingDateFormatted ?? booking.bookingDate ?? '',
                      style: AppTextStyles.caption,
                    ),
                    Text(
                      '${booking.itemCount} item(s)',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StatusBadge.bookingStatus(booking.bookingStatus),
                    const SizedBox(height: 4),
                    StatusBadge.paymentStatus(booking.paymentStatus),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.subtitle1),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textHint),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: Text(label, style: AppTextStyles.caption),
          ),
          Expanded(
            child: Text(value, style: AppTextStyles.body2),
          ),
        ],
      ),
    );
  }
}

class _BookingItemTile extends StatelessWidget {
  final BookingItemModel item;

  const _BookingItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.poojaName ?? 'Pooja #${item.poojaId}',
                      style: AppTextStyles.subtitle2,
                    ),
                    if (item.deityName != null)
                      Text(
                        item.deityName!,
                        style: AppTextStyles.caption,
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item.totalAmountFormatted ?? Formatters.currency(item.totalAmount),
                    style: AppTextStyles.subtitle2,
                  ),
                  Text(
                    '${item.beneficiaryCount} person(s) x ${item.occurrenceCount} day(s)',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.calendar_today,
                  size: 12, color: AppColors.textHint),
              const SizedBox(width: 4),
              Text(
                item.dateRange ?? item.startDateFormatted ?? item.startDate,
                style: AppTextStyles.caption,
              ),
              if (item.isRecurring) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.info.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    item.frequencyLabel ?? item.frequency,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.info,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (item.isRecurring && item.scheduleLabel != null) ...[
            const SizedBox(height: 4),
            Text(
              item.scheduleLabel!,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (item.beneficiaries.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: item.beneficiaries.map((b) {
                return Chip(
                  label: Text(b.nakshathraNameMalayalam != null
                      ? '${b.name} (${b.nakshathraNameMalayalam})'
                      : b.name),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  labelStyle: const TextStyle(fontSize: 11),
                  padding: EdgeInsets.zero,
                );
              }).toList(),
            ),
          ],
          // Completion status. The detail API sends completed_count but not
          // schedules_count, and recurring schedules are created day by day,
          // so measure against the item's total number of poojas.
          if (item.completedCount != null) ...[
            Builder(builder: (context) {
              final total = item.occurrenceCount;
              final done = item.completedCount!;
              final allDone = done >= total;
              final color = allDone ? AppColors.success : AppColors.warning;
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Icon(allDone ? Icons.check_circle : Icons.schedule,
                        size: 14, color: color),
                    const SizedBox(width: 4),
                    Text(
                      '$done/$total completed',
                      style: AppTextStyles.caption.copyWith(color: color),
                    ),
                  ],
                ),
              );
            }),
          ],
          // Scheduled dates (web parity): pending, completed or cancelled
          if (item.schedules.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: item.schedules.map((sch) {
                final (color, icon) = switch (sch.status) {
                  'completed' => (AppColors.success, Icons.check_circle),
                  'cancelled' => (AppColors.textHint, Icons.cancel_outlined),
                  _ => (AppColors.info, Icons.schedule),
                };
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 12, color: color),
                      const SizedBox(width: 4),
                      Text(
                        sch.scheduledDateFormatted ?? sch.scheduledDate,
                        style: AppTextStyles.caption.copyWith(
                          color: color,
                          fontSize: 11,
                          decoration: sch.status == 'cancelled'
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  const _PaymentRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: isBold ? AppTextStyles.subtitle2 : AppTextStyles.body2,
          ),
          Text(
            value,
            style: (isBold ? AppTextStyles.subtitle1 : AppTextStyles.body2)
                .copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}

class _PaymentHistoryTile extends StatelessWidget {
  final BookingPaymentModel payment;
  final VoidCallback? onPrint;

  const _PaymentHistoryTile({
    required this.payment,
    this.onPrint,
  });

  @override
  Widget build(BuildContext context) {
    final method = PaymentMethod.fromString(payment.paymentMethod);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(method.icon, color: AppColors.success, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment.amountFormatted ?? Formatters.currency(payment.amount),
                  style: AppTextStyles.subtitle2,
                ),
                Text(
                  '${payment.paymentMethodLabel ?? method.displayName} • ${payment.paymentDateFormatted ?? payment.paymentDate}',
                  style: AppTextStyles.caption,
                ),
                if (payment.receivedByName != null)
                  Text(
                    'by ${payment.receivedByName}',
                    style: AppTextStyles.caption,
                  ),
                if (payment.referenceNumber != null)
                  Text(
                    'Ref: ${payment.referenceNumber}',
                    style: AppTextStyles.caption,
                  ),
              ],
            ),
          ),
          if (onPrint != null)
            IconButton(
              icon: const Icon(Icons.print, size: 20),
              color: AppColors.textSecondary,
              tooltip: 'Print Receipt',
              onPressed: onPrint,
            ),
        ],
      ),
    );
  }
}

class _BookingDetailShimmer extends StatelessWidget {
  const _BookingDetailShimmer();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      children: const [
        CardShimmer(height: 100),
        SizedBox(height: 16),
        CardShimmer(height: 150),
        SizedBox(height: 16),
        CardShimmer(height: 200),
        SizedBox(height: 16),
        CardShimmer(height: 120),
      ],
    );
  }
}
