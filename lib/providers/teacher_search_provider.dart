import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/app_failure.dart';
import '../models/teacher.dart';
import '../repositories/teacher_repository.dart';
import '../services/location_service.dart';

class TeacherSearchProvider extends ChangeNotifier {
  TeacherSearchProvider({
    TeacherRepository? repository,
    LocationService? locationService,
  }) : _repository = repository ?? TeacherRepository(),
       _locationService = locationService ?? LocationService();

  final TeacherRepository _repository;
  final LocationService _locationService;

  List<Teacher> _teachers = const <Teacher>[];
  bool _isLoading = true;
  bool _hasLoaded = false;
  bool _sortNearestFirst = false;
  String _subject = '';
  DateTime? _availableAt;
  String? _errorMessage;

  List<Teacher> get teachers => _teachers;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get sortNearestFirst => _sortNearestFirst;
  String get subject => _subject;
  DateTime? get availableAt => _availableAt;
  String? get errorMessage => _errorMessage;

  void setSubject(String value) {
    _subject = value.trim();
  }

  void setAvailableAt(DateTime? value) {
    _availableAt = value;
  }

  Future<void> search({bool? nearestFirst}) async {
    _sortNearestFirst = nearestFirst ?? _sortNearestFirst;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      Position? position;
      if (_sortNearestFirst) {
        position = await _locationService.getCurrentPosition();
      }

      _teachers = await _repository.fetchTeachers(
        subject: _subject,
        availableAt: _availableAt,
        originLatitude: position?.latitude,
        originLongitude: position?.longitude,
      );
      _hasLoaded = true;
    } catch (error) {
      _errorMessage = error is AppFailure
          ? error.message
          : 'Daftar pengajar gagal dimuat. Periksa koneksi lalu coba lagi.';
      _hasLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
