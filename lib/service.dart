// lib/services/service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Replace with your backend URL
  static const String baseUrl = "http://your-backend-api.com/api";

  // Fetch all properties (mock data if backend not ready)
  static Future<List<dynamic>> getProperties() async {
    try {
      final response = await http.get(Uri.parse("\$baseUrl/properties"));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to fetch properties');
      }
    } catch (e) {
      // Mock data fallback
      return [
        {'title': 'Room A', 'owner': 'John', 'price': 5000},
        {'title': 'Room B', 'owner': 'Mary', 'price': 7000},
      ];
    }
  }

  // Fetch all users
  static Future<List<dynamic>> getUsers() async {
    try {
      final response = await http.get(Uri.parse("\$baseUrl/users"));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to fetch users');
      }
    } catch (e) {
      return [
        {'name': 'Alice', 'email': 'alice@mail.com', 'active': true},
        {'name': 'Bob', 'email': 'bob@mail.com', 'active': false},
      ];
    }
  }

  // Fetch all reservations
  static Future<List<dynamic>> getReservations() async {
    try {
      final response = await http.get(Uri.parse("\$baseUrl/reservations"));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to fetch reservations');
      }
    } catch (e) {
      return [
        {'guest': 'Charlie', 'property': 'Room A', 'start': '2025-09-01', 'end': '2025-09-03', 'status': 'Pending'},
        {'guest': 'Dana', 'property': 'Room B', 'start': '2025-09-05', 'end': '2025-09-07', 'status': 'Confirmed'},
      ];
    }
  }
}
