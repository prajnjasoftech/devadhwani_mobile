import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../bloc/booking/create_booking_bloc.dart';

class AmountSummaryRow extends StatelessWidget {
  const AmountSummaryRow({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CreateBookingBloc, CreateBookingState>(
      buildWhen: (prev, curr) =>
          prev.unitAmount != curr.unitAmount ||
          prev.quantity != curr.quantity ||
          prev.beneficiaries != curr.beneficiaries ||
          prev.frequency != curr.frequency ||
          prev.startDate != curr.startDate ||
          prev.endDate != curr.endDate,
      builder: (context, state) {
        if (state.poojaId == null || state.unitAmount == 0) {
          return const SizedBox.shrink();
        }

        final devoteeCount =
            state.beneficiaries.isEmpty ? 1 : state.beneficiaries.length;
        final occurrences = state.occurrences;
        final total = state.totalAmount;

        // Build formula string
        final parts = <String>[];
        parts.add(Formatters.currency(state.unitAmount));

        if (state.quantity > 1) {
          parts.add('${state.quantity} qty');
        }

        if (devoteeCount > 1) {
          parts.add('$devoteeCount devotees');
        }

        if (occurrences > 1) {
          parts.add('$occurrences ${_getOccurrenceLabel(state.frequency)}');
        }

        final formulaText = parts.join(' x ');

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.primary.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Formula breakdown
              if (parts.length > 1)
                Text(
                  formulaText,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              const SizedBox(height: 4),
              // Total
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Amount',
                    style: AppTextStyles.subtitle1,
                  ),
                  Text(
                    Formatters.currency(total),
                    style: AppTextStyles.headline3.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  String _getOccurrenceLabel(String frequency) {
    switch (frequency) {
      case 'daily':
        return 'days';
      case 'weekly':
        return 'weeks';
      case 'monthly':
        return 'months';
      default:
        return 'times';
    }
  }
}

class BalanceDisplay extends StatelessWidget {
  final double totalAmount;
  final double paymentAmount;

  const BalanceDisplay({
    super.key,
    required this.totalAmount,
    required this.paymentAmount,
  });

  @override
  Widget build(BuildContext context) {
    final balance = totalAmount - paymentAmount;
    final isFullPayment = balance <= 0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isFullPayment
            ? AppColors.success.withOpacity(0.1)
            : AppColors.warning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                isFullPayment ? Icons.check_circle : Icons.pending,
                color: isFullPayment ? AppColors.success : AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                isFullPayment ? 'Fully Paid' : 'Balance Due',
                style: AppTextStyles.subtitle2.copyWith(
                  color: isFullPayment ? AppColors.success : AppColors.warning,
                ),
              ),
            ],
          ),
          Text(
            isFullPayment ? Formatters.currency(0) : Formatters.currency(balance),
            style: AppTextStyles.subtitle1.copyWith(
              color: isFullPayment ? AppColors.success : AppColors.error,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
