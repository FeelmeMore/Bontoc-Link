import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart'; 
import '../data/Property.dart';
import '../data/Reservation.dart';
import '../data/session.dart';
import '../repository/ReservationRepository.dart'; 
import '../repository/PropertiesRepository.dart'; 

class ReservationDialog extends StatefulWidget {
  final Property property;
  final VoidCallback? onReservationCreated;
  const ReservationDialog({
    super.key,
    required this.property,
    this.onReservationCreated,
  });
  @override
  State<ReservationDialog> createState() => _ReservationDialogState();
}

class _ReservationDialogState extends State<ReservationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  final _occupantsController = TextEditingController(text: '1');
  
  // Instance of the concrete implementation (PropertiesRepositoryImpl)
  final ReservationRepositoryImpl _reservationRepository =
      ReservationRepositoryImpl();
  final PropertiesRepositoryImpl _propertiesRepository =
      PropertiesRepositoryImpl();

  DateTime? _checkInDate;
  DateTime? _checkOutDate;
  bool _isLoading = false;
  double _totalAmount = 0.0;
  String? _selectedRoomNumber;
  List<Map<String, dynamic>> _availableRooms = [];
  Map<String, dynamic>? _selectedRoomDetails;

  DateTime _getFinalCheckOutDate() {
    if (_isCheckOutRequired() && _checkOutDate != null) {
      return _checkOutDate!;
    }
    if (_isPerMonthRental() && _checkInDate != null) {
      // For monthly, default checkout is 30 days after check-in
      return _checkInDate!.add(const Duration(days: 30)); 
    }
    // Default to 1 day after check-in for other types if required
    return _checkInDate?.add(const Duration(days: 1)) ??
        DateTime.now().add(const Duration(days: 1));
  }

  bool _isCheckOutRequired() {
    final type = widget.property.type.toLowerCase();
    return type == 'hotel' || type == 'eventspace';
  }

  bool _isPerMonthRental() {
    final type = widget.property.type.toLowerCase();
    return type == 'apartment' || type == 'boarding house';
  }

  bool _isRoomRequired() {
    final type = widget.property.type.toLowerCase();
    return type == 'hotel' || type == 'apartment' || type == 'boarding house';
  }

  Future<bool> _isRoomAvailableForDates(
      String propertyId, String roomNumber, DateTime checkIn, DateTime checkOut) async {
    return await _reservationRepository.isRoomAvailableForDates(
      propertyId,
      roomNumber,
      checkIn,
      checkOut,
    );
  }

  // Handle cleanup of reservations whose check-out date is in the past.
  Future<void> _handleExpiredReservationsCleanup() async {
    if (!_isRoomRequired()) return;
    try {
      final unlockedReservations = await _reservationRepository
          .cleanupExpiredReservationsAndUnlockRooms(
        widget.property.id,
        _propertiesRepository, // Passing the concrete implementation
      );
      
      // Update local state if rooms were unlocked
      if (unlockedReservations.isNotEmpty && mounted) {
        // A hard refresh of property data might be needed here, 
        // but for simplicity, we assume the Property.rooms list reflects the update.
        setState(() {
          if (widget.property.rooms != null) {
            _availableRooms = widget.property.rooms!
                .where((room) => (room['isAvailable'] as bool?) == true)
                .map((room) => Map<String, dynamic>.from(room))
                .toList();
            
            // Re-select a room if the currently selected one is no longer available
            if (_availableRooms.isNotEmpty &&
                (_selectedRoomNumber == null || !_availableRooms.any((r) => r['roomNumber'] == _selectedRoomNumber))) {
              _selectedRoomNumber = _availableRooms.first['roomNumber'] as String?;
              _updateSelectedRoomDetails(_selectedRoomNumber);
            }
          }
        });
      }
    } catch (e) {
      print('Error during expired reservation cleanup: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _occupantsController.addListener(_calculateTotal);
    // Initial cleanup check when dialog opens
    _handleExpiredReservationsCleanup(); 
    
    // Initialize available rooms based on property data
    if (_isRoomRequired() && widget.property.rooms != null) {
      _availableRooms = widget.property.rooms!
          .where((room) => (room['isAvailable'] as bool?) == true)
          .map((room) => Map<String, dynamic>.from(room))
          .toList();
      if (_availableRooms.isNotEmpty) {
        _selectedRoomNumber = _availableRooms.first['roomNumber'] as String?;
        _updateSelectedRoomDetails(_selectedRoomNumber);
      }
    }
    _calculateTotal();
  }

  @override
  void dispose() {
    _notesController.dispose();
    _occupantsController.removeListener(_calculateTotal);
    _occupantsController.dispose();
    super.dispose();
  }

  void _updateSelectedRoomDetails(String? roomNumber) {
    if (roomNumber != null) {
      _selectedRoomDetails = _availableRooms.firstWhere(
        (r) => r['roomNumber'] == roomNumber,
        orElse: () => {},
      );
    } else {
      _selectedRoomDetails = null;
    }
    _calculateTotal();
  }

  void _calculateTotal() {
    double price = double.tryParse(widget.property.price) ?? 0.0;
    int durationMultiplier = 1;
    final isCheckOutNeeded = _isCheckOutRequired();
    
    // Use room-specific price if applicable
    if (_isRoomRequired() && _selectedRoomNumber != null) {
      final room = _selectedRoomDetails ?? {};
      if (room.isNotEmpty && room.containsKey('price')) {
        price = double.tryParse(room['price'].toString()) ?? price;
      }
    }

    if (_checkInDate != null) {
      if (isCheckOutNeeded) {
        // Calculate days for hotel/event space (day-based rental)
        if (_checkOutDate != null && _checkOutDate!.isAfter(_checkInDate!)) {
          final duration = _checkOutDate!.difference(_checkInDate!);
          durationMultiplier = duration.inDays;
          if (durationMultiplier < 1) durationMultiplier = 1;
        } else {
          durationMultiplier = 1;
        }
      } else if (_isPerMonthRental()) {
        // Monthly rentals are always a 1-month multiplier
        durationMultiplier = 1;
      } else {
        durationMultiplier = 1;
      }
    }

    setState(() {
      _totalAmount = price * durationMultiplier;
    });
  }

  Future<void> _selectCheckInDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _checkInDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: const Color(0xFF1565C0),
                ),
          ),
          child: child!,
        );
      },
    );
    if (date != null) {
      setState(() {
        _checkInDate = date;
        if (_isCheckOutRequired()) {
          // Ensure checkout is after check-in for day-based rentals
          if (_checkOutDate == null || _checkOutDate!.isBefore(_checkInDate!)) {
            _checkOutDate = _checkInDate!.add(const Duration(days: 1));
          }
        } else if (_isPerMonthRental()) {
          // Set fixed 30-day checkout for monthly rentals
          _checkOutDate = _checkInDate!.add(const Duration(days: 30));
        } else {
          _checkOutDate = null;
        }
        _calculateTotal();
      });
    }
  }

  Future<void> _selectCheckOutDate() async {
    if (!_isCheckOutRequired() || _checkInDate == null) return;
    final initialDate = _checkInDate!.add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: _checkOutDate ?? initialDate,
      firstDate: initialDate,
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: const Color(0xFF1565C0),
                ),
          ),
          child: child!,
        );
      },
    );
    if (date != null) {
      setState(() {
        _checkOutDate = date;
        _calculateTotal();
      });
    }
  }

  Future<void> _createReservation() async {
    if (!_formKey.currentState!.validate()) return;
    final isRoomRequired = _isRoomRequired();
    final selectedRoom = _selectedRoomNumber;
    final finalCheckOutDate = _getFinalCheckOutDate();

    // --- Validation Checks ---
    if (_checkInDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a Check-in date'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (_isCheckOutRequired() &&
        (_checkOutDate == null ||
            _checkOutDate!.isBefore(_checkInDate!.add(const Duration(days: 1))))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Please select a valid Check-out date (must be at least one day after check-in)'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (isRoomRequired && (selectedRoom == null || _availableRooms.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an available room number.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final currentUser = Session.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to make a reservation'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    // --- End Validation Checks ---


    setState(() => _isLoading = true);
    try {
      // 1. Check Date/Room Availability just before creation
      if (isRoomRequired && selectedRoom != null) {
        final isRoomDateAvailable = await _isRoomAvailableForDates(
          widget.property.id,
          selectedRoom,
          _checkInDate!,
          finalCheckOutDate,
        );
        if (!isRoomDateAvailable) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  '⚠️ This room is not available for the selected dates. Please choose another date range or room.'),
              backgroundColor: Colors.orange,
            ),
          );
          setState(() => _isLoading = false);
          return;
        }
      } else if (!isRoomRequired) {
        final isPropertyDateAvailable =
            await _reservationRepository.checkDateAvailability(
          widget.property.id,
          _checkInDate!,
          finalCheckOutDate,
        );
        if (!isPropertyDateAvailable) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Selected dates are not available for this property. Please choose different dates.'),
              backgroundColor: Colors.red,
            ),
          );
          setState(() => _isLoading = false);
          return;
        }
      }

      // 2. Create Reservation Object
      final numberOfOccupants = int.parse(_occupantsController.text);
      final reservation = Reservation(
        id: '',
        propertyId: widget.property.id,
        propertyTitle: widget.property.title,
        propertyImageUrl: widget.property.imageUrl,
        clientId: currentUser.id,
        clientEmail: currentUser.email,
        clientName:
            currentUser.displayName, 
        landlordId: widget.property.ownerId,
        landlordEmail: widget.property.ownerEmail,
        landlordName: widget.property.contactName ?? widget.property.ownerEmail,
        reservationDate: DateTime.now(),
        checkInDate: _checkInDate!,
        checkOutDate: finalCheckOutDate,
        numberOfGuests: numberOfOccupants,
        totalAmount: _totalAmount,
        notes: _notesController.text.trim(),
        roomNumber: selectedRoom,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        metadata: {'propertyType': widget.property.type.toLowerCase()},
        status: 'Pending',
      );

      // 3. Save to Database
      final reservationId =
          await _reservationRepository.createReservation(reservation);
          
      if (reservationId != null) {
        // Lock the room for monthly rentals on creation
        if (isRoomRequired && selectedRoom != null && _isPerMonthRental()) {
          await _propertiesRepository.updateRoomAvailability(
            propertyId: widget.property.id,
            roomNumber: selectedRoom,
            available: false, // Lock the room
          );
        }

        // 4. Success feedback
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Reservation submitted successfully! Waiting for landlord approval.'),
            backgroundColor: Colors.green,
          ),
        );
        widget.onReservationCreated?.call();
      } else {
        // 5. Failure feedback
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to create reservation. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      String errorMessage = e.toString().contains('Property not found')
          ? 'A database error occurred during room locking. Please try again.'
          : 'An unexpected error occurred: ${e.toString()}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool showCheckOut = _isCheckOutRequired();
    final bool showRoomSelection = _isRoomRequired();
    final String submitButtonText =
        _isPerMonthRental() ? 'Submit Booking (1 Month)' : 'Submit Reservation';
        
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildPropertyInfo(),
                      if (showRoomSelection) _buildRoomSelection(),
                      if (showRoomSelection && _selectedRoomDetails != null)
                        _buildSelectedRoomDetails(),
                      const SizedBox(height: 20),
                      _buildDateSelectors(showCheckOut),
                      const SizedBox(height: 20),
                      _buildOccupantsInput(),
                      const SizedBox(height: 20),
                      _buildNotesInput(),
                      if (_totalAmount > 0) _buildTotalAmountDisplay(),
                    ],
                  ),
                ),
              ),
            ),
            _buildActionButtons(submitButtonText, showRoomSelection),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Color(0xFF1565C0),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today, color: Colors.white, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Reserve Property',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  widget.property.title,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildPropertyInfo() {
    final rentalPeriod = _isPerMonthRental() ? 'month' : 'day';
    double propertyPrice = double.tryParse(widget.property.price) ?? 0.0;
    String priceText;
    if (_isRoomRequired() && propertyPrice == 0.0) {
      priceText = 'Price varies per room / $rentalPeriod';
    } else {
      final currencyFormat = NumberFormat.currency(locale: 'en_PH', symbol: '₱');
      priceText = '${currencyFormat.format(propertyPrice)} / $rentalPeriod';
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              widget.property.imageUrl,
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 60,
                height: 60,
                color: Colors.grey.shade300,
                child: const Icon(Icons.home, color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.property.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on, size: 16, color: Colors.red),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        widget.property.location,
                        style: TextStyle(color: Colors.grey.shade600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  priceText,
                  style: const TextStyle(
                    color: Color(0xFF1565C0),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomSelection() {
    if (_availableRooms.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '⚠️ Room Reserved',
              style: TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'All available rooms are currently locked (reserved or pending approval).',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        const Text(
          'Select Room',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _selectedRoomNumber,
          decoration: InputDecoration(
            hintText: 'Choose a room number',
            prefixIcon: const Icon(Icons.vpn_key),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          items: _availableRooms.map((room) {
            final roomNumber = room['roomNumber'] as String;
            return DropdownMenuItem(
              value: roomNumber,
              child: Text('Room $roomNumber'),
            );
          }).toList(),
          onChanged: (newValue) {
            setState(() {
              _selectedRoomNumber = newValue;
              _updateSelectedRoomDetails(newValue);
            });
          },
          validator: (value) =>
              (value == null || value.isEmpty) ? 'Please select a room.' : null,
        ),
      ],
    );
  }

  Widget _buildSelectedRoomDetails() {
    if (_selectedRoomDetails == null || _selectedRoomDetails!.isEmpty) {
      return const SizedBox.shrink();
    }
    final rentalPeriod = _isPerMonthRental() ? 'month' : 'day';
    final currencyFormat = NumberFormat.currency(locale: 'en_PH', symbol: '₱');
    final room = _selectedRoomDetails!;
    final price = double.tryParse(room['price']?.toString() ?? '0.0') ?? 0.0;
    final imageUrls = room['imageUrls'] as List<dynamic>?;
    final imageUrl = imageUrls != null && imageUrls.isNotEmpty
        ? imageUrls.first.toString()
        : widget.property.imageUrl;
    final description =
        room['description'] as String? ?? 'No description provided.';
    final roomNumber = room['roomNumber'] as String? ?? 'N/A';
    
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Room $roomNumber Details',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1565C0),
            ),
          ),
          const Divider(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  imageUrl,
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 80,
                    height: 80,
                    color: Colors.grey.shade300,
                    child: const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Price: ${currencyFormat.format(price)} / $rentalPeriod',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style:
                          TextStyle(color: Colors.grey.shade700, fontSize: 13),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateSelectors(bool showCheckOut) {
    return Row(
      children: [
        Expanded(
          child: _buildDateSelector(
            label: 'Check-in Date',
            date: _checkInDate,
            onTap: _selectCheckInDate,
            isRequired: true,
          ),
        ),
        if (showCheckOut) const SizedBox(width: 12),
        if (showCheckOut)
          Expanded(
            child: _buildDateSelector(
              label: 'Check-out Date',
              date: _checkOutDate,
              onTap: _selectCheckOutDate,
              isRequired: true,
            ),
          ),
      ],
    );
  }

  Widget _buildOccupantsInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'How many clients will occupy?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _occupantsController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            hintText: 'Enter number of clients',
            prefixIcon: const Icon(Icons.people),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter number of clients';
            }
            final guests = int.tryParse(value);
            if (guests == null || guests < 1) {
              return 'Please enter a valid number of clients';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildNotesInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Additional Notes (Optional)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _notesController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Any special requests or information...',
            prefixIcon: const Icon(Icons.note_add),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTotalAmountDisplay() {
    final billingPeriod = _isPerMonthRental() ? ' (1 Month Rent)' : '';
    final currencyFormat = NumberFormat.currency(locale: 'en_PH', symbol: '₱');
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1565C0).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF1565C0).withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Total Amount$billingPeriod:',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            currencyFormat.format(_totalAmount),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1565C0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(String submitText, bool showRoomSelection) {
    final isDisabled = _isLoading ||
        (showRoomSelection && _availableRooms.isEmpty) ||
        _totalAmount <= 0.0;
        
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Tooltip(
              message: isDisabled
                  ? showRoomSelection && _availableRooms.isEmpty
                      ? 'No available rooms to reserve'
                      : 'Complete the form to submit'
                  : '',
              child: ElevatedButton(
                onPressed: isDisabled ? null : _createReservation,
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0),
                    foregroundColor: Colors.white),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(submitText),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateSelector({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
    bool isRequired = false,
  }) {
    final formattedDate = date != null
        ? DateFormat('MMM dd, yyyy').format(date)
        : "Select date";
    
    return InkWell(
      onTap: _isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: (isRequired && date == null) ? Colors.red : Colors.grey.shade300,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  size: 18,
                  color: Color(0xFF1565C0),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    formattedDate,
                    style: TextStyle(
                      fontSize: 15,
                      color: date != null ? Colors.black : Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}