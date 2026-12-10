import 'dart:async';

import 'package:avaremp/chart/chart.dart';
import 'package:avaremp/chart/download.dart';
import 'package:avaremp/chart/download_screen.dart';
import 'package:avaremp/storage.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

/// On first start, downloads DatabasesX plus the Sectional, Plates, CSUP, and
/// Elevation for the current region when any of them are missing or expired.
///
/// The bar does not block the map. Later starts do not show it.
class RegionDownloadBar extends StatefulWidget {
  const RegionDownloadBar({super.key});

  @override
  State<RegionDownloadBar> createState() => _RegionDownloadBarState();
}

class _RegionDownloadBarState extends State<RegionDownloadBar> {
  bool _started = false;
  bool _visible = false;
  bool _acquiringGps = false;
  bool _cancelled = false;
  bool _regionQueued = false;
  String _regionName = "";
  VoidCallback? _gpsListener;
  final List<Chart> _charts = [];
  int _index = 0;
  int _retries = 0;
  Chart? _current;

  Completer<Position?>? _gpsWait;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _begin();
      }
    });
  }

  @override
  void dispose() {
    _cancelled = true;
    _stopGpsWait();
    final Completer<Position?>? wait = _gpsWait;
    if (wait != null && !wait.isCompleted) {
      wait.complete(null);
    }
    _current?.progress.removeListener(_onProgress);
    super.dispose();
  }

  void _stopGpsWait() {
    final VoidCallback? listener = _gpsListener;
    if (listener == null) {
      return;
    }
    Storage().gpsChange.removeListener(listener);
    _gpsListener = null;
  }

  /// The next GPS notification is the fix. The saved map center is not used.
  Future<Position?> _waitForGpsFix() {
    final Completer<Position?> done = Completer<Position?>();
    _gpsWait = done;
    void onGps() {
      _stopGpsWait();
      if (!done.isCompleted) {
        done.complete(_cancelled ? null : Storage().position);
      }
    }
    _gpsListener = onGps;
    Storage().gpsChange.addListener(onGps);
    return done.future;
  }

  Future<void> _begin() async {
    if (_started) {
      return;
    }
    _started = true;
    if (!Storage().settings.showIntro() || Storage().downloadManager.total() != 0) {
      return;
    }
    // An install that already has databases has started before.
    if (await DownloadScreenState.doDatabasesExist()) {
      Storage().settings.setIntro(false);
      return;
    }
    if (!mounted) {
      return;
    }

    // DatabasesX is not tied to a region, so it starts before GPS.
    setState(() {
      _charts.add(DownloadScreenState.getDatabasesChart());
      _visible = true;
      _acquiringGps = false;
    });
    _startNext();

    final Position? fix = await _waitForGpsFix();
    if (!mounted || fix == null || _cancelled) {
      return;
    }
    final List<Chart> regionCharts = await _regionCharts(fix.latitude, fix.longitude);
    if (!mounted || _cancelled) {
      return;
    }
    _regionQueued = true;
    final bool idle = _current == null && _index >= _charts.length;
    if (regionCharts.isEmpty) {
      if (idle) {
        _finish();
      }
      return;
    }
    setState(() {
      _charts.addAll(regionCharts);
      _acquiringGps = false;
      _visible = true;
    });
    if (idle) {
      _startNext();
    }
  }

  Future<List<Chart>> _regionCharts(double latitude, double longitude) async {
    final String region = Chart.getChartRegionFromLocation(latitude, longitude);
    if (region.isEmpty) {
      return const [];
    }
    final String prefix = region.toUpperCase();
    _regionName = DownloadScreenState.getChartByFilename("${prefix}_SEC")?.name ?? "";
    final List<Chart> needed = [];
    for (final String filename in [
      "${prefix}_SEC",
      "${prefix}_TPP",
      "${prefix}_CSUP",
      "${prefix}_ELEVATION"
    ]) {
      final Chart? chart = DownloadScreenState.getChartByFilename(filename);
      if (chart == null) {
        continue;
      }
      final String cycle = await Download.getChartCycleLocal(chart);
      final bool expired = await Download.isChartExpired(chart);
      if (cycle.isEmpty || expired) {
        needed.add(chart);
      }
    }
    return needed;
  }

  void _startNext() {
    if (_index >= _charts.length) {
      if (!_regionQueued) {
        // Database is done. Regional charts wait until GPS is acquired.
        _current = null;
        if (mounted) {
          setState(() {
            _visible = true;
            _acquiringGps = true;
          });
        }
        return;
      }
      _finish();
      return;
    }
    _current = _charts[_index];
    _retries = 0;
    _current!.progress.addListener(_onProgress);
    Storage().downloadManager.download(_current!, false, false);
    if (mounted) {
      setState(() {});
    }
  }

  void _onProgress() {
    final Chart? chart = _current;
    if (!mounted || chart == null) {
      return;
    }
    final int value = chart.progress.value;
    if (value >= 100) {
      _advance();
      return;
    }
    if (value < 0) {
      if (_retries < 1) {
        _retries++;
        // The manager is still inside the failure callback and still holds
        // this chart. Wait until it drops the chart, then try once more.
        Future.microtask(() {
          if (!mounted || !identical(_current, chart)) {
            return;
          }
          Storage().downloadManager.download(chart, false, false);
        });
      } else {
        _advance();
      }
      return;
    }
    setState(() {});
  }

  void _advance() {
    _current?.progress.removeListener(_onProgress);
    _current?.progress.value = 0;
    _current = null;
    _index++;
    _startNext();
  }

  Future<void> _finish() async {
    _current = null;
    Storage().settings.setIntro(false);
    if (mounted) {
      setState(() {
        _visible = false;
      });
    }
    await Storage().checkChartsExist();
    await Storage().checkDataExpiry();
  }

  String _message() {
    if (_acquiringGps && _current == null) {
      return "acquiring gps";
    }
    if (_regionQueued && _index > 0 && _regionName.isNotEmpty) {
      return "Downloading $_regionName data...";
    }
    return "Downloading data...";
  }

  double _fraction() {
    final int value = (_current?.progress.value ?? 0).clamp(0, 100);
    if (!_regionQueued) {
      return value / 100.0;
    }
    final int total = _charts.length;
    if (total == 0) {
      return 0;
    }
    return (_index + value / 100.0) / total;
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: Material(
        color: Colors.black.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _message(),
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: _acquiringGps ? null : _fraction(),
                color: Colors.white,
                backgroundColor: Colors.white24,
                minHeight: 4,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
