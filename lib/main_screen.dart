import 'dart:io';

import 'package:avaremp/community/notifications_screen.dart';
import 'package:avaremp/csup_screen.dart';
import 'package:avaremp/legal/terms_dialog.dart';
import 'package:avaremp/services/app_notice_service.dart';
import 'package:avaremp/plan/plan_screen.dart';
import 'package:avaremp/plate_screen.dart';
import 'package:avaremp/services/login_screen.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/utils/pdf_viewer.dart';
import 'package:avaremp/utils/toast.dart';
import 'package:avaremp/utils/user_manual.dart';
import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'constants.dart';
import 'map_screen.dart';
import 'find_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yaml/yaml.dart';
import 'package:flutter/services.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> with WidgetsBindingObserver { // for checking GPS state on app resume

  static const _supportEmail = "support@apps4av.com";

  static const tabLocationMap = 0;
  static const tabLocationPlates = 1;
  static const tabLocationCsup = 2;
  static const tabLocationPlan = 3;
  static const tabLocationFind = 4;

  bool _drawerOpen = false;
  int _selectedIndex = tabLocationMap; // for various tab screens
  // Map is showing at launch. Plate is built on the first visit and then kept,
  // so switching between Map and Plate does not reload the chart or the plate.
  final List<bool> _tabMounted = [true, false, false, false, false];
  bool _noticesOpen = false;
  DateTime _noticesCheckedAt = DateTime.fromMillisecondsSinceEpoch(0);

  // define tabs here
  final List<Widget> _widgetOptions = [];

  MainScreenState() {
    _widgetOptions.insert(tabLocationMap, const MapScreen());
    _widgetOptions.insert(tabLocationPlates, const PlateScreen());
    _widgetOptions.insert(tabLocationCsup, const CsupScreen());
    _widgetOptions.insert(tabLocationPlan, const PlanScreen());
    _widgetOptions.insert(tabLocationFind, FindScreen());
  }

  bool _keptTab(int index) => index == tabLocationMap || index == tabLocationPlates;

  void mOnItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
      if (_keptTab(index)) {
        _tabMounted[index] = true;
      }
    });
    MapScreenState.setVisible(index == tabLocationMap);
    PlateScreenState.setVisible(index == tabLocationPlates);
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? iconColor,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (iconColor ?? Theme.of(context).colorScheme.primary).withAlpha(30),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: iconColor ?? Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  trailing,
                  const SizedBox(width: 8),
                ],
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: Theme.of(context).colorScheme.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static MainScreenState? _instance;

  static void gotoPlate() {
    _instance?.mOnItemTapped(tabLocationPlates);
  }

  static void gotoCsup() {
    _instance?.mOnItemTapped(tabLocationCsup);
  }

  static void gotoFind() {
    _instance?.mOnItemTapped(tabLocationFind);
  }

  static void gotoPlan() {
    _instance?.mOnItemTapped(tabLocationPlan);
  }

  static void gotoMap() {
    _instance?.mOnItemTapped(tabLocationMap);
  }


  @override
  Widget build(BuildContext context) {

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if(didPop) {
          return;
        }
        else {
          if(_selectedIndex != tabLocationMap) {
            gotoMap(); // go to map on back
          }
          else if(_drawerOpen) {
            Navigator.pop(context); // close drawer
          }
          else {
            showDialog(context: context, builder: (BuildContext context) {
              return AlertDialog(
                title: const Text('Exit App?'),
                content: const Text("Do you want to exit this app?"),
                actions: <Widget>[
                  TextButton(
                    child: const Text('Yes'),
                    onPressed: () async {
                      await SystemNavigator.pop();
                      // On Android pop() only closes the screen and leaves the
                      // process cached in the background. Kill the process so
                      // GPS, downloads, and timers stop too. Other platforms
                      // keep the normal pop.
                      if (Platform.isAndroid) {
                        exit(0);
                      }
                    },
                  ),
                  // No is the default: highlighted and focused.
                  FilledButton(
                    autofocus: true,
                    child: const Text('No'),
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              );
            });
          }
        }
      },
      child: Scaffold(
        onDrawerChanged: (isOpened) {
          _drawerOpen = isOpened;
        },
        appBar: AppBar(toolbarHeight: 0,), // no appbar needed but use it for safe area
        extendBodyBehindAppBar: false,
        extendBody: true,
        endDrawerEnableOpenDragGesture: false,
        drawerEnableOpenDragGesture: false,
        drawer: Padding(
          padding: EdgeInsets.fromLTRB(0, Constants.screenHeight(context) / 8, 0, Constants.screenHeight(context) / 12),
          child: Drawer(
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.horizontal(right: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0000FF),
                    borderRadius: BorderRadius.only(topRight: Radius.circular(20)),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(50),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Image.asset("assets/images/logo.png", width: 40, height: 40),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "AvareX",
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                FutureBuilder(
                                  future: rootBundle.loadString("pubspec.yaml"),
                                  builder: (context, snapshot) {
                                    String version = "Unknown";
                                    if (snapshot.hasData) {
                                      var yaml = loadYaml(snapshot.data!);
                                      version = yaml["version"];
                                    }
                                    return Text(
                                      'v$version',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white.withAlpha(200),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // under the logo row so it has the full header width
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: _emailSupport,
                          child: Row(
                            children: [
                              Icon(Icons.email_outlined, size: 14, color: Colors.white.withAlpha(220)),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  _supportEmail,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white.withAlpha(220),
                                    decoration: TextDecoration.underline,
                                    decorationColor: Colors.white.withAlpha(220),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      _buildSectionHeader(context, "Data"),
                      _buildMenuItem(
                        context,
                        icon: Icons.download,
                        title: "Download",
                        subtitle: "Charts & databases",
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/download');
                        },
                      ),
                      _buildMenuItem(
                        context,
                        icon: MdiIcons.fileDocument,
                        title: "Documents",
                        subtitle: "Weather, manuals, notes, tracks",
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/documents');
                        },
                      ),
                      const SizedBox(height: 8),
                      _buildSectionHeader(context, "Flight"),
                      _buildMenuItem(
                        context,
                        icon: MdiIcons.transcribe,
                        title: "Write a Note",
                        subtitle: "Handwriting notes & aviation sheets",
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/notes');
                        },
                      ),
                      _buildMenuItem(
                        context,
                        icon: MdiIcons.checkboxMarkedOutline,
                        title: "Check Lists",
                        subtitle: "Pre-flight & procedures",
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/checklists');
                        },
                      ),
                      _buildMenuItem(
                        context,
                        icon: MdiIcons.airplane,
                        title: "Aircraft & Performance",
                        subtitle: "Aircraft, W&B, takeoff, landing, cruise",
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/performance');
                        },
                      ),
                      _buildMenuItem(
                        context,
                        icon: Icons.view_in_ar_outlined,
                        title: "3D",
                        subtitle: "Airspace, terrain, and ADS-B traffic",
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/airspace3d');
                        },
                      ),
                      _buildMenuItem(
                        context,
                        icon: Icons.thunderstorm_outlined,
                        title: "3D Weather",
                        subtitle: "Winds aloft, radar, lightning, icing, and turbulence",
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/weather3d');
                        },
                      ),
                      _buildMenuItem(
                        context,
                        icon: MdiIcons.airplaneCog,
                        title: "PFD",
                        subtitle: "Attitude, speed, altitude, course",
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/pfd');
                        },
                      ),
                      const SizedBox(height: 8),
                      _buildSectionHeader(context, "Records"),
                      _buildMenuItem(
                        context,
                        icon: MdiIcons.notebook,
                        title: "Log Book",
                        subtitle: "Flight records",
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/logbook');
                        },
                      ),
                      if (Constants.firebaseAvailable) ...[
                        const SizedBox(height: 8),
                        _buildSectionHeader(context, "Internet"),
                        _buildMenuItem(
                          context,
                          icon: MdiIcons.account,
                          title: "Account",
                          subtitle: "Sign in, profile, sign out",
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.pushNamed(context, '/pro');
                          },
                        ),
                        _buildMenuItem(
                          context,
                          icon: MdiIcons.cloudSync,
                          title: "Backup/Sync",
                          subtitle: "Cloud backup & restore",
                          onTap: () {
                            Navigator.pop(context);
                            LoginScreenState.openCloudFeature(context, '/backup');
                          },
                        ),
                        _buildMenuItem(
                          context,
                          icon: MdiIcons.accountGroup,
                          title: "Community",
                          subtitle: "Pilot groups, posts, shared plans",
                          trailing: const CommunityNotificationsBadge(),
                          onTap: () {
                            Navigator.pop(context);
                            LoginScreenState.openCloudFeature(context, '/community');
                          },
                        ),
                        _buildMenuItem(
                          context,
                          icon: MdiIcons.calendarClock,
                          title: "Scheduler",
                          subtitle: "Aircraft booking & dispatch",
                          onTap: () {
                            Navigator.pop(context);
                            LoginScreenState.openCloudFeature(context, '/scheduler');
                          },
                        ),
                        if (Constants.shouldShowProServices)
                          _buildMenuItem(
                            context,
                            icon: MdiIcons.robot,
                            title: "Flight Intelligence",
                            subtitle: "Ask aviation questions (Pro)",
                            onTap: () {
                              Navigator.pop(context);
                              LoginScreenState.showPaywall(context, '/ai');
                            },
                          ),
                      ],
                      if (Constants.shouldShowBluetoothSpp || Constants.shouldShowBluetoothLe || Constants.shouldShowDeviceLink) ...[
                        const SizedBox(height: 8),
                        _buildSectionHeader(context, "Connectivity"),
                        if (Constants.shouldShowDeviceLink)
                          _buildMenuItem(
                            context,
                            icon: Icons.hub,
                            title: "Link",
                            subtitle: "Share the plan with other devices",
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.pushNamed(context, '/link');
                            },
                          ),
                        if (Constants.shouldShowBluetoothSpp || Constants.shouldShowBluetoothLe)
                          _buildMenuItem(
                            context,
                            icon: Icons.compare_arrows_rounded,
                            title: "IO",
                            subtitle: "Bluetooth & connections",
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.pushNamed(context, '/io');
                            },
                          ),
                      ],
                      const SizedBox(height: 8),
                      _buildSectionHeader(context, "Support"),
                      if (Constants.firebaseAvailable)
                        _buildMenuItem(
                          context,
                          icon: Icons.campaign_outlined,
                          title: "Messages",
                          subtitle: "Notices from Apps4Av",
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.pushNamed(context, '/messages');
                          },
                        ),
                      if (Constants.shouldShowPdf)
                        _buildMenuItem(
                          context,
                          icon: Icons.help_outline,
                          title: "Help",
                          subtitle: "User manual",
                          onTap: () async {
                            final NavigatorState navigator = Navigator.of(context);
                            Navigator.pop(context);
                            final BuildContext host = navigator.context;
                            if (!host.mounted) {
                              return;
                            }
                            showDialog<void>(
                              context: host,
                              barrierDismissible: false,
                              useRootNavigator: true,
                              builder: (BuildContext context) {
                                return const PopScope(
                                  canPop: false,
                                  child: Center(
                                    child: Card(
                                      child: Padding(
                                        padding: EdgeInsets.all(28),
                                        child: CircularProgressIndicator(),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                            String? pdfPath;
                            try {
                              pdfPath = await UserManual.install();
                            } finally {
                              if (host.mounted) {
                                Navigator.of(host, rootNavigator: true).pop();
                              }
                            }
                            if (pdfPath != null && host.mounted) {
                              final String path = pdfPath;
                              navigator.push(
                                MaterialPageRoute(builder: (context) => PdfViewer(path, title: 'User Manual')),
                              );
                            } else if (host.mounted) {
                              Toast.showToast(host, "Could not download the user manual", null, 4);
                            }
                          },
                        ),
                      _buildMenuItem(
                        context,
                        icon: Icons.verified_user_outlined,
                        title: "Terms",
                        subtitle: "Terms of Use and privacy",
                        onTap: () {
                          final BuildContext root = Navigator.of(context).context;
                          Navigator.pop(context);
                          TermsDialog.show(root);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Keep Map and Plate after they have been opened. Swapping them out
        // reloaded the chart and the plate image.
        body: Stack(
          fit: StackFit.expand,
          children: [
            for (int i = 0; i < _widgetOptions.length; i++)
              if (_keptTab(i) && _tabMounted[i])
                Offstage(
                  offstage: _selectedIndex != i,
                  child: ExcludeFocus(
                    // A hidden tab stays mounted. Its controls must not take
                    // focus when another route is popped.
                    excluding: _selectedIndex != i,
                    child: TickerMode(
                      enabled: _selectedIndex == i,
                      child: _widgetOptions[i],
                    ),
                  ),
                ),
            if (!_keptTab(_selectedIndex))
              _widgetOptions[_selectedIndex],
          ],
        ),
        bottomNavigationBar: _buildTabBar(),
      )
    );
  }

  @override
  void dispose() {
    if (identical(_instance, this)) {
      _instance = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    Storage().stopIO();
    super.dispose();
  }

  /// Each tab fills the bar, so a tap anywhere in the row selects it.
  /// Avare tabs: dull amber when selected, white in Light Theme and black in Dark Theme otherwise.
  Widget _buildTabBar() {
    final bool day = Theme.of(context).brightness == Brightness.light;
    const Color selectedBackground = Color(0xFFA67C00);
    final Color idleBackground = (day ? Colors.white : Colors.black).withValues(alpha: 0.6);
    const List<({IconData? icon, String label, String tooltip})> tabs = [
      (icon: Icons.map, label: 'MAP', tooltip: 'View the maps and overlays'),
      (icon: Icons.book, label: 'PLATE', tooltip: 'Look at approach plates, airport diagrams, Minimums, etc.'),
      (icon: null, label: 'CSUP', tooltip: 'Look at the Chart Supplement (CSUP) for the airport'),
      (icon: Icons.route, label: 'PLAN', tooltip: 'Create a flight plan'),
      (icon: Icons.search, label: 'FIND', tooltip: 'Search for Airports, NavAids, etc.'),
    ];

    final bool portrait = Constants.isPortrait(context);
    return SizedBox(
      height: portrait ? Constants.bottomNavBarHeight : Constants.bottomNavBarHeightLandscape,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < tabs.length; i++)
            Expanded(
              child: Tooltip(
                message: tabs[i].tooltip,
                preferBelow: false,
                child: Material(
                  color: _selectedIndex == i ? selectedBackground : idleBackground,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  child: InkWell(
                    onTap: () => mOnItemTapped(i),
                    child: SizedBox.expand(
                      child: _tabFace(
                        tabs[i],
                        _selectedIndex == i ? Colors.white : (day ? Colors.black : Colors.white),
                        compact: !portrait,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tabFace(({IconData? icon, String label, String tooltip}) tab, Color color, {required bool compact}) {
    final double iconSize = compact ? 22 : 32;
    final TextStyle labelStyle = TextStyle(color: color, fontSize: compact ? 12 : 14, height: 1, fontWeight: FontWeight.w600);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (tab.icon != null)
          Icon(tab.icon, size: iconSize, color: color)
        else
          SizedBox(
            height: iconSize,
            child: Center(
              child: Text('CS', style: TextStyle(fontSize: compact ? 16 : 24, fontWeight: FontWeight.bold, height: 1, color: color)),
            ),
          ),
        SizedBox(height: compact ? 2 : 4),
        Text(tab.label, style: labelStyle),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _instance = this;
    Storage().startIO();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _promptTermsThenNotices();
    });
  }

  Future<void> _emailSupport() async {
    try {
      final bool opened = await launchUrl(
        Uri.parse("mailto:$_supportEmail"),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        Toast.showToast(context, "No email app found", null, 3);
      }
    } catch (_) {
      if (mounted) {
        Toast.showToast(context, "No email app found", null, 3);
      }
    }
  }

  /// The map opens under the terms popup until the pilot signs. Notices wait
  /// so they do not cover that popup.
  Future<void> _promptTermsThenNotices() async {
    if (!mounted) {
      return;
    }
    if (!Storage().settings.isSigned()) {
      await TermsDialog.show(context);
    }
    if (!mounted || TermsDialog.isOpen) {
      return;
    }
    _checkAppNotices();
  }

  /// Pull Apps4Av messages from Firestore and show any the pilot has not
  /// dismissed. Checked on open and when the app returns to the foreground.
  Future<void> _checkAppNotices() async {
    if (_noticesOpen || !mounted || !Constants.firebaseAvailable || TermsDialog.isOpen) {
      return;
    }
    final DateTime now = DateTime.now();
    if (now.difference(_noticesCheckedAt) < const Duration(seconds: 20)) {
      return;
    }
    _noticesCheckedAt = now;
    _noticesOpen = true;
    try {
      await AppNoticeService.instance.present(context);
    } finally {
      _noticesOpen = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    switch (state) {
      case AppLifecycleState.resumed:
        // start GPS
        Storage().startIO();
        _checkAppNotices();
        break;
      case AppLifecycleState.inactive:
        // Returning from the background reports inactive before resumed.
        // Stopping here drops the GPS listen that resume just opened.
        break;
      default:
        Storage().stopIO();
        break;
    }
  }
}

