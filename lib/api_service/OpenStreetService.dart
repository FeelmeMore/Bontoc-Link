import 'dart:convert';
import 'package:http/http.dart' as http;

class OpenStreetService {
  Future<List<Map<String, dynamic>>> fetchOpenStreet(String query) async {
    final url = Uri.parse('https://nominatim.openstreetmap.org/search?q=$query&format=json&addressdetails=1&limit=5');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List<dynamic> data = response.body.isNotEmpty ? jsonDecode(response.body) : [];
      return List<Map<String, dynamic>>.from(data);
    } else {
      throw Exception('Failed to load data from OpenStreetMap');
    }
  }
}