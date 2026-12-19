import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/app_failure.dart';
import 'package:luminusa/models/booking.dart';
import 'package:luminusa/models/report.dart';
import 'package:luminusa/providers/report_provider.dart';
import 'package:luminusa/repositories/booking_repository.dart';
import 'package:luminusa/repositories/report_draft_repository.dart';
import 'package:luminusa/repositories/report_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('ParentReportProvider memuat laporan untuk orang tua aktif', () async {
    final repository = _MemoryReportRepository()
      ..parentReports = [
        Report(
          id: 'report-1',
          bookingId: 'booking-1',
          parentId: 'parent-1',
          teacherId: 'teacher-1',
          material: 'Pecahan',
          understandingLevel: 4,
          createdAt: DateTime(2026, 12, 19),
        ),
      ];
    final provider = ParentReportProvider(
      parentId: 'parent-1',
      reportRepository: repository,
    );
    addTearDown(provider.dispose);

    await provider.loadReports();

    expect(repository.requestedParentId, 'parent-1');
    expect(provider.reports.map((report) => report.id), ['report-1']);
    expect(provider.errorMessage, isNull);
  });

  test(
    'hanya memilih sesi selesai dan memulihkan draf sesi tersebut',
    () async {
      final draftRepository = ReportDraftRepository();
      await draftRepository.save(
        teacherId: 'teacher-1',
        bookingId: 'completed-1',
        draft: const ReportDraft(
          material: 'Pecahan',
          understandingLevel: 4,
          notes: 'Memahami contoh.',
        ),
      );
      final provider = _provider(draftRepository: draftRepository);
      addTearDown(provider.dispose);

      await provider.loadTeacherBookings();

      expect(provider.completedBookings.map((booking) => booking.id), [
        'completed-1',
      ]);
      expect(provider.selectedBooking?.id, 'completed-1');
      expect(provider.draft.material, 'Pecahan');
      expect(provider.draft.understandingLevel, 4);
      expect(provider.draft.notes, 'Memahami contoh.');
    },
  );

  test(
    'mengirim laporan berdasarkan booking selesai dan menghapus draf',
    () async {
      final draftRepository = ReportDraftRepository();
      final reportRepository = _MemoryReportRepository();
      final provider = _provider(
        reportRepository: reportRepository,
        draftRepository: draftRepository,
      );
      addTearDown(provider.dispose);

      await provider.loadTeacherBookings();
      provider.updateMaterial('  Pecahan sederhana  ');
      provider.updateUnderstandingLevel(5);
      provider.updateNotes(' Anak menguasai materi. ');

      expect(await provider.saveReport(), isTrue);
      expect(reportRepository.createdReport?.bookingId, 'completed-1');
      expect(reportRepository.createdReport?.parentId, 'parent-1');
      expect(reportRepository.createdReport?.teacherId, 'teacher-1');
      expect(reportRepository.createdReport?.material, 'Pecahan sederhana');
      expect(reportRepository.createdReport?.understandingLevel, 5);
      expect(reportRepository.createdReport?.notes, 'Anak menguasai materi.');
      expect(provider.existingReport, isNotNull);
      expect(
        await draftRepository.fetch(
          teacherId: 'teacher-1',
          bookingId: 'completed-1',
        ),
        isNull,
      );
    },
  );

  test(
    'menolak laporan tanpa materi atau untuk sesi yang belum selesai',
    () async {
      final provider = _provider();
      addTearDown(provider.dispose);

      await provider.loadTeacherBookings();
      expect(await provider.saveReport(), isFalse);
      expect(provider.errorMessage, 'Materi yang dipelajari wajib diisi.');

      provider.updateMaterial('Pecahan');
      expect(await provider.saveReport(), isTrue);
      expect(provider.completedBookings.map((booking) => booking.status), [
        BookingStatus.selesai,
      ]);
    },
  );

  test('kegagalan kirim mempertahankan draf lokal untuk dicoba lagi', () async {
    final draftRepository = ReportDraftRepository();
    final reportRepository = _MemoryReportRepository()..failCreate = true;
    final provider = _provider(
      reportRepository: reportRepository,
      draftRepository: draftRepository,
    );
    addTearDown(provider.dispose);

    await provider.loadTeacherBookings();
    provider.updateMaterial('Pecahan');

    expect(await provider.saveReport(), isFalse);
    expect(
      (await draftRepository.fetch(
        teacherId: 'teacher-1',
        bookingId: 'completed-1',
      ))?.material,
      'Pecahan',
    );
    expect(provider.errorMessage, 'Kirim laporan gagal.');
  });
}

ReportProvider _provider({
  ReportRepository? reportRepository,
  ReportDraftRepository? draftRepository,
}) {
  return ReportProvider(
    teacherId: 'teacher-1',
    bookingRepository: _MemoryBookingRepository([
      _booking(id: 'waiting-1', status: BookingStatus.menunggu),
      _booking(id: 'completed-1', status: BookingStatus.selesai),
    ]),
    reportRepository: reportRepository ?? _MemoryReportRepository(),
    draftRepository: draftRepository ?? ReportDraftRepository(),
  );
}

Booking _booking({required String id, required BookingStatus status}) {
  return Booking(
    id: id,
    parentId: 'parent-1',
    teacherId: 'teacher-1',
    subject: 'Matematika',
    scheduledAt: DateTime(2026, 12, 18, 10),
    endAt: DateTime(2026, 12, 18, 11),
    status: status,
  );
}

class _MemoryBookingRepository extends BookingRepository {
  _MemoryBookingRepository(this.bookings);

  final List<Booking> bookings;

  @override
  Future<List<Booking>> fetchForTeacher(String teacherId) async => bookings;
}

class _MemoryReportRepository extends ReportRepository {
  Report? createdReport;
  bool failCreate = false;
  String? requestedParentId;
  List<Report> parentReports = [];

  @override
  Future<Report?> fetchByBookingId(String bookingId) async => createdReport;

  @override
  Future<List<Report>> fetchForParent(String parentId) async {
    requestedParentId = parentId;
    return parentReports;
  }

  @override
  Future<Report> createReport(Report report) async {
    if (failCreate) {
      throw const AppFailure('Kirim laporan gagal.', code: 'offline');
    }
    createdReport = report;
    return report;
  }
}
