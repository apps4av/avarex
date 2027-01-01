import 'package:flutter/material.dart';

/// Centered empty-state message for PLAN, PLATE, CSUP, and FIND.
/// Icon and font sizes are shared so those tabs match when content is missing.
class TabEmptyMessage extends StatelessWidget {
  const TabEmptyMessage({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  static const double iconSize = 64;
  static const double titleFontSize = 18;
  static const double subtitleFontSize = 14;

  @override
  Widget build(BuildContext context) {
    final Color color = Theme.of(context).colorScheme.outline;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: iconSize, color: color),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: titleFontSize, color: color),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: subtitleFontSize, color: color),
            ),
          ],
        ],
      ),
    );
  }
}
