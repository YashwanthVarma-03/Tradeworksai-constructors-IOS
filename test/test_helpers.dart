import 'dart:convert';
import 'package:http/http.dart' as http;

class RecordedRequest {
  RecordedRequest({
    required this.url,
    required this.headers,
    required this.body,
  });

  final Uri url;
  final Map<String, String>? headers;
  final String body;

  Map<String, dynamic> get jsonBody =>
      jsonDecode(body) as Map<String, dynamic>;
}

class FakeBackend {
  final List<RecordedRequest> requests = [];
  final List<http.Response> _responses = [];

  void enqueueJson(
    Map<String, dynamic> body, {
    int statusCode = 200,
  }) {
    _responses.add(http.Response(jsonEncode(body), statusCode));
  }

  void enqueueRaw(
    String body, {
    int statusCode = 200,
  }) {
    _responses.add(http.Response(body, statusCode));
  }

  Future<http.Response> call(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    requests.add(
      RecordedRequest(
        url: url,
        headers: headers,
        body: body?.toString() ?? '',
      ),
    );
    if (_responses.isEmpty) {
      throw StateError('No fake response queued for ${url.toString()}');
    }
    return _responses.removeAt(0);
  }
}
