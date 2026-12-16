import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';

class TransactionsPage extends StatelessWidget {
  const TransactionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: GridView.extent(
                // 2 columns on a phone, more on wider screens.
                maxCrossAxisExtent: 280,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.1,
                children: [
                  _TransactionCard(
                    icon: Icons.book,
                    label: 'Bookings',
                    subtitle: 'Pooja bookings',
                    color: Colors.blue,
                    onTap: () => context.push('/bookings'),
                  ),
                  _TransactionCard(
                    icon: Icons.volunteer_activism,
                    label: 'Donations',
                    subtitle: 'Manage donations',
                    color: Colors.green,
                    onTap: () => context.push('/donations'),
                  ),
                  _TransactionCard(
                    icon: Icons.shopping_cart,
                    label: 'Purchases',
                    subtitle: 'Temple purchases',
                    color: Colors.purple,
                    onTap: () => context.push('/purchases'),
                  ),
                  _TransactionCard(
                    icon: Icons.receipt_long,
                    label: 'Expenses',
                    subtitle: 'Track expenses',
                    color: Colors.red,
                    onTap: () => context.push('/expenses'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _TransactionCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: AppTextStyles.subtitle1,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
