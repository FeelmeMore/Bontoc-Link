// lib/data/users_data.dart
class AppUser {
  String email;
  String role; // client | landlord | admin
  String displayName;
  bool active;

  AppUser({
    required this.email,
    required this.role,
    required this.displayName,
    this.active = true,
  });
}

class UsersData {
  static final List<AppUser> _users = [
    // seed admin
    AppUser(email: 'admin@example.com', role: 'admin', displayName: 'Administrator'),
  ];

  static List<AppUser> get users => _users;

  static void addUser(AppUser u) => _users.add(u);
  static void updateUser(int idx, AppUser u) {
    if (idx >= 0 && idx < _users.length) _users[idx] = u;
  }

  static void removeUserAt(int idx) {
    if (idx >= 0 && idx < _users.length) _users.removeAt(idx);
  }
}
