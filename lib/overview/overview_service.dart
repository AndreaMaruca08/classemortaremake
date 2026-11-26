import '../core/api/http_client.dart';
import '../grades/grade.dart';
import '../grades/grade_service.dart';
import '../lessons/lesson_hour.dart';
import '../lessons/lesson_service.dart';
import '../notes/notes_service.dart';
import '../student/student_service.dart';
import 'models/overview_data.dart';

enum HomeRequestStatus { loading, success, error }

class OverviewService {
  static final OverviewService _instance = OverviewService._internal();
  factory OverviewService() => _instance;
  OverviewService._internal();

  final HttpClient _client = HttpClient();
  final GradeService _gradeService = GradeService();
  final StudentService _studentService = StudentService();

  OverviewData? _cachedData;
  Future<OverviewData?>? _inFlightFuture;

  OverviewData? get lastData => _cachedData;

  Future<OverviewData?> fetchOverview({bool forceRefresh = false}) {
    if (_cachedData != null && !forceRefresh) {
      return Future.value(_cachedData);
    }
    if (_inFlightFuture != null && !forceRefresh) {
      return _inFlightFuture!;
    }
    return fetchOverviewWithProgress(forceRefresh: forceRefresh);
  }

  Future<OverviewData?> fetchOverviewWithProgress({
    bool forceRefresh = false,
    void Function(String key, HomeRequestStatus status)? onProgress,
  }) {
    if (_cachedData != null && !forceRefresh) {
      for (final key in ['grades', 'absences', 'notes', 'agenda', 'lessons', 'card']) {
        onProgress?.call(key, HomeRequestStatus.success);
      }
      return Future.value(_cachedData);
    }

    if (_inFlightFuture != null && !forceRefresh) {
      return _inFlightFuture!;
    }

    final future = _fetchAllParts(forceRefresh: forceRefresh, onProgress: onProgress);
    _inFlightFuture = future;
    future.whenComplete(() {
      if (identical(_inFlightFuture, future)) {
        _inFlightFuture = null;
      }
    });
    return future;
  }

  Future<OverviewData?> _fetchAllParts({
    required bool forceRefresh,
    void Function(String key, HomeRequestStatus status)? onProgress,
  }) async {
    final code = _client.numericCode;
    final dateRange = _getDateRange(yearsBack: _client.isPreviousYear ? 2 : 0);

    List<Grade> grades = [];
    List<dynamic> eventsJson = [];
    Map<String, dynamic> notesJson = {};
    List<Map<String, dynamic>> agendaJson = [];
    List<LessonHour> lessons = [];

    Future<void> fetchGrades() async {
      onProgress?.call('grades', HomeRequestStatus.loading);
      grades = await _gradeService.fetchGrades(forceRefresh: forceRefresh);
      onProgress?.call(
        'grades',
        _gradeService.lastFetchSucceeded
            ? HomeRequestStatus.success
            : HomeRequestStatus.error,
      );
    }

    Future<void> fetchAbsences() async {
      onProgress?.call('absences', HomeRequestStatus.loading);
      try {
        final response = await _client.get("students/$code/absences/details");
        if (response.statusCode == 200) {
          final json = await HttpClient.decodeJson(response.body);
          eventsJson = json['events'] ?? [];
          onProgress?.call('absences', HomeRequestStatus.success);
        } else {
          onProgress?.call('absences', HomeRequestStatus.error);
        }
      } catch (e) {
        print("Error fetching absences: $e");
        onProgress?.call('absences', HomeRequestStatus.error);
      }
    }

    Future<void> fetchNotes() async {
      onProgress?.call('notes', HomeRequestStatus.loading);
      try {
        final response = await _client.get("students/$code/notes/all");
        if (response.statusCode == 200) {
          final decoded = await HttpClient.decodeJson(response.body);
          if (decoded is Map<String, dynamic>) {
            notesJson = decoded;
            NotesService().seedRawNotes(decoded);
          }
          onProgress?.call('notes', HomeRequestStatus.success);
        } else {
          onProgress?.call('notes', HomeRequestStatus.error);
        }
      } catch (e) {
        print("Error fetching notes: $e");
        onProgress?.call('notes', HomeRequestStatus.error);
      }
    }

    Future<void> fetchAgenda() async {
      onProgress?.call('agenda', HomeRequestStatus.loading);
      try {
        final response = await _client.get("students/$code/agenda/all/$dateRange");
        if (response.statusCode == 200) {
          final decoded = await HttpClient.decodeJson(response.body);
          agendaJson = (decoded['agenda'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [];
          onProgress?.call('agenda', HomeRequestStatus.success);
        } else {
          onProgress?.call('agenda', HomeRequestStatus.error);
        }
      } catch (e) {
        print("Error fetching agenda: $e");
        onProgress?.call('agenda', HomeRequestStatus.error);
      }
    }

    Future<void> fetchLessons() async {
      onProgress?.call('lessons', HomeRequestStatus.loading);
      try {
        final response = await _client.get("students/$code/lessons/today");
        if (response.statusCode == 200) {
          final decoded = await HttpClient.decodeJson(response.body);
          lessons = LessonHour.fromJsonList(decoded);
          LessonService().setTodayCache(lessons);
          onProgress?.call('lessons', HomeRequestStatus.success);
        } else {
          onProgress?.call('lessons', HomeRequestStatus.error);
        }
      } catch (e) {
        print("Error fetching lessons: $e");
        onProgress?.call('lessons', HomeRequestStatus.error);
      }
    }

    Future<void> fetchCard() async {
      onProgress?.call('card', HomeRequestStatus.loading);
      await _studentService.fetchStudentCard(forceRefresh: forceRefresh);
      onProgress?.call(
        'card',
        _studentService.lastFetchSucceeded
            ? HomeRequestStatus.success
            : HomeRequestStatus.error,
      );
    }

    await Future.wait([
      fetchGrades(),
      fetchAbsences(),
      fetchNotes(),
      fetchAgenda(),
      fetchLessons(),
      fetchCard(),
    ]);

    _cachedData = OverviewData.fromParts(
      grades: grades,
      eventsJson: eventsJson,
      notesJson: notesJson,
      agendaJson: agendaJson,
      lessons: lessons,
    );
    return _cachedData;
  }

  void clearCache() {
    _cachedData = null;
    _inFlightFuture = null;
  }

  String _getDateRange({int yearsBack = 0}) {
    DateTime now = DateTime.now();
    int year = now.year - yearsBack;
    int month = now.month;
    int yearStart = year;

    if (month < 9) {
      yearStart--;
    }

    int yearEnd = yearStart + 1;
    return "${yearStart}0901/${yearEnd}0830";
  }
}
