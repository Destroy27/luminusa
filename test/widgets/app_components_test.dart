import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/theme/app_theme.dart';
import 'package:luminusa/widgets/app_avatar.dart';
import 'package:luminusa/widgets/app_chip.dart';
import 'package:luminusa/widgets/bottom_action_bar.dart';
import 'package:luminusa/widgets/component_gallery_screen.dart';

Widget _wrap(Widget child) {
  return MaterialApp(theme: AppTheme.light, home: child);
}

void main() {
  group('AppAvatar.initialsOf', () {
    test('melewati sapaan Kak dan mengambil dua inisial', () {
      expect(AppAvatar.initialsOf('Kak Putu Dewi'), 'PD');
    });

    test('satu kata menghasilkan satu huruf', () {
      expect(AppAvatar.initialsOf('nova'), 'N');
    });

    test('hanya dua kata pertama yang dipakai', () {
      expect(AppAvatar.initialsOf('Kadek Nova Krisna Putra'), 'KN');
    });

    test('nama kosong menghasilkan tanda tanya', () {
      expect(AppAvatar.initialsOf('   '), '?');
    });
  });

  testWidgets('AppChoiceChip memanggil onSelected saat diketuk', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: Center(
            child: AppChoiceChip(
              label: 'IPA',
              selected: false,
              onSelected: () => taps++,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('IPA'));
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets('AppBottomActionBar menonaktifkan tombol bila onPressed null', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const Scaffold(
          bottomNavigationBar: AppBottomActionBar(
            caption: 'Total - 1 jam',
            value: 'Rp25.000',
            actionLabel: 'Kirim Permintaan',
          ),
        ),
      ),
    );

    expect(find.text('Rp25.000'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('Galeri komponen tampil tanpa error', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_wrap(const ComponentGalleryScreen()));
    await tester.pump();

    expect(find.text('Galeri Komponen'), findsOneWidget);
    expect(find.byType(AppAvatar), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
