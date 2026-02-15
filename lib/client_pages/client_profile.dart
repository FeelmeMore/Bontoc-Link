// lib/client_pages/client_profile.dart
import 'package:flutter/material.dart';
import '../repository/ProfileRepository.dart';
import '../widgets/client_sidebar.dart';
import '../data/AppUser.dart';
import '../data/session.dart';

class ClientProfile extends StatefulWidget {
  const ClientProfile({super.key});

  @override
  State<ClientProfile> createState() => _ClientProfileState();
}

class _ClientProfileState extends State<ClientProfile>
    with SingleTickerProviderStateMixin {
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

  // Animation controller for floating shapes
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    loadUser();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 30),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    _firstName.dispose();
    _middleName.dispose();
    _lastName.dispose();
    _mobile.dispose();
    _sitio.dispose();
    _barangay.dispose();
    _municipality.dispose();
    _province.dispose();
    _age.dispose();
    _gender.dispose();
    super.dispose();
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
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile data loaded')),
        );
      }
    }
  }

  void _save() async {
    if (user == null) return;
    user!.settings['firstName'] = _firstName.text.trim();
    user!.settings['middleName'] = _middleName.text.trim();
    user!.settings['lastName'] = _lastName.text.trim();
    user!.settings['sitio'] = _sitio.text.trim();
    user!.settings['barangay'] = _barangay.text.trim();
    user!.settings['municipality'] = _municipality.text.trim();
    user!.settings['province'] = _province.text.trim();

    user!
      ..displayName = [
        _firstName.text.trim(),
        _middleName.text.trim(),
        _lastName.text.trim()
      ].where((e) => e.isNotEmpty).join(' ')
      ..mobile = _mobile.text.trim()
      ..address = [
        _sitio.text.trim(),
        _barangay.text.trim(),
        _municipality.text.trim(),
        _province.text.trim()
      ].where((e) => e.isNotEmpty).join(', ')
      ..age = _age.text.trim()
      ..gender = _gender.text.trim();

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
      'Address': [
        _sitio.text.trim(),
        _barangay.text.trim(),
        _municipality.text.trim(),
        _province.text.trim()
      ].where((e) => e.isNotEmpty).join(', '),
    };

    bool isUpdated = await _profileRepository.updateProfile(user!.id, data);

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
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 900;

    return Scaffold(
      // Mobile: Drawer
      drawer: !isDesktop ? const Drawer(child: ClientSidePanel()) : null,

      // Mobile: AppBar
      appBar: !isDesktop
          ? AppBar(
              title: const Text('Profile'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => loadUser(),
                ),
                IconButton(
                  icon: const Icon(Icons.save),
                  onPressed: _save,
                ),
              ],
            )
          : null,

      body: Row(
        children: [
          // Desktop: Fixed Sidebar
          if (isDesktop) const SizedBox(width: 280, child: ClientSidePanel()),

          Expanded(
            child: Stack(
              children: [
                // Animated Gradient Background
                AnimatedContainer(
                  duration: const Duration(seconds: 15),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFE3F2FD), Color(0xFFF8F9FA)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),

                // Floating Abstract Shapes
                Positioned(
                  top: 50,
                  left: 40,
                  child: _floatingCircle(120, Colors.blue.withOpacity(0.1)),
                ),
                Positioned(
                  top: 200,
                  right: 60,
                  child:
                      _floatingCircle(180, Colors.purple.withOpacity(0.08)),
                ),
                Positioned(
                  bottom: 120,
                  left: 90,
                  child: _floatingCircle(140, Colors.cyan.withOpacity(0.08)),
                ),

                // Main Content
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        vertical: 32, horizontal: 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 700),
                      child: Card(
                        elevation: 16,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        shadowColor: Colors.blueAccent.withOpacity(0.3),
                        child: Padding(
                          padding: const EdgeInsets.all(36),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Profile Header
                              _buildProfileHeader(),
                              const SizedBox(height: 36),

                              // Personal Information Section
                              _buildSectionCard(
                                'Personal Information',
                                Icons.person_outline,
                                [
                                  _buildResponsiveRow(
                                    isDesktop: isDesktop,
                                    children: [
                                      TextFormField(
                                        controller: _firstName,
                                        decoration: _buildInputDecoration(
                                            'First Name', Icons.person),
                                      ),
                                      TextFormField(
                                        controller: _middleName,
                                        decoration: _buildInputDecoration(
                                            'Middle Name', Icons.person),
                                      ),
                                      TextFormField(
                                        controller: _lastName,
                                        decoration: _buildInputDecoration(
                                            'Last Name', Icons.person),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  _buildResponsiveRow(
                                    isDesktop: isDesktop,
                                    children: [
                                      TextFormField(
                                        controller: _mobile,
                                        keyboardType: TextInputType.phone,
                                        decoration: _buildInputDecoration(
                                            'Mobile Number', Icons.phone),
                                      ),
                                      TextFormField(
                                        controller: _age,
                                        keyboardType: TextInputType.number,
                                        decoration: _buildInputDecoration(
                                            'Age', Icons.cake),
                                      ),
                                      TextFormField(
                                        controller: _gender,
                                        decoration: _buildInputDecoration(
                                            'Gender', Icons.wc),
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              const SizedBox(height: 28),

                              // Address Information Section
                              _buildSectionCard(
                                'Address Information',
                                Icons.location_on_outlined,
                                [
                                  _buildResponsiveRow(
                                    isDesktop: isDesktop,
                                    children: [
                                      TextFormField(
                                        controller: _sitio,
                                        decoration: _buildInputDecoration(
                                            'Sitio', Icons.home),
                                      ),
                                      TextFormField(
                                        controller: _barangay,
                                        decoration: _buildInputDecoration(
                                            'Barangay', Icons.location_city),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  _buildResponsiveRow(
                                    isDesktop: isDesktop,
                                    children: [
                                      TextFormField(
                                        controller: _municipality,
                                        decoration: _buildInputDecoration(
                                            'Municipality',
                                            Icons.account_balance),
                                      ),
                                      TextFormField(
                                        controller: _province,
                                        decoration: _buildInputDecoration(
                                            'Province', Icons.map),
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              const SizedBox(height: 36),

                              // Action Buttons (Desktop Only)
                              if (isDesktop)
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => loadUser(),
                                        icon: const Icon(Icons.refresh),
                                        label: const Text('Refresh'),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 16),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                          side: const BorderSide(
                                              color: Color(0xFF1565C0)),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      flex: 2,
                                      child: ElevatedButton.icon(
                                        onPressed: _save,
                                        icon: const Icon(Icons.save,
                                            color: Colors.white),
                                        label: const Text('Save Profile',
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 16)),
                                        style: ElevatedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 16),
                                          backgroundColor:
                                              const Color(0xFF1565C0),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Widgets ---

  Widget _buildProfileHeader() {
    return Center(
      child: Column(
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.blueAccent.withOpacity(0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(Icons.person, size: 60, color: Colors.white),
          ),
          const SizedBox(height: 20),
          const Text(
            'Client Profile',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1565C0),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            user?.email ?? 'Loading...',
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // A helper widget to switch between Row (Desktop) and Column (Mobile) for forms
  Widget _buildResponsiveRow(
      {required bool isDesktop, required List<Widget> children}) {
    if (isDesktop) {
      // Desktop: Row with evenly spaced children
      List<Widget> rowChildren = [];
      for (int i = 0; i < children.length; i++) {
        rowChildren.add(Expanded(child: children[i]));
        if (i < children.length - 1) {
          rowChildren.add(const SizedBox(width: 16));
        }
      }
      return Row(children: rowChildren);
    } else {
      // Mobile: Column with vertical spacing
      List<Widget> colChildren = [];
      for (int i = 0; i < children.length; i++) {
        colChildren.add(children[i]);
        if (i < children.length - 1) {
          colChildren.add(const SizedBox(height: 16));
        }
      }
      return Column(children: colChildren);
    }
  }

  Widget _floatingCircle(double size, Color color) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (_, __) {
        return Transform.translate(
          offset: Offset(
            0,
            20 * (1 - _animationController.value * 2), // float up and down
          ),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        );
      },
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
                child: Icon(
                  icon,
                  color: const Color(0xFF1565C0),
                  size: 20,
                ),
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
        borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2),
      ),
      filled: true,
      fillColor: Colors.grey.shade50,
    );
  }
}