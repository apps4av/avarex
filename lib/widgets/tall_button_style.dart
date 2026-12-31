import 'package:flutter/material.dart';

/// Shared size and text for the FIND, PLAN, and long-press action rows.
class TallButtonStyle {
  static const double height = 52;
  static const double fontSize = 16;
  static const EdgeInsets padding = EdgeInsets.symmetric(horizontal: 16, vertical: 14);

  static ButtonStyle of(BuildContext context, {bool selected = false}) {
    return TextButton.styleFrom(
      backgroundColor: selected ? Theme.of(context).colorScheme.primaryContainer : null,
      minimumSize: const Size(0, height),
      padding: padding,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: const TextStyle(fontSize: fontSize),
    );
  }
}
