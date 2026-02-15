// lib/data/datastore.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'Property.dart';
import 'Reservation.dart';
import 'AppUser.dart';
import 'package:uuid/uuid.dart';

class DataRepository {
  static const _USERS_KEY = 'bontoc_users_v1';
  static const _PROPS_KEY = 'bontoc_props_v1';
  static const _RES_KEY = 'bontoc_res_v1';
  static late SharedPreferences _prefs;
  static const Uuid _uuid = Uuid();

  static List<AppUser> users = [];
  static List<Property> properties = [];
  static List<Reservation> reservations = [];

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await _loadUsers();
    await _loadProperties();
    await _loadReservations();
    // ensure admin exists
    if (!users.any((u) => u.role == 'admin')) {
      final admin = AppUser(
        id: _uuid.v4(),
        email: 'admin@google.com',
        role: 'admin',
        displayName: 'Administrator',
      );
      users.add(admin);
      await saveUsers();
    }
  }

  // Users
  static Future<void> _loadUsers() async {
    final s = _prefs.getString(_USERS_KEY);
    if (s == null) {
      users = [];
      return;
    }
    final list = (jsonDecode(s) as List).cast<Map<String, dynamic>>();
    users = list
        .map((m) => AppUser.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  static Future<void> saveUsers() async {
    final s = jsonEncode(users.map((u) => u.toJson()).toList());
    await _prefs.setString(_USERS_KEY, s);
  }

  // Properties
  static Future<void> _loadProperties() async {
    final s = _prefs.getString(_PROPS_KEY);
    if (s == null) {
      properties = [];
      return;
    }
    final list = (jsonDecode(s) as List).cast<Map<String, dynamic>>();
    properties = list
        .map((m) => Property.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  static Future<void> saveProperties() async {
    final s = jsonEncode(properties.map((p) => p.toJson()).toList());
    await _prefs.setString(_PROPS_KEY, s);
  }

  // Reservations
  static Future<void> _loadReservations() async {
    final s = _prefs.getString(_RES_KEY);
    if (s == null) {
      reservations = [];
      return;
    }
    final list = (jsonDecode(s) as List).cast<Map<String, dynamic>>();
    reservations = list
        .map((m) => Reservation.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  static Future<void> saveReservations() async {
    final s = jsonEncode(reservations.map((r) => r.toJson()).toList());
    await _prefs.setString(_RES_KEY, s);
  }

  // Helpers
  static String newId() => _uuid.v4();
}
