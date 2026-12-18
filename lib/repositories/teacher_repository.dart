import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_failure.dart';
import '../models/teacher.dart';
import '../services/location_service.dart';
import '../services/supabase_service.dart';

/// Mengambil data pengajar terverifikasi untuk pencarian (T10).
class TeacherRepository {
  TeacherRepository({SupabaseClient? client, LocationService? locationService})
    : _clientOverride = client,
      _locationService = locationService ?? LocationService();

  final SupabaseClient? _clientOverride;
  final LocationService _locationService;
  static const String teachersView = 'verified_teachers';
  static const String availabilityTable = 'teacher_availabilities';

  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;

  /// Filter [availableAt] memakai waktu lokal perangkat dan hari PostgreSQL
  /// (Minggu = 0, Sabtu = 6).
  Future<List<Teacher>> fetchTeachers({
    String? subject,
    DateTime? availableAt,
    double? originLatitude,
    double? originLongitude,
  }) async {
    if ((originLatitude == null) != (originLongitude == null)) {
      throw ArgumentError('Koordinat asal harus diberikan berpasangan.');
    }

    try {
      final normalizedSubject = subject?.trim();
      final query = _client.from(teachersView).select();
      final rows = normalizedSubject == null || normalizedSubject.isEmpty
          ? await query.order('full_name')
          : await query
                .contains('subjects', <String>[normalizedSubject])
                .order('full_name');

      final teachers = (rows as List)
          .map((row) => Teacher.fromMap(Map<String, dynamic>.from(row as Map)))
          .toList(growable: false);

      var results = teachers;
      if (availableAt != null && results.isNotEmpty) {
        results = await _filterByAvailability(results, availableAt);
      }
      if (originLatitude != null && originLongitude != null) {
        results = sortByDistance(
          results,
          latitude: originLatitude,
          longitude: originLongitude,
        );
      }
      return results;
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  /// Tampilkan pengajar berkoordinat valid dalam radius 10 km, terdekat dahulu.
  List<Teacher> sortByDistance(
    List<Teacher> teachers, {
    required double latitude,
    required double longitude,
  }) {
    if (!_locationService.hasValidCoordinates(latitude, longitude)) {
      throw ArgumentError('Koordinat asal tidak valid.');
    }

    final rankedTeachers = <_TeacherDistanceRank>[];
    for (var index = 0; index < teachers.length; index++) {
      final teacher = teachers[index];
      final teacherLatitude = teacher.latitude;
      final teacherLongitude = teacher.longitude;
      if (teacherLatitude == null ||
          teacherLongitude == null ||
          !_locationService.hasValidCoordinates(
            teacherLatitude,
            teacherLongitude,
          )) {
        continue;
      }
      final distance = _locationService.distanceInMeters(
        startLatitude: latitude,
        startLongitude: longitude,
        endLatitude: teacherLatitude,
        endLongitude: teacherLongitude,
      );
      if (distance <= LocationService.maximumSearchDistanceMeters) {
        rankedTeachers.add(_TeacherDistanceRank(teacher, distance, index));
      }
    }

    rankedTeachers.sort((left, right) {
      final distanceOrder = left.distanceInMeters.compareTo(
        right.distanceInMeters,
      );
      return distanceOrder != 0
          ? distanceOrder
          : left.originalIndex.compareTo(right.originalIndex);
    });

    return rankedTeachers.map((rank) => rank.teacher).toList(growable: false);
  }

  Future<List<Teacher>> _filterByAvailability(
    List<Teacher> teachers,
    DateTime availableAt,
  ) async {
    final dayOfWeek = availableAt.toLocal().weekday % 7;
    final teacherIds = teachers.map((teacher) => teacher.id).toList();

    final rows = await _client
        .from(availabilityTable)
        .select('teacher_id, day_of_week, start_time, end_time, is_available')
        .eq('day_of_week', dayOfWeek)
        .eq('is_available', true)
        .inFilter('teacher_id', teacherIds);

    return filterAvailableTeachers(
      teachers: teachers,
      availableAt: availableAt,
      availabilityRows: (rows as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList(growable: false),
    );
  }

  @visibleForTesting
  List<Teacher> filterAvailableTeachers({
    required List<Teacher> teachers,
    required DateTime availableAt,
    required List<Map<String, dynamic>> availabilityRows,
  }) {
    final localTime = availableAt.toLocal();
    final dayOfWeek = localTime.weekday % 7;
    final minuteOfDay = localTime.hour * 60 + localTime.minute;
    final availableTeacherIds = <String>{};
    for (final availability in availabilityRows) {
      if (availability['day_of_week'] != dayOfWeek ||
          availability['is_available'] != true) {
        continue;
      }
      final start = _minutesAfterMidnight(availability['start_time']);
      final end = _minutesAfterMidnight(availability['end_time']);
      if (start >= 0 && start <= minuteOfDay && minuteOfDay < end) {
        availableTeacherIds.add(availability['teacher_id'].toString());
      }
    }

    return teachers
        .where((teacher) => availableTeacherIds.contains(teacher.id))
        .toList(growable: false);
  }

  int _minutesAfterMidnight(Object? value) {
    final parts = value?.toString().split(':') ?? const <String>[];
    if (parts.length < 2) return -1;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null || hour > 23 || minute > 59) return -1;
    return hour * 60 + minute;
  }

  AppFailure _failureFrom(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      debugPrint('TeacherRepository: ${error.message} (${error.code})');
      final code = (error.code ?? '').toLowerCase();
      if (code == '42501') {
        return const AppFailure(
          'Akses daftar pengajar ditolak. Pastikan Anda sudah masuk.',
          code: 'forbidden',
        );
      }
      if (code == '42p01' || code == '42703' || code == 'pgrst205') {
        return const AppFailure(
          'Data pengajar belum tersedia. Pastikan migrasi T02 sudah dijalankan.',
          code: 'schema_not_ready',
        );
      }
    }
    debugPrint('TeacherRepository: error tak terduga ($error)');
    return const AppFailure(
      'Daftar pengajar gagal dimuat. Periksa koneksi lalu coba lagi.',
      code: 'unexpected',
    );
  }
}

class _TeacherDistanceRank {
  const _TeacherDistanceRank(
    this.teacher,
    this.distanceInMeters,
    this.originalIndex,
  );

  final Teacher teacher;
  final double distanceInMeters;
  final int originalIndex;
}
