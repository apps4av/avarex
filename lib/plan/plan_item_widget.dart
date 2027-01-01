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
        );
      },
    );
  }

  Future<void> _showEditDialog({
    required String name,
    required int? fixIndex,
  }) async {
    final _PlanWaypointEdit? result = await showDialog<_PlanWaypointEdit>(
      context: context,
      builder: (BuildContext context) {
        return _PlanWaypointDialog(
          name: name,
          altitude: Storage().route.rowAltitude(widget.waypoint, fixIndex),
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
      return;
    }
    if (result.clearAltitude) {
      Storage().route.clearLegAltitude(widget.waypoint, fixIndex);
      return;
    }
    if (result.altitude != null) {
      Storage()
          .route
          .setLegAltitude(widget.waypoint, fixIndex, result.altitude!);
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
          color: isCurrentInAirway ? currentColor.withAlpha(20) : null,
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
  final int? altitude;
  final bool clearAltitude;
  final bool delete;
  final bool insertBefore;
  final bool insertAfter;

  const _PlanWaypointEdit.altitude(this.altitude)
      : clearAltitude = false,
        delete = false,
        insertBefore = false,
        insertAfter = false;

  const _PlanWaypointEdit.clear()
      : altitude = null,
        clearAltitude = true,
        delete = false,
        insertBefore = false,
        insertAfter = false;

  const _PlanWaypointEdit.delete()
      : altitude = null,
        clearAltitude = false,
        delete = true,
        insertBefore = false,
        insertAfter = false;

  const _PlanWaypointEdit.insertBefore()
      : altitude = null,
        clearAltitude = false,
        delete = false,
        insertBefore = true,
        insertAfter = false;

  const _PlanWaypointEdit.insertAfter()
      : altitude = null,
        clearAltitude = false,
        delete = false,
        insertBefore = false,
        insertAfter = true;
}

class _PlanWaypointDialog extends StatefulWidget {
  final String name;
  final int altitude;

  const _PlanWaypointDialog({
    required this.name,
    required this.altitude,
  });

  @override
  State<_PlanWaypointDialog> createState() => _PlanWaypointDialogState();
}

class _PlanWaypointDialogState extends State<_PlanWaypointDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.altitude.toString());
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
      Navigator.pop(context, const _PlanWaypointEdit.clear());
      return;
    }
    final int? value = int.tryParse(text);
    if (value == null || value > 60000) {
      return;
    }
    Navigator.pop(context, _PlanWaypointEdit.altitude(value));
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextStyle titleStyle =
        Theme.of(context).textTheme.headlineSmall!.copyWith(
              fontWeight: FontWeight.w700,
            );
    const double rowHeight = 48;
    final ButtonStyle deleteStyle = FilledButton.styleFrom(
      minimumSize: const Size(0, rowHeight),
      maximumSize: const Size(double.infinity, rowHeight),
      backgroundColor: scheme.error,
      foregroundColor: scheme.onError,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                          Expanded(
                            child: SizedBox(
                              height: rowHeight,
                              child: TextField(
                                controller: _controller,
                                autofocus: false,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                keyboardType: TextInputType.number,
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
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: rowHeight,
                              width: double.infinity,
                              child: FilledButton(
                                style: changeStyle,
                                onPressed: _save,
                                child: const Text("Change Altitude"),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: rowHeight,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: IconButton(
                                  tooltip: "Delete Waypoint",
                                  icon: const Icon(Icons.delete_outline),
                                  color: scheme.error,
                                  onPressed: () => Navigator.pop(context,
                                      const _PlanWaypointEdit.delete()),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: rowHeight,
                              width: double.infinity,
                              child: FilledButton(
                                style: deleteStyle,
                                onPressed: () => Navigator.pop(
                                    context, const _PlanWaypointEdit.delete()),
                                child: const Text("Delete Waypoint"),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: rowHeight,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: IconButton(
                                  tooltip: "Insert Waypoint Before",
                                  icon: const Icon(Icons.arrow_upward),
                                  onPressed: () => Navigator.pop(context,
                                      const _PlanWaypointEdit.insertBefore()),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: rowHeight,
                              width: double.infinity,
                              child: FilledButton(
                                style: changeStyle,
                                onPressed: () => Navigator.pop(context,
                                    const _PlanWaypointEdit.insertBefore()),
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text("Insert Waypoint Before"),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: rowHeight,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: IconButton(
                                  tooltip: "Insert Waypoint After",
                                  icon: const Icon(Icons.arrow_downward),
                                  onPressed: () => Navigator.pop(context,
                                      const _PlanWaypointEdit.insertAfter()),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: rowHeight,
                              width: double.infinity,
                              child: FilledButton(
                                style: changeStyle,
                                onPressed: () => Navigator.pop(context,
                                    const _PlanWaypointEdit.insertAfter()),
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text("Insert Waypoint After"),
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
