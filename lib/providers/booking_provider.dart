import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_failure.dart';
import '../models/booking.dart';
import '../repositories/booking_repository.dart';

typedef ParentBookingsStream = Stream<List<Booking>> Function(String parentId);

const Duration sessionReminderLeadTime = Duration(hours: 24);

bool shouldShowSessionReminder(Booking booking, DateTime now) {
  return booking.status == BookingStatus.diterima &&
      booking.scheduledAt.isAfter(now) &&
      !booking.scheduledAt.isAfter(now.add(sessionReminderLeadTime));
}

/// `true` bila rentang waktu baru menabrak pesanan yang masih aktif.
bool hasScheduleClash(List<Booking> bookings, DateTime start, DateTime end) {
  return bookings.any(
    (booking) =>
        (booking.status == BookingStatus.menunggu ||
            booking.status == BookingStatus.diterima) &&
        start.isBefore(booking.endAt) &&
        booking.scheduledAt.isBefore(end),
  );
}

/// Menyimpan state dan logika form pemesanan sesi (T17).
class BookingProvider extends ChangeNotifier {
  BookingProvider({
    BookingRepository? repository,
    ParentBookingsStream? parentBookingsStream,
  }) : repository = repository ?? BookingRepository(),
       _parentBookingsStream =
           parentBookingsStream ??
           (repository == null
               ? BookingRealtimeRepository().watchForParent
               : null);

  final BookingRepository repository;
  final ParentBookingsStream? _parentBookingsStream;

  bool isBusy = false;
  String? errorMessage;
  List<Booking> parentBookings = const [];
  bool isLoadingParentBookings = false;
  String? parentBookingsRealtimeError;
  bool isUpdatingBooking = false;
  String? parentBookingsError;
  List<Booking> teacherBookings = const [];
  bool isLoadingTeacherBookings = false;
  bool isUpdatingTeacherBooking = false;
  String? teacherBookingsError;
  StreamSubscription<List<Booking>>? _parentBookingsSubscription;
  final Map<String, BookingStatus> _parentBookingStatuses = {};
  bool _hasParentBookingsSnapshot = false;
  Booking? _pendingAcceptedBookingNotification;

  Future<void> loadParentBookings(String parentId) async {
    if (isLoadingParentBookings) return;

    isLoadingParentBookings = true;
    parentBookingsError = null;
    notifyListeners();

    try {
      _applyParentBookings(
        await repository.fetchForParent(parentId),
        notifyOnAcceptance: _hasParentBookingsSnapshot,
      );
      parentBookingsRealtimeError = null;
    } on AppFailure catch (failure) {
      parentBookingsError = failure.message;
    } catch (error) {
      debugPrint('BookingProvider: gagal memuat pesanan ($error)');
      parentBookingsError =
          'Daftar pesanan gagal dimuat. Periksa koneksi lalu coba lagi.';
    } finally {
      isLoadingParentBookings = false;
      notifyListeners();
    }
  }

  List<Booking> get upcomingParentReminders {
    final now = DateTime.now();
    return parentBookings
        .where((booking) => shouldShowSessionReminder(booking, now))
        .toList(growable: false);
  }

  Booking? takeAcceptedBookingNotification() {
    final booking = _pendingAcceptedBookingNotification;
    _pendingAcceptedBookingNotification = null;
    return booking;
  }

