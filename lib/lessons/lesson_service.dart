import '../core/api/http_client.dart';
import 'lesson_hour.dart';

class LessonService {
  static final LessonService _instance = LessonService._internal();
  factory LessonService() => _instance;
  LessonService._internal();

  final HttpClient _client = HttpClient();
  final Map<String, List<LessonHour>> _cachedByDate = {};
  final Map<String, Future<List<LessonHour>>> _inFlightByDate = {};

  void setTodayCache(List<LessonHour> lessons) {
    _cachedByDate['today'] = lessons;
  }

  Future<List<LessonHour>> getTodayLessons({bool forceRefresh = false}) {
    return _fetchByKey(
      key: 'today',
      endpoint: "students/${_client.numericCode}/lessons/today",
      forceRefresh: forceRefresh,
    );
  }

  Future<List<LessonHour>> getLessonsForDate(DateTime date,
      {bool forceRefresh = false}) {
    final String dateStr =
        "${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}";
    return _fetchByKey(
      key: dateStr,
      endpoint: "students/${_client.numericCode}/lessons/$dateStr",
      forceRefresh: forceRefresh,
    );
  }

  Future<List<LessonHour>> _fetchByKey({
    required String key,
    required String endpoint,
    required bool forceRefresh,
  }) {
    if (!forceRefresh && _cachedByDate.containsKey(key)) {
      return Future.value(_cachedByDate[key]!);
    }
    if (!forceRefresh && _inFlightByDate.containsKey(key)) {
      return _inFlightByDate[key]!;
    }

    final future = () async {
      final response = await _client.get(endpoint);
      if (response.statusCode == 200) {
        final json = await HttpClient.decodeJson(response.body);
        final lessons = LessonHour.fromJsonList(json);
        _cachedByDate[key] = lessons;
        return lessons;
      }
      return <LessonHour>[];
    }();

    _inFlightByDate[key] = future;
    future.whenComplete(() {
      if (identical(_inFlightByDate[key], future)) {
        _inFlightByDate.remove(key);
      }
    });
    return future;
  }

  void clearCache() {
    _cachedByDate.clear();
    _inFlightByDate.clear();
  }
}
