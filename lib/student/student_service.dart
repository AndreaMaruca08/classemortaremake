import 'dart:convert';
import '../core/api/http_client.dart';
import 'student_card.dart';

class StudentService {
  static final StudentService _instance = StudentService._internal();
  factory StudentService() => _instance;
  StudentService._internal();

  final HttpClient _client = HttpClient();
  StudentCard? _cachedCard;
  Future<StudentCard?>? _inFlightCard;
  bool lastFetchSucceeded = true;

  Future<StudentCard?> fetchStudentCard({bool forceRefresh = false}) {
    if (_cachedCard != null && !forceRefresh) {
      lastFetchSucceeded = true;
      return Future.value(_cachedCard);
    }
    if (_inFlightCard != null && !forceRefresh) {
      return _inFlightCard!;
    }

    final future = _fetchStudentCardInternal();
    _inFlightCard = future;
    future.whenComplete(() {
      if (identical(_inFlightCard, future)) {
        _inFlightCard = null;
      }
    });
    return future;
  }

  Future<StudentCard?> _fetchStudentCardInternal() async {
    final endpoint = "students/${_client.numericCode}/card";
    try {
      final response = await _client.get(endpoint);

      if (response.statusCode == 200) {
        final json = await HttpClient.decodeJson(response.body);
        _cachedCard = StudentCard.fromJson(json['card'] ?? {});
        lastFetchSucceeded = true;
        return _cachedCard;
      }
      lastFetchSucceeded = false;
      return null;
    } catch (e) {
      print("Error parsing student card: $e");
      lastFetchSucceeded = false;
      return null;
    }
  }

  void clearCache() {
    _cachedCard = null;
    _inFlightCard = null;
  }
}
