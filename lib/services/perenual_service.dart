import 'dart:convert';
import 'package:http/http.dart' as http;

class PerenualService {
  static const String apiKey = 'sk-YPYO69f6013d63ef016678';
  static const String baseUrl = 'https://perenual.com/api/v2';

  static Future<Map<String, dynamic>?> searchPlantFullDetails(String query) async {
    try {
      final listResult = await searchPlant(query);
      if (listResult != null && listResult['id'] != null) {
        final details = await getPlantDetails(listResult['id']);
        if (details != null) {
          // Merge list result with details if needed, or just return details
          return details;
        }
        return listResult; // Fallback to list info if details call fails
      }
    } catch (e) {
      print('Error fetching full plant details: $e');
    }
    return null;
  }

  static Future<Map<String, dynamic>?> searchPlant(String query) async {
    try {
      final url = Uri.parse('$baseUrl/species-list?key=$apiKey&q=$query');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['data'] != null && (data['data'] as List).isNotEmpty) {
          return data['data'][0];
        }
      } else {
        print('Perenual List Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error searching plant: $e');
    }
    return null;
  }

  static Future<Map<String, dynamic>?> getPlantDetails(int id) async {
    try {
      final url = Uri.parse('$baseUrl/species/details/$id?key=$apiKey');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        print('Perenual Details Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error getting plant details: $e');
    }
    return null;
  }
}
