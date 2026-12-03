import 'package:flutter/material.dart';

import '../models.dart';
import 'app_widgets.dart';

class DashboardTab extends StatelessWidget {
  const DashboardTab({
    super.key,
    required this.username,
    required this.ingredients,
    required this.onScan,
    required this.onOpenIngredients,
    required this.onOpenRecipes,
  });

  final String username;
  final List<Ingredient> ingredients;
  final VoidCallback onScan;
  final VoidCallback onOpenIngredients;
  final VoidCallback onOpenRecipes;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
      children: [
        Text(
          'Xin chào, $username 👋',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800, fontSize: 20),
        ),
        const SizedBox(height: 3),
        Text(
          'Hôm nay mình cùng nấu món gì nhỉ?',
          style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF20724D),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9C83F),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 13,
                      color: Color(0xFF755500),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'AI nhận diện',
                      style: TextStyle(
                        color: Color(0xFF755500),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Khám phá nguyên liệu\ntrong tủ lạnh',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Chụp ảnh để AI nhận diện và gợi ý món ngon.',
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: onScan,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Chụp ảnh nguyên liệu'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(42),
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF20724D),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SummaryCard(
                icon: Icons.kitchen_outlined,
                count: '${ingredients.length}',
                label: 'Nguyên liệu',
                onTap: onOpenIngredients,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SummaryCard(
                icon: Icons.restaurant_menu,
                count: 'AI',
                label: 'Gợi ý món ăn',
                onTap: onOpenRecipes,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Trong tủ lạnh',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            TextButton(
              onPressed: onOpenIngredients,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: const Color(0xFF20724D),
              ),
              child: const Text('Xem tất cả', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
        if (ingredients.isEmpty)
          const EmptyHint(
            icon: Icons.kitchen_outlined,
            message:
                'Chưa có nguyên liệu. Hãy thêm thủ công hoặc chụp ảnh nhé!',
          )
        else
          Wrap(
            spacing: 5,
            runSpacing: 2,
            children: ingredients
                .take(8)
                .map(
                  (item) => Chip(
                    avatar: Text(
                      ingredientEmoji(item.name),
                      style: const TextStyle(fontSize: 11),
                    ),
                    label: Text(
                      '${item.name} · ${formatQuantity(item.quantity)} ${item.unit}',
                    ),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFE7EAE4)),
                    visualDensity: VisualDensity.compact,
                    labelStyle: const TextStyle(fontSize: 10),
                  ),
                )
                .toList(),
          ),
      ],
    );
  }
}
