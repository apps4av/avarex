import 'package:avaremp/logbook/logbook_screen.dart';
import 'package:avaremp/instruments/pfd_screen.dart';
import 'package:avaremp/longpress_screen.dart';
import 'package:avaremp/place/airspace_3d_screen.dart';
import 'package:avaremp/place/weather_3d_screen.dart';
import 'package:avaremp/plan/plan_action_screen.dart';
import 'package:avaremp/services/app_check.dart';
import 'package:avaremp/services/login_screen.dart';
import 'package:avaremp/services/revenue_cat.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/writing_screen.dart';
import 'aircraft/aircraft_performance_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_ui_auth/firebase_ui_auth.dart';
import 'package:flutter/material.dart';
import 'ai/ai_nav_tools.dart';
import 'ai/ai_screen.dart';
import 'checklist/checklist_screen.dart';
import 'community/community_screen.dart';
import 'constants.dart';
import 'destination/destination.dart';
import 'documents_screen.dart';
import 'chart/download_screen.dart';
import 'firebase_options.dart';
import 'io/ble_io_screen.dart';
import 'io/io_screen.dart';
import 'io/ble_receiver_link.dart';
import 'link/link_screen.dart';
import 'main_screen.dart';
import 'scheduler/scheduler_screen.dart';
import 'services/app_notices_screen.dart';
import 'services/backup_screen.dart';

class CustomWidgetsBinding extends WidgetsFlutterBinding {
  @override
  ImageCache createImageCache() => Storage().imageCache;

  final List<EmailVerificationController> _emailVerificationControllers = [];

  @override
  void addObserver(WidgetsBindingObserver observer) {
    if (observer is EmailVerificationController) {
      _emailVerificationControllers.add(observer);
    }
    super.addObserver(observer);
  }

  @override
  bool removeObserver(WidgetsBindingObserver observer) {
    if (observer is EmailVerificationController) {
      _emailVerificationControllers.remove(observer);
    }
    return super.removeObserver(observer);
  }

  @override
  void handleAppLifecycleStateChanged(AppLifecycleState state) {
    // ProfileScreen never disposes EmailVerificationController; after sign-out
    // it still receives resume and hits currentUser!. Drop it first.
    for (final controller in List<EmailVerificationController>.of(
        _emailVerificationControllers)) {
      if (controller.auth.currentUser == null) {
        controller.dispose();
      }
    }
    super.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  // this is to control cache. Nexrad needs it or image caching will make it impossible to animate weather
  CustomWidgetsBinding();
  Storage().init().then((accentColor) async {
    if(Constants.firebaseAvailable) {
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        await AppCheckService.activate();
        FirebaseUIAuth.configureProviders([
          EmailAuthProvider(),
        ]);
        if(Constants.shouldShowProServices) {
          await RevenueCatService.initPlatformState();
        }
      }
      catch (e) {
        // ignore errors here
      }
    }
    runApp(const MainApp());
    if(Constants.shouldShowBluetoothLe) {
      BleReceiverLink.start();
    }
  });

}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeData>(
        valueListenable: Storage().themeNotifier,
        builder: (context, value, child) {
          return SafeArea(child: MaterialApp(
            navigatorKey: AiNavTools.navigatorKey,
            debugShowCheckedModeBanner: false,
            initialRoute: '/',
            routes: {
              '/': (context) => const MainScreen(),
              '/download': (context) => const DownloadScreen(),
              '/documents': (context) => const DocumentsScreen(),
              '/checklists': (context) => const ChecklistScreen(),
              '/performance': (context) => const AircraftPerformanceScreen(),
              '/logbook': (context) => const LogbookScreen(),
              '/pro': (context) => const LoginScreen(),
              if(Constants.shouldShowBluetoothSpp) '/io': (context) => const IoScreen(),
              if(Constants.shouldShowBluetoothLe) '/io': (context) => const BleIoScreen(),
              if(Constants.shouldShowDeviceLink) '/link': (context) => const LinkScreen(),
              '/notes': (context) => const WritingScreen(),
              '/airspace3d': (context) => const Airspace3DScreen(),
              '/weather3d': (context) => const Weather3DScreen(),
              '/pfd': (context) => const PfdScreen(),
              '/plan_actions': (context) => const PlanActionScreen(),
              '/ai': (context) => const AiScreen(),
              '/backup': (context) => const BackupScreen(),
              '/messages': (context) => const AppNoticesScreen(),
              '/community': (context) => const CommunityScreen(),
              '/scheduler': (context) => const SchedulerScreen(),
              '/popup': (context) {
                  final args = ModalRoute.of(context)!.settings.arguments as List<Destination>;
                  return LongPressScreen(destinations: args);
                }
            },
            theme: value,
          )); // Safe Area so things from OS do not get in the way
        });
    }
  }
