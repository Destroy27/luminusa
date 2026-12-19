import 'package:shared_preferences/shared_preferences.dart';

import '../models/report.dart';

/// Penyimpanan lokal untuk isian laporan yang belum dikirim.
class ReportDraftRepository {
  static const String _keyPrefix = 'report_draft';

  Future<ReportDraft?> fetch({
    required String teacherId,
    required String bookingId,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final source = preferences.getString(
      _keyFor(teacherId: teacherId, bookingId: bookingId),
    );
    return source == null ? null : ReportDraft.fromJson(source);
  }

  Future<void> save({
    required String teacherId,
    required String bookingId,
    required ReportDraft draft,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _keyFor(teacherId: teacherId, bookingId: bookingId),
      draft.toJson(),
    );
    if (!saved) {
      throw StateError('Draf laporan tidak berhasil disimpan di perangkat.');
    }
  }

  Future<void> delete({
    required String teacherId,
    required String bookingId,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(
      _keyFor(teacherId: teacherId, bookingId: bookingId),
    );
  }

  String _keyFor({required String teacherId, required String bookingId}) {
    return '$_keyPrefix:${Uri.encodeComponent(teacherId)}:'
        '${Uri.encodeComponent(bookingId)}';
  }
}
