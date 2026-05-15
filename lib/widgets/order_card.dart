import 'package:flutter/material.dart';
import '../core/utils/formatters.dart';

class OrderCard extends StatelessWidget {
  final String orderId;
  final String status;
  final double totalAmount;
  final DateTime date;
  final VoidCallback? onTap;

  const OrderCard({
    super.key,
    required this.orderId,
    required this.status,
    required this.totalAmount,
    required this.date,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color statusColor = Theme.of(context).colorScheme.primary;
    if (status.toLowerCase() == 'delivered') {
      statusColor = Theme.of(context).colorScheme.secondary;
    } else if (status.toLowerCase() == 'cancelled') {
      statusColor = Theme.of(context).colorScheme.error;
    }

    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text(
          'Order #$orderId',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(Formatters.date(date)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              Formatters.currency(totalAmount),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              status,
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
