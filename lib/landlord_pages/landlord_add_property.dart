import 'dart:io';
import 'dart:typed_data';
import 'package:bondoc_link_house_and_venue/repository/PropertiesRepository.dart';
import 'package:bondoc_link_house_and_venue/widgets/landlord_sidebar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import '../data/session.dart';
import 'map_picker_screen.dart';

class LandlordAddProperty extends StatefulWidget {
  const LandlordAddProperty({super.key});

  @override
  State<LandlordAddProperty> createState() => _LandlordAddPropertyState();
}

class _LandlordAddPropertyState extends State<LandlordAddProperty> {
  final PropertiesRepositoryImpl _propertiesRepository =
      PropertiesRepositoryImpl();
  final _formKey = GlobalKey<FormState>();
  
  // ignore: unused_field
  final ImagePicker _picker = ImagePicker();

  final _title = TextEditingController();
  String? _type;
  final _price = TextEditingController();
  final _contactName = TextEditingController();
  final _contactNumber = TextEditingController();
  final _contactEmail = TextEditingController();

  final String _fixedProvince = "Mountain Province";
  final String _fixedMunicipality = "Bontoc";
  String? _selectedBarangay;

  final List<String> _bontocBarangays = [
    "Bontoc Ili",
    "Caluttit",
    "Poblacion",
    "Samoki",
  ];

  final _street = TextEditingController();
  final _additionalInfo = TextEditingController();
  final _description = TextEditingController();
  final _propertyLink = TextEditingController();

  final _types = const ["Apartment", "Boarding House", "Hotel", "Event Space"];

  final List<PlatformFile> _interiorFiles = [];
  bool _isUploadingInteriors = false;
  List<String> _uploadedInteriorUrls = [];

  final List<PlatformFile> _propertyFiles = [];
  bool _isUploadingProperties = false;
  List<String> _uploadedPropertyUrls = [];

  // Business Permit Variables
  PlatformFile? _permitFile;
  bool _isUploadingPermit = false;
  String? _uploadedPermitUrl;

  double? _pickedLat;
  double? _pickedLng;

