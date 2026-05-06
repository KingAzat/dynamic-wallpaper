// lib/main.dart
// Entry point. Global nav: Home | Albums | Schedule | Settings
// (matches screen2.png and screen1.png bottom bars)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/album_provider.dart';
import 'providers/navigation_provider.dart';
import 'services/storage_service.dart';
import 'ui/theme/app_theme.dart';
import 'ui/screens/library_screen.dart';
import 'ui/screens/scheduler_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.surface,
    ),
  );

  await StorageService.instance.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AlbumProvider()..load()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
      ],
      child: const WallScapeApp(),
    ),
  );
}

class WallScapeApp extends StatelessWidget {
  const WallScapeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WallScape',
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      debugShowCheckedModeBanner: false,
      home: const _AppShell(),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell();
  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  final GlobalKey<NavigatorState> _albumsNavKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavigationProvider>();

    return Scaffold(
      body: IndexedStack(
        index: nav.currentIndex,
        children: [
          const HomeScreen(),
          _buildAlbumsNavigator(),
          const SchedulerScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: nav.currentIndex,
        onDestinationSelected: (i) {
          if (i == 1 && nav.currentIndex == 1) {
            // Pop to first route if already on albums tab
            _albumsNavKey.currentState?.popUntil((r) => r.isFirst);
          }
          nav.setTab(i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.photo_library_outlined),
            selectedIcon: Icon(Icons.photo_library),
            label: 'Albums',
          ),
          NavigationDestination(
            icon: Icon(Icons.schedule_outlined),
            selectedIcon: Icon(Icons.schedule),
            label: 'Planning',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Paramètres',
          ),
        ],
      ),
    );
  }

  Widget _buildAlbumsNavigator() {
    return Navigator(
      key: _albumsNavKey,
      onGenerateRoute: (settings) {
        return MaterialPageRoute(
          builder: (context) => const LibraryScreen(),
        );
      },
    );
  }
}
