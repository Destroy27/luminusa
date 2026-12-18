import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/booking.dart';
import 'package:luminusa/models/user_profile.dart';
import 'package:luminusa/models/user_role.dart';
import 'package:luminusa/providers/booking_provider.dart';
import 'package:luminusa/screens/booking/booking_form_screen.dart';

void main() {
  test('hasScheduleClash hanya menolak rentang yang bertumpuk', () {
    final booking = Booking(
      id: '1',
      parentId: 'p',
      teacherId: 't',
      subject: 'IPA',
      scheduledAt: DateTime(2027, 1, 1, 10),
      endAt: DateTime(2027, 1, 1, 11),
      status: BookingStatus.menunggu,
    );

    expect(
      hasScheduleClash(
        [booking],
        DateTime(2027, 1, 1, 10, 30),
        DateTime(2027, 1, 1, 11, 30),
      ),
      isTrue,
    );
    expect(
      hasScheduleClash(
        [booking],
        DateTime(2027, 1, 1, 11),
        DateTime(2027, 1, 1, 12),
      ),
      isFalse,
    );
  });

  testWidgets('menolak kirim bila mata pelajaran kosong', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BookingFormScreen(
          parentId: 'p',
          teacher: UserProfile(
            id: 't',
            email: 't@example.com',
            fullName: 'Pengajar',
            role: UserRole.fromDbValue('pengajar'),
            subjects: const ['IPA'],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Kirim Permintaan'));
    await tester.pump();

    expect(find.text('Pilih mata pelajaran dulu.'), findsOneWidget);
  });
}
