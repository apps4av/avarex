import 'package:avaremp/constants.dart';
import 'package:flutter/material.dart';

/// One row in a settings menu. The label shows the current state, and [isOn]
/// highlights the row.
class SettingsMenuItem {
  final IconData icon;
  final String label;
  final bool isOn;
  final VoidCallback onTap;

  const SettingsMenuItem({
    required this.icon,
    required this.label,
    required this.isOn,
    required this.onTap,
  });
}

/// Gear button that opens a [SettingsMenuOverlay].
class SettingsMenuButton extends StatelessWidget {
  final String tooltip;
  final VoidCallback onPressed;

  const SettingsMenuButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      padding: const EdgeInsets.all(Constants.bottomIconPadding),
      icon: Container(
        width: Constants.bottomIconCircle,
        height: Constants.bottomIconCircle,
        decoration: Constants.buttonDecoration(
          context,
          Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.7),
        ),
        child: Icon(Icons.settings, color: Theme.of(context).colorScheme.onSurface),
      ),
      onPressed: onPressed,
    );
  }
}

/// Opens the settings list on the left, above the gear button.
void showSettingsMenu(
  BuildContext context, {
  required String title,
  required List<SettingsMenuItem> Function() buildSettings,
  Widget? header,
}) {
  Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black26,
      pageBuilder: (_, __, ___) => SettingsMenuOverlay(
        title: title,
        buildSettings: buildSettings,
        header: header,
      ),
    ),
  );
}

/// Left-side settings popup used by Map and Plate.
class SettingsMenuOverlay extends StatefulWidget {
  final String title;
  final List<SettingsMenuItem> Function() buildSettings;
  final Widget? header;

  const SettingsMenuOverlay({
    super.key,
    required this.title,
    required this.buildSettings,
    this.header,
  });

  @override
  State<SettingsMenuOverlay> createState() => _SettingsMenuOverlayState();
}

class _SettingsMenuOverlayState extends State<SettingsMenuOverlay> {
  @override
  Widget build(BuildContext context) {
    final List<SettingsMenuItem> settings = widget.buildSettings();
    final bool hasHeader = widget.header != null;
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(
          left: 8,
          top: Constants.screenHeightForInstruments(context) + 50,
          bottom: Constants.bottomPaddingSize(context) + 60,
        ),
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 280,
            constraints: BoxConstraints(
              maxHeight: Constants.screenHeight(context) * 0.6,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor.withAlpha(240),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(50),
                  blurRadius: 12,
                  offset: const Offset(2, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer.withAlpha(100),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.settings, size: 24, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 12),
                      Text(
                        widget.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Icon(Icons.close, size: 24, color: Theme.of(context).colorScheme.outline),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    shrinkWrap: true,
                    itemCount: settings.length + (hasHeader ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (hasHeader && index == 0) {
                        return widget.header!;
                      }
                      final SettingsMenuItem setting = settings[index - (hasHeader ? 1 : 0)];
                      return InkWell(
                        onTap: () {
                          setting.onTap();
                          setState(() {}); // refresh the on/off state of the settings
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: setting.isOn
                                ? Theme.of(context).colorScheme.primaryContainer.withAlpha(150)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                setting.icon,
                                size: 24,
                                color: setting.isOn
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  setting.label,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: setting.isOn ? FontWeight.w600 : FontWeight.normal,
                                    color: setting.isOn
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
