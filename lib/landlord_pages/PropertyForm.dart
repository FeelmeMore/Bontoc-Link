import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import '../data/Property.dart'; // Assume this exists
import '../data/session.dart'; // Assume this exists
import '../repository/PropertiesRepository.dart'; // Assume this exists
import '../repository/ReservationRepository.dart'; // Assume this exists
import '../widgets/CustomText.dart'; // Assume this exists
import 'map_picker_screen.dart'; // Assume this exists

class PropertyForm extends StatefulWidget {
  final Property? property;
  final Function(Property property) onSave;
  const PropertyForm({Key? key, this.property, required this.onSave})
      : super(key: key);
  @override
  State<PropertyForm> createState() => _PropertyFormState();
}

class _PropertyFormState extends State<PropertyForm> {
  // Assuming these implementations are available
  final PropertiesRepositoryImpl _propertiesRepository = PropertiesRepositoryImpl(); 
  final ReservationRepositoryImpl _reservationRepository = ReservationRepositoryImpl();
  
  final _formKey = GlobalKey<FormState>();
  bool _isEditing = false;
  bool _isTypeLocked = false; 
  
  // This lock is set if the property has ANY Approved or Pending reservation.
  bool _isEditingLockedByReservation = false; 
  
  final TextEditingController _title = TextEditingController();
  String? _type;
  final TextEditingController _price = TextEditingController();
  final String _fixedProvince = "Mountain Province";
  final String _fixedMunicipality = "Bontoc";
  String? _selectedBarangay;
  final List<String> _bontocBarangays = ["Bontoc Ili", "Caluttit", "Poblacion", "Samoki"];
  final TextEditingController _street = TextEditingController();
  final TextEditingController _additionalInfo = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _propertyLink = TextEditingController();
  final List<Map<String, dynamic>> _rooms = [];
  final List<PlatformFile> _interiorFiles = [];
  bool _isUploadingInteriors = false;
  List<String> _uploadedInteriorUrls = [];
  final List<PlatformFile> _businessPermitFiles = [];
  String? _uploadedBusinessPermitUrl;
  bool _isUploadingBusinessPermit = false;
  final List<PlatformFile> _propertyFiles = [];
  bool _isUploadingProperties = false;
  List<String> _uploadedPropertyUrls = [];
  final ImagePicker _picker = ImagePicker();
  double? _pickedLat;
  double? _pickedLng;
  final List<String> _types = ["Apartment", "Boarding House", "Hotel", "Event Space"];
  final TextEditingController _contactName = TextEditingController();
  final TextEditingController _contactNumber = TextEditingController();
  final TextEditingController _contactEmail = TextEditingController();
  
  bool get _isRoomBasedProperty => ['Hotel', 'Apartment', 'Boarding House'].contains(_type);
  bool get _isSingleUnitProperty => !_isRoomBasedProperty;
  
  @override
  void initState() {
    super.initState();
    if (widget.property != null) {
      _isEditing = true;
      final p = widget.property!;
      _type = p.type; 
      if (p.isApproved == true || p.isPendingApproval == true) {
        _isTypeLocked = true;
      }
      _checkReservationLock(p.id); 
      _title.text = p.title;
      _price.text = p.price;
      _street.text = p.street;
      _description.text = p.description;
      _propertyLink.text = p.propertiesLink ?? '';
      _selectedBarangay = p.barangay;
      _pickedLat = p.lat;
      _pickedLng = p.lng;
      _uploadedPropertyUrls = List<String>.from(p.images);
      _uploadedInteriorUrls = List<String>.from(p.interiorImages ?? []);
      if (_isRoomBasedProperty) {
        _rooms.addAll(p.rooms ?? []);
      }
      _contactName.text = p.contactName ?? '';
      _contactNumber.text = p.contactNumber ?? '';
      _contactEmail.text = p.contactEmail ?? '';
    }
  }