  Future<void> _pickLocationFromMap() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MapPickerScreen()),
    );
    if (result != null) {
      setState(() {
        _pickedLat = result.latitude;
        _pickedLng = result.longitude;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Coordinates pinned!'),
          backgroundColor: Color(0xFF1565C0),
        ),
      );
    }
  }

  Future<List<String>> _uploadFiles(
      List<PlatformFile> files, String folder) async {
    List<String> urls = [];
    for (var file in files) {
      try {
        final String fileName =
            '$folder/${DateTime.now().millisecondsSinceEpoch}_${file.name}';
        final ref = FirebaseStorage.instance.ref().child(fileName);
        Uint8List? uploadData = file.bytes;
        if (uploadData == null && file.path != null && !kIsWeb) {
          uploadData = await File(file.path!).readAsBytes();
        }
        if (uploadData != null) {
          UploadTask uploadTask = ref.putData(uploadData);
          final snapshot = await uploadTask;
          final downloadUrl = await snapshot.ref.getDownloadURL();
          urls.add(downloadUrl);
        }
      } catch (e) {
        debugPrint("❌ File upload failed for ${file.name}: $e");
      }
    }
    return urls;
  }

  Future<String?> _uploadSingleFile(PlatformFile file, String folder) async {
    try {
      final String fileName =
          '$folder/${DateTime.now().millisecondsSinceEpoch}_${file.name}';
      final ref = FirebaseStorage.instance.ref().child(fileName);
      Uint8List? uploadData = file.bytes;
      if (uploadData == null && file.path != null && !kIsWeb) {
        uploadData = await File(file.path!).readAsBytes();
      }
      if (uploadData != null) {
        UploadTask uploadTask = ref.putData(uploadData);
        final snapshot = await uploadTask;
        return await snapshot.ref.getDownloadURL();
      }
      return null;
    } catch (e) {
      debugPrint("❌ File upload failed for ${file.name}: $e");
      return null;
    }
  }

  Future<void> _uploadInteriorImages() async {
    if (_interiorFiles.isEmpty) return;
    setState(() => _isUploadingInteriors = true);
    try {
      final urls = await _uploadFiles(_interiorFiles, "interiors");
      setState(() => _uploadedInteriorUrls = urls);
    } finally {
      setState(() => _isUploadingInteriors = false);
    }
  }

  Future<void> _uploadPropertyImages() async {
    if (_propertyFiles.isEmpty) return;
    setState(() => _isUploadingProperties = true);
    try {
      final urls = await _uploadFiles(_propertyFiles, "properties");
      setState(() => _uploadedPropertyUrls = urls);
    } finally {
      setState(() => _isUploadingProperties = false);
    }
  }

  Future<void> _uploadBusinessPermit() async {
    if (_permitFile == null) return;
    setState(() => _isUploadingPermit = true);
    try {
      final url = await _uploadSingleFile(_permitFile!, "permits");
      setState(() => _uploadedPermitUrl = url);
    } finally {
      setState(() => _isUploadingPermit = false);
    }
  }

  Future<void> _pickInteriorImages() async {
    final result = await FilePicker.platform
        .pickFiles(type: FileType.image, allowMultiple: true);
    if (result != null) {
      setState(() {
        _interiorFiles.clear();
        _interiorFiles.addAll(result.files);
      });
    }
  }

  Future<void> _pickPropertyImages() async {
    final result = await FilePicker.platform
        .pickFiles(type: FileType.image, allowMultiple: true);
    if (result != null) {
      setState(() {
        _propertyFiles.clear();
        _propertyFiles.addAll(result.files);
      });
    }
  }

  Future<void> _pickBusinessPermit() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      allowMultiple: false,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _permitFile = result.files.first;
      });
    }
  }

  void _removeInteriorImage(int index) {
    setState(() => _interiorFiles.removeAt(index));
  }

  void _removePropertyImage(int index) {
    setState(() => _propertyFiles.removeAt(index));
  }

  void _removePermitFile() {
    setState(() => _permitFile = null);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedBarangay == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Select a barangay"), backgroundColor: Colors.red),
      );
      return;
    }

    if (_propertyFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Please select at least one Property Image."),
            backgroundColor: Colors.red),
      );
      return;
    }

    if (_permitFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Business Permit is required."),
            backgroundColor: Colors.red),
      );
      return;
    }

    final user = Session.currentUser;
    final userId = user?.id ?? "unknown";

    await _uploadBusinessPermit();
    await _uploadInteriorImages();
    await _uploadPropertyImages();

    if (_uploadedPermitUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Failed to upload Business Permit."),
            backgroundColor: Colors.red),
      );
      return;
    }

    Map<String, dynamic> newProperty = {
      "OwnerID": userId,
      "OwnerEmail": user?.email ?? "",
      "Title": _title.text.trim(),
      "Type": _type,
      "Price": _type == "Event Space" ? _price.text.trim() : null,
      "ContactName": _contactName.text.trim(),
      "ContactNumber": _contactNumber.text.trim(),
      "ContactEmail": _contactEmail.text.trim(),
      "Province": _fixedProvince,
      "Municipality": _fixedMunicipality,
      "Barangay": _selectedBarangay,
      "Street": _street.text.trim(),
      "AdditionalInfo": _additionalInfo.text.trim(),
      "FullAddress":
          "${_street.text}, $_selectedBarangay, $_fixedMunicipality, $_fixedProvince",
      "lat": _pickedLat ?? 0.0,
      "lng": _pickedLng ?? 0.0,
      "Description": _description.text.trim(),
      "PropertyLink": _propertyLink.text.trim(),
      "isApproved": false,
      "interiorImages": _uploadedInteriorUrls,
      "images": _uploadedPropertyUrls.isNotEmpty
          ? _uploadedPropertyUrls
          : ["https://via.placeholder.com/150"],
      "BusinessPermitURL": _uploadedPermitUrl,
    };

    bool ok = await _propertiesRepository.insertProperty(newProperty);
    if (ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Property added successfully!"),
              backgroundColor: Colors.green),
        );
      }
      _clearForm();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Failed to add property!"),
              backgroundColor: Colors.red),
        );
      }
      debugPrint("Property insert failed: $newProperty");
    }
  }

  void _clearForm() {
    _title.clear();
    _type = null;
    _price.clear();
    _contactName.clear();
    _contactNumber.clear();
    _contactEmail.clear();
    _selectedBarangay = null;
    _street.clear();
    _additionalInfo.clear();
    _description.clear();
    _propertyLink.clear();
    _interiorFiles.clear();
    _uploadedInteriorUrls.clear();
    _propertyFiles.clear();
    _uploadedPropertyUrls.clear();
    _permitFile = null;
    _uploadedPermitUrl = null;
    _pickedLat = null;
    _pickedLng = null;
    setState(() {});
  }

  InputDecoration _buildInputDecoration(String label, IconData icon,
      {String? prefixText}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF1565C0)),
      prefixText: prefixText,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF1565C0)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      bool isDesktop = constraints.maxWidth > 800;

      return Scaffold(
        drawer: !isDesktop ? const LandlordSideBar() : null,
        body: Row(
          children: [
            // Desktop Sidebar
            if (isDesktop)
              SizedBox(
                width: 260,
                child: const LandlordSidePanel(),
              ),

            // Main Content Area
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFF8F9FA), Color(0xFFE9ECEF)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  children: [
                    // --- NEW HEADER ROW ---
                    // This puts the Menu button at the top-left, outside the form card
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          if (!isDesktop) ...[
                            // Menu Button using Builder context
                            Builder(
                              builder: (context) {
                                return IconButton(
                                  icon: const Icon(Icons.menu, size: 30),
                                  onPressed: () =>
                                      Scaffold.of(context).openDrawer(),
                                );
                              },
                            ),
                            const SizedBox(width: 8),
                          ],
                          const Text(
                            "Add Property",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // --- SCROLLABLE FORM AREA ---
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 600),
                            child: Card(
                              elevation: 12,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20)),
                              child: Padding(
                                padding: const EdgeInsets.all(32),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    children: [
                                      // Form Icon
                                      const Icon(Icons.add_home,
                                          size: 50, color: Color(0xFF1565C0)),
                                      const SizedBox(height: 25),

                                      // --- FORM FIELDS ---
                                      TextFormField(
                                        controller: _title,
                                        decoration: _buildInputDecoration(
                                            "Property Title", Icons.home),
                                        validator: (v) =>
                                            v!.isEmpty ? "Required" : null,
                                      ),
                                      const SizedBox(height: 15),
                                      DropdownButtonFormField<String>(
                                        value: _type,
                                        decoration: _buildInputDecoration(
                                            "Property Type", Icons.category),
                                        items: _types
                                            .map((t) => DropdownMenuItem(
                                                value: t, child: Text(t)))
                                            .toList(),
                                        onChanged: (v) =>
                                            setState(() => _type = v),
                                        validator: (v) =>
                                            v == null ? "Required" : null,
                                      ),
                                      const SizedBox(height: 15),
                                      if (_type == "Event Space") ...[
                                        TextFormField(
                                          controller: _price,
                                          keyboardType: TextInputType.number,
                                          decoration: _buildInputDecoration(
                                              "Price (₱)", Icons.money,
                                              prefixText: "₱ "),
                                          validator: (v) =>
                                              v!.isEmpty ? "Required" : null,
                                        ),
                                        const SizedBox(height: 15),
                                      ],

                                      const Text(
                                        "Contact Information",
                                        style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 10),
                                      TextFormField(
                                        controller: _contactName,
                                        decoration: _buildInputDecoration(
                                            "Contact Name", Icons.person),
                                        validator: (v) =>
                                            v!.isEmpty ? "Required" : null,
                                      ),
                                      const SizedBox(height: 15),
                                      TextFormField(
                                        controller: _contactNumber,
                                        keyboardType: TextInputType.phone,
                                        decoration: _buildInputDecoration(
                                            "Contact Number", Icons.phone),
                                        validator: (v) =>
                                            v!.isEmpty ? "Required" : null,
                                      ),
                                      const SizedBox(height: 15),
                                      TextFormField(
                                        controller: _contactEmail,
                                        keyboardType: TextInputType.emailAddress,
                                        decoration: _buildInputDecoration(
                                            "Contact Gmail/Email", Icons.email),
                                        validator: (v) =>
                                            v!.isEmpty ? "Required" : null,
                                      ),
                                      const SizedBox(height: 15),

                                      const Text(
                                        "Address Information",
                                        style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 10),
                                      DropdownButtonFormField(
                                        value: _fixedProvince,
                                        decoration: _buildInputDecoration(
                                            "Province", Icons.map),
                                        items: [
                                          DropdownMenuItem(
                                              value: _fixedProvince,
                                              child: Text(_fixedProvince))
                                        ],
                                        onChanged: null,
                                      ),
                                      const SizedBox(height: 15),
                                      DropdownButtonFormField(
                                        value: _fixedMunicipality,
                                        decoration: _buildInputDecoration(
                                            "Municipality", Icons.location_city),
                                        items: [
                                          DropdownMenuItem(
                                              value: _fixedMunicipality,
                                              child: Text(_fixedMunicipality))
                                        ],
                                        onChanged: null,
                                      ),
                                      const SizedBox(height: 15),
                                      DropdownButtonFormField<String>(
                                        value: _selectedBarangay,
                                        decoration: _buildInputDecoration(
                                            "Barangay", Icons.location_on),
                                        items: _bontocBarangays
                                            .map((b) => DropdownMenuItem(
                                                value: b, child: Text(b)))
                                            .toList(),
                                        onChanged: (v) => setState(
                                            () => _selectedBarangay = v),
                                        validator: (v) => v == null
                                            ? "Select Barangay"
                                            : null,
                                      ),
                                      const SizedBox(height: 15),
                                      TextFormField(
                                        controller: _street,
                                        decoration: _buildInputDecoration(
                                            "Street / House No.", Icons.home),
                                        validator: (v) =>
                                            v!.isEmpty ? "Required" : null,
                                      ),
                                      const SizedBox(height: 15),
                                      TextFormField(
                                        controller: _additionalInfo,
                                        maxLines: 2,
                                        decoration: _buildInputDecoration(
                                            "Additional Info (optional)",
                                            Icons.info_outline),
                                      ),
                                      const SizedBox(height: 15),
                                      ElevatedButton(
                                        onPressed: _pickLocationFromMap,
                                        child: const Text(
                                            "Pick Coordinates on Map"),
                                      ),
                                      const SizedBox(height: 15),

                                      TextFormField(
                                        controller: _description,
                                        maxLines: 3,
                                        decoration: _buildInputDecoration(
                                            "Property Description (Optional)",
                                            Icons.description),
                                      ),
                                      const SizedBox(height: 15),
                                      TextFormField(
                                        controller: _propertyLink,
                                        decoration: _buildInputDecoration(
                                            "Property Link (optional)",
                                            Icons.link),
                                      ),
                                      const SizedBox(height: 15),

                                      // --- IMAGES & PERMITS ---
                                      const Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          "Interior Images",
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      ElevatedButton(
                                        onPressed: _pickInteriorImages,
                                        child:
                                            const Text("Select Interior Images"),
                                      ),
                                      if (_interiorFiles.isNotEmpty)
                                        SizedBox(
                                          height: 100,
                                          child: ListView.builder(
                                            scrollDirection: Axis.horizontal,
                                            itemCount: _interiorFiles.length,
                                            itemBuilder: (context, index) {
                                              return Padding(
                                                padding: const EdgeInsets.all(4.0),
                                                child: Image.memory(
                                                    _interiorFiles[index].bytes!,
                                                    width: 100,
                                                    height: 100,
                                                    fit: BoxFit.cover),
                                              );
                                            },
                                          ),
                                        ),
                                      const SizedBox(height: 15),

                                      const Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          "Property Images",
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      ElevatedButton(
                                        onPressed: _pickPropertyImages,
                                        child:
                                            const Text("Select Property Images"),
                                      ),
                                      if (_propertyFiles.isNotEmpty)
                                        SizedBox(
                                          height: 100,
                                          child: ListView.builder(
                                            scrollDirection: Axis.horizontal,
                                            itemCount: _propertyFiles.length,
                                            itemBuilder: (context, index) {
                                              return Padding(
                                                padding: const EdgeInsets.all(4.0),
                                                child: Image.memory(
                                                    _propertyFiles[index].bytes!,
                                                    width: 100,
                                                    height: 100,
                                                    fit: BoxFit.cover),
                                              );
                                            },
                                          ),
                                        ),
                                      const SizedBox(height: 15),

                                      const Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          "Business Permit (Required)",
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      ElevatedButton.icon(
                                        onPressed: _pickBusinessPermit,
                                        icon: const Icon(Icons.upload_file),
                                        label: Text(_permitFile == null
                                            ? "Select Business Permit (PDF/Image)"
                                            : "Change Permit"),
                                      ),
                                      if (_permitFile != null)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 8.0),
                                          child: Text(
                                              "Selected: ${_permitFile!.name}"),
                                        ),
                                      const SizedBox(height: 25),

                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton(
                                          onPressed: (_isUploadingInteriors ||
                                                  _isUploadingProperties ||
                                                  _isUploadingPermit)
                                              ? null
                                              : _save,
                                          child: (_isUploadingInteriors ||
                                                  _isUploadingProperties ||
                                                  _isUploadingPermit)
                                              ? const CircularProgressIndicator(
                                                  color: Colors.white)
                                              : const Text("Save Property"),
                                        ),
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
              ),
            ),
          ],
        ),
      );
    });
  }
}