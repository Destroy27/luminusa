import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_role.dart';
import '../providers/admin_user_provider.dart';
import '../providers/auth_provider.dart';
import '../repositories/admin_user_repository.dart';
import '../screens/admin/admin_users_screen.dart';
import '../screens/admin/admin_verification_screen.dart';
import '../screens/auth/auth_gate.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/booking/parent_booking_list_screen.dart';
import '../screens/booking/teacher_booking_list_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/practice/practice_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/teacher_profile_form_screen.dart';
import '../screens/practice/parent_practice_assignments_screen.dart';
import '../screens/report/report_form_screen.dart';
import '../screens/report/parent_report_list_screen.dart';
import '../screens/reviews/teacher_reviews_screen.dart';
import '../screens/search/teacher_search_screen.dart';
import '../screens/practice/teacher_practice_screen.dart';
import 'app_routes.dart';

/// Peta rute aplikasi.
///
/// Satu tempat untuk menambah layar baru. Rute yang belum dikenal dikembalikan
/// ke gerbang autentikasi supaya aplikasi tidak menampilkan layar kosong.
class AppRouter {
  const AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final route = _routeFor(settings);
    if (route != null) return route;

    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => const AuthGate(),
    );
  }

  static MaterialPageRoute<void>? _routeFor(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.login:
        return MaterialPageRoute<void>(builder: (_) => const LoginScreen());
      case AppRoutes.register:
        return MaterialPageRoute<void>(builder: (_) => const RegisterScreen());
      case AppRoutes.home:
        return MaterialPageRoute<void>(builder: (_) => const HomeScreen());
      case AppRoutes.profile:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => ProfileScreen(
            asAdminTab:
                context.read<AuthProvider>().profile?.role == UserRole.admin,
            asTeacherTab:
                context.read<AuthProvider>().profile?.role ==
                    UserRole.pengajar &&
                settings.arguments is bool &&
                settings.arguments as bool == false,
            showAppBar:
                settings.arguments is! bool || settings.arguments as bool,
          ),
        );
      case AppRoutes.teacherProfileForm:
        return MaterialPageRoute<void>(
          builder: (_) => const TeacherProfileFormScreen(),
        );
      case AppRoutes.adminVerification:
        return MaterialPageRoute<void>(
          builder: (_) => const AdminVerificationScreen(),
        );
      case AppRoutes.adminUsers:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<AdminUserProvider>(
            create: (_) => AdminUserProvider(repository: AdminUserRepository()),
            child: const AdminUsersScreen(),
          ),
        );
      case AppRoutes.teacherSearch:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const TeacherSearchScreen(),
        );
      case AppRoutes.parentBookings:
        final parentId = settings.arguments;
        if (parentId is! String || parentId.trim().isEmpty) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const _MissingParentIdScreen(),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ParentBookingListScreen(parentId: parentId),
        );
      case AppRoutes.teacherBookings:
        final teacherId = settings.arguments;
        if (teacherId is! String || teacherId.trim().isEmpty) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const _MissingTeacherIdScreen(),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => TeacherBookingListScreen(teacherId: teacherId),
        );
      case AppRoutes.teacherReportForm:
        final teacherId = settings.arguments;
        if (teacherId is! String || teacherId.trim().isEmpty) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const _MissingReportTeacherIdScreen(),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ReportFormScreen(teacherId: teacherId),
        );
      case AppRoutes.parentReports:
        final parentId = settings.arguments;
        if (parentId is! String || parentId.trim().isEmpty) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const _MissingReportParentIdScreen(),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ParentReportListScreen(parentId: parentId),
        );
      case AppRoutes.teacherReviews:
        final teacherId = settings.arguments;
        if (teacherId is! String || teacherId.trim().isEmpty) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const _MissingTeacherReviewsIdScreen(),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => TeacherReviewsScreen(teacherId: teacherId),
        );
      case AppRoutes.teacherPractice:
        final teacherId = settings.arguments;
        if (teacherId is! String || teacherId.trim().isEmpty) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const _MissingPracticeUserScreen(
              title: 'Kelola latihan',
              message: 'Data akun pengajar tidak tersedia. Kembali ke beranda, lalu coba lagi.',
            ),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => TeacherPracticeScreen(teacherId: teacherId),
        );
      case AppRoutes.parentPracticeAssignments:
        final parentId = settings.arguments;
        if (parentId is! String || parentId.trim().isEmpty) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const _MissingPracticeUserScreen(
              title: 'Latihan dari pengajar',
              message: 'Data akun orang tua tidak tersedia. Kembali ke beranda, lalu coba lagi.',
            ),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ParentPracticeAssignmentsScreen(parentId: parentId),
        );
      case AppRoutes.practice:
        final parentId = settings.arguments;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) =>
              PracticeScreen(parentId: parentId is String ? parentId : null),
        );
      default:
        return null;
    }
  }
}

class _MissingPracticeUserScreen extends StatelessWidget {
  const _MissingPracticeUserScreen({
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

class _MissingReportTeacherIdScreen extends StatelessWidget {
  const _MissingReportTeacherIdScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Isi laporan sesi')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Data akun pengajar tidak tersedia. Kembali ke beranda, lalu coba lagi.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MissingReportParentIdScreen extends StatelessWidget {
  const _MissingReportParentIdScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan belajar')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Data akun orang tua tidak tersedia. Kembali ke beranda, '
                'lalu coba lagi.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MissingParentIdScreen extends StatelessWidget {
  const _MissingParentIdScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Data akun tidak tersedia. Kembali ke beranda, lalu coba lagi.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MissingTeacherIdScreen extends StatelessWidget {
  const _MissingTeacherIdScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan masuk')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Data akun pengajar tidak tersedia. Kembali ke beranda, lalu coba lagi.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MissingTeacherReviewsIdScreen extends StatelessWidget {
  const _MissingTeacherReviewsIdScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ulasan orang tua')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Data akun pengajar tidak tersedia. Kembali ke beranda, lalu coba lagi.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
