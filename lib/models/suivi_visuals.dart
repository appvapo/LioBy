import 'package:flutter/material.dart';
import 'package:lioby/models/suivi_models.dart';

class SuiviVisuals {
  const SuiviVisuals._();

  static String emojiFor(SuiviType type) {
    switch (type) {
      case SuiviType.couche:
        return '🧷';
      case SuiviType.biberon:
        return '🍼';
      case SuiviType.allaitement:
        return '🤱';
      case SuiviType.lit:
        return '🛏️';
    }
  }

  static Color colorFor(SuiviType type) {
    switch (type) {
      case SuiviType.couche:
        return Colors.blue;
      case SuiviType.biberon:
        return Colors.green;
      case SuiviType.allaitement:
        return Colors.pink;
      case SuiviType.lit:
        return const Color(0xFFC7B8EA); // pastel lavender
    }
  }
}
