import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/analysis_models.dart';

abstract class AnalysisApi {
  Future<bool> checkHealth();

  Future<AnalysisResponse> analyze(String text);
}

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiService implements AnalysisApi {
  ApiService({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(seconds: 60),
  }) : _client = client ?? http.Client(),
       baseUrl =
           baseUrl ??
           const String.fromEnvironment(
             'API_BASE_URL',
             defaultValue: 'http://127.0.0.1:8000',
           );

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  @override
  Future<bool> checkHealth() async {
    try {
      final response = await _client
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 4));
      if (response.statusCode != 200) return false;
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      return payload['status'] == 'ok' && payload['model_available'] == true;
    } on Object {
      return false;
    }
  }

  @override
  Future<AnalysisResponse> analyze(String text) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/analyze'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'text': text}),
          )
          .timeout(timeout);

      final decoded = jsonDecode(response.body);
      if (response.statusCode != 200) {
        final detail = decoded is Map<String, dynamic>
            ? decoded['detail']?.toString()
            : null;
        throw ApiException(
          detail ?? 'Backend returned ${response.statusCode}.',
        );
      }
      return AnalysisResponse.fromJson(decoded as Map<String, dynamic>);
    } on TimeoutException {
      throw const ApiException(
        'Analysis timed out. The model may still be loading; try again.',
      );
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The backend returned an invalid response.');
    } on Object {
      throw const ApiException(
        'Could not analyze text. Check that the backend is running.',
      );
    }
  }

  void close() => _client.close();
}