  // --- MODIFIED: Uses the single, comprehensive check for Approved OR Pending reservations ---
  Future<void> _checkReservationLock(String propertyId) async {
    // Check for Approved OR Pending reservations using the updated repository method
    final bool shouldApplyGlobalLock = await _reservationRepository.hasApprovedReservations(propertyId); 
    
    if (mounted) {
      setState(() {
        _isEditingLockedByReservation = shouldApplyGlobalLock;
      });
      
      if (shouldApplyGlobalLock) { 
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '⚠️ Editing locked: Property currently has an **approved or pending** reservation(s). '
              'Only adding new rooms is allowed.'
            ), 
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }
  // --------------------------------------------------------------------------------

  Future<void> _pickBusinessPermit() async {
    if (_isEditingLockedByReservation) return; 
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() => _businessPermitFiles.clear());
      setState(() => _businessPermitFiles.addAll(result.files));
    }
  }

  Future<void> _uploadBusinessPermit() async {
    if (_businessPermitFiles.isEmpty || _isEditingLockedByReservation) return;
    setState(() => _isUploadingBusinessPermit = true);
    try {
      final file = _businessPermitFiles.first;
      final ref = FirebaseStorage.instance.ref().child(
        'business_permits/${DateTime.now().millisecondsSinceEpoch}_${file.name}',
      );
      UploadTask uploadTask = kIsWeb
          ? ref.putData(file.bytes!)
          : ref.putFile(File(file.path!));
      final snapshot = await uploadTask;
      _uploadedBusinessPermitUrl = await snapshot.ref.getDownloadURL();
    } finally {
      setState(() => _isUploadingBusinessPermit = false);
    }
  }

  Future<void> _pickLocationFromMap() async {
    if (_isEditingLockedByReservation) return; 
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MapPickerScreen()),
    );
    if (result != null && result is Map<String, double>) {
      setState(() {
        _pickedLat = result['latitude'];
        _pickedLng = result['longitude'];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Coordinates pinned!'), backgroundColor: Color(0xFF1565C0)),
      );
    }
  }

  Future<void> _pickInteriorImages() async {
    if (_isEditingLockedByReservation) return; 
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
    );
    if (result != null) setState(() => _interiorFiles.addAll(result.files));
  }

  Future<void> _uploadInteriorImages() async {
    if (_interiorFiles.isEmpty || _isEditingLockedByReservation) return;
    setState(() => _isUploadingInteriors = true);
    List<String> urls = [];
    try {
      for (var file in _interiorFiles) {
        final ref = FirebaseStorage.instance.ref().child(
            'interiors/${DateTime.now().millisecondsSinceEpoch}_${file.name}');
        UploadTask uploadTask = kIsWeb ? ref.putData(file.bytes!) : ref.putFile(File(file.path!));
        final snapshot = await uploadTask;
        urls.add(await snapshot.ref.getDownloadURL());
      }
      setState(() => _uploadedInteriorUrls = urls);
    } finally {
      setState(() => _isUploadingInteriors = false);
    }
  }

  Future<void> _pickPropertyImages() async {
    if (_isEditingLockedByReservation) return; 
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
    );
    if (result != null) setState(() => _propertyFiles.addAll(result.files));
  }

  Future<void> _uploadPropertyImages() async {
    if (_propertyFiles.isEmpty || _isEditingLockedByReservation) return;

    setState(() => _isUploadingProperties = true);
    List<String> urls = [];
    try {
      for (var file in _propertyFiles) {
        final ref = FirebaseStorage.instance.ref().child(
            'properties/${DateTime.now().millisecondsSinceEpoch}_${file.name}');
        UploadTask uploadTask = kIsWeb ? ref.putData(file.bytes!) : ref.putFile(File(file.path!));
        final snapshot = await uploadTask;
        urls.add(await snapshot.ref.getDownloadURL());
      }
      setState(() => _uploadedPropertyUrls = urls);
    } finally {
      setState(() => _isUploadingProperties = false);
    }
  }

  void _addRoom() async {
    if (!_isRoomBasedProperty) return; 
    final roomNumberController = TextEditingController();
    final priceController = TextEditingController();
    final descriptionController = TextEditingController();
    final List<PlatformFile> roomImages = [];
    final List<String> uploadedRoomImages = []; 
    final formKey = GlobalKey<FormState>();
    bool addClicked = false; 

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          bool uploading = false;
          
          Future<void> pickRoomImages() async {
            final result = await FilePicker.platform.pickFiles(
              type: FileType.image,
              allowMultiple: true,
            );
            if (result != null) {
                roomImages.clear();
                uploadedRoomImages.clear(); 
              setStateDialog(() {
                roomImages.addAll(result.files);
              });
            }
          }

          Future<bool> uploadAndValidateImages() async {
            if (roomImages.isEmpty) {
                return true; 
            }
            setStateDialog(() => uploading = true);
            uploadedRoomImages.clear(); 
            try {
              for (var file in roomImages) {
                final ref = FirebaseStorage.instance.ref().child(
                  'room_images/${DateTime.now().millisecondsSinceEpoch}_${file.name}',
                );
                UploadTask uploadTask = kIsWeb
                    ? ref.putData(file.bytes!)
                    : ref.putFile(File(file.path!));
                final snapshot = await uploadTask;
                uploadedRoomImages.add(await snapshot.ref.getDownloadURL());
              }
                if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('✅ ${uploadedRoomImages.length} images uploaded successfully.'), 
                            backgroundColor: const Color(0xFF1565C0)
                        ),
                    );
                }
                return true; 
            } catch (e) {
                if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Room image upload failed: $e'), backgroundColor: Colors.red),
                    );
                }
                uploadedRoomImages.clear(); 
                return false; 
            } finally {
              setStateDialog(() => uploading = false);
            }
          }
          
          return AlertDialog(
            title: Text(_type == 'Hotel' ? "Add Hotel Room" : "Add Room"),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(children: [
                  TextFormField(
                    controller: roomNumberController,
                    decoration: _buildInputDecoration("Room Number", Icons.meeting_room),
                    validator: (v) => v!.isEmpty ? "Required" : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: priceController,
                    keyboardType: TextInputType.number,
                    decoration: _buildInputDecoration("Room Price (₱)", Icons.money),
                    validator: (v) => v!.isEmpty ? "Required" : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descriptionController,
                    maxLines: 3,
                    decoration: _buildInputDecoration("Description", Icons.text_snippet),
                    validator: (v) => v!.isEmpty ? "Required" : null,
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: pickRoomImages, 
                    icon: const Icon(Icons.image),
                    label: Text(roomImages.isEmpty ? "Select Room Images" : "${roomImages.length} Images Selected"),
                  ),
                  if (roomImages.isNotEmpty && uploadedRoomImages.isEmpty && addClicked && !uploading)
                    const Padding(
                      padding: EdgeInsets.only(top: 8.0),
                      child: Text("Please wait, uploading images...", style: TextStyle(color: Colors.orange)),
                    ),
                ]),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: uploading ? null : () async {
                    if (formKey.currentState!.validate()) {
                      setStateDialog(() => addClicked = true); 
                      final success = await uploadAndValidateImages(); 
                      if (success && mounted) {
                          Navigator.pop(context, true);
                      }
                    }
                },
                child: uploading 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text("Add"),
              ),
            ],
          );
        },
      ),
    );
    
    if (roomNumberController.text.isNotEmpty && mounted) {
      setState(() {
        _rooms.add({
          "roomNumber": roomNumberController.text.trim(),
          "price": priceController.text.trim(),
          "description": descriptionController.text.trim(),
          "imageUrls": uploadedRoomImages, 
          "isAvailable": true,
        });
      });
    }
  }

  // --- MODIFIED: Uses the single, comprehensive check for Approved OR Pending reservations for the room ---
  void _removeRoom(int index) async {
    if (widget.property != null && _isRoomBasedProperty) {
      final roomNumber = _rooms[index]["roomNumber"] as String;
      
      // Check for APPROVED OR PENDING reservations using the updated repository method
      final bool hasActiveReservation = await _reservationRepository.hasApprovedReservationsForRoom(
        widget.property!.id,
        roomNumber,
      );

      if (hasActiveReservation) { // Block deletion if Approved OR Pending
        if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('⛔️ Cannot delete room: It currently has an approved or pending reservation.'), 
                    backgroundColor: Colors.red,
                    duration: Duration(seconds: 4),
                ),
            );
        }
        return; 
      }
    } 
    setState(() => _rooms.removeAt(index));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Room successfully removed.'), backgroundColor: Color(0xFF1565C0)),
      );
    }
  }
  // --------------------------------------------------------------------------------

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBarangay == null) return;
    if (_type == null) return; 
    
    // Global lock check, which now includes pending reservations
    if (_isEditingLockedByReservation) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('⚠️ Cannot save: Property is locked due to an active (approved/pending) reservation.'), 
                backgroundColor: Colors.red,
            ),
        );
        return; 
    }
    
    final user = Session.currentUser;
    final userId = user?.id ?? "unknown";
    
    // Only upload if new files are selected
    if (_interiorFiles.isNotEmpty) await _uploadInteriorImages();
    if (_propertyFiles.isNotEmpty) await _uploadPropertyImages();
    
    final bool hasRooms = _isRoomBasedProperty;
    
    final newProperty = Property(
      id: widget.property?.id ?? '', 
      title: _title.text.trim(),
      type: _type!,
      price: !hasRooms ? _price.text.trim() : '',
      location: "${_street.text}, ${_selectedBarangay!}, $_fixedMunicipality, $_fixedProvince",
      description: _description.text.trim(),
      imageUrl: _uploadedPropertyUrls.isNotEmpty ? _uploadedPropertyUrls.first : (widget.property?.imageUrl ?? 'https://via.placeholder.com/150'), 
      images: _uploadedPropertyUrls.isNotEmpty ? _uploadedPropertyUrls : (widget.property?.images ?? ['https://via.placeholder.com/150']), 
      interiorImages: _uploadedInteriorUrls,
      birDocument: widget.property?.birDocument ?? '', 
      ownerEmail: user?.email ?? '',
      downloadUrl: widget.property?.downloadUrl ?? '', 
      propertiesLink: _propertyLink.text.trim(),
      fileType: widget.property?.fileType ?? '', 
      lat: _pickedLat ?? 0.0,
      lng: _pickedLng ?? 0.0,
      isApproved: widget.property?.isApproved ?? false,
      ownerId: userId,
      rooms: hasRooms ? _rooms : null,
      street: _street.text.trim(),
      barangay: _selectedBarangay!,
      municipality: _fixedMunicipality,
      province: _fixedProvince,
      contactName: _contactName.text.trim(),
      contactNumber: _contactNumber.text.trim(),
      contactEmail: _contactEmail.text.trim(),
    );
    widget.onSave(newProperty);
  }

  InputDecoration _buildInputDecoration(String label, IconData icon, {String? prefixText}) {
    final bool isTypeLock = _isTypeLocked && label.contains("Property Type");
    final bool isGlobalLock = _isEditingLockedByReservation;
    final bool isDisabled = isTypeLock || isGlobalLock;
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF1565C0)),
      prefixText: prefixText,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF1565C0)),
      ),
      fillColor: isDisabled ? Colors.grey.shade100 : null,
      filled: isDisabled,
    );
  }
  
  @override
  Widget build(BuildContext context) {
    final bool showPriceField = _isSingleUnitProperty; 
    final bool showRoomSection = _isRoomBasedProperty;
    final bool isFieldGloballyLocked = _isEditingLockedByReservation;
    final bool isTypeDropdownDisabled = _isTypeLocked || isFieldGloballyLocked;

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? "Edit Property" : "Add Property")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _title, 
                decoration: _buildInputDecoration("Property Title", Icons.home), 
                validator: (v) => v!.isEmpty ? "Required" : null,
                enabled: !isFieldGloballyLocked, 
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _type,
                decoration: _buildInputDecoration("Property Type", Icons.category).copyWith(
                  labelText: isTypeDropdownDisabled ? "Property Type (Locked)" : "Property Type",
                ),
                items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: isTypeDropdownDisabled ? null : (v) => setState(() => _type = v), 
                validator: (v) => v == null ? "Required" : null,
              ),
              if (_isTypeLocked || isFieldGloballyLocked) 
                Padding(
                  padding: const EdgeInsets.only(top: 4.0, bottom: 4.0),
                  child: Text(
                    isFieldGloballyLocked 
                      ? "Editing locked due to an active (approved/pending) reservation." 
                      : "Property type cannot be changed while it is approved or pending review.", 
                    style: const TextStyle(color: Colors.red, fontSize: 12)
                  ),
                ),
              const SizedBox(height: 16),
              if (showPriceField)
                TextFormField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  decoration: _buildInputDecoration("Price (₱)", Icons.money, prefixText: "₱ "),
                  validator: (v) => v!.isEmpty ? "Required" : null,
                  enabled: !isFieldGloballyLocked, 
                ),
              if (showPriceField) const SizedBox(height: 16),
              TextFormField(
                controller: _description, 
                decoration: _buildInputDecoration("Description", Icons.description), 
                maxLines: 3, 
                validator: (v) => v!.isEmpty ? "Required" : null,
                enabled: !isFieldGloballyLocked, 
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _propertyLink, 
                decoration: _buildInputDecoration("Property Link (Optional)", Icons.link), 
                enabled: !isFieldGloballyLocked, 
              ),
              const SizedBox(height: 16),
              const Divider(),
              const Text("Contact Information", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _contactName, 
                decoration: _buildInputDecoration("Contact Name", Icons.person), 
                validator: (v) => v!.isEmpty ? "Required" : null,
                enabled: !isFieldGloballyLocked, 
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contactNumber, 
                keyboardType: TextInputType.phone, 
                decoration: _buildInputDecoration("Contact Number", Icons.phone), 
                validator: (v) => v!.isEmpty ? "Required" : null,
                enabled: !isFieldGloballyLocked, 
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contactEmail, 
                keyboardType: TextInputType.emailAddress, 
                decoration: _buildInputDecoration("Contact Email", Icons.email), 
                validator: (v) => v!.isEmpty ? "Required" : null,
                enabled: !isFieldGloballyLocked, 
              ),
              const Divider(),
              const Text("Location", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              DropdownButtonFormField(value: _fixedProvince, decoration: _buildInputDecoration("Province", Icons.map), items: [DropdownMenuItem(value: _fixedProvince, child: Text(_fixedProvince))], onChanged: null),
              const SizedBox(height: 16),
              DropdownButtonFormField(value: _fixedMunicipality, decoration: _buildInputDecoration("Municipality", Icons.location_city), items: [DropdownMenuItem(value: _fixedMunicipality, child: Text(_fixedMunicipality))], onChanged: null),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedBarangay,
                decoration: _buildInputDecoration("Barangay", Icons.location_on),
                items: _bontocBarangays.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                onChanged: isFieldGloballyLocked ? null : (v) => setState(() => _selectedBarangay = v), 
                validator: (v) => v == null ? "Select Barangay" : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _street, 
                decoration: _buildInputDecoration("Street / House No.", Icons.home), 
                validator: (v) => v!.isEmpty ? "Required" : null,
                enabled: !isFieldGloballyLocked, 
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: isFieldGloballyLocked ? null : _pickLocationFromMap, 
                icon: Icon(_pickedLat != null ? Icons.check : Icons.map),
                label: Text(_pickedLat != null ? "Coordinates Pinned: ($_pickedLat, $_pickedLng)" : "Pick Location on Map"),
              ),
              const SizedBox(height: 24),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(
                  children: [
                    const Text("Property Images", style: TextStyle(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: isFieldGloballyLocked ? null : _pickPropertyImages, 
                      child: const Text("Select Images")
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(
                    children: [
                      const Text("Business Permit", style: TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      ElevatedButton(
                        onPressed: isFieldGloballyLocked ? null : _pickBusinessPermit, 
                        child: const Text("Select File")
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_businessPermitFiles.isNotEmpty)
                    Text(_businessPermitFiles.first.name),
                ]),
                const SizedBox(height: 10),
                if (_propertyFiles.isNotEmpty)
                  SizedBox(
                    height: 100,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: _propertyFiles.map((file) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: file.bytes != null
                              ? Image.memory(file.bytes!, width: 100, height: 100, fit: BoxFit.cover)
                              : Image.file(File(file.path!), width: 100, height: 100, fit: BoxFit.cover),
                        );
                      }).toList(),
                    ),
                  ),
              ]),
              const SizedBox(height: 16),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(
                  children: [
                    const Text("Interior Images", style: TextStyle(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: isFieldGloballyLocked ? null : _pickInteriorImages, 
                      child: const Text("Select Images")
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_interiorFiles.isNotEmpty)
                  SizedBox(
                    height: 100,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: _interiorFiles.map((file) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: file.bytes != null
                              ? Image.memory(file.bytes!, width: 100, height: 100, fit: BoxFit.cover)
                              : Image.file(File(file.path!), width: 100, height: 100, fit: BoxFit.cover),
                        );
                      }).toList(),
                    ),
                  ),
              ]),
              const SizedBox(height: 24), 
              if (showRoomSection) ...[
                const Divider(),
                Row(
                  children: [
                    const Text("Rooms", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: _addRoom, // Always allowed (new rooms don't break existing reservations)
                      icon: const Icon(Icons.add),
                      label: const Text("Add Room")
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ..._rooms.map((room) => ListTile(
                    title: Text("Room ${room["roomNumber"]}"),
                    subtitle: Text("Price: ₱${room["price"]}"),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _removeRoom(_rooms.indexOf(room)), // Now checks for Approved OR Pending
                    ),
                  )),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: (_isUploadingInteriors || _isUploadingProperties || isFieldGloballyLocked) ? null : _save, 
                child: Text(_isEditing ? "Update Property" : "Save Property")
              ),
              if (_isUploadingInteriors || _isUploadingProperties)
                const Padding(
                  padding: EdgeInsets.only(top: 8.0),
                  child: Center(child: Text("Uploading main property images, please wait...", style: TextStyle(color: Colors.orange))),
                ),
            ],
          ),
        ),
      ),
    );
  }
}