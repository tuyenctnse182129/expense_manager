import 'package:flutter/material.dart';

class ExpenseCategory {
  final String key;
  final String label;
  final String emoji;
  final IconData icon;
  final Color color;
  final bool isActive;

  const ExpenseCategory({
    required this.key,
    required this.label,
    required this.emoji,
    required this.icon,
    required this.color,
    this.isActive = true,
  });

  factory ExpenseCategory.fromRow(Map<String, dynamic> row) => ExpenseCategory(
    key: row['key'] as String,
    label: row['label'] as String,
    emoji: row['emoji'] as String,
    icon:
        values.where((c) => c.key == row['key']).firstOrNull?.icon ??
        Icons.receipt,
    color: Color(row['color_value'] as int),
    isActive: (row['is_active'] as int) == 1,
  );

  static const List<ExpenseCategory> values = [
    ExpenseCategory(
      key: 'drink',
      label: 'Thức uống',
      emoji: '🍹',
      icon: Icons.local_drink,
      color: Color(0xFF81D4FA), // Soft Sky Blue
    ),
    ExpenseCategory(
      key: 'snack',
      label: 'Ăn vặt',
      emoji: '🍧',
      icon: Icons.cookie,
      color: Color(0xFFFFCC80), // Soft Peach / Orange
    ),
    ExpenseCategory(
      key: 'lunch',
      label: 'Ăn trưa',
      emoji: '🍛',
      icon: Icons.lunch_dining,
      color: Color(0xFFFFAB91), // Soft Coral
    ),
    ExpenseCategory(
      key: 'breakfast',
      label: 'Ăn sáng',
      emoji: '🥐',
      icon: Icons.free_breakfast,
      color: Color(0xFFFFE082), // Soft Butter Yellow
    ),
    ExpenseCategory(
      key: 'dinner',
      label: 'Ăn tối',
      emoji: '🍱',
      icon: Icons.dinner_dining,
      color: Color(0xFFEF9A9A), // Soft Rose Red
    ),
    ExpenseCategory(
      key: 'grocery',
      label: 'Đi chợ',
      emoji: '🛒',
      icon: Icons.shopping_cart,
      color: Color(0xFFA5D6A7), // Soft Mint Green
    ),
    ExpenseCategory(
      key: 'decor',
      label: 'Decor',
      emoji: '🛋️',
      icon: Icons.home,
      color: Color(0xFFCE93D8), // Soft Lavender Purple
    ),
    ExpenseCategory(
      key: 'clothing',
      label: 'Quần áo',
      emoji: '👗',
      icon: Icons.checkroom,
      color: Color(0xFFF48FB1), // Soft Pastel Pink
    ),
    ExpenseCategory(
      key: 'plants',
      label: 'Cây xanh',
      emoji: '🪴',
      icon: Icons.eco,
      color: Color(0xFFB2DFDB), // Soft Sage Green
    ),
    ExpenseCategory(
      key: 'shopping',
      label: 'Mua sắm',
      emoji: '🛍️',
      icon: Icons.shopping_bag,
      color: Color(0xFFB39DDB), // Soft Violet
    ),
    ExpenseCategory(
      key: 'travel',
      label: 'Du lịch',
      emoji: '✈️',
      icon: Icons.flight,
      color: Color(0xFF80DEEA), // Soft Cyan
    ),
    ExpenseCategory(
      key: 'transport',
      label: 'Di chuyển',
      emoji: '🛵',
      icon: Icons.directions_car,
      color: Color(0xFF9FA8DA), // Soft Periwinkle
    ),
    ExpenseCategory(
      key: 'education',
      label: 'Học tập',
      emoji: '📚',
      icon: Icons.school,
      color: Color(0xFF80CBC4), // Soft Teal
    ),
    ExpenseCategory(
      key: 'beauty',
      label: 'Thẩm mỹ',
      emoji: '💋',
      icon: Icons.spa,
      color: Color(0xFFFF80AB), // Soft Blush
    ),
    ExpenseCategory(
      key: 'custom',
      label: 'Khác',
      emoji: '✨',
      icon: Icons.receipt,
      color: Color(0xFFB0BEC5), // Soft Slate Gray
    ),
  ];

  static IconData getIcon(String? key) {
    final match = values.firstWhere(
      (c) => c.key == key,
      orElse: () => values.last,
    );
    return match.icon;
  }

  static String getEmoji(String? key) {
    final match = values.firstWhere(
      (c) => c.key == key,
      orElse: () => values.last,
    );
    return match.emoji;
  }

  static String getLabel(String? key) {
    final match = values.firstWhere(
      (c) => c.key == key,
      orElse: () => values.last,
    );
    return match.label;
  }

  static Color getColor(String? key) {
    final match = values.firstWhere(
      (c) => c.key == key,
      orElse: () => values.last,
    );
    return match.color;
  }
}

class ExpenseCategoryAvatar extends StatelessWidget {
  const ExpenseCategoryAvatar({
    super.key,
    required this.category,
    this.size = 16,
  });

  final ExpenseCategory category;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: category.color.withValues(alpha: 0.2),
      shape: BoxShape.circle,
    ),
    child: Text(category.emoji, style: TextStyle(fontSize: size)),
  );
}
