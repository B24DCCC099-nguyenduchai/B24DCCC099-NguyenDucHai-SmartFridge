import 'package:flutter/material.dart';

class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.icon,
    required this.count,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String count;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          child: Row(
            children: [
              Icon(
                icon,
                color: Theme.of(context).colorScheme.primary,
                size: 21,
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    count,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  Text(
                    label,
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 10),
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

class EmptyHint extends StatelessWidget {
  const EmptyHint({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 42, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 10),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade700),
        ),
      ],
    );
  }
}

String formatQuantity(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString();

String ingredientEmoji(String name) {
  final normalized = name.toLowerCase();
  if (normalized.contains('trứng')) return '🥚';
  if (normalized.contains('cà chua')) return '🍅';
  if (normalized.contains('thịt bò') || normalized.contains('bò')) return '🥩';
  if (normalized.contains('gà')) return '🍗';
  if (normalized.contains('cà rốt')) return '🥕';
  if (normalized.contains('cải') || normalized.contains('rau')) return '🥬';
  if (normalized.contains('hành')) return '🧅';
  if (normalized.contains('tỏi')) return '🧄';
  if (normalized.contains('sữa')) return '🥛';
  if (normalized.contains('cá')) return '🐟';
  if (normalized.contains('khoai')) return '🥔';
  if (normalized.contains('nấm')) return '🍄';
  return '🥗';
}
