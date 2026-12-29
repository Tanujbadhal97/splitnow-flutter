import 'dart:convert';
import 'dart:io';

class ApiResponse {
  final int statusCode;
  final Map<String, dynamic> body;
  const ApiResponse(this.statusCode, this.body);
  bool get ok => statusCode >= 200 && statusCode < 300;
}

class ApiListResponse {
  final int statusCode;
  final List<dynamic> items;
  final String errorMessage;
  const ApiListResponse(this.statusCode, this.items, [this.errorMessage = '']);
  bool get ok => statusCode >= 200 && statusCode < 300;
}

class ApiClient {
  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 12);

  Future<ApiResponse> request(
    String method,
    String url, {
    Map<String, String>? headers,
    Map<String, dynamic>? jsonBody,
  }) async {
    final uri = Uri.parse(url);
    final req = await _client.openUrl(method, uri);
    req.headers.set(HttpHeaders.acceptHeader, 'application/json');
    if (headers != null) {
      headers.forEach((k, v) => req.headers.set(k, v));
    }
    if (jsonBody != null) {
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
      req.add(utf8.encode(jsonEncode(jsonBody)));
    }
    final resp = await req.close().timeout(const Duration(seconds: 15));
    final text = await utf8.decoder.bind(resp).join();
    Map<String, dynamic> parsed = {};
    if (text.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is Map<String, dynamic>) {
          parsed = decoded;
        }
      } catch (_) {
        parsed = {'raw': text};
      }
    }
    return ApiResponse(resp.statusCode, parsed);
  }

  Future<ApiListResponse> requestList(
    String method,
    String url, {
    Map<String, String>? headers,
    Map<String, dynamic>? jsonBody,
  }) async {
    final uri = Uri.parse(url);
    final req = await _client.openUrl(method, uri);
    req.headers.set(HttpHeaders.acceptHeader, 'application/json');
    if (headers != null) {
      headers.forEach((k, v) => req.headers.set(k, v));
    }
    if (jsonBody != null) {
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
      req.add(utf8.encode(jsonEncode(jsonBody)));
    }
    final resp = await req.close().timeout(const Duration(seconds: 15));
    final text = await utf8.decoder.bind(resp).join();
    if (text.trim().isEmpty) return ApiListResponse(resp.statusCode, const []);
    try {
      final decoded = jsonDecode(text);
      if (decoded is List) {
        return ApiListResponse(resp.statusCode, decoded);
      }
      if (decoded is Map<String, dynamic>) {
        final err = decoded['error'];
        final msg = err is Map ? (err['message'] ?? '').toString() : err?.toString() ?? '';
        return ApiListResponse(resp.statusCode, const [], msg);
      }
    } catch (_) {}
    return ApiListResponse(resp.statusCode, const [], text);
  }

  void close() => _client.close();
}
