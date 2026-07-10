import 'package:url_launcher/url_launcher.dart';

class ExternalNavigationService {
  ExternalNavigationService._();

  static const String websiteBaseUrl = 'https://www.tradeworksai.com';

  static Uri buildWebsiteUri(String path, [Map<String, String>? query]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$websiteBaseUrl$normalizedPath').replace(
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  static Future<void> openWebsitePath(
    String path, {
    Map<String, String>? query,
  }) async {
    await openUri(buildWebsiteUri(path, query));
  }

  static Future<void> openUri(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not open ${uri.toString()}');
    }
  }
}
