import 'package:flutter/material.dart';

import '../screens/admin/admin_verification_screen.dart';
import '../screens/auth/auth_gate.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/teacher_profile_form_screen.dart';
import '../screens/search/teacher_search_screen.dart';
import 'app_routes.dart';

/// Peta rute aplikasi.
///
/// Satu tempat untuk menambah layar baru. Rute yang belum dikenal dikembalikan
/// ke gerbang autentikasi supaya aplikasi tidak menampilkan layar kosong.
class AppRouter {
  const AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final route = _routeFor(settings.name);
    if (route != null) return route;

    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => const AuthGate(),
    );
  }

  static MaterialPageRoute<void>? _routeFor(String? name) {
    switch (name) {
      case AppRoutes.login:
        return MaterialPageRoute<void>(builder: (_) => const LoginScreen());
      case AppRoutes.register:
        return MaterialPageRoute<void>(builder: (_) => const RegisterScreen());
      case AppRoutes.home:
        return MaterialPageRoute<void>(builder: (_) => const HomeScreen());
      case AppRoutes.profile:
        return MaterialPageRoute<void>(builder: (_) => const ProfileScreen());
      case AppRoutes.teacherProfileForm:
        return MaterialPageRoute<void>(
          builder: (_) => const TeacherProfileFormScreen(),
        );
      case AppRoutes.adminVerification:
        return MaterialPageRoute<void>(
          builder: (_) => const AdminVerificationScreen(),
        );
      case AppRoutes.teacherSearch:
        return MaterialPageRoute<void>(
          builder: (_) => const TeacherSearchScreen(),
        );
      default:
        return null;
    }
  }
}
