import 'package:flutter/material.dart';

/// Centered empty-state message for PLAN, PLATE, CSUP, FIND, saved plans,
/// the Navigation Log, the altitude profile, IFR ATC routes, Log Book,
/// Apps4Av Messages, Aircraft Scheduler, Community, airport Business, PLAN Manage,
/// Check Lists, and My Aircraft.
/// Icon and font sizes are shared so those screens match when content is missing.
class TabEmptyMessage extends StatelessWidget {
  const TabEmptyMessage({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  static const double iconSize = 64;
  static const double titleFontSize = 18;
  static const double subtitleFontSize = 14;

  @override
  Widget build(BuildContext context) {
    final Color color = Theme.of(context).colorScheme.outline;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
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
          if (action != null) ...[
            const SizedBox(height: 8),
            action!,
          ],
        ],
      ),
    );
  }
}
