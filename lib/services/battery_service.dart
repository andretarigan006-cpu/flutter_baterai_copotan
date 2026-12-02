
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class BatteryService {
  static String get baseUrl {
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/api_baterai';
    }

    return 'http://localhost/api_baterai';
  }

  // Memproses respons dari PHP
  static Map<String, dynamic> _decode(
    http.Response response,
  ) {
    final result = jsonDecode(
      utf8.decode(response.bodyBytes),
    );

    if (result is! Map<String, dynamic>) {
      throw Exception('Format respons tidak valid');
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        result['success'] != true) {
      throw Exception(
        result['message'] ?? 'Terjadi kesalahan pada server',
      );
    }

    return result;
  }

  // Mengambil data dari API
  static Future<List<Map<String, dynamic>>> _get(
    String endpoint,
  ) async {
    final response = await http
        .get(Uri.parse('$baseUrl/$endpoint'))
        .timeout(const Duration(seconds: 15));

    final result = _decode(response);

    return List<Map<String, dynamic>>.from(
      result['data'] as List,
    );
  }

  // Mengirim data ke API
  static Future<Map<String, dynamic>> _post(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/$endpoint'),
          headers: {
            'Content-Type': 'application/json',
          },
          body: jsonEncode(data),
        )
        .timeout(const Duration(seconds: 15));

    return _decode(response);
  }

  // Menampilkan seluruh data baterai
  static Future<List<Map<String, dynamic>>>
      getBaterai() async {
    return _get('get_baterai.php');
  }

  // Menambahkan baterai
  static Future<Map<String, dynamic>> tambahBaterai(
    Map<String, dynamic> data,
  ) async {
    return _post('tambah_baterai.php', data);
  }

  // Mengedit baterai
  static Future<Map<String, dynamic>> editBaterai(
    Map<String, dynamic> data,
  ) async {
    return _post('edit_baterai.php', data);
  }

  // Menghapus baterai
  static Future<Map<String, dynamic>> hapusBaterai(
    int id,
  ) async {
    return _post('hapus_baterai.php', {
      'id': id,
    });
  }

  // Menyimpan hasil pengecekan
  static Future<Map<String, dynamic>> simpanPengecekan({
    required int bateraiId,
    required String hasil,
    required String catatan,
  }) async {
    return _post('simpan_pengecekan.php', {
      'baterai_id': bateraiId,
      'hasil': hasil,
      'catatan': catatan,
    });
  }

  // Menampilkan hasil pengecekan
  static Future<List<Map<String, dynamic>>>
      getPengecekan() async {
    return _get('get_pengecekan.php');
  }

  // Menampilkan riwayat aktivitas
  static Future<List<Map<String, dynamic>>>
      getRiwayat() async {
    return _get('get_riwayat.php');
  }
}
