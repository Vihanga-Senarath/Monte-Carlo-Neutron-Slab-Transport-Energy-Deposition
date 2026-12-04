import 'package:material_ui/material_ui.dart';
import 'package:ui/enums/element_category.dart';

extension ElementCategoryStyle on ElementCategory {
  Color neoBrutalistFill(ColorScheme colorScheme) {
    switch (this) {
      case ElementCategory.alkaliMetal:
        return const Color(0xFFFFB703); // Warm amber-gold
      case ElementCategory.alkalineEarthMetal:
        return const Color(0xFFFFD166); // Bright sun yellow
      case ElementCategory.transitionMetal:
        return const Color(0xFFC7CEEA); // Crisp periwinkle
      case ElementCategory.metalloid:
        return const Color(0xFFB7E4C7); // Neo-brutalist sage-mint
      case ElementCategory.otherMetal:
        return const Color(0xFF90E0EF); // Sky cyan
      case ElementCategory.otherNonmetal:
        return const Color(0xFFFF8FA3); // Punch coral-pink
      case ElementCategory.halogen:
        return const Color(0xFFFF9F1C); // Vivid tangerine
      case ElementCategory.nobleGas:
        return const Color(0xFFE0AAFF); // Electric lilac
      case ElementCategory.lanthanoid:
        return const Color(0xFFD8F3DC); // Soft neo-lime
      case ElementCategory.actinoid:
        return const Color(0xFFF4A261); // Warm terracotta
    }
  }
}
