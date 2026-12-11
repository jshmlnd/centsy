import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';

/// Icon keys stored in the database, mapped to Material icons. Unknown keys fall back.
const categoryIcons = <String, IconData>{
  'restaurant': Icons.restaurant,
  'shopping_basket': Icons.shopping_basket,
  'directions_bus': Icons.directions_bus,
  'receipt_long': Icons.receipt_long,
  'wifi': Icons.wifi,
  'shopping_bag': Icons.shopping_bag,
  'local_hospital': Icons.local_hospital,
  'school': Icons.school,
  'movie': Icons.movie,
  'spa': Icons.spa,
  'more_horiz': Icons.more_horiz,
  'payments': Icons.payments,
  'laptop': Icons.laptop,
  'home': Icons.home,
  'pets': Icons.pets,
  'flight': Icons.flight,
  'fitness_center': Icons.fitness_center,
  'card_giftcard': Icons.card_giftcard,
  'local_cafe': Icons.local_cafe,
  'savings': Icons.savings,
};

class CategoryIcon extends StatelessWidget {
  const CategoryIcon(this.category, {super.key, this.size = 40});
  final TxnCategory? category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Color(category?.colorValue ?? 0xFF64748B);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(
        categoryIcons[category?.icon] ?? Icons.label,
        color: color,
        size: size * 0.5,
      ),
    );
  }
}
