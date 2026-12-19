import 'package:flutter/foundation.dart';

import '../models/app_failure.dart';
import '../models/booking.dart';
import '../models/report.dart';
import '../repositories/booking_repository.dart';
import '../repositories/report_draft_repository.dart';
import '../repositories/report_repository.dart';

/// State dan alur pengisian laporan sesi pengajar (T22).
class ReportProvider extends ChangeNotifier {
  ReportProvider({
    required this.teacherId,
    BookingRepository? bookingRepository,
    ReportRepository? reportRepository,
    ReportDraftRepository? draftRepository,
  }) : _bookingRepository = bookingRepository ?? BookingRepository(),
       _reportRepository = reportRepository ?? ReportRepository(),
       _draftRepository = draftRepository ?? ReportDraftRepository();

  final String teacherId;
  final BookingRepository _bookingRepository;
  final ReportRepository _reportRepository;
  final ReportDraftRepository _draftRepository;

  List<Booking> completedBookings = const [];
  Booking? selectedBooking;
  Report? existingReport;
  ReportDraft draft = const ReportDraft();
  bool isLoadingBookings = false;
  bool isLoadingSelection = false;
  bool isSaving = false;
  String? errorMessage;
  String? draftError;
  String? selectionError;

  Future<void> _pendingDraftWrites = Future<void>.value();

  Future<void> loadTeacherBookings() async {
    if (isLoadingBookings) return;

    isLoadingBookings = true;
    errorMessage = null;
    notifyListeners();

    try {
      final bookings = await _bookingRepository.fetchForTeacher(teacherId);
      completedBookings = List<Booking>.unmodifiable(
        bookings.where((booking) => booking.status == BookingStatus.selesai),
      );
    } on AppFailure catch (failure) {
      errorMessage = failure.message;
    } catch (error) {
      debugPrint('ReportProvider: gagal memuat sesi selesai ($error)');
      errorMessage =
          'Daftar sesi selesai gagal dimuat. Periksa koneksi lalu coba lagi.';
    } finally {
      isLoadingBookings = false;
      notifyListeners();
    }

    if (selectedBooking == null && completedBookings.isNotEmpty) {
      await selectBooking(completedBookings.first.id);
    }
  }

  Future<void> selectBooking(String bookingId) async {
    if (isSaving) return;
    final booking = completedBookings.where((item) => item.id == bookingId);
    if (booking.isEmpty) {
      errorMessage = 'Sesi selesai tidak ditemukan.';
      notifyListeners();
      return;
    }

    selectedBooking = booking.first;
    existingReport = null;
    draft = const ReportDraft();
    errorMessage = null;
    draftError = null;
    selectionError = null;
    isLoadingSelection = true;
    notifyListeners();

    try {
      existingReport = await _reportRepository.fetchByBookingId(bookingId);
      if (existingReport == null) {
        try {
          draft =
              await _draftRepository.fetch(
                teacherId: teacherId,
                bookingId: bookingId,
              ) ??
              const ReportDraft();
        } catch (error) {
          debugPrint('ReportProvider: gagal membaca draf lokal ($error)');
          draftError =
              'Draf lokal tidak dapat dibaca. Periksa penyimpanan perangkat.';
        }
      }
    } on AppFailure catch (failure) {
      selectionError = failure.message;
    } catch (error) {
      debugPrint('ReportProvider: gagal memeriksa laporan ($error)');
      selectionError = 'Laporan gagal diperiksa. Coba lagi.';
    } finally {
      isLoadingSelection = false;
      notifyListeners();
    }
  }

  void updateMaterial(String material) {
    _updateDraft(draft.copyWith(material: material));
  }

  void updateUnderstandingLevel(int level) {
    if (level < 1 || level > 5) return;
    _updateDraft(draft.copyWith(understandingLevel: level));
  }

  void updateNotes(String notes) {
    _updateDraft(draft.copyWith(notes: notes));
  }

  void _updateDraft(ReportDraft updatedDraft) {
    final booking = selectedBooking;
    if (booking == null || existingReport != null || isLoadingSelection) return;

    draft = updatedDraft;
    errorMessage = null;
    draftError = null;
    notifyListeners();

    _pendingDraftWrites = _pendingDraftWrites.then((_) async {
      try {
        await _draftRepository.save(
          teacherId: teacherId,
          bookingId: booking.id,
          draft: updatedDraft,
        );
        if (selectedBooking?.id == booking.id) {
          draftError = null;
          notifyListeners();
        }
      } catch (error) {
        debugPrint('ReportProvider: gagal menyimpan draf lokal ($error)');
        if (selectedBooking?.id == booking.id) {
          draftError =
              'Draf belum tersimpan di perangkat. Coba ubah isian lagi.';
          notifyListeners();
        }
      }
    });
  }

  Future<bool> saveReport() async {
    final booking = selectedBooking;
    if (isSaving) return false;
    if (booking == null || isLoadingSelection || existingReport != null) {
      errorMessage = 'Pilih sesi selesai yang belum memiliki laporan.';
      notifyListeners();
      return false;
    }
    if (selectionError != null) {
      errorMessage = 'Periksa kembali status laporan sebelum mengirim.';
      notifyListeners();
      return false;
    }
    if (draft.material.trim().isEmpty) {
      errorMessage = 'Materi yang dipelajari wajib diisi.';
      notifyListeners();
      return false;
    }

    isSaving = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _pendingDraftWrites;
      final report = await _reportRepository.createReport(
        Report(
          bookingId: booking.id,
          parentId: booking.parentId,
          teacherId: booking.teacherId,
          material: draft.material.trim(),
          understandingLevel: draft.understandingLevel,
          notes: draft.notes.trim().isEmpty ? null : draft.notes.trim(),
        ),
      );
      existingReport = report;

      try {
        await _draftRepository.delete(
          teacherId: teacherId,
          bookingId: booking.id,
        );
      } catch (error) {
        debugPrint('ReportProvider: gagal menghapus draf terkirim ($error)');
        draftError = 'Laporan terkirim, tetapi draf lokal belum dapat dihapus.';
      }
      return true;
    } on AppFailure catch (failure) {
      errorMessage = failure.message;
      return false;
    } catch (error) {
      debugPrint('ReportProvider: gagal mengirim laporan ($error)');
      errorMessage = 'Laporan gagal dikirim. Periksa koneksi lalu coba lagi.';
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }
}

class ParentReportProvider extends ChangeNotifier {
  ParentReportProvider({
    required this.parentId,
    ReportRepository? reportRepository,
  }) : _reportRepository = reportRepository ?? ReportRepository() {
    if (parentId.trim().isEmpty) {
      throw ArgumentError.value(parentId, 'parentId', 'Tidak boleh kosong.');
    }
  }

  final String parentId;
  final ReportRepository _reportRepository;

  List<Report> reports = const [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> loadReports() async {
    if (isLoading) return;

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      reports = List<Report>.unmodifiable(
        await _reportRepository.fetchForParent(parentId),
      );
    } on AppFailure catch (failure) {
      reports = const [];
      errorMessage = failure.message;
    } catch (error) {
      debugPrint('ParentReportProvider: gagal memuat laporan ($error)');
      reports = const [];
      errorMessage = 'Laporan gagal dimuat. Periksa koneksi lalu coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}

extension on ReportDraft {
  ReportDraft copyWith({
    String? material,
    int? understandingLevel,
    String? notes,
  }) {
    return ReportDraft(
      material: material ?? this.material,
      understandingLevel: understandingLevel ?? this.understandingLevel,
      notes: notes ?? this.notes,
    );
  }
}
