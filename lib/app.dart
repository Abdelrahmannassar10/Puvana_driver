import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/theme/app_theme.dart';
import 'core/localization/locale_provider.dart';
import 'features/auth/auth_provider.dart';
import 'features/splash/splash_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/home/home_screen.dart';
import 'features/daily_route/daily_locations_screen.dart';
import 'features/daily_route/active_delivery_screen.dart';
import 'features/saved_locations/saved_locations_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/admin/admin_login_screen.dart';
import 'features/admin/admin_home_screen.dart';
import 'features/admin/admin_add_driver_screen.dart';
import 'features/admin/admin_driver_detail_screen.dart';
import 'models/driver.dart';

final goRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final isLoggedIn = authState.status == AuthStatus.authenticated;
      final isAdmin = authState.role == UserRole.admin;
      final location = state.uri.toString();

      final publicRoutes = ['/', '/login', '/admin/login'];

      if (isLoggedIn && isAdmin) {
        if (location == '/admin/login') return '/admin/drivers';
        if (!location.startsWith('/admin')) return '/admin/drivers';
        return null;
      }

      if (isLoggedIn && !isAdmin) {
        if (location == '/login') return '/home';
        if (location.startsWith('/admin')) return '/home';
        return null;
      }

      if (!isLoggedIn && !publicRoutes.contains(location)) {
        if (location.startsWith('/admin')) return '/admin/login';
        return '/login';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/daily', builder: (_, _) => const DailyLocationsScreen()),
      GoRoute(
        path: '/active_delivery',
        builder: (_, _) => const ActiveDeliveryScreen(),
      ),
      GoRoute(
        path: '/saved',
        builder: (_, _) => const SavedLocationsScreen(),
      ),
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      GoRoute(
        path: '/admin/login',
        builder: (_, _) => const AdminLoginScreen(),
      ),
      GoRoute(
        path: '/admin/drivers',
        builder: (_, _) => const AdminHomeScreen(),
      ),
      GoRoute(
        path: '/admin/add-driver',
        builder: (_, _) => const AdminAddDriverScreen(),
      ),
      GoRoute(
        path: '/admin/driver/:id',
        builder: (context, state) {
          final driver = state.extra as Driver;
          return AdminDriverDetailScreen(driver: driver);
        },
      ),
    ],
  );
});

class PuvanaApp extends ConsumerWidget {
  const PuvanaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'Puvana Driver',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}