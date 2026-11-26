import 'dart:convert';
import '../core/api/http_client.dart';
import 'holiday_period.dart';

class HolidayService {
  static final HolidayService _instance = HolidayService._internal();
  factory HolidayService() => _instance;
  HolidayService._internal();

  final HttpClient _client = HttpClient();
  List<HolidayPeriod>? _cachedHolidays;
  Future<List<HolidayPeriod>>? _inFlightHolidays;

  Future<List<HolidayPeriod>> fetchHolidays({bool forceRefresh = false}) {
    if (_cachedHolidays != null && !forceRefresh) {
      return Future.value(_cachedHolidays!);
    }
    if (_inFlightHolidays != null && !forceRefresh) {
      return _inFlightHolidays!;
    }

    final future = _fetchHolidaysInternal();
    _inFlightHolidays = future;
    future.whenComplete(() {
      if (identical(_inFlightHolidays, future)) {
        _inFlightHolidays = null;
      }
    });
    return future;
  }

  Future<List<HolidayPeriod>> _fetchHolidaysInternal() async {
    final endpoint = "students/${_client.numericCode}/calendar/all";
    final response = await _client.get(endpoint);

    if (response.statusCode == 200) {
      final json = await HttpClient.decodeJson(response.body);
      _cachedHolidays = HolidayPeriod.fromJson(json);
      return _cachedHolidays!;
    } else {
      throw Exception("Failed to fetch calendar data: ${response.statusCode}");
    }
  }

  void clearCache() {
    _cachedHolidays = null;
    _inFlightHolidays = null;
  }
}
