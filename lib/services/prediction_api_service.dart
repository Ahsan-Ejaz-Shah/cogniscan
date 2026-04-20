import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/user_logger.dart';
import '../models/prediction_api_response.dart';

/// Hugging Face Space: handwriting / dysgraphia model.
class PredictionApiService {
  PredictionApiService._();

  static const String baseUrl = 'https://theabdulbasit-fyp.hf.space';
  static final Uri _predictUri = Uri.parse('$baseUrl/predict');

  static Future<PredictionResult> predictFromFile(File imageFile) async {
    final request = http.MultipartRequest('POST', _predictUri);
    request.files.add(
      await http.MultipartFile.fromPath('file', imageFile.path),
    );

    UserLogger.modelResponse('predict_request', {
      'uri': _predictUri.toString(),
    });

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    UserLogger.modelResponse('predict_http', {
      'status': response.statusCode,
      'body': response.body,
    });

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PredictionApiException(
        'HTTP ${response.statusCode}: ${response.body}',
      );
    }

    final Map<String, dynamic> json =
        jsonDecode(response.body) as Map<String, dynamic>;
    final result = PredictionResult.fromJson(json);
    UserLogger.modelResponse('predict_parsed', result.toLogMap());
    return result;
  }
}

class PredictionApiException implements Exception {
  final String message;
  PredictionApiException(this.message);

  @override
  String toString() => message;
}
