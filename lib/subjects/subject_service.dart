import 'dart:convert';
import '../core/api/http_client.dart';
import 'subject_teacher.dart';

class SubjectTeacherService {
  static final SubjectTeacherService _instance = SubjectTeacherService._internal();
  factory SubjectTeacherService() => _instance;
  SubjectTeacherService._internal();

  final HttpClient _client = HttpClient();
  List<SubjectTeacher>? _cachedSubjects;
  Future<List<SubjectTeacher>>? _inFlightSubjects;

  Future<List<SubjectTeacher>> fetchSubjects({bool forceRefresh = false}) {
    if (_cachedSubjects != null && !forceRefresh) {
      return Future.value(_cachedSubjects!);
    }
    if (_inFlightSubjects != null && !forceRefresh) {
      return _inFlightSubjects!;
    }

    final future = _fetchSubjectsInternal();
    _inFlightSubjects = future;
    future.whenComplete(() {
      if (identical(_inFlightSubjects, future)) {
        _inFlightSubjects = null;
      }
    });
    return future;
  }

  Future<List<SubjectTeacher>> _fetchSubjectsInternal() async {
    final endpoint = "students/${_client.numericCode}/subjects";
    final response = await _client.get(endpoint);

    if (response.statusCode == 200) {
      try {
        final json = await HttpClient.decodeJson(response.body);
        _cachedSubjects = SubjectTeacher.fromJsonList(json);
        return _cachedSubjects!;
      } catch (e) {
        return [];
      }
    }
    return [];
  }

  void clearCache() {
    _cachedSubjects = null;
    _inFlightSubjects = null;
  }
}
