import '../core/api/http_client.dart';

class ReportCard {
  String title;
  String html;

  ReportCard({
    required this.title,
    required this.html,
  });

  static Future<ReportCard> fromJson(Map<String, dynamic> json) async {
    return ReportCard(
      title: json['desc'] ?? "",
      html: await getHtml(json['viewLink'] ?? ""),
    );
  }

  static Future<String> getHtml(String url) async {
    if (url.isEmpty) return "";
    final response = await HttpClient().getExternal(url);
    if (response.statusCode == 200) {
      return response.body;
    } else {
      return "";
    }
  }

  static Future<List<ReportCard>> fromJsonList(List<dynamic> json) {
    return Future.wait(json.map((item) => fromJson(item)));
  }
}
