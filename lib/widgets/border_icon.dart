import 'package:flutter/material.dart';

/// Map icon with a white edge so it stays visible on a dark chart.
class BorderIcon extends StatelessWidget {
  const BorderIcon(
    this.icon, {
    super.key,
    this.color = Colors.black,
    this.size,
  });

  final IconData icon;
  final Color color;
  final double? size;

  /// White edge shared by map icons and by marks drawn on a canvas, such as traffic.
  static const List<Shadow> shadows = [
    Shadow(color: Colors.white, offset: Offset(-1.2, -1.2)),
    Shadow(color: Colors.white, offset: Offset(1.2, -1.2)),
    Shadow(color: Colors.white, offset: Offset(-1.2, 1.2)),
    Shadow(color: Colors.white, offset: Offset(1.2, 1.2)),
    Shadow(color: Colors.white, offset: Offset(0, -1.4)),
    Shadow(color: Colors.white, offset: Offset(0, 1.4)),
    Shadow(color: Colors.white, offset: Offset(-1.4, 0)),
    Shadow(color: Colors.white, offset: Offset(1.4, 0)),
  ];

  @override
  Widget build(BuildContext context) {
    return Icon(icon, color: color, size: size, shadows: shadows);
  }
}
