import 'dart:async';

import 'package:flutter/foundation.dart';

/// Keeps database files closed while a download replaces them.
///
/// Windows refuses to replace a file that another handle still has open.
/// Overlapping downloads share one hold, and the files stay closed until the
/// last download finishes.
class DatabaseReplace {
  static int _holders = 0;
  static bool _active = false;
  static Future<void>? _holding;
  static final List<Future<void> Function()> _releasers = <Future<void> Function()>[];

  /// Fired when the last replace finishes, so the map can open the new files.
  static final ValueNotifier<int> resumed = ValueNotifier<int>(0);

  static bool get active => _active;

  static void addReleaser(Future<void> Function() fn) {
    if (!_releasers.contains(fn)) {
      _releasers.add(fn);
    }
  }

  static void removeReleaser(Future<void> Function() fn) {
    _releasers.remove(fn);
  }

  static Future<void> begin(Future<void> Function() closeFiles) async {
    _holders++;
    _active = true;
    if (_holders == 1) {
      _holding = _close(closeFiles);
    }
    await _holding;
  }

  static Future<void> _close(Future<void> Function() closeFiles) async {
    for (final Future<void> Function() fn in List<Future<void> Function()>.of(_releasers)) {
      try {
        await fn();
      }
      catch (_) {}
    }
    await closeFiles();
  }

  static Future<void> end(Future<void> Function() reopen) async {
    if (_holders == 0) {
      return;
    }
    _holders--;
    if (_holders > 0) {
      return;
    }
    try {
      await reopen();
    }
    finally {
      _active = false;
      _holding = null;
      resumed.value++;
    }
  }
}
