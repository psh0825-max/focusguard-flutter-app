import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'config/theme.dart';
import 'screens/main_screen.dart';
import 'screens/welcome_screen.dart';

/// FocusGuard 앱 루트
/// 첫 실행 시 온보딩 → 메인 화면
/// © 2026 LightOn Plus Lab

class FocusGuardApp extends ConsumerWidget {
  const FocusGuardApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'FocusGuard',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const _AppHome(),
    );
  }
}

class _AppHome extends StatefulWidget {
  const _AppHome();

  @override
  State<_AppHome> createState() => _AppHomeState();
}

class _AppHomeState extends State<_AppHome> {
  bool _isFirstRun = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkFirstRun();
  }

  Future<void> _checkFirstRun() async {
    final firstRun = await WelcomeScreen.isFirstRun();
    setState(() {
      _isFirstRun = firstRun;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.bgPrimary,
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.emerald500,
          ),
        ),
      );
    }

    if (_isFirstRun) {
      return WelcomeScreen(
        onDone: () {
          setState(() => _isFirstRun = false);
        },
      );
    }

    return const MainScreen();
  }
}
