import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:mime/mime.dart';
import '../api/http_client.dart';

class FileService {
  static final FileService _instance = FileService._internal();
  factory FileService() => _instance;
  FileService._internal();

  final HttpClient _client = HttpClient();
  final Map<String, String> _cachedFilePaths = {};

  Future<void> downloadAndOpenFile({
    required String url,
    required String fileName,
  }) async {
    final cacheKey = '$url|$fileName';
    final cachedPath = _cachedFilePaths[cacheKey];
    if (cachedPath != null) {
      final cachedFile = File(cachedPath);
      if (await cachedFile.exists() && await cachedFile.length() > 0) {
        await OpenFilex.open(cachedPath);
        return;
      }
      _cachedFilePaths.remove(cacheKey);
    }

    try {
      String endpoint = url;
      if (url.startsWith('http')) {
        if (url.contains(_client.baseUrl)) {
          endpoint = url.replaceFirst(_client.baseUrl, '');
        } else {
          final response = await _client.getExternal(url);
          await _processResponse(response, fileName, cacheKey);
          return;
        }
      }
      
      if (endpoint.startsWith('/')) {
        endpoint = endpoint.substring(1);
      }
          
      final response = await _client.get(endpoint);
      await _processResponse(response, fileName, cacheKey);
    } catch (e) {
      print('FileService Error: $e');
      rethrow;
    }
  }

  Future<void> _processResponse(
      http.Response response, String fileName, String cacheKey) async {
    if (response.statusCode == 200) {
      final bytes = response.bodyBytes;
      
      String extension = '.pdf';
      final contentType = response.headers['content-type'];
      if (contentType != null) {
        final mimeType = contentType.split(';').first.trim();
        final ext = extensionFromMime(mimeType);
        if (ext != null) {
          extension = '.$ext';
        }
      }

      final tempDir = await getTemporaryDirectory();
      final fullFileName = fileName.endsWith(extension) ? fileName : '$fileName$extension';
      final file = File('${tempDir.path}/$fullFileName');

      await file.writeAsBytes(bytes);

      if (await file.exists()) {
        _cachedFilePaths[cacheKey] = file.path;
        await OpenFilex.open(file.path);
      }
    } else {
      throw Exception('Errore download: ${response.statusCode}');
    }
  }
}
