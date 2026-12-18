import 'package:flutter/foundation.dart';

import '../models/app_failure.dart';
import '../models/booking.dart';
import '../repositories/booking_repository.dart';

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
  BookingProvider({BookingRepository? repository})
    : repository = repository ?? BookingRepository();

  final BookingRepository repository;

  bool isBusy = false;
  String? errorMessage;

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
}
