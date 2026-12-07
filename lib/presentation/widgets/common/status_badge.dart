import 'package:flutter/material.dart';

import '../../../config/theme/app_theme.dart';
import '../../../shared/enums/booking_status.dart';
import '../../../shared/enums/payment_status.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final bool small;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.small = false,
  });

  factory StatusBadge.bookingStatus(BookingStatus status, {bool small = false}) {
    return StatusBadge(
      label: status.displayName,
      color: status.color,
      icon: status.icon,
      small: small,
    );
  }

  factory StatusBadge.paymentStatus(PaymentStatus status, {bool small = false}) {
    return StatusBadge(
      label: status.displayName,
      color: status.color,
      icon: status.icon,
      small: small,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 6 : 10,
        vertical: small ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(small ? 4 : 6),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: small ? 12 : 14,
              color: color,
            ),
            SizedBox(width: small ? 2 : 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: small ? 10 : 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
