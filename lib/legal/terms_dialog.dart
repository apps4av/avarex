import 'package:avaremp/legal/terms_of_use.dart';
import 'package:avaremp/storage.dart';
import 'package:flutter/material.dart';

/// Terms of Use and privacy notice.
///
/// Shown on the map until the pilot signs. After that it stays closed
/// unless opened again from the menu.
class TermsDialog extends StatefulWidget {
  const TermsDialog({super.key});

  static bool _open = false;

  static bool get isOpen => _open;

  static Future<void> show(BuildContext context) async {
    if (_open) {
      return;
    }
    _open = true;
    final bool signed = Storage().settings.isSigned();
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: signed,
        builder: (context) => const TermsDialog(),
      );
    } finally {
      _open = false;
    }
  }

  @override
  State<TermsDialog> createState() => _TermsDialogState();
}

class _TermsDialogState extends State<TermsDialog>
    with SingleTickerProviderStateMixin {
  final ScrollController _scroll = ScrollController();
  late final AnimationController _hint;
  bool _atEnd = false;

  @override
  void initState() {
    super.initState();
    _hint = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scroll.addListener(_updateEnd);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateEnd());
  }

  @override
  void dispose() {
    _scroll.removeListener(_updateEnd);
    _scroll.dispose();
    _hint.dispose();
    super.dispose();
  }

  /// The sign button stays off until the privacy notice, which is last, is on screen.
  /// Short text that already fits counts as the end.
  void _updateEnd() {
    if (!mounted || !_scroll.hasClients) {
      return;
    }
    final ScrollPosition position = _scroll.position;
    final bool atEnd = position.maxScrollExtent <= 0 ||
        position.pixels >= position.maxScrollExtent - 8;
    if (atEnd) {
      if (_hint.isAnimating) {
        _hint.stop();
      }
    } else if (!_hint.isAnimating) {
      _hint.repeat(reverse: true);
    }
    if (atEnd != _atEnd) {
      setState(() {
        _atEnd = atEnd;
      });
    }
  }

  /// Stays under the title until the privacy notice is on screen.
  Widget _scrollHint() {
    return ColoredBox(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            AnimatedBuilder(
              animation: _hint,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, 4 * _hint.value),
                  child: child,
                );
              },
              child: const Icon(
                Icons.keyboard_double_arrow_down,
                color: Colors.black,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                "Scroll down to read the entire notice. Signing stays off until you reach the end.",
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool signed = Storage().settings.isSigned();
    const TextStyle white = TextStyle(color: Colors.white, height: 1.35);
    return PopScope(
      canPop: signed,
      child: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Colors.white,
            onPrimary: Colors.black,
            surface: Colors.black,
            onSurface: Colors.white,
          ),
        ),
        child: Dialog(
          backgroundColor: Colors.black,
          surfaceTintColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double width =
                  constraints.maxWidth > 560 ? 560 : constraints.maxWidth;
              final double height =
                  constraints.maxHeight > 640 ? 640 : constraints.maxHeight;
              return SizedBox(
                width: width,
                height: height,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              TermsOfUse.pageTitle,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(color: Colors.white),
                            ),
                          ),
                          if (signed)
                            IconButton(
                              tooltip: "Close",
                              color: Colors.white,
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.close),
                            ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Colors.white24),
                    if (!signed && !_atEnd) _scrollHint(),
                    Expanded(
                      child: ListView(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white),
                            ),
                            child: Text(
                              TermsOfUse.summary,
                              style:
                                  white.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(height: 16),
                          for (final TermsSection section
                              in TermsOfUse.liabilitySections)
                            _section(context, section.title, section.body),
                          _section(
                            context,
                            "Privacy",
                            "The following describes account information only. Separate in-app notices apply to Pilot Community and other cloud features.",
                          ),
                          for (final TermsSection section
                              in TermsOfUse.privacySections)
                            _section(context, section.title, section.body),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Colors.white24),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      child: signed
                          ? Row(
                              children: [
                                const Icon(Icons.check_circle,
                                    color: Colors.white),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    "Signed",
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  style: TextButton.styleFrom(
                                      foregroundColor: Colors.white),
                                  child: const Text("Close"),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  "By signing, you confirm you have read, understood, and agree to the Terms of Use and Liability Waiver above, including the release of Apps4Av Inc. and its people from liability.",
                                  textAlign: TextAlign.center,
                                  style: white.copyWith(fontSize: 13),
                                ),
                                const SizedBox(height: 12),
                                FilledButton.icon(
                                  onPressed: _atEnd
                                      ? () {
                                          Storage().settings.setSign(true);
                                          Navigator.of(context).pop();
                                        }
                                      : null,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.black,
                                    disabledBackgroundColor: Colors.white24,
                                    disabledForegroundColor: Colors.white54,
                                  ),
                                  icon: const Icon(Icons.check_circle),
                                  label: const Text("I Agree & Sign"),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _section(BuildContext context, String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(color: Colors.white, height: 1.35)),
        ],
      ),
    );
  }
}
