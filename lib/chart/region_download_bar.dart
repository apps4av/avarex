import 'package:avaremp/chart/chart.dart';
import 'package:avaremp/chart/download.dart';
import 'package:avaremp/chart/download_screen.dart';
import 'package:avaremp/storage.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

/// Downloads DatabasesX, then the GPS region's sectional, plates, CSUP, and
/// elevation. Sits above Menu and does not block the map.
class RegionDownloadBar extends StatefulWidget {
  const RegionDownloadBar({super.key});

  @override
  State<RegionDownloadBar> createState() => _RegionDownloadBarState();
}

class _RegionDownloadBarState extends State<RegionDownloadBar> {
  bool _started = false;
  bool _visible = false;
  bool _haveFix = false;
  bool _scheduling = false;
  bool _regionQueued = false;
  int _retries = 0;
  Chart? _current;
  final List<Chart> _pending = [];
  double _seenLat = 0;
  double _seenLon = 0;

  @override
  void initState() {
    super.initState();
    final Position position = Storage().position;
    _seenLat = position.latitude;
    _seenLon = position.longitude;
    Storage().gpsChange.addListener(_onGps);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _begin();
      }
    });
  }

  @override
  void dispose() {
    Storage().gpsChange.removeListener(_onGps);
    _current?.progress.removeListener(_onProgress);
    super.dispose();
  }

  void _onGps() {
    final Position position = Storage().position;
    if (position.latitude == _seenLat && position.longitude == _seenLon) {
      return;
    }
    _seenLat = position.latitude;
    _seenLon = position.longitude;
    _haveFix = true;
    _queueRegion();
  }

  Future<void> _begin() async {
    if (_started) {
      return;
    }
    _started = true;
    if (Storage().downloadManager.total() != 0) {
      return;
    }
    if (Storage().settings.isHomeRegionDownloaded() && await DownloadScreenState.doDatabasesExist()) {
      return;
    }
    if (!await DownloadScreenState.doDatabasesExist()) {
      _download(DownloadScreenState.getDatabasesChart());
      return;
    }
    await _queueRegion();
  }

  // Startup position is the last map center (a default on a new install), so
  // the region waits until GPS reports a different point.
  Future<void> _queueRegion() async {
    if (_scheduling || _regionQueued || !_haveFix || _current != null || !mounted) {
      return;
    }
    if (Storage().settings.isHomeRegionDownloaded()) {
      return;
    }
    _scheduling = true;
    final bool databases = await DownloadScreenState.doDatabasesExist();
    if (!mounted || !databases) {
      _scheduling = false;
      return;
    }
    final Position position = Storage().position;
    final String code = Chart.getChartRegionFromLocation(position.latitude, position.longitude);
    if (code.isEmpty) {
      _scheduling = false;
      return;
    }
    _regionQueued = true;
    _scheduling = false;
    for (Chart chart in DownloadScreenState.chartsForRegion(code)) {
      if ((await Download.getChartCycleLocal(chart)).isEmpty) {
        _pending.add(chart);
      }
    }
    if (!mounted) {
      return;
    }
    _downloadNext();
  }

  void _downloadNext() {
    if (_pending.isEmpty) {
      Storage().settings.setHomeRegionDownloaded();
      _hide();
      return;
    }
    _download(_pending.removeAt(0));
  }

  void _download(Chart chart) {
    _current = chart;
    _retries = 0;
    chart.progress.addListener(_onProgress);
    Storage().downloadManager.download(chart, false, false);
    if (mounted) {
      setState(() {
        _visible = true;
      });
    }
  }

  void _onProgress() {
    final Chart? chart = _current;
    if (!mounted || chart == null) {
      return;
    }
    final int value = chart.progress.value;
    if (value >= 100) {
      _advance(chart, true);
      return;
    }
    if (value < 0) {
      if (_retries < 1) {
        _retries++;
        Future.microtask(() {
          if (!mounted || !identical(_current, chart)) {
            return;
          }
          Storage().downloadManager.download(chart, false, false);
        });
      } else {
        _advance(chart, false);
      }
      return;
    }
    setState(() {});
  }

  Future<void> _advance(Chart chart, bool ok) async {
    chart.progress.removeListener(_onProgress);
    chart.progress.value = 0;
    if (!identical(_current, chart)) {
      return;
    }
    _current = null;
    if (chart.filename == "databasesx") {
      await Storage().checkChartsExist();
      await Storage().checkDataExpiry();
      if (ok) {
        await _queueRegion();
      }
      if (_current == null && mounted) {
        _hide();
      }
      return;
    }
    _downloadNext();
  }

  void _hide() {
    if (mounted) {
      setState(() {
        _visible = false;
      });
    }
  }

  String _caption() {
    final String filename = _current?.filename ?? "";
    final String name = _current?.name ?? "";
    if (filename.endsWith("_SEC")) {
      return "$name sectional";
    }
    if (filename.endsWith("_TPP")) {
      return "$name plates";
    }
    if (filename.endsWith("_CSUP")) {
      return "$name CSUP";
    }
    if (filename.endsWith("_ELEVATION")) {
      return "$name elevation";
    }
    return name;
  }

  double _fraction() {
    return (_current?.progress.value ?? 0).clamp(0, 100) / 100.0;
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) {
      return const SizedBox.shrink();
    }
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(context, "/download");
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        color: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                value: _fraction(),
                strokeWidth: 2,
                backgroundColor: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              _caption(),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
