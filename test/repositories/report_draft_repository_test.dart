import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/report.dart';
import 'package:luminusa/repositories/report_draft_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'draf tetap tersedia dari repository baru setelah dibuat ulang',
    () async {
      final firstRepository = ReportDraftRepository();
      const draft = ReportDraft(
        material: 'Pecahan sederhana',
        understandingLevel: 4,
        notes: 'Anak sudah memahami contoh dasar.',
      );

      await firstRepository.save(
        teacherId: 'teacher-1',
        bookingId: 'booking-1',
        draft: draft,
      );

      final restored = await ReportDraftRepository().fetch(
        teacherId: 'teacher-1',
        bookingId: 'booking-1',
      );

      expect(restored?.material, draft.material);
      expect(restored?.understandingLevel, draft.understandingLevel);
      expect(restored?.notes, draft.notes);
    },
  );

  test('draf terisolasi per pengajar dan sesi lalu dapat dihapus', () async {
    final repository = ReportDraftRepository();
    const draft = ReportDraft(material: 'Membaca');

    await repository.save(
      teacherId: 'teacher-1',
      bookingId: 'booking-1',
      draft: draft,
    );
    await repository.save(
      teacherId: 'teacher-2',
      bookingId: 'booking-1',
      draft: const ReportDraft(material: 'Menulis'),
    );

    expect(
      (await repository.fetch(
        teacherId: 'teacher-1',
        bookingId: 'booking-1',
      ))?.material,
      'Membaca',
    );
    expect(
      (await repository.fetch(teacherId: 'teacher-1', bookingId: 'booking-2')),
      isNull,
    );

    await repository.delete(teacherId: 'teacher-1', bookingId: 'booking-1');
    expect(
      await repository.fetch(teacherId: 'teacher-1', bookingId: 'booking-1'),
      isNull,
    );
    expect(
      (await repository.fetch(
        teacherId: 'teacher-2',
        bookingId: 'booking-1',
      ))?.material,
      'Menulis',
    );
  });

  test('menolak payload draf lokal yang rusak', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      'report_draft:teacher-1:booking-1',
      '{"material":"Pecahan","understanding_level":8,"notes":""}',
    );

    await expectLater(
      ReportDraftRepository().fetch(
        teacherId: 'teacher-1',
        bookingId: 'booking-1',
      ),
      throwsFormatException,
    );
  });
}
