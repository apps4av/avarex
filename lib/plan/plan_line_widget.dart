import 'package:avaremp/destination/destination_calculations.dart';
import 'package:flutter/material.dart';

import 'package:avaremp/constants.dart';
import 'package:avaremp/destination/destination.dart';

class PlanLineWidget extends StatelessWidget {
  final Destination destination;
  final int altitude;

  const PlanLineWidget({
    super.key,
    required this.destination,
    required this.altitude,
  });

  @override
  Widget build(BuildContext context) {
    final TextStyle style = PlanLineWidgetState.cellStyle(context);
    return Row(children: [
      ...PlanLineWidgetState.calculationCells(destination.calculations, style),
      Expanded(flex: 1, child: Text(altitude.toString(), style: style)),
    ]);
  }
}

/// Shared PLAN column layout used by the heading, totals, and waypoint rows.
class PlanLineWidgetState {
  /// Dist, Crs, Time, Alt share the row. Size type from the screen width so
  /// the remaining columns use the space left after GSpd, Fuel, and the icons.
  static TextStyle cellStyle(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final double fontSize = (width / 4 / 4.2).clamp(16.0, 22.0);
    return TextStyle(
      fontSize: fontSize,
      color: DefaultTextStyle.of(context).style.color,
      height: 1.15,
    );
  }

  static Widget getHeading() {
    return Builder(builder: (BuildContext context) {
      final TextStyle style = cellStyle(context).copyWith(fontWeight: FontWeight.bold);
      return Row(children: [
        Expanded(flex: 1, child: Text("Dist", style: style)),
        Expanded(flex: 1, child: Text("Crs", style: style)),
        Expanded(flex: 1, child: Text("Time", style: style)),
        Expanded(flex: 1, child: Text("Alt", style: style)),
      ]);
    });
  }

  static List<Widget> calculationCells(DestinationCalculations? calculations, TextStyle style) {
    if (calculations == null) {
      return [
        Expanded(flex: 1, child: Text("---", style: style)),
        Expanded(flex: 1, child: Text("---", style: style)),
        Expanded(flex: 1, child: Text("--:--", style: style)),
      ];
    }
    return [
      Expanded(flex: 1, child: Text(calculations.distance.round().toString(), style: style)),
      Expanded(flex: 1, child: Text(calculations.course.round().toString(), style: style)),
      Expanded(flex: 1, child: Text(Constants.secondsToHHmm(calculations.time.round()), style: style)),
    ];
  }

  static Widget getFieldsFromCalculations(DestinationCalculations? calculations, {Widget? altitudeCell}) {
    return Builder(builder: (BuildContext context) {
      final TextStyle style = cellStyle(context);
      return Row(children: [
        ...calculationCells(calculations, style),
        Expanded(flex: 1, child: altitudeCell ?? const SizedBox.shrink()),
      ]);
    });
  }
}
