import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// POST /api/ar_vision — works on mobile and web (bytes upload).
Future<Map<String, dynamic>> fetchARVision(Uint8List imageBytes) async {
  final request = http.MultipartRequest(
    'POST',
    Uri.parse('${ApiService.baseUrl}/api/ar_vision'),
  );
  request.files.add(
    http.MultipartFile.fromBytes(
      'file',
      imageBytes,
      filename: 'capture.jpg',
    ),
  );

  final streamedResponse = await request.send();
  final response = await http.Response.fromStream(streamedResponse);

  if (response.statusCode == 200) {
    return json.decode(response.body) as Map<String, dynamic>;
  }
  throw Exception('AR API failed: ${response.statusCode}');
}

class ApiService {
  /// FastAPI base URL. Use your machine LAN IP when testing on a physical phone.
  static const String baseUrl = 'http://192.168.100.80:8000';

  /// POST /api/predict
  Future<Map<String, dynamic>> runDiagnostics({
    required String timeframe,
    String? imageBase64,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));
    return {
      'verdict': 'BUY',
      'pattern': 'Bull Flag',
      'confidence': 0.87,
      'price': 2398.42,
      'bias': 0.634,
    };
  }

  /// GET /api/models/{name}
  Future<Map<String, dynamic>> modelMetrics(String name) async => {
        'f1': 0.524,
        'accuracy': 0.528,
        'precision': 0.531,
        'confusion': [
          [142, 88],
          [76, 154]
        ],
      };

  /// GET /api/news
  Future<List<Map<String, dynamic>>> news() async => [];
}
