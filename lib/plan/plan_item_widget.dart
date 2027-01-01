import 'plan_line_widget.dart';
import 'package:avaremp/plan/waypoint.dart';
import 'package:avaremp/storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:avaremp/constants.dart';
import 'package:avaremp/destination/destination.dart';

class PlanItemWidget extends StatefulWidget {
  final Waypoint waypoint;
  final bool current;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onInsertBefore;
  final VoidCallback onInsertAfter;

  const PlanItemWidget({
    super.key,
    required this.waypoint,
    required this.current,
    required this.onTap,
    required this.onDelete,
    required this.onInsertBefore,
    required this.onInsertAfter,
  });

  @override
  State<StatefulWidget> createState() => PlanItemWidgetState();
}

class PlanItemWidgetState extends State<PlanItemWidget> {
  /// Name plus the ACTIVE badge, kept inside the tile width. A plain [Row] lets a long procedure name paint past the edge.
  int _routeIndex() {
    final route = Storage().route;
    for (int index = 0; index < route.length; index++) {
      if (route.getWaypointAt(index) == widget.waypoint) {
        return index;
      }
    }
    return -1;
  }

  Color _planLegColor({int? fixIndex}) {
    final int currentIndex = Storage().route.currentWaypointIndex;
    final int index = _routeIndex();
    if (currentIndex < 0 || index < 0) {
      return Constants.planNextColor;
    }
    if (index < currentIndex) {
      return Constants.planPassedColor;
    }
    if (index > currentIndex) {
      return Constants.planNextColor;
    }
    if (fixIndex == null) {
      return Constants.planCurrentColor;
    }
    final int currentFix = widget.waypoint.currentDestinationIndex;
    if (fixIndex < currentFix) {
      return Constants.planPassedColor;
    }
    if (fixIndex > currentFix) {
      return Constants.planNextColor;
    }
    return Constants.planCurrentColor;
  }

  /// Name plus the ACTIVE badge, kept inside the tile width. A plain [Row] lets a long procedure name paint past the edge.
  Widget _waypointTitle(
    String name, {
    bool current = false,
    bool emphasize = true,
  }) {
    final Color primaryColor = Theme.of(context).colorScheme.primary;
    final Color currentColor = Constants.planCurrentColor;
    final double fontSize =
        PlanLineWidgetState.cellStyle(context).fontSize ?? 16;
    final bool highlight = current || widget.current && emphasize;
    final Text label = Text(
      name,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontWeight:
            emphasize || highlight ? FontWeight.bold : FontWeight.normal,
        fontSize: fontSize,
        color: highlight ? currentColor : primaryColor,
      ),
    );
    if (!(widget.current && emphasize)) {
      return label;
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        const double badgeSlot = 72;
        final double nameWidth = constraints.maxWidth.isFinite
            ? (constraints.maxWidth - badgeSlot)
                .clamp(0, constraints.maxWidth)
                .toDouble()
            : 0;
        return Row(
          children: [
            SizedBox(width: nameWidth, child: label),
            const SizedBox(width: 8),
            SizedBox(
              width: badgeSlot - 8,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: currentColor.withAlpha(30),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    "ACTIVE",
                    style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: currentColor),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _rowName(Destination destination, {required bool gpsUsesFacility}) {
    if (gpsUsesFacility && destination.type == Destination.typeGps) {
      return destination.facilityName;
    }
    return destination.locationID;
  }

  Widget _editButton({
    required String name,
    required int? fixIndex,
  }) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: "Edit waypoint",
      icon: const Icon(Icons.edit_outlined),
      style: IconButton.styleFrom(
        iconSize: 20,
        minimumSize: const Size(40, 40),
        fixedSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: scheme.onSurface,
        backgroundColor: scheme.surfaceContainerHighest,
        side: BorderSide(color: scheme.outline),
        shape: const CircleBorder(),
      ),
      onPressed: () {
        _showEditDialog(
          name: name,
          fixIndex: fixIndex,
          inSequence: fixIndex != null,
        );
      },
    );
  }

  Future<void> _showEditDialog({
    required String name,
    required int? fixIndex,
    required bool inSequence,
  }) async {
    final _PlanWaypointEdit? result = await showDialog<_PlanWaypointEdit>(
      context: context,
      builder: (BuildContext context) {
        return _PlanWaypointDialog(
          name: name,
          altitude: Storage().route.rowAltitude(widget.waypoint, fixIndex),
          inSequence: inSequence,
          onAltitude: (int value) {
            Storage()
                .route
                .setLegAltitude(widget.waypoint, fixIndex, value);
          },
        );
      },
    );
    if (!mounted || result == null) {
      return;
    }
    if (result.delete) {
      widget.onDelete();
      return;
    }
    if (result.insertBefore) {
      widget.onInsertBefore();
      return;
    }
    if (result.insertAfter) {
      widget.onInsertAfter();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool expandable =
        Destination.isAirway(widget.waypoint.destination.type) ||
            Destination.isProcedure(widget.waypoint.destination.type);
    if (expandable) {
      return ExpansionTile(
        title: _waypointTitle(widget.waypoint.destination.locationID),
        subtitle: Text(
          widget.waypoint.destination.secondaryName ??
              widget.waypoint.destination.locationID,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _editButton(
              name: widget.waypoint.destination.locationID,
              fixIndex: null,
            ),
            const Icon(Icons.expand_more),
          ],
        ),
        children: <Widget>[Column(children: _buildExpandableContent())],
      );
    }

    final String name =
        _rowName(widget.waypoint.destination, gpsUsesFacility: true);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      title: _waypointTitle(name),
      subtitle: _altitudeLine(widget.waypoint.destination, null),
      trailing: _editButton(name: name, fixIndex: null),
      onTap: () {
        widget.onTap();
      },
    );
  }

