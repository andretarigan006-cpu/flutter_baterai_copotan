import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AuthService {
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost/api_baterai';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/api_baterai';
    }

    return 'http://localhost/api_baterai';
  }

  static Future<Map<String, dynamic>> login(
    String username,
    String password,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/login.php'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'username': username,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 15));

      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal terhubung ke server. Pastikan XAMPP aktif.',
      };
    }
  }
}
