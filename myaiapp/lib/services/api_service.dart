import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Replace with your deployed server URL
  //static const String baseUrl =
  //    'https://maclrn-project.onrender.com';

  static const String baseUrl =
    'http://127.0.0.1:8000';

  /// Check server status
  Future<Map<String, dynamic>> healthCheck() async {
    final url = '$baseUrl/health';

    print('Calling: $url');

    final response = await http.get(
      Uri.parse(url),
    );

    print('Status: ${response.statusCode}');
    print('Body: ${response.body}');

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception("Health check failed");
  }

  /// Upload image for prediction
  Future<Map<String, dynamic>> predictImage(
    String imagePath,
  ) async {
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/predict'),
    );

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        imagePath,
      ),
    );

    var streamedResponse = await request.send();

    var response =
        await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception("Prediction failed");
  }

  /// Upload image + human label
  Future<Map<String, dynamic>> uploadLabel(
    String imagePath,
    String label, {
    String? modelGuess,
    double? confidence,
    String? modelVersion,
    bool corrected = false,
  }) async {
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/upload'),
    );

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        imagePath,
      ),
    );

    request.fields['label'] = label;

    if (modelGuess != null) {
      request.fields['model_guess'] = modelGuess;
    }

    if (confidence != null) {
      request.fields['confidence'] =
          confidence.toString();
    }

    if (modelVersion != null) {
      request.fields['model_version'] =
          modelVersion;
    }

    request.fields['corrected'] =
        corrected.toString();

    //request.headers['X-Upload-Token'] =
    //    'a-very-very-very-long-random-string';

    var streamedResponse = await request.send();

    var response =
        await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception("Upload failed");
  }
}