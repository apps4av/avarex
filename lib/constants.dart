import 'package:flutter/foundation.dart';
import 'package:universal_io/io.dart';

import 'package:flutter/material.dart';
import 'firebase_options.dart';

class Constants {
  static const weatherUpdateTimeMin = 10;

  static const int _hashIntCoprimeSeed = 23;
  static const int _hashIntCoprimeMultiplier = 31;

  static const int kMaxIntValue = 0x7FFFFFFF;

  @pragma("vm:prefer-inline")
  @pragma("vm:prefer-inline")
  static String secondsToHHmm(int seconds) {
    final Duration duration = Duration(seconds: seconds);
    final List<String> tokens = duration.toString().split(":");
    return("${tokens[0].padLeft(2, "0")}:${tokens[1].padLeft(2, "0")}");
  }

  /// Hash function to get a unique hash value for a given set of integer parameters, based on the
  /// algorithm in "Effective Java [2nd ed.]" by Josh Bloch; see https://stackoverflow.com/questions/892618/create-a-hashcode-of-two-numbers
  @pragma("vm:prefer-inline")
  static int hashInts(final List<int> ints) {
    int hash = _hashIntCoprimeSeed;
    for (int i = 0; i < ints.length; i++) {
      hash = hash * _hashIntCoprimeMultiplier + ints[i];
    }
    return hash;
  }

  static Color runwayMapColor = Colors.pinkAccent;

  static const Color chartAbsentColor = Colors.grey;
  static const Color chartCurrentColor = Colors.green;
  static const Color chartExpiredColor = Colors.red;

  /// Inverts luminance onto the red channel (keeps alpha); used for the
  /// "Night Charts" setting on map tiles and plates. White becomes black,
  /// dark ink becomes bright red, and other colors become shades of red.
  static const ColorFilter invertColorFilter = ColorFilter.matrix(<double>[
    -0.2126, -0.7152, -0.0722, 0, 255,
    0, 0, 0, 0, 0,
    0, 0, 0, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  /// Wraps a map tile layer so its colors invert to red shades when the setting is on.
  static Widget invertIfNeeded(Widget layer, bool invert) {
    return invert ? ColorFiltered(colorFilter: invertColorFilter, child: layer) : layer;
  }

  static Color appBarBackgroundColor = Colors.transparent;
  static Color waypointBackgroundColor = Colors.black26.withAlpha(156);

  static Color bottomNavBarBackgroundColor = Colors.black.withAlpha(156);
  static Color bottomNavBarIconColor = Colors.white;

  /// Colored dropdown row. Night keeps a translucent tint. Day uses a dark
  /// shade of the same hue so white text stays readable on the light menu.
  static Color dropdownChipColor(BuildContext context, Color base, {required bool selected}) {
    if (Theme.of(context).brightness != Brightness.light) {
      return base.withAlpha(selected ? 180 : 100);
    }
    final HSLColor hsl = HSLColor.fromColor(base);
    final double saturation = hsl.saturation < 0.45 ? 0.45 : hsl.saturation;
    return hsl.withSaturation(saturation).withLightness(selected ? 0.34 : 0.26).toColor();
  }

  static const Color distanceCircleColor = Color.fromARGB(255, 58, 58, 58);
  static const Color glideCircleColor = Color.fromARGB(255, 255, 255, 255);
  // halo drawn under the glide ring, which is otherwise hard to pick out
  // against the chart
  static const Color glideCircleHaloColor = Color.fromARGB(255, 255, 140, 0);
  // icon one minute of travel ahead of the aircraft
  static const Color minuteIconColor = Color.fromARGB(255, 255, 152, 0);
  static const Color planCurrentColor = Colors.purpleAccent;
  static const Color planNextColor = Colors.grey;
  static const Color planPassedColor = Colors.cyanAccent;
  static const Color trackColor = Colors.brown;
  static const Color tracksColor = Colors.green;
  static const Color planBorderColor = Colors.black;
  static const Color holdPatternColor = Color.fromARGB(255, 156, 39, 176);
  static const Color holdEntryColor = Color.fromARGB(255, 255, 111, 0);
  static const Color planeColor = Color.fromARGB(150, 255, 0, 0);
  static const Color plateMarkColor = Color.fromARGB(150, 0, 255, 0);
  static const Color tfrColor = Color.fromARGB(255, 255, 0, 0);
  static const Color tfrColorFuture = Color.fromARGB(255, 150, 103, 0);

  static const Color trafficColor = Colors.cyan;
  static const Color trafficColorAlert = Colors.red;


  static const String appleId = "6502421523";
  static const String microsoftId = "9MX4HKL30MWW";

  static double dropDownButtonFontSize = 14;

  static double carouselAspectRatio(BuildContext context) {
    return isPortrait(context) ? 0.625 : 2.5;
  }

  // Bottom button row shared by the Map and Plate screens. Pilots find these by
  // feel, so the Menu / plate selector, Center, and the right-hand buttons sit at
  // the same spot on both screens.
  static const double bottomRowHeight = 56; // box every bottom button is centered in
  static const double bottomMenuLeft = 8; // left edge of Menu / plate selector, same inset as the right-hand buttons
  static const double bottomButtonWidth = 68; // Menu, Center, plate selector
  static const double bottomButtonHeight = bottomRowHeight; // Menu, Center, plate selector
  static const double bottomLabelSize = 16;
  // Tight padding so Menu and Center stay on one line in a 68-wide button.
  static const EdgeInsets bottomButtonPadding = EdgeInsets.symmetric(horizontal: 4, vertical: 4);

  static ButtonStyle bottomLabelButtonStyle(BuildContext context, {Color? backgroundColor}) {
    return TextButton.styleFrom(
      padding: bottomButtonPadding,
      textStyle: const TextStyle(fontSize: bottomLabelSize),
      minimumSize: const Size(bottomButtonWidth, bottomRowHeight),
      fixedSize: const Size(bottomButtonWidth, bottomRowHeight),
      backgroundColor: backgroundColor ?? Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.7),
      side: buttonSide(context),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  static Widget bottomLabel(String text) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        textAlign: TextAlign.center,
      ),
    );
  }
  static const double bottomRightInset = 8; // right edge of the right-hand icon buttons
  static const double bottomIconPadding = 3; // IconButton padding around the circle
  static const double bottomIconCircle = 42;
  // MAP / PLATE / CSUP / PLAN / FIND. The whole cell is the touch target.
  static const double bottomNavBarHeight = 84;
  // Landscape has little vertical room, so the same bar is shorter.
  static const double bottomNavBarHeightLandscape = 52;

  // Outline for the buttons floating over the Map, Plate and CSUP screens. It is the
  // opposite of the button fill (theme surface) so a button never blends into a
  // same-colored background.
  static BorderSide buttonSide(BuildContext context) =>
      BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7), width: 1.5);

  // Outlined fill for a floating button: a circle, or a rounded rectangle when radius is given.
  static BoxDecoration buttonDecoration(BuildContext context, Color color, {double? radius}) => BoxDecoration(
      color: color,
      border: Border.fromBorderSide(buttonSide(context)),
      shape: radius == null ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: radius == null ? null : BorderRadius.circular(radius));

  static double bottomPaddingSize(BuildContext context) {
    return MediaQuery.of(context).padding.bottom;
  }
  static double screenHeight(BuildContext context) {
    return MediaQuery.of(context).size.height;
  }
  static double screenWidth(BuildContext context) {
    return MediaQuery.of(context).size.width;
  }

  // Instruments are now a free-floating, full-screen overlay, so no vertical
  // band is reserved for them. Other overlays (PFD, warnings) use the full
  // screen height. Kept as a method (returning 0) so existing offset callers
  // continue to work without change.
  static double screenHeightForInstruments(BuildContext context) {
    return 0;
  }

  static bool isPortrait(BuildContext context) {
    return MediaQuery.of(context).orientation == Orientation.portrait;
  }


  static final bool shouldShare = !(Platform.isLinux);
  static final bool shouldShowPdf = !(Platform.isLinux);
  static final bool shouldShowBluetoothSpp = (Platform.isAndroid);
  // iOS has no SPP for apps: Bluetooth LE serial (Nordic UART, HM-10) receivers only
  static final bool shouldShowBluetoothLe = (Platform.isIOS);
  // Phones and tablets on the same Wi-Fi can share a plan. No sockets on web.
  static final bool shouldShowDeviceLink = !kIsWeb;
  static final bool shouldShouldReview = (Platform.isMacOS || Platform.isIOS | Platform.isAndroid || Platform.isWindows);
  static final bool shouldShowProServices = (Platform.isIOS || Platform.isAndroid);

  // Whether the Firebase-backed cloud features (e.g. Airport Businesses &
  // Reviews) are available. Firebase is only initialized on these platforms
  // (see main.dart), and only when lib/firebase_options.dart has real values.
  // An empty api key makes the Windows C++ SDK abort() in debug builds.
  // This is a capability gate, NOT a Pro/paywall gate.
  // Flight Intelligence stays on shouldShowProServices (iOS/Android).
  static final bool firebaseAvailable = _firebaseConfigured();

  static bool _firebaseConfigured() {
    if (!(Platform.isIOS ||
        Platform.isAndroid ||
        Platform.isWindows ||
        Platform.isMacOS)) {
      return false;
    }
    final options = DefaultFirebaseOptions.currentPlatform;
    return options.apiKey.isNotEmpty && options.appId.isNotEmpty;
  }

}