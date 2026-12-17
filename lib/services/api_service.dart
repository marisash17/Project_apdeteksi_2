import 'dart:convert';
import 'package:http/http.dart' as http;
import '../deteksi/domain/entities/apd_item.dart';

class ApiService {
  static const baseUrl = 'https://steadfast-unsliced-cilantro.ngrok-free.dev';
  static const apiKey = 'ganti_kunci_rahasia';

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (apiKey.isNotEmpty) 'X-API-Key': apiKey,
  };

  static Future<List<dynamic>> getDeteksi() async {
    final res = await http.get(
      Uri.parse('$baseUrl/deteksi'),
      headers: _headers,
    );
    if (res.statusCode != 200) {
      throw Exception('Gagal mengambil riwayat: ${res.statusCode}');
    }
    return jsonDecode(res.body);
  }

  static Future<void> simpanDeteksi({
    required bool apron,
    required bool sepatu,
    required bool kacamata,
    required bool sarungTangan,
    required bool helmLas,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/deteksi'),
      headers: _headers,
      body: jsonEncode({
        'apron': apron,
        'sepatu': sepatu,
        'kacamata': kacamata,
        'sarung_tangan': sarungTangan,
        'helm_las': helmLas,
      }),
    );
    if (res.statusCode != 201) {
      throw Exception('Gagal menyimpan deteksi: ${res.statusCode}');
    }
  }

  static Future<void> hapusDeteksi(String id) async {
    final res = await http.delete(
      Uri.parse('$baseUrl/deteksi/$id'),
      headers: _headers,
    );

    if (res.statusCode != 204) {
      throw Exception('Gagal menghapus riwayat: ${res.statusCode}');
    }
  }

  static Future<void> simpanHasil(List<ApdItem> items) {
    bool ada(String id) => items.any((i) => i.id == id && i.isDetected);

    return simpanDeteksi(
      apron: ada('apron'),
      sepatu: ada('sepatu'),
      kacamata: ada('kacamata'),
      sarungTangan: ada('sarung_tangan'),
      helmLas: ada('helm_las'),
    );
  }
}
