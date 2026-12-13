import 'package:firebase_performance/firebase_performance.dart';
import 'package:http/http.dart' as http;
import 'package:its_time/services/telemetry/telemetry.dart';

/// An [http.Client] that reports each request to Firebase Performance
/// (duration, status, payload size). URLs are logged without their query,
/// so no coordinates or search text leave the phone this way.
class TracedHttpClient extends http.BaseClient {
  TracedHttpClient([http.Client? inner]) : _inner = inner ?? http.Client();

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final metric = Telemetry.httpMetric(request.url, _method(request.method));
    try {
      await metric?.start();
    } on Object {
      // Telemetry never blocks a request.
    }
    try {
      final res = await _inner.send(request);
      metric
        ?..httpResponseCode = res.statusCode
        ..responsePayloadSize = res.contentLength
        ..responseContentType = res.headers['content-type'];
      return res;
    } finally {
      try {
        await metric?.stop();
      } on Object {
        // Ignore.
      }
    }
  }

  static HttpMethod _method(String m) => switch (m.toUpperCase()) {
    'POST' => HttpMethod.Post,
    'PUT' => HttpMethod.Put,
    'DELETE' => HttpMethod.Delete,
    'PATCH' => HttpMethod.Patch,
    'HEAD' => HttpMethod.Head,
    'OPTIONS' => HttpMethod.Options,
    _ => HttpMethod.Get,
  };

  @override
  void close() => _inner.close();
}
