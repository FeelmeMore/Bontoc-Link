import 'package:http/http.dart' as http;
import 'dart:convert';

class MysqlConnection {
 static Future<bool> testConnection() async {
   final response = await http.get(Uri.parse('http://127.0.0.1/BONTOC_FLUTTER_WEB/connection.php'));
   if (response.statusCode == 200) {
     final result = jsonDecode(response.body);
     return true;
   } else {
     return false;
   }
 }
}