import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiService {
  static const String apiKey = 'AIzaSyDWotABH5bC4DOOpjBvbp5f9n6bStvyK_s';
  // Menggunakan gemini-flash-latest agar selalu mendapat versi terbaru yang stabil
  static const String baseUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent';

  static Future<String?> getPlantExplanation(String plantName, Map<String, dynamic> perenualData) async {
    try {
      final url = Uri.parse('$baseUrl?key=$apiKey');
      
      // Siapkan data untuk grounding
      final prompt = """
      Kamu adalah asisten ahli tanaman. Jelaskan tanaman berikut dengan bahasa yang sangat simpel, ramah, dan mudah dipahami oleh pemula.
      
      Informasi Teknis Tanaman:
      - Nama: $plantName
      - Nama Ilmiah: ${perenualData['scientific_name'] ?? 'N/A'}
      - Siklus: ${perenualData['cycle'] ?? 'Tidak diketahui'}
      - Penyiraman: ${perenualData['watering'] ?? 'Tidak diketahui'}
      - Cahaya: ${perenualData['sunlight'] is List ? (perenualData['sunlight'] as List).join(', ') : perenualData['sunlight'] ?? 'Tidak diketahui'}
      - Indoor: ${perenualData['indoor'] == true ? 'Ya' : 'Tidak'}
      - Beracun: ${perenualData['poisonous_to_humans'] != 0 || perenualData['poisonous'] == true ? 'Ya' : 'Tidak'}
      - Bisa Dimakan: ${perenualData['edible_fruit'] == true || perenualData['edible'] == true ? 'Ya' : 'Tidak'}
      - Deskripsi: ${perenualData['description'] ?? 'Tidak ada deskripsi teknis.'}
      
      TUGAS:
      Berikan penjelasan yang singkat namun lengkap dalam Bahasa Indonesia yang sangat santai dan manusiawi.
      PENTING: Jangan gunakan simbol seperti bintang (*), pagar (#), bracket, atau simbol markdown lainnya karena teks ini akan dibacakan oleh suara (TTS). Gunakan teks polos saja.
      
      Isi penjelasan:
      1. Nama tanaman dan ciri khasnya.
      2. Cara siram dan kebutuhan cahaya matahari.
      3. Apakah aman untuk anak atau hewan peliharaan.
      4. Satu tips singkat agar tetap tumbuh bagus.
      
      Pastikan kalimatnya mengalir enak didengar saat dibacakan.
      """;

      final body = json.encode({
        "contents": [
          {
            "parts": [
              {"text": prompt}
            ]
          }
        ],
        "generationConfig": {
          "temperature": 0.5,
          "topK": 40,
          "topP": 0.95,
          "maxOutputTokens": 2048,
        }
      });

      print('Calling Gemini API for $plantName...');
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': apiKey,
        },
        body: body,
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['candidates'] != null && data['candidates'].isNotEmpty) {
          final parts = data['candidates'][0]['content']['parts'] as List;
          String explanation = parts.map((p) => p['text']).join('');
          
          // Bersihkan simbol markdown agar enak dibaca TTS
          explanation = explanation.replaceAll(RegExp(r'[\*#_~`]'), '');
          
          return explanation.trim();
        }
        print('Gemini API success but no candidates found: ${response.body}');
        return "Maaf, AI tidak dapat menghasilkan penjelasan untuk tanaman ini.";
      } else {
        print('Gemini API Error: ${response.statusCode}');
        print('Error Details: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error calling Gemini: $e');
      return null;
    }
  }
}
