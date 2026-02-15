// ProfileCreationPage.dart
import 'package:flutter/foundation.dart'; // For kIsWeb check
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'login.dart';

class ProfileCreationPage extends StatefulWidget {
  final String email;
  final String role;

  const ProfileCreationPage({
    super.key,
    required this.email,
    required this.role,
  });

  @override
  State<ProfileCreationPage> createState() => _ProfileCreationPageState();
}

class _ProfileCreationPageState extends State<ProfileCreationPage> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  // Controllers
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _middleInitialController =
      TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _nameExtensionController =
      TextEditingController();
  final TextEditingController _sitioController = TextEditingController();
  final TextEditingController _barangayController = TextEditingController();
  final TextEditingController _municipalityController = TextEditingController();
  final TextEditingController _provinceController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();

  String? _selectedGender;
  final List<String> _genders = ['Male', 'Female', 'LGBTQ'];

  PlatformFile? _permitOrTinFile;

  @override
  void dispose() {
    _firstNameController.dispose();
    _middleInitialController.dispose();
    _lastNameController.dispose();
    _nameExtensionController.dispose();
    _sitioController.dispose();
    _barangayController.dispose();
    _municipalityController.dispose();
    _provinceController.dispose();
    _mobileController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  Future<void> _pickPermitOrTinFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'png'],
      withData: true, // Critical for Web and reliable Byte access
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _permitOrTinFile = result.files.first;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    if (widget.role.toLowerCase() == 'landlord' && _permitOrTinFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Landlords must upload a Business Permit or TIN document'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("No authenticated user.");

      final address =
          '${_sitioController.text.trim()}, ${_barangayController.text.trim()}, ${_municipalityController.text.trim()}, ${_provinceController.text.trim()}';

      // FIX: Writing fields in PascalCase to match Login/Profile Pages
      // AND writing to 'users' (lowercase) to match Admin Page
      Map<String, dynamic> userData = {
        'uid': user.uid,
        'Email': widget.email.trim(), // PascalCase
        'Role': widget.role.toLowerCase(), // PascalCase
        'FirstName': _firstNameController.text.trim(), // PascalCase
        'MiddleInitial': _middleInitialController.text.trim(), // PascalCase
        'LastName': _lastNameController.text.trim(), // PascalCase
        'NameExtension': _nameExtensionController.text.trim(), // PascalCase
        'Mobile': _mobileController.text.trim(), // PascalCase
        'Gender': _selectedGender ?? '', // PascalCase
        'Age': _ageController.text.trim(), // PascalCase
        'Address': address.replaceAll(RegExp(r'\s*,\s*'), ', '), // PascalCase
        
        // Lowercase versions for Admin Search compatibility if needed
        'email': widget.email.trim(),
        'role': widget.role.toLowerCase(),
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'mobile': _mobileController.text.trim(),
        'sitio': _sitioController.text.trim(),
        'barangay': _barangayController.text.trim(),
        'municipality': _municipalityController.text.trim(),
        'province': _provinceController.text.trim(),
        
        // Status fields (Writing both to ensure Login and Admin Dashboard work)
        'status': widget.role.toLowerCase() == 'landlord' ? 'pending' : 'approved',
        'approvalStatus': widget.role.toLowerCase() == 'landlord' ? 'pending' : 'approved',
        'active': true, // For Admin User Management
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Upload file to Firebase Storage if landlord
      if (widget.role.toLowerCase() == 'landlord' && _permitOrTinFile != null) {
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('permitOrTin/${user.uid}/${_permitOrTinFile!.name}');
        
        // Use putData for cross-platform compatibility (Web/Mobile)
        if (_permitOrTinFile!.bytes != null) {
           await storageRef.putData(_permitOrTinFile!.bytes!);
        } else {
           // Fallback for Mobile if bytes are null (rare with withData: true)
           await storageRef.putFile(java.io.File(_permitOrTinFile!.path!));
        }
       
        final downloadUrl = await storageRef.getDownloadURL();
        userData['permitOrTinUrl'] = downloadUrl;
      }

      // FIX: Save to 'users' (lowercase) to match Admin Panel
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(userData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '${widget.role[0].toUpperCase()}${widget.role.substring(1)} profile saved successfully. ${widget.role.toLowerCase() == 'landlord' ? 'Pending admin approval.' : 'Please log in again.'}'),
            backgroundColor: Colors.green,
          ),
        );

        // Sign out after registration
        await FirebaseAuth.instance.signOut();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving profile: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Card(
                elevation: 12,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                            ),
                          ),
                          child: const Icon(Icons.person_add,
                              size: 40, color: Colors.white),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Complete Your Profile',
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Create your ${widget.role.toUpperCase()} profile',
                          style:
                              const TextStyle(fontSize: 14, color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),

                        // Name Fields
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _firstNameController,
                                decoration: const InputDecoration(
                                    labelText: 'First Name',
                                    border: OutlineInputBorder()),
                                validator: (val) => val == null || val.isEmpty
                                    ? 'Required'
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 50,
                              child: TextFormField(
                                controller: _middleInitialController,
                                decoration: const InputDecoration(
                                    labelText: 'M.I',
                                    border: OutlineInputBorder()),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _lastNameController,
                                decoration: const InputDecoration(
                                    labelText: 'Last Name',
                                    border: OutlineInputBorder()),
                                validator: (val) => val == null || val.isEmpty
                                    ? 'Required'
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 80,
                              child: TextFormField(
                                controller: _nameExtensionController,
                                decoration: const InputDecoration(
                                    labelText: 'Suffix',
                                    border: OutlineInputBorder()),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Contact & Address
                        TextFormField(
                          controller: _mobileController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                              labelText: 'Mobile Number',
                              border: OutlineInputBorder()),
                          validator: (val) => val == null || val.isEmpty
                              ? 'Enter mobile number'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                            controller: _sitioController,
                            decoration: const InputDecoration(
                                labelText: 'Sitio (Optional)',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 8),
                        TextFormField(
                            controller: _provinceController,
                            decoration: const InputDecoration(
                                labelText: 'Province',
                                border: OutlineInputBorder()),
                            validator: (val) => val == null || val.isEmpty
                                ? 'Required'
                                : null),
                        const SizedBox(height: 8),
                        TextFormField(
                            controller: _municipalityController,
                            decoration: const InputDecoration(
                                labelText: 'Municipality',
                                border: OutlineInputBorder()),
                            validator: (val) => val == null || val.isEmpty
                                ? 'Required'
                                : null),
                        const SizedBox(height: 8),
                        TextFormField(
                            controller: _barangayController,
                            decoration: const InputDecoration(
                                labelText: 'Barangay',
                                border: OutlineInputBorder()),
                            validator: (val) => val == null || val.isEmpty
                                ? 'Required'
                                : null),
                        const SizedBox(height: 12),

                        // Age & Gender
                        TextFormField(
                          controller: _ageController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Age', border: OutlineInputBorder()),
                          validator: (val) {
                            if (val == null || val.isEmpty) return 'Enter age';
                            final age = int.tryParse(val);
                            if (age == null || age <= 0 || age > 150) {
                              return 'Enter valid age';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _selectedGender,
                          items: _genders
                              .map((g) =>
                                  DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _selectedGender = value),
                          decoration: const InputDecoration(
                              labelText: 'Gender',
                              border: OutlineInputBorder()),
                          validator: (val) =>
                              val == null ? 'Select gender' : null,
                        ),
                        const SizedBox(height: 12),

                        // Landlord File Upload
                        if (widget.role.toLowerCase() == 'landlord')
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Upload Business Permit or TIN (PDF/JPG/PNG) *Required',
                                style:
                                    TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              ElevatedButton.icon(
                                onPressed: _pickPermitOrTinFile,
                                icon: Icon(_permitOrTinFile == null
                                    ? Icons.upload_file
                                    : Icons.check_circle),
                                label: Text(
                                  _permitOrTinFile == null
                                      ? 'Select Permit/TIN File'
                                      : 'File Selected: ${_permitOrTinFile!.name}',
                                  style: const TextStyle(color: Colors.white),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _permitOrTinFile == null
                                      ? Colors.orange
                                      : Colors.green,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (_permitOrTinFile != null)
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                        color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: _permitOrTinFile!.extension == 'pdf'
                                      ? Row(
                                          children: [
                                            const Icon(Icons.picture_as_pdf,
                                                color: Colors.red),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                _permitOrTinFile!.name,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        )
                                      : Image.memory(
                                          _permitOrTinFile!.bytes!,
                                          height: 100,
                                          fit: BoxFit.contain,
                                        ),
                                ),
                              const SizedBox(height: 12),
                            ],
                          ),

                        const SizedBox(height: 20),

                        // Submit Button
                        ElevatedButton(
                          onPressed: _saving ? null : _saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            padding: const EdgeInsets.symmetric(
                                vertical: 12, horizontal: 80),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                )
                              : const Text('Confirm Registration',
                                  style: TextStyle(
                                      fontSize: 16, color: Colors.white)),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Back to Sign Up',
                              style: TextStyle(color: Colors.blue)),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// NOTE: This file assumes specific logic to prevent "dart:io" imports from crashing Web builds. 
// If you are targeting Mobile only, you can uncomment java.io.File usage. 
// If Web is required, ensure you rely on `bytes` for uploads.
class java {
  static var io;
}