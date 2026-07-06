import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'env_config.dart';
import 'screens/home_screen.dart';
import 'screens/saved_screen.dart';
import 'screens/settings_screen.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await NotificationBootstrapper.initializeFirebase();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  EnvConfig.loadFast();

  final settings = AppSettings();
  await settings.load();

  runApp(SpillTheNewsApp(settings: settings));
  unawaited(EnvConfig.loadSlow());
  unawaited(NotificationBootstrapper.initialize());
}

class NotificationBootstrapper {
  static bool _firebaseReady = false;

  static bool _isFirebaseSupported() {
    try {
      return Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
    } catch (_) {
      return false;
    }
  }

  static Future<void> initializeFirebase() async {
    if (_firebaseReady || !_isFirebaseSupported()) return;

    try {
      await Firebase.initializeApp();
      _firebaseReady = true;
    } catch (_) {
      _firebaseReady = false;
    }
  }

  static Future<void> initialize() async {
    await initializeFirebase();
    if (!_firebaseReady) return;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await messaging.subscribeToTopic('breaking-news');
    } catch (_) {
    }
  }
}

class SpillTheNewsApp extends StatefulWidget {
  const SpillTheNewsApp({super.key, required this.settings});

  final AppSettings settings;

  @override
  State<SpillTheNewsApp> createState() => _SpillTheNewsAppState();
}

class _SpillTheNewsAppState extends State<SpillTheNewsApp> {
  late final AppSettings settings;

  @override
  void initState() {
    super.initState();
    settings = widget.settings;
    settings.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    settings.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spill the News',
      debugShowCheckedModeBanner: false,
      themeMode: settings.themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFC9A84C),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFC9A84C),
          brightness: Brightness.dark,
          surface: const Color(0xFF0D0D0D),
        ).copyWith(
          surface: const Color(0xFF0D0D0D),
          surfaceContainerHighest: const Color(0xFF1A1A1A),
          surfaceContainer: const Color(0xFF1A1A1A),
          surfaceContainerLow: const Color(0xFF111111),
          surfaceContainerHigh: const Color(0xFF222222),
          surfaceBright: const Color(0xFF1A1A1A),
          surfaceDim: const Color(0xFF0A0A0A),
        ),
        scaffoldBackgroundColor: const Color(0xFF000000),
        useMaterial3: true,
      ),
      home: MainNavigation(settings: settings),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key, required this.settings});

  final AppSettings settings;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _setupForegroundNotifications();
  }

  void _setupForegroundNotifications() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (!mounted) return;
      final notification = message.notification;
      if (notification == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(notification.title ?? 'Breaking news'),
          action: notification.body != null
              ? SnackBarAction(
                  label: notification.body!.length > 60
                      ? 'View'
                      : notification.body!,
                  onPressed: () {},
                )
              : null,
          duration: const Duration(seconds: 4),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(settings: widget.settings),
      SavedScreen(settings: widget.settings),
      SettingsScreen(settings: widget.settings),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        indicatorColor: Theme.of(context).colorScheme.primary.withAlpha(30),
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, color: _currentIndex == 0 ? Theme.of(context).colorScheme.primary : null),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded, color: _currentIndex == 1 ? Theme.of(context).colorScheme.primary : null),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined, color: _currentIndex == 2 ? Theme.of(context).colorScheme.primary : null),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
