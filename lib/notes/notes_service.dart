import 'dart:convert';
import '../core/api/http_client.dart';
import 'note.dart';

class NotesService {
  static final NotesService _instance = NotesService._internal();
  factory NotesService() => _instance;
  NotesService._internal();

  final HttpClient _client = HttpClient();
  List<List<Note>>? _cachedNotes;
  Map<String, dynamic>? _rawNotesJson;
  Future<List<List<Note>>>? _inFlightNotes;

  void seedRawNotes(Map<String, dynamic> json) {
    _rawNotesJson = json;
  }

  Future<List<List<Note>>> fetchAllNotes({bool forceRefresh = false}) {
    if (_cachedNotes != null && !forceRefresh) {
      return Future.value(_cachedNotes!);
    }
    if (_inFlightNotes != null && !forceRefresh) {
      return _inFlightNotes!;
    }

    final future = _fetchAllNotesInternal(forceRefresh: forceRefresh);
    _inFlightNotes = future;
    future.whenComplete(() {
      if (identical(_inFlightNotes, future)) {
        _inFlightNotes = null;
      }
    });
    return future;
  }

  Future<List<List<Note>>> _fetchAllNotesInternal({required bool forceRefresh}) async {
    final Map<String, dynamic> json;
    if (!forceRefresh && _rawNotesJson != null) {
      json = _rawNotesJson!;
      _rawNotesJson = null;
    } else {
      final endpoint = "students/${_client.numericCode}/notes/all";
      final response = await _client.get(endpoint);
      if (response.statusCode != 200) {
        throw Exception("Failed to fetch notes");
      }
      json = await HttpClient.decodeJson(response.body) as Map<String, dynamic>;
    }

    final notesCategories = Note.getNotes(json);

    const List<String> types = ["NTCL", "NTTE", "NTST", "NTWN"];
    final List<Future<void>> detailFutures = [];

    // Fetch full content in parallel for notes that have "..." as placeholder
    for (int i = 0; i < notesCategories.length; i++) {
      final categoryType = types[i];
      for (final Note note in notesCategories[i]) {
        if (note.message == "...") {
          detailFutures.add(_fetchNoteDetail(note, categoryType));
        }
      }
    }

    if (detailFutures.isNotEmpty) {
      await Future.wait(detailFutures);
    }

    _cachedNotes = notesCategories;
    return notesCategories;
  }

  Future<void> _fetchNoteDetail(Note note, String type) async {
    final endpoint = "students/${_client.numericCode}/notes/$type/read/${note.id}";
    final response = await _client.post(endpoint);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      if (json['event'] != null && json['event']['evtText'] != null) {
        note.message = json['event']['evtText'];
        note.isRead = true;
      }
    }
  }

  void clearCache() {
    _cachedNotes = null;
    _rawNotesJson = null;
    _inFlightNotes = null;
  }
}
