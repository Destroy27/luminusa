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
        'material': 'Belajar pecahan sederhana',
        'understanding_level': 4,
        'notes': 'Mulai memahami penjumlahan pecahan',
        'created_at': '2026-12-18T08:00:00.000Z',
        'updated_at': '2026-12-18T08:00:00.000Z',
      });

      expect(report.id, 'report-1');
      expect(report.bookingId, 'booking-1');
      expect(report.parentId, 'parent-1');
      expect(report.teacherId, 'teacher-1');
      expect(report.material, 'Belajar pecahan sederhana');
      expect(report.understandingLevel, 4);
      expect(report.notes, 'Mulai memahami penjumlahan pecahan');
      expect(report.createdAt, DateTime.utc(2026, 12, 18, 8));
      expect(report.updatedAt, DateTime.utc(2026, 12, 18, 8));
    });

    test('menghasilkan payload insert tanpa ID dan timestamp database', () {
      final report = Report(
        bookingId: 'booking-1',
        parentId: 'parent-1',
        teacherId: 'teacher-1',
        material: 'Belajar pecahan sederhana',
        understandingLevel: 3,
      );

      expect(report.toInsertMap(), <String, dynamic>{
        'booking_id': 'booking-1',
        'parent_id': 'parent-1',
        'teacher_id': 'teacher-1',
        'material': 'Belajar pecahan sederhana',
        'understanding_level': 3,
        'notes': null,
      });
    });

    test('menolak data wajib yang tidak lengkap', () {
      expect(
        () => Report.fromMap(<String, dynamic>{
          'booking_id': 'booking-1',
          'parent_id': 'parent-1',
          'teacher_id': 'teacher-1',
          'material': '',
          'understanding_level': 3,
        }),
        throwsFormatException,
      );
    });

    test('menolak tingkat pemahaman di luar rentang database', () {
      expect(
        () => Report(
          bookingId: 'booking-1',
          parentId: 'parent-1',
          teacherId: 'teacher-1',
          material: 'Belajar pecahan',
          understandingLevel: 6,
        ),
        throwsRangeError,
      );
    });
  });
}
