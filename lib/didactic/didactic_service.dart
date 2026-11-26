import 'dart:convert';
import '../core/api/http_client.dart';
import '../core/services/file_service.dart';
import 'didactic_item.dart';

class DidacticService {
  static final DidacticService _instance = DidacticService._internal();
  factory DidacticService() => _instance;
  DidacticService._internal();

  final HttpClient _client = HttpClient();
  final FileService _fileService = FileService();
  List<DidacticItem>? _cachedItems;
  Future<List<DidacticItem>>? _inFlightItems;

  Future<List<DidacticItem>> fetchDidactics({bool forceRefresh = false}) {
    if (_cachedItems != null && !forceRefresh) {
      return Future.value(_cachedItems!);
    }
    if (_inFlightItems != null && !forceRefresh) {
      return _inFlightItems!;
    }

    final future = _fetchDidacticsInternal();
    _inFlightItems = future;
    future.whenComplete(() {
      if (identical(_inFlightItems, future)) {
        _inFlightItems = null;
      }
    });
    return future;
  }

  Future<List<DidacticItem>> _fetchDidacticsInternal() async {
    final endpoint = "students/${_client.numericCode}/didactics";
    final response = await _client.get(endpoint);

    if (response.statusCode == 200) {
      final data = await HttpClient.decodeJson(response.body);
      final List<DidacticItem> items = [];

      for (var teacher in data['didacticts']) {
        final teacherName = teacher['teacherName'] ?? '';

        for (var folder in teacher['folders']) {
          final folderId = folder['folderId'];
          final folderName = folder['folderName'] ?? '';

          for (var content in folder['contents']) {
            items.add(DidacticItem.fromJson(content, folderName, teacherName, folderId));
          }
        }
      }

      items.sort((a, b) => b.date.compareTo(a.date));
      _cachedItems = items;
      return items;
    } else {
      throw Exception("Failed to fetch didactic files: ${response.statusCode}");
    }
  }

  Future<void> downloadDidacticFile(DidacticItem item) async {
    final endpoint = "students/${_client.numericCode}/didactics/item/${item.fileId}";

    await _fileService.downloadAndOpenFile(
      url: endpoint,
      fileName: item.title,
    );
  }

  void clearCache() {
    _cachedItems = null;
    _inFlightItems = null;
  }
}