  Future<void> watchParentBookings(String parentId) async {
    if (_parentBookingsSubscription != null) return;

    await loadParentBookings(parentId);
    final parentBookingsStream = _parentBookingsStream;
    if (parentBookingsStream == null) return;

    try {
      _parentBookingsSubscription = parentBookingsStream(parentId).listen(
        (bookings) {
          _applyParentBookings(
            bookings,
            notifyOnAcceptance: _hasParentBookingsSnapshot,
          );
          parentBookingsRealtimeError = null;
          parentBookingsError = null;
          notifyListeners();
        },
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('BookingProvider: pemantauan pesanan gagal ($error)');
          parentBookingsRealtimeError = 'Pembaruan langsung tidak tersedia. Muat ulang untuk memeriksa status pesanan.';
          notifyListeners();
        },
      );
    } catch (error) {
      debugPrint('BookingProvider: pemantauan pesanan gagal ($error)');
      parentBookingsRealtimeError = 'Pembaruan langsung tidak tersedia. Muat ulang untuk memeriksa status pesanan.';
      notifyListeners();
    }
  }

  void _applyParentBookings(
    List<Booking> bookings, {
    required bool notifyOnAcceptance,
  }) {
    for (final booking in bookings) {
      final previousStatus = _parentBookingStatuses[booking.id];
      if (notifyOnAcceptance &&
          previousStatus != BookingStatus.diterima &&
          booking.status == BookingStatus.diterima) {
        _pendingAcceptedBookingNotification = booking;
      }
    }

    parentBookings = List<Booking>.unmodifiable(bookings);
    _parentBookingStatuses
      ..clear()
      ..addEntries(
        bookings.map((booking) => MapEntry(booking.id, booking.status)),
      );
    _hasParentBookingsSnapshot = true;
  }

  Future<bool> cancelParentBooking(String bookingId) async {
    if (isUpdatingBooking) return false;

    final bookingIndex = parentBookings.indexWhere(
      (booking) => booking.id == bookingId,
    );
    if (bookingIndex == -1) {
      parentBookingsError = 'Pesanan tidak ditemukan.';
      notifyListeners();
      return false;
    }
    if (parentBookings[bookingIndex].status != BookingStatus.menunggu) {
      parentBookingsError =
          'Hanya pesanan berstatus Menunggu yang dapat dibatalkan.';
      notifyListeners();
      return false;
    }

    isUpdatingBooking = true;
    parentBookingsError = null;
    notifyListeners();

    try {
      final updated = await repository.updateStatus(
        bookingId,
        BookingStatus.batal,
      );
      parentBookings = List<Booking>.unmodifiable(
        parentBookings.map(
          (booking) => booking.id == bookingId ? updated : booking,
        ),
      );
      return true;
    } on AppFailure catch (failure) {
      parentBookingsError = failure.message;
      return false;
    } catch (error) {
      debugPrint('BookingProvider: gagal membatalkan pesanan ($error)');
      parentBookingsError = 'Pesanan gagal dibatalkan. Coba lagi.';
      return false;
    } finally {
      isUpdatingBooking = false;
      notifyListeners();
    }
  }

  Future<void> loadTeacherBookings(String teacherId) async {
    if (isLoadingTeacherBookings) return;

    isLoadingTeacherBookings = true;
    teacherBookingsError = null;
    notifyListeners();

    try {
      teacherBookings = await repository.fetchForTeacher(teacherId);
    } on AppFailure catch (failure) {
      teacherBookingsError = failure.message;
    } catch (error) {
      debugPrint('BookingProvider: gagal memuat pesanan pengajar ($error)');
      teacherBookingsError =
          'Daftar pesanan gagal dimuat. Periksa koneksi lalu coba lagi.';
    } finally {
      isLoadingTeacherBookings = false;
      notifyListeners();
    }
  }

  Future<bool> acceptTeacherBooking(String bookingId) =>
      _updateTeacherBookingStatus(bookingId, BookingStatus.diterima);

  Future<bool> rejectTeacherBooking(String bookingId) =>
      _updateTeacherBookingStatus(bookingId, BookingStatus.ditolak);

  Future<bool> completeTeacherBooking(String bookingId) =>
      _updateTeacherBookingStatus(bookingId, BookingStatus.selesai);

  Future<bool> _updateTeacherBookingStatus(
    String bookingId,
    BookingStatus status,
  ) async {
    if (isUpdatingTeacherBooking) return false;

    final bookingIndex = teacherBookings.indexWhere(
      (booking) => booking.id == bookingId,
    );
    if (bookingIndex == -1) {
      teacherBookingsError = 'Pesanan tidak ditemukan.';
      notifyListeners();
      return false;
    }

    final currentStatus = teacherBookings[bookingIndex].status;
    final canUpdate =
        ((status == BookingStatus.diterima ||
                status == BookingStatus.ditolak) &&
            currentStatus == BookingStatus.menunggu) ||
        (status == BookingStatus.selesai &&
            currentStatus == BookingStatus.diterima);
    if (!canUpdate) {
      teacherBookingsError = status == BookingStatus.selesai
          ? 'Hanya pesanan berstatus Diterima yang dapat ditandai selesai.'
          : 'Hanya pesanan berstatus Menunggu yang dapat diterima atau ditolak.';
      notifyListeners();
      return false;
    }

    isUpdatingTeacherBooking = true;
    teacherBookingsError = null;
    notifyListeners();

    try {
      final updated = await repository.updateStatus(bookingId, status);
      teacherBookings = List<Booking>.unmodifiable(
        teacherBookings.map(
          (booking) => booking.id == bookingId ? updated : booking,
        ),
      );
      return true;
    } on AppFailure catch (failure) {
      teacherBookingsError = failure.message;
      return false;
    } catch (error) {
      debugPrint('BookingProvider: gagal mengubah status pesanan ($error)');
      teacherBookingsError = 'Pesanan gagal diperbarui. Coba lagi.';
      return false;
    } finally {
      isUpdatingTeacherBooking = false;
      notifyListeners();
    }
  }

  Future<bool> createBooking({
    required String parentId,
    required String teacherId,
    required String subject,
    required DateTime scheduledAt,
    required DateTime endAt,
    String? notes,
  }) async {
    if (isBusy) return false;

    isBusy = true;
    errorMessage = null;
    notifyListeners();

    try {
      final parentBookings = await repository.fetchForParent(parentId);
      final teacherBookings = await repository.fetchForTeacher(teacherId);

      if (hasScheduleClash(parentBookings, scheduledAt, endAt)) {
        errorMessage = 'Anda sudah punya sesi di jam tersebut.';
        return false;
      }
      if (hasScheduleClash(teacherBookings, scheduledAt, endAt)) {
        errorMessage = 'Pengajar sudah ada sesi di jam tersebut.';
        return false;
      }

      await repository.create(
        parentId: parentId,
        teacherId: teacherId,
        subject: subject,
        scheduledAt: scheduledAt,
        endAt: endAt,
        notes: notes,
      );
      return true;
    } on AppFailure catch (failure) {
      errorMessage = failure.message;
      return false;
    } catch (error) {
      debugPrint('BookingProvider: gagal membuat pesanan ($error)');
      errorMessage = 'Pesanan gagal dibuat. Coba lagi.';
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unawaited(_parentBookingsSubscription?.cancel());
    super.dispose();
  }
}
