import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/view/admin_dashboard_screen.dart';
import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/view/admin_register_screen.dart';
import '../features/auth/view/login_screen.dart';
import '../features/seller/view/seller_dashboard_screen.dart';
import '../features/seller/view/seller_profile_setup_screen.dart';
import '../features/splash/view/splash_screen.dart';
import 'route_names.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final authController = context.read<AuthBloc>();
      final currentPath = state.uri.path;
      final publicRoutes = ['/', '/login', '/admin-register'];
      final hasSession = authController.hasSession;
      final currentUser = authController.currentUser;

      if (currentPath == '/') {
        if (authController.hasInactiveSellerSession()) {
          authController.clearInactiveSellerSession(showMessage: false);
          return '/login';
        }

        return authController.getSessionRedirectPath();
      }

      if (!hasSession) {
        return publicRoutes.contains(currentPath) ? null : '/login';
      }

      final role = authController.currentRole;
      final isAuthRoute =
          currentPath == '/login' || currentPath == '/admin-register';
      final isAdminRoute = currentPath.startsWith('/admin-dashboard');
      final isSellerRoute =
          currentPath.startsWith('/seller-dashboard') ||
          currentPath.startsWith('/seller-profile-setup');

      if (authController.hasInactiveSellerSession()) {
        authController.clearInactiveSellerSession(showMessage: false);
        return '/login';
      }

      if (isAuthRoute) {
        return authController.getSessionRedirectPath();
      }

      if (role == 'seller' && isAdminRoute) {
        return authController.getSessionRedirectPath();
      }

      if (role == 'admin' && isSellerRoute) {
        return authController.getSessionRedirectPath();
      }

      if (role == 'seller' &&
          currentUser?.firstLogin == true &&
          currentPath.startsWith('/seller-dashboard')) {
        return '/seller-profile-setup';
      }

      if (role == 'seller' &&
          currentUser?.firstLogin == false &&
          currentPath.startsWith('/seller-profile-setup')) {
        return '/seller-dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        name: RouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        name: RouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/admin-register',
        name: RouteNames.adminRegister,
        builder: (context, state) => const AdminRegisterScreen(),
      ),
      GoRoute(
        path: '/admin-dashboard',
        name: RouteNames.adminDashboard,
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/seller-dashboard',
        name: RouteNames.sellerDashboard,
        builder: (context, state) => const SellerDashboardScreen(),
      ),
      GoRoute(
        path: '/seller-profile-setup',
        name: RouteNames.sellerProfileSetup,
        builder: (context, state) => const SellerProfileSetupScreen(),
      ),
    ],
  );
}
