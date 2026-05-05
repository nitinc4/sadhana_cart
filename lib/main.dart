import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:sadhana_cart/firebase_options.dart';
import 'package:sadhana_cart/core/app routes/app_routes.dart';
import 'package:sadhana_cart/core/helper/main_helper.dart';
import 'package:sadhana_cart/core/themes/theme_provider.dart';
import 'package:sadhana_cart/core/themes/app_themes.dart';
import 'package:sadhana_cart/core/widgets/colorful_loader.dart';
import 'package:sadhana_cart/core/common model/notification/notification_model.dart';
import 'package:sadhana_cart/core/service/notification_service.dart';
import 'package:sadhana_cart/features/splash/view/splash_page_mobile.dart';
import 'package:sadhana_cart/features/offline/view/offline_page.dart';
import 'package:sadhana_cart/features/bottom nav/view/bottom_nav_option.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/core/services/algolia/algolia_service.dart';
import 'package:sadhana_cart/core/config/algolia_config.dart'; // ✅ Added

/// ---------------- PROVIDERS ----------------

final localeProvider =
StateProvider<Locale>((ref) => const Locale('en', ''));

final GlobalKey<NavigatorState> navigatorKey =
    NotificationService.navigatorKey;

/// ---------------- MAIN ----------------

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Initialize Hive FIRST (needed by splash screen and other services)
  await Hive.initFlutter();

  if (!Hive.isAdapterRegistered(8)) {
    Hive.registerAdapter(NotificationModelAdapter());
  }

  await Hive.openBox<NotificationModel>('notificationBox');

  // ✅ Initialize localDataBox for auth state and other local data
  await Hive.openBox('localDataBox');

  // ✅ Initialize recentlyViewed box for offline support
  await Hive.openBox<String>('recentlyViewed');

  final container = ProviderContainer();

  // ✅ Initialize Firebase BEFORE runApp to prevent core/no-app errors
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Firebase init error: $e");
  }

  // 🚀 RUN APP
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MyApp(),
    ),
  );

  // 🔥 Initialize remaining services in background
  unawaited(_initializeApp(container));
}

/// ---------------- BACKGROUND INITIALIZATION ----------------

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

Future<void> _initializeApp(ProviderContainer container) async {
  try {
    // Firebase already initialized in main()
    
    await FirebaseAppCheck.instance.activate(
      androidProvider: AndroidProvider.debug,
    );

    // ✅ Enable Firestore offline persistence for faster loads
    final firestore = FirebaseFirestore.instance;
    await firestore.enableNetwork();
    firestore.settings = const Settings(
      persistenceEnabled: true,
      sslEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );

    // ✅ Parallelize independent services
    await Future.wait([
      MainHelper.inits(),
      _initNotifications(),
      _initAlgolia(),
    ], eagerError: false);

  } catch (e) {
    debugPrint("Background init error: $e");
  }
}

/// ✅ NEW: Separate Notifications initialization (Hive already initialized)
Future<void> _initNotifications() async {
  try {
    final notificationService = NotificationService(container: ProviderContainer());
    await notificationService.initialize();

    // Initialize flutter_local_notifications
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  } catch (e) {
    debugPrint("Notifications init error: $e");
  }
}

/// ✅ NEW: Separate Algolia initialization
Future<void> _initAlgolia() async {
  try {
    AlgoliaService().initialize(
      applicationId: AlgoliaConfig.applicationId,
      apiKey: AlgoliaConfig.apiKey,
      indexName: AlgoliaConfig.indexName,
    );
  } catch (e) {
    debugPrint("Algolia init error: $e");
  }
}

/// ---------------- APP ----------------

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeNotifierProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp(
      title: "Sadhana Cart",
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,

      theme: AppThemes.lightTheme,
      darkTheme: AppThemes.darkTheme,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,

      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', ''),
        Locale('ta', ''),
        Locale('te', ''),
        Locale('ml', ''),
        Locale('kn', ''),
      ],
      locale: locale,

      routes: AppRoutes.routes,
      home: const ConnectivityBuilder(),
    );
  }
}

/// ---------------- CONNECTIVITY ----------------

class ConnectivityBuilder extends StatefulWidget {
  const ConnectivityBuilder({super.key});

  @override
  State<ConnectivityBuilder> createState() =>
      _ConnectivityBuilderState();
}

class _ConnectivityBuilderState
    extends State<ConnectivityBuilder> {
  late StreamSubscription<List<ConnectivityResult>>
  _connectivitySubscription;

  bool _isCurrentlyOffline = false;
  bool _initialized = false;

  Future<bool> _hasInternetConnection(
      {Duration timeout = const Duration(seconds: 3)}) async {
    try {
      final result =
      await InternetAddress.lookup('google.com')
          .timeout(timeout);
      return result.isNotEmpty &&
          result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();

    _checkInitialConnection();

    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen(
              (results) async {
            // ✅ CHECK MOUNTED BEFORE setState()
            if (!mounted) return;

            final offline =
            results.contains(ConnectivityResult.none);

            if (offline) {
              setState(() => _isCurrentlyOffline = true);
            } else {
              final verified =
              await _hasInternetConnection();
              // ✅ CHECK MOUNTED AGAIN AFTER ASYNC
              if (mounted) {
                setState(() => _isCurrentlyOffline = !verified);
              }
            }
          },
        );
  }

  Future<void> _checkInitialConnection() async {
    final result =
    await Connectivity().checkConnectivity();

    final offline =
    result.contains(ConnectivityResult.none);

    if (offline) {
      _isCurrentlyOffline = true;
    } else {
      _isCurrentlyOffline =
      !(await _hasInternetConnection());
    }

    _initialized = true;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Scaffold(
        body: Center(child: MorphBarsLoader()),
      );
    }

    if (_isCurrentlyOffline) {
      return OfflinePage(
        onRetry: () async {
          final hasInternet =
          await _hasInternetConnection();
          if (hasInternet) {
            navigatorKey.currentState?.pushReplacement(
              MaterialPageRoute(
                builder: (_) =>
                const SplashPageMobile(),
              ),
            );
          }
        },
      );
    }

    // ✅ Use a StreamBuilder to reactively listen to auth state changes
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        final isLoggedIn = snapshot.hasData && snapshot.data != null;

        if (isLoggedIn) {
          return const BottomNavOption();
        }

        return const SplashPageMobile();
      },
    );
  }
}
