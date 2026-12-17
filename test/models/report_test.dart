import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/report.dart';

void main() {
  group('Report', () {
    test('membaca kolom reports dan tanggal dari Supabase', () {
      final report = Report.fromMap(<String, dynamic>{
        'id': 'report-1',
        'booking_id': 'booking-1',
        'parent_id': 'parent-1',
        'teacher_id': 'teacher-1',
        'summary': 'Belajar pecahan sederhana',
        'progress': 'Mulai memahami penjumlahan pecahan',
        'created_at': '2026-12-18T08:00:00.000Z',
        'updated_at': '2026-12-18T08:00:00.000Z',
      });

      expect(report.id, 'report-1');
      expect(report.bookingId, 'booking-1');
      expect(report.parentId, 'parent-1');
      expect(report.teacherId, 'teacher-1');
      expect(report.summary, 'Belajar pecahan sederhana');
      expect(report.progress, 'Mulai memahami penjumlahan pecahan');
      expect(report.createdAt, DateTime.utc(2026, 12, 18, 8));
      expect(report.updatedAt, DateTime.utc(2026, 12, 18, 8));
    });

    test('menghasilkan payload insert tanpa ID dan timestamp database', () {
      const report = Report(
        bookingId: 'booking-1',
        parentId: 'parent-1',
        teacherId: 'teacher-1',
        summary: 'Belajar pecahan sederhana',
      );

      expect(report.toInsertMap(), <String, dynamic>{
        'booking_id': 'booking-1',
        'parent_id': 'parent-1',
        'teacher_id': 'teacher-1',
        'summary': 'Belajar pecahan sederhana',
        'progress': null,
      });
    });

    test('menolak data wajib yang tidak lengkap', () {
      expect(
        () => Report.fromMap(<String, dynamic>{
          'booking_id': 'booking-1',
          'parent_id': 'parent-1',
          'teacher_id': 'teacher-1',
          'summary': '',
        }),
        throwsFormatException,
      );
    });
  });
}
