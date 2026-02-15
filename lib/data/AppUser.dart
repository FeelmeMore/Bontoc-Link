
class AppUser {
  String id;
  String email;
  String role; // client | landlord | admin
  String displayName;
  String mobile;
  String address;
  String age;
  String gender;
  Map<String, dynamic> settings;
  List<String> notifications;
  bool active;

  AppUser({
    required this.id,
    required this.email,
    required this.role,
    required this.displayName,
    this.mobile = '',
    this.address = '',
    this.age = '',
    this.gender = '',
    Map<String, dynamic>? settings,
    List<String>? notifications,
    this.active = true,
  })  : settings = settings ?? {'push': true},
        notifications = notifications ?? [];

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id']?.toString() ?? '',
        email: j['email']?.toString() ?? '',
        role: j['role']?.toString() ?? '',
        displayName: j['displayName']?.toString() ?? '',
        mobile: j['mobile']?.toString() ?? '',
        address: j['address']?.toString() ?? '',
        age: j['age']?.toString() ?? '',
        gender: j['gender']?.toString() ?? '',
        settings: Map<String, dynamic>.from(j['settings'] ?? {'push': true}),
        notifications: (j['notifications'] as List? ?? []).map((e) => e.toString()).toList(),
        active: j['active'] ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'role': role,
        'displayName': displayName,
        'mobile': mobile,
        'address': address,
        'age': age,
        'gender': gender,
        'settings': settings,
        'notifications': notifications,
        'active': active,
      };
}





