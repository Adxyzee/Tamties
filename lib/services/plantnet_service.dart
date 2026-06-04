import 'dart:convert';
import 'package:http/http.dart' as http;

class PlantNetService {
  // Ganti dengan API key PlantNet Anda
  static const String apiKey = '2b10TasKYRnxPYDjTtGNlEx5'; 

  static Future<Map<String, dynamic>?> identifyPlant(String imagePath) async {
    try {
      final uri = Uri.parse('https://my-api.plantnet.org/v2/identify/all?api-key=$apiKey');
      
      var request = http.MultipartRequest('POST', uri);
      
      // Tambahkan gambar ke request
      request.files.add(await http.MultipartFile.fromPath('images', imagePath));
      
      // Jika ingin menspesifikkan organ tanaman, Anda bisa menambahkan fields
      request.fields['organs'] = 'auto';

      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      
      if (response.statusCode == 200) {
        return json.decode(responseData);
      } else {
        print('PlantNet Error: ${response.statusCode} - $responseData');
        return null;
      }
    } catch (e) {
      print('Error mengidentifikasi tanaman: $e');
      return null;
    }
  }
}
