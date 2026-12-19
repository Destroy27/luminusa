import 'package:flutter/material.dart';

import '../screens/admin/admin_verification_screen.dart';
import '../screens/auth/auth_gate.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/booking/parent_booking_list_screen.dart';
import '../screens/booking/teacher_booking_list_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/teacher_profile_form_screen.dart';
import '../screens/report/report_form_screen.dart';
import '../screens/report/parent_report_list_screen.dart';
import '../screens/search/teacher_search_screen.dart';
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
      case AppRoutes.practice:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const _ParentFeaturePlaceholder(
            title: 'Bank soal & latihan',
            taskId: 'T25',
            icon: Icons.quiz_outlined,
          ),
        );
      default:
        return null;
    }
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

class _ParentFeaturePlaceholder extends StatelessWidget {
  const _ParentFeaturePlaceholder({
    required this.title,
    required this.taskId,
    required this.icon,
  });

  final String title;
  final String taskId;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48),
              const SizedBox(height: 16),
              Text(
                'Fitur ini sedang disiapkan pada $taskId.',
                textAlign: TextAlign.center,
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