  Widget _altitudeLine(Destination destination, int? fixIndex) {
    return PlanLineWidget(
      destination: destination,
      altitude: Storage().route.rowAltitude(widget.waypoint, fixIndex),
    );
  }

  List<Widget> _buildExpandableContent() {
    List<Widget> columnContent = [];
    List<Destination> destinations = widget.waypoint.destinationsOnRoute;
    final currentColor = Constants.planCurrentColor;

    for (int index = 0; index < destinations.length; index++) {
      final Destination destination = destinations[index];
      final isCurrentInAirway = destination ==
              widget.waypoint.destinationsOnRoute[
                  widget.waypoint.currentDestinationIndex] &&
          widget.current;
      final String name = destination.secondaryName ?? destination.locationID;

      columnContent.add(
        Container(
          decoration: BoxDecoration(
            color: isCurrentInAirway ? currentColor.withAlpha(20) : null,
            border: isCurrentInAirway
                ? null
                : Border.all(
                    color: _planLegColor(fixIndex: index),
                    width: 2,
                  ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: ListTile(
            title: _waypointTitle(name,
                current: isCurrentInAirway, emphasize: false),
            subtitle: _altitudeLine(destination, index),
            trailing: _editButton(name: name, fixIndex: index),
            dense: true,
            onTap: () {
              setState(() {
                widget.waypoint.currentDestinationIndex =
                    widget.waypoint.destinationsOnRoute.indexOf(destination);
                widget.onTap();
              });
            },
          ),
        ),
      );
    }
    return columnContent;
  }
}

class _PlanWaypointEdit {
  final bool delete;
  final bool insertBefore;
  final bool insertAfter;

  const _PlanWaypointEdit.delete()
      : delete = true,
        insertBefore = false,
        insertAfter = false;

  const _PlanWaypointEdit.insertBefore()
      : delete = false,
        insertBefore = true,
        insertAfter = false;

  const _PlanWaypointEdit.insertAfter()
      : delete = false,
        insertBefore = false,
        insertAfter = true;
}

class _PlanWaypointDialog extends StatefulWidget {
  final String name;
  final int altitude;
  final bool inSequence;
  final ValueChanged<int> onAltitude;

  const _PlanWaypointDialog({
    required this.name,
    required this.altitude,
    required this.inSequence,
    required this.onAltitude,
  });

  @override
  State<_PlanWaypointDialog> createState() => _PlanWaypointDialogState();
}

class _PlanWaypointDialogState extends State<_PlanWaypointDialog> {
  late final TextEditingController _controller;
  late int _altitude;

  @override
  void initState() {
    super.initState();
    _altitude = widget.altitude;
    _controller = TextEditingController(text: _altitude.toString());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusManager.instance.primaryFocus?.unfocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final String text = _controller.text.trim();
    if (text.isEmpty) {
      _controller.text = _altitude.toString();
      FocusManager.instance.primaryFocus?.unfocus();
      return;
    }
    final int? value = int.tryParse(text);
    if (value == null || value > 60000) {
      return;
    }
    _altitude = value;
    widget.onAltitude(value);
    FocusManager.instance.primaryFocus?.unfocus();
  }

  Widget _actionLabel(String text, double rowHeight) {
    return Expanded(
      child: SizedBox(
        height: rowHeight,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ),
    );
  }

  Widget _slideDelete(double rowHeight) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Widget slide = Dismissible(
      key: const ValueKey<String>("plan-waypoint-delete"),
      direction: widget.inSequence
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Align(
        alignment: Alignment.centerRight,
        child: Icon(Icons.delete_forever, size: 28, color: scheme.error),
      ),
      confirmDismiss: (DismissDirection direction) async {
        Navigator.pop(context, const _PlanWaypointEdit.delete());
        return false;
      },
      child: Container(
        width: double.infinity,
        height: rowHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.swipe_left, size: 28),
            Text("Delete", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
    return Expanded(
      child: SizedBox(
        height: rowHeight,
        width: double.infinity,
        child: widget.inSequence ? Opacity(opacity: 0.38, child: slide) : slide,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextStyle titleStyle =
        Theme.of(context).textTheme.headlineSmall!.copyWith(
              fontWeight: FontWeight.w700,
            );
    const double rowHeight = 48;
    const TextStyle actionButtonTextStyle = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
    );
    final ButtonStyle changeStyle = FilledButton.styleFrom(
      minimumSize: const Size(0, rowHeight),
      maximumSize: const Size(double.infinity, rowHeight),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 320, maxWidth: 420),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 8, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle,
                      ),
                    ),
                    IconButton(
                      tooltip: "Cancel",
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child:
                      Divider(height: 1, thickness: 1, color: scheme.outline),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _actionLabel("Change altitude", rowHeight),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: rowHeight,
                              child: TextField(
                                controller: _controller,
                                autofocus: false,
                                onTap: () {
                                  _controller.clear();
                                },
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.done,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly
                                ],
                                enableInteractiveSelection: false,
                                showCursor: true,
                                magnifierConfiguration:
                                    TextMagnifierConfiguration.disabled,
                                decoration: InputDecoration(
                                  isDense: true,
                                  suffixText: "ft",
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 12),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onSubmitted: (_) => _save(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _actionLabel("Delete this waypoint", rowHeight),
                          const SizedBox(width: 12),
                          _slideDelete(rowHeight),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _actionLabel("Insert a new waypoint", rowHeight),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: rowHeight,
                              width: double.infinity,
                              child: FilledButton(
                                style: changeStyle,
                                onPressed: widget.inSequence
                                    ? null
                                    : () => Navigator.pop(context,
                                        const _PlanWaypointEdit.insertBefore()),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.add, size: 22),
                                    SizedBox(width: 4),
                                    Text(
                                      "Before",
                                      style: actionButtonTextStyle,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _actionLabel("Insert a new waypoint", rowHeight),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: rowHeight,
                              width: double.infinity,
                              child: FilledButton(
                                style: changeStyle,
                                onPressed: widget.inSequence
                                    ? null
                                    : () => Navigator.pop(context,
                                        const _PlanWaypointEdit.insertAfter()),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.add, size: 22),
                                    SizedBox(width: 4),
                                    Text(
                                      "After",
                                      style: actionButtonTextStyle,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
