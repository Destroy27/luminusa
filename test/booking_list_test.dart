import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/booking.dart';
import 'package:luminusa/providers/booking_provider.dart';
import 'package:luminusa/repositories/booking_repository.dart';
import 'package:luminusa/screens/booking/parent_booking_list_screen.dart';
import 'package:luminusa/screens/booking/teacher_booking_list_screen.dart';

void main() {
  testWidgets('menampilkan status dan membatalkan pesanan menunggu', (
    tester,
  ) async {
    final repository = _MemoryBookingRepository([
      _booking(id: 'waiting', status: BookingStatus.menunggu),
      _booking(id: 'accepted', status: BookingStatus.diterima),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: ParentBookingListScreen(
          parentId: 'parent',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Matematika'), findsNWidgets(2));
    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.text('Diterima'), findsOneWidget);
    expect(find.text('Batalkan'), findsOneWidget);

    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();
    expect(find.text('Batalkan pesanan?'), findsOneWidget);

    await tester.tap(find.text('Ya, batalkan pesanan'));
    await tester.pumpAndSettle();

    expect(repository.lastUpdated?.status, BookingStatus.batal);
    expect(find.text('Batal'), findsOneWidget);
    expect(find.text('Batalkan'), findsNothing);
  });

  test('provider rejects cancelling a booking already accepted', () async {
    final repository = _MemoryBookingRepository([
      _booking(id: 'accepted', status: BookingStatus.diterima),
    ]);
    final provider = BookingProvider(repository: repository);
    addTearDown(provider.dispose);

    await provider.loadParentBookings('parent');

    expect(await provider.cancelParentBooking('accepted'), isFalse);
    expect(repository.lastUpdated, isNull);
    expect(
      provider.parentBookingsError,
      'Hanya pesanan berstatus Menunggu yang dapat dibatalkan.',
    );
  });

  testWidgets('pengajar dapat menerima, menolak, dan menyelesaikan pesanan', (
    tester,
  ) async {
    final repository = _MemoryBookingRepository([
      _booking(id: 'accept', status: BookingStatus.menunggu),
      _booking(id: 'reject', status: BookingStatus.menunggu),
      _booking(id: 'complete', status: BookingStatus.diterima),
    ]);

    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherBookingListScreen(
          teacherId: 'teacher',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pesanan masuk'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Terima'), findsNWidgets(2));
    expect(find.widgetWithText(OutlinedButton, 'Tolak'), findsNWidgets(2));
    expect(find.widgetWithText(FilledButton, 'Tandai selesai'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Terima').first);
    await tester.pumpAndSettle();
    expect(repository.bookings[0].status, BookingStatus.diterima);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Tolak').first);
    await tester.pumpAndSettle();
    expect(repository.bookings[1].status, BookingStatus.ditolak);

    await tester.tap(find.widgetWithText(FilledButton, 'Tandai selesai').first);
    await tester.pumpAndSettle();
    expect(repository.bookings[0].status, BookingStatus.selesai);
    expect(repository.bookings[2].status, BookingStatus.diterima);
  });

  testWidgets('status yang diubah pengajar terlihat di riwayat orang tua', (
    tester,
  ) async {
    final repository = _MemoryBookingRepository([
      _booking(id: 'shared', status: BookingStatus.menunggu),
    ]);

    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherBookingListScreen(
          teacherId: 'teacher',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Terima'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      MaterialApp(
        home: ParentBookingListScreen(
          parentId: 'parent',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Diterima'), findsOneWidget);
    expect(find.text('Batalkan'), findsNothing);
  });

  test('provider blocks teacher status changes from invalid states', () async {
    final repository = _MemoryBookingRepository([
      _booking(id: 'accepted', status: BookingStatus.diterima),
      _booking(id: 'waiting', status: BookingStatus.menunggu),
    ]);
    final provider = BookingProvider(repository: repository);
    addTearDown(provider.dispose);

    await provider.loadTeacherBookings('teacher');

    expect(await provider.rejectTeacherBooking('accepted'), isFalse);
    expect(repository.lastUpdated, isNull);
    expect(
      provider.teacherBookingsError,
      'Hanya pesanan berstatus Menunggu yang dapat diterima atau ditolak.',
    );
    expect(await provider.completeTeacherBooking('waiting'), isFalse);
    expect(repository.lastUpdated, isNull);
    expect(
      provider.teacherBookingsError,
      'Hanya pesanan berstatus Diterima yang dapat ditandai selesai.',
    );
  });
}

Booking _booking({required String id, required BookingStatus status}) {
  return Booking(
    id: id,
    parentId: 'parent',
    teacherId: 'teacher',
    subject: 'Matematika',
    scheduledAt: DateTime(2027, 1, 1, 10),
    endAt: DateTime(2027, 1, 1, 11),
    status: status,
  );
}

class _MemoryBookingRepository implements BookingRepository {
  _MemoryBookingRepository(this.bookings);

  final List<Booking> bookings;
  Booking? lastUpdated;

  @override
  Future<Booking> create({
    required String parentId,
    required String teacherId,
    required String subject,
    required DateTime scheduledAt,
    required DateTime endAt,
    String? notes,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<List<Booking>> fetchForParent(String parentId) async {
    return bookings.where((booking) => booking.parentId == parentId).toList();
  }

  @override
  Future<List<Booking>> fetchForTeacher(String teacherId) async {
    return bookings.where((booking) => booking.teacherId == teacherId).toList();
  }

  @override
  Future<Booking> updateStatus(String bookingId, BookingStatus status) async {
    final index = bookings.indexWhere((booking) => booking.id == bookingId);
    final old = bookings[index];
    final updated = Booking(
      id: old.id,
      parentId: old.parentId,
      teacherId: old.teacherId,
      subject: old.subject,
      scheduledAt: old.scheduledAt,
      endAt: old.endAt,
      status: status,
      notes: old.notes,
    );
    bookings[index] = updated;
    lastUpdated = updated;
    return updated;
  }
}
