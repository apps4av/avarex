import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

class Saa {
  final String designator;
  final String name;
  final String frequencyTx;
  final String frequencyRx;
  final String upperLimit;
  final String lowerLimit;
  final String beginTime;
  final String endTime;
  final String beginDay;
  final String endDay;
  final String day;
  final LatLng coordinate;

  Saa({
    required this.designator,
    required this.name,
    required this.frequencyTx,
    required this.frequencyRx,
    required this.coordinate,
    required this.upperLimit,
    required this.lowerLimit,
    required this.beginTime,
    required this.endTime,
    required this.beginDay,
    required this.endDay,
    required this.day});

  factory Saa.fromMap(Map<String, dynamic> maps) {
    return Saa(
      designator : maps['designator'] as String,
      name : maps['name'] as String,
      frequencyTx: maps['FreqTx'] as String,
      frequencyRx: maps['FreqRx'] as String,
      day: maps['day'] as String,
      upperLimit: maps['upperlimit'] as String,
      lowerLimit: maps['lowerlimit'] as String,
      beginTime: maps['begintime'] as String,
      endTime: maps['endtime'] as String,
      beginDay: maps['beginday'] as String,
      endDay: maps['endday'] as String,
      coordinate: LatLng(maps['lat'] as double, maps['lon'] as double));
  }

  Widget toWidget() {
    int cut = day.toLowerCase().indexOf("altitudes. ");
    String abbreviated = day;
    if(cut > 0) {
      abbreviated = day.substring(cut + "altitudes. ".length);
    }
    const TextStyle style = TextStyle(fontSize: 20);
    const TextStyle bold = TextStyle(fontSize: 20, fontWeight: FontWeight.bold);
    // create a table widget
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1),
        1: FlexColumnWidth(2)
      },
      children: [
        TableRow(
          children: [
            const Text("Designator", style: bold),
            Text(designator, style: bold)
          ]
        ),
        TableRow(
          children: [
            const Text("Name", style: style),
            Text(name, style: style)
          ]
        ),
        TableRow(
          children: [
            const Text("Freq. TX", style: style),
            Text(frequencyTx, style: style)
          ]
        ),
        TableRow(
          children: [
            const Text("Freq. RX", style: style),
            Text(frequencyRx, style: style)
          ]
        ),
        TableRow(
          children: [
            const Text("Top", style: style),
            Text(upperLimit, style: style)
          ]
        ),
        TableRow(
          children: [
            const Text("Bottom", style: style),
            Text(lowerLimit, style: style)
          ]
        ),
        TableRow(
          children: [
            const Text("Begin Hour", style: style),
            Text(beginTime, style: style)
          ]
        ),
        TableRow(
          children: [
            const Text("End Hour", style: style),
            Text(endTime, style: style)
          ]
        ),
        TableRow(
          children: [
            const Text("Begin Day", style: style),
            Text(beginDay, style: style)
          ]
        ),
        TableRow(
          children: [
            const Text("End Day", style: style),
            Text(endDay, style: style)
          ]
        ),
        TableRow(
          children: [
            const Text("Description", style: style),
            Text(abbreviated, style: style)
          ]
        )
      ]
    );

  }
}