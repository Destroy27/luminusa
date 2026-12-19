import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/report.dart';
import 'package:luminusa/repositories/report_repository.dart';
import 'package:luminusa/screens/report/parent_report_list_screen.dart';

void main() {
  testWidgets('menampilkan laporan dan membuka detail laporan', (tester) async {
    final repository = _MemoryReportRepository([
      _report(
        id: 'report-1',
        material: 'Pecahan sederhana',
        notes: 'Anak memahami materi dengan baik.',
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: ParentReportListScreen(
          parentId: 'parent-1',
          reportRepository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.requestedParentId, 'parent-1');
    expect(find.text('Pecahan sederhana'), findsOneWidget);
    expect(find.textContaining('Tingkat pemahaman: 4 dari 5'), findsOneWidget);

    await tester.tap(find.text('Pecahan sederhana'));
    await tester.pumpAndSettle();

    expect(find.text('Detail laporan'), findsOneWidget);
    expect(find.text('Materi yang dipelajari'), findsOneWidget);
    expect(find.text('Anak memahami materi dengan baik.'), findsOneWidget);
    expect(find.textContaining('Memahami dengan baik'), findsOneWidget);
  });

  testWidgets('menampilkan keadaan kosong jika belum ada laporan', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ParentReportListScreen(
          parentId: 'parent-1',
          reportRepository: _MemoryReportRepository(const []),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Belum ada laporan belajar dari pengajar.'),
      findsOneWidget,
    );
  });
}

Report _report({required String id, required String material, String? notes}) {
  return Report(
    id: id,
    bookingId: 'booking-$id',
    parentId: 'parent-1',
    teacherId: 'teacher-1',
    material: material,
    understandingLevel: 4,
    notes: notes,
    createdAt: DateTime(2026, 12, 19),
  );
}

class _MemoryReportRepository extends ReportRepository {
  _MemoryReportRepository(this.reports);

  final List<Report> reports;
  String? requestedParentId;

  @override
  Future<List<Report>> fetchForParent(String parentId) async {
    requestedParentId = parentId;
    return reports;
  }
}
