import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/app_failure.dart';
import 'package:luminusa/models/report.dart';
import 'package:luminusa/repositories/report_repository.dart';
import 'package:luminusa/services/supabase_service.dart';

void main() {
  setUp(SupabaseService.instance.reset);

  group('ReportRepository', () {
    test('menolak booking ID kosong sebelum mengakses Supabase', () {
      expect(
        () => ReportRepository().fetchByBookingId(' '),
        throwsArgumentError,
      );
    });

    test('menyampaikan kegagalan konfigurasi saat membaca laporan', () async {
      await expectLater(
        ReportRepository().fetchByBookingId('booking-1'),
        throwsA(
          isA<AppFailure>().having(
            (failure) => failure.code,
            'code',
            'supabase_not_configured',
          ),
        ),
      );
    });

    test('menyampaikan kegagalan konfigurasi saat menyimpan laporan', () async {
      final report = Report(
        bookingId: 'booking-1',
        parentId: 'parent-1',
        teacherId: 'teacher-1',
        material: 'Belajar pecahan',
        understandingLevel: 3,
      );

      await expectLater(
        ReportRepository().createReport(report),
        throwsA(
          isA<AppFailure>().having(
            (failure) => failure.code,
            'code',
            'supabase_not_configured',
          ),
        ),
      );
    });
  });
}
