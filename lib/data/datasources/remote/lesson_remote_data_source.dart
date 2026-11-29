import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/entities/lesson.dart';
import '../../../domain/entities/student_progress.dart';

class LessonRemoteDataSource {
  LessonRemoteDataSource({
    required this.baseUrl,
    required this.timeout,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;

  /// Viene de <sincronizacion timeoutSegundos> en restricciones_cache.xml.
  final Duration timeout;
  final http.Client _client;

  Future<List<Lesson>> fetchUpdatedLessons(int sinceTimestamp) async {
    try {
      final response = await _client
          .get(Uri.parse('$baseUrl/lessons?since=$sinceTimestamp'))
          .timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return [];
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return data
          .map((e) => Lesson.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Fallo silencioso ante pérdida de señal 2G/3G
      return [];
    }
  }

  Future<bool> uploadProgressBatch(List<SyncQueueItem> items) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/sync/progress'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'batch': items.map((i) => jsonDecode(i.payloadJson)).toList(),
            }),
          )
          .timeout(timeout);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}
