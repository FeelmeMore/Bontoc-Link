import 'dart:io';

import 'package:bondoc_link_house_and_venue/repository/ProfileRepository.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../widgets/landlord_sidebar.dart';
import '../data/AppUser.dart';
import '../data/session.dart';

class LandlordProfile extends StatefulWidget {
  const LandlordProfile({super.key});

  @override
  State<LandlordProfile> createState() => _LandlordProfileState();
}

class _LandlordProfileState extends State<LandlordProfile> {
  final _firstName = TextEditingController();
  final _middleName = TextEditingController();
  final _lastName = TextEditingController();
  final _mobile = TextEditingController();
  final _sitio = TextEditingController();
  final _barangay = TextEditingController();
  final _municipality = TextEditingController();
  final _province = TextEditingController();
  final _age = TextEditingController();
  final _gender = TextEditingController();

  final ProfileRepositoryImpl _profileRepository = ProfileRepositoryImpl();
  AppUser? user;

  File? _profileImage;
  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    loadUser();
  }

  Future<void> loadUser() async {
    String userId = Session.currentUser?.id ?? 'unknown';
    final data = await _profileRepository.profileData(userId);
    if (data.isNotEmpty) {
      if (mounted) {
        setState(() {
          user = Session.currentUser;
          _firstName.text = data['FirstName'] ?? '';
          _middleName.text = data['MiddleInitial'] ?? '';
          _lastName.text = data['LastName'] ?? '';
          _mobile.text = data['Mobile'] ?? '';
          _age.text = data['Age'] ?? '';
          _sitio.text = data['Sitio'] ?? '';
          _barangay.text = data['Barangay'] ?? '';
          _municipality.text = data['Municipality'] ?? '';
          _province.text = data['Province'] ?? '';
          _gender.text = data['Gender'] ?? '';
          _profileImageUrl = data['ProfileImage'];
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile data loaded')),
        );
      }
    }
  }

  Future<void> _pickProfileImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        _profileImage = File(image.path);
      });
    }
  }

  Future<String?> _uploadProfileImage(String uid) async {
    if (_profileImage == null) return _profileImageUrl;

    final storageRef =
        FirebaseStorage.instance.ref().child("profile_images/$uid.jpg");
    await storageRef.putFile(_profileImage!);
    return await storageRef.getDownloadURL();
  }

  void _save() async {
    if (user == null) return;

    String uid = user!.id;
    String? uploadedImageUrl = await _uploadProfileImage(uid);

    Map<String, dynamic> data = {
      'FirstName': _firstName.text.trim(),
      'MiddleInitial': _middleName.text.trim(),
      'Last Name': _lastName.text.trim(),
      'Mobile': _mobile.text.trim(),
      'Age': _age.text.trim(),
      'Sitio': _sitio.text.trim(),
      'Barangay': _barangay.text.trim(),
      'Municipality': _municipality.text.trim(),
      'Province': _province.text.trim(),
      'Gender': _gender.text.trim(),
      'ProfileImage': uploadedImageUrl,
      'Address': [
        _sitio.text.trim(),
        _barangay.text.trim(),
        _municipality.text.trim(),
        _province.text.trim()
      ].where((e) => e.isNotEmpty).join(', '),
    };

    bool isUpdated = await _profileRepository.updateProfile(uid, data);

    if (mounted) {
      if (isUpdated) {
        await Session.setUser(user!);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update profile')),
        );
      }
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    // Breakpoint > 900 for persistent sidebar
    bool isLargeScreen = screenWidth > 900;
    // Breakpoint < 600 for stacking form fields vertically
    bool isMobileForm = screenWidth < 600;

    return Scaffold(
      // 1. Drawer for Mobile
      drawer: !isLargeScreen ? const Drawer(child: LandlordSidePanel()) : null,
      // 2. AppBar for Mobile
      appBar: !isLargeScreen
          ? AppBar(
              backgroundColor: const Color(0xFF1565C0),
              title: const Text('Profile', style: TextStyle(color: Colors.white)),
              iconTheme: const IconThemeData(color: Colors.white),
            )
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 3. Persistent Sidebar for Desktop
          if (isLargeScreen)
            const SizedBox(width: 260, child: LandlordSidePanel()),

          // 4. Content Area
          Expanded(
            child: Container(
              height: double.infinity, // Ensure gradient covers full height
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFF8F9FA), Color(0xFFE9ECEF)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Card(
                      elevation: 12,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(isMobileForm ? 20 : 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // --- Profile Header ---
                            Center(
                              child: Column(
                                children: [
                                  GestureDetector(
                                    onTap: _pickProfileImage,
                                    child: Stack(
                                      alignment: Alignment.bottomRight,
                                      children: [
                                        CircleAvatar(
                                          radius: 55,
                                          backgroundColor: Colors.grey.shade300,
                                          backgroundImage: _profileImage != null
                                              ? FileImage(_profileImage!)
                                              : (_profileImageUrl != null
                                                      ? NetworkImage(
                                                          _profileImageUrl!)
                                                      : null)
                                                  as ImageProvider?,
                                          child: (_profileImage == null &&
                                                  _profileImageUrl == null)
                                              ? const Icon(Icons.person,
                                                  size: 50, color: Colors.white)
                                              : null,
                                        ),
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: const BoxDecoration(
                                            color: Colors.blue,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.camera_alt,
                                              color: Colors.white, size: 18),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Landlord Profile',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1565C0),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    user?.email ?? 'Loading...',
                                    style: const TextStyle(
                                        fontSize: 14, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 32),

                            // --- Personal Info Section ---
                            _buildSectionCard(
                              'Personal Information',
                              Icons.person_outline,
                              [
                                // First/Middle/Last Name
                                _buildResponsiveRow(
                                  isMobile: isMobileForm,
                                  children: [
                                    _buildTextField(_firstName, 'First Name',
                                        Icons.person),
                                    _buildTextField(_middleName, 'Middle Name',
                                        Icons.person),
                                    _buildTextField(
                                        _lastName, 'Last Name', Icons.person),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                // Mobile/Age/Gender
                                _buildResponsiveRow(
                                  isMobile: isMobileForm,
                                  children: [
                                    _buildTextField(_mobile, 'Mobile Number',
                                        Icons.phone,
                                        isNumber: true),
                                    _buildTextField(
                                        _age, 'Age', Icons.cake,
                                        isNumber: true),
                                    _buildTextField(
                                        _gender, 'Gender', Icons.wc),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            // --- Address Section ---
                            _buildSectionCard(
                              'Address Information',
                              Icons.location_on_outlined,
                              [
                                _buildResponsiveRow(
                                  isMobile: isMobileForm,
                                  children: [
                                    _buildTextField(
                                        _sitio, 'Sitio', Icons.home),
                                    _buildTextField(_barangay, 'Barangay',
                                        Icons.location_city),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                _buildResponsiveRow(
                                  isMobile: isMobileForm,
                                  children: [
                                    _buildTextField(_municipality,
                                        'Municipality', Icons.account_balance),
                                    _buildTextField(
                                        _province, 'Province', Icons.map),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),

                            // --- Action Buttons ---
                            // Check screen width for button layout
                            if (isMobileForm)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildRefreshButton(),
                                  const SizedBox(height: 16),
                                  _buildSaveButton(),
                                ],
                              )
                            else
                              Row(
                                children: [
                                  Expanded(child: _buildRefreshButton()),
                                  const SizedBox(width: 16),
                                  Expanded(
                                      flex: 2, child: _buildSaveButton()),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Helper Widgets ---

  // Helper to switch between Row (Expanded) and Column based on screen width
  Widget _buildResponsiveRow(
      {required List<Widget> children, required bool isMobile}) {
    if (isMobile) {
      return Column(
        children: children
            .map((child) => Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: child,
                ))
            .toList(),
      );
    } else {
      return Row(
        children: children.asMap().entries.map((entry) {
          int idx = entry.key;
          Widget widget = entry.value;
          // Add spacing between items, but not after the last one
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                  right: idx < children.length - 1 ? 16.0 : 0),
              child: widget,
            ),
          );
        }).toList(),
      );
    }
  }

  Widget _buildTextField(
      TextEditingController controller, String label, IconData icon,
      {bool isNumber = false}) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: _buildInputDecoration(label, icon),
    );
  }

  Widget _buildRefreshButton() {
    return OutlinedButton.icon(
      onPressed: () => loadUser(),
      icon: const Icon(Icons.refresh),
      label: const Text('Refresh'),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return ElevatedButton.icon(
      onPressed: _save,
      icon: const Icon(Icons.save, color: Colors.white),
      label: const Text(
        'Save Profile',
        style: TextStyle(color: Colors.white, fontSize: 16),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF1565C0),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildSectionCard(
      String title, IconData icon, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1565C0).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child:
                    Icon(icon, color: const Color(0xFF1565C0), size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1565C0),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF1565C0)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
            const BorderSide(color: Color(0xFF1565C0), width: 2),
      ),
      filled: true,
      fillColor: Colors.grey.shade50,
    );
  }
}