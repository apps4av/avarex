import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

import '../ai/ai_screen.dart';
import '../constants.dart';

class Toast {
  static void showToast(BuildContext context, String text, Widget? icon, int duration, {bool translate = false}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    Toastification().dismissAll();
    Toastification().show(
      alignment: Alignment.centerRight,
      context: context,
      closeOnClick: true,
      closeButton: ToastCloseButton(showType: CloseButtonShowType.none),
      description: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _toastText(text),
        if(Constants.shouldShowProServices && translate)
          TextButton(onPressed:() {
            Toastification().dismissAll();
            // put in database for AI query history to pick up, go to pro screen
            AiScreenState.teleportToAiScreen(context, "translate: $text");
          } , child: const Text("Translate", style: TextStyle(fontSize: fontSize))),
      ]),
      autoCloseDuration: Duration(seconds: duration),
      icon: CircleAvatar(radius: 16, backgroundColor: Colors.white, child: icon),
      showIcon: icon == null ? false : true,
      backgroundColor: colorScheme.surfaceDim, // Using a theme color
      foregroundColor: colorScheme.onSurface, // Using a theme c
    );
  }

  static const double fontSize = 18;

  /// Plain text, or a left-aligned two-column table when lines are `label\tvalue`.
  static Widget _toastText(String text) {
    const TextStyle style = TextStyle(fontWeight: FontWeight.w500, fontSize: fontSize);
    if (!text.contains("\t")) {
      return Text(text, style: style);
    }
    return Table(
      defaultColumnWidth: const IntrinsicColumnWidth(),
      defaultVerticalAlignment: TableCellVerticalAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        for (final String line in text.split("\n"))
          if (line.isNotEmpty)
            TableRow(children: [
              Padding(
                padding: const EdgeInsets.only(right: 12, bottom: 4),
                child: Text(line.split("\t").first, style: style),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(line.contains("\t") ? line.substring(line.indexOf("\t") + 1) : "", style: style),
              ),
            ]),
      ],
    );
  }
}

