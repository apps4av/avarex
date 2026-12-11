import 'package:avaremp/chart/chart.dart';
import 'package:avaremp/chart/download_screen.dart';
import 'package:avaremp/storage.dart';
import 'package:flutter/material.dart';

/// When DatabasesX is missing, downloads it and shows progress.
///
/// The circle does not block the map. A start that already has the database
/// does not show it.
class RegionDownloadBar extends StatefulWidget {
  const RegionDownloadBar({super.key});

  @override
  State<RegionDownloadBar> createState() => _RegionDownloadBarState();
}

class _RegionDownloadBarState extends State<RegionDownloadBar> {
  bool _started = false;
  bool _visible = false;
  int _retries = 0;
  Chart? _current;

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
    _current?.progress.removeListener(_onProgress);
    super.dispose();
  }

  Future<void> _begin() async {
    if (_started) {
      return;
    }
    _started = true;
    if (Storage().downloadManager.total() != 0) {
      return;
    }
    // Already on disk: nothing to fetch.
    if (await DownloadScreenState.doDatabasesExist()) {
      return;
    }
    if (!mounted) {
      return;
    }

    final Chart chart = DownloadScreenState.getDatabasesChart();
    _current = chart;
    _retries = 0;
    chart.progress.addListener(_onProgress);
    Storage().downloadManager.download(chart, false, false);
    setState(() {
      _visible = true;
    });
  }

  void _onProgress() {
    final Chart? chart = _current;
    if (!mounted || chart == null) {
      return;
    }
    final int value = chart.progress.value;
    if (value >= 100) {
      _finish();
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
        _finish();
      }
      return;
    }
    setState(() {});
  }

  Future<void> _finish() async {
    _current?.progress.removeListener(_onProgress);
    _current?.progress.value = 0;
    _current = null;
    if (mounted) {
      setState(() {
        _visible = false;
      });
    }
    await Storage().checkChartsExist();
    await Storage().checkDataExpiry();
  }

  double _fraction() {
    return (_current?.progress.value ?? 0).clamp(0, 100) / 100.0;
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              value: _fraction(),
              strokeWidth: 6,
              backgroundColor: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            "Downloading",
            style: TextStyle(
              color: Colors.black,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
