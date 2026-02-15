import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationResult {
  final double latitude;
  final double longitude;
  final String address;

  LocationResult({
    required this.latitude,
    required this.longitude,
    required this.address,
  });
}

class MapPickerScreen extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;

  const MapPickerScreen({
    super.key,
    this.initialLat,
    this.initialLng,
  });

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  LatLng? _pickedLocation;
  String _address = 'Tap anywhere on the map to pin location...';
  GoogleMapController? _mapController;
  bool _isLoading = true;

  static final LatLngBounds _mountainProvinceBounds = LatLngBounds(
    southwest: const LatLng(16.8, 120.7),
    northeast: const LatLng(17.5, 121.2),
  );

  // Default initial position updated to (17.09016499129884, 120.97715587212613)
  static const LatLng _defaultInitialCameraPosition = LatLng(17.09016499129884, 120.97715587212613);
  LatLng _cameraPosition = _defaultInitialCameraPosition;
  MapType _mapType = MapType.normal;
  Set<Marker> _markers = {};

  final TextEditingController _searchController = TextEditingController();


  @override
  void initState() {
    super.initState();
    
    // Check for passed initial coordinates
    if (widget.initialLat != null && widget.initialLng != null) {
      _cameraPosition = LatLng(widget.initialLat!, widget.initialLng!);
      _pickedLocation = _cameraPosition;
      _setMarker(_cameraPosition);
      _updatePickedLocation(_cameraPosition).then((_) {
        // Set loading to false once the initial location is processed
        setState(() => _isLoading = false);
      });
    } else {
      // Logic: try to get current location, else fall back to default
      _pickedLocation = _defaultInitialCameraPosition;
      _setMarker(_defaultInitialCameraPosition);
      _determinePosition();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _updateMapAndLocation(LatLng position, {double zoom = 16.0}) async {
    _cameraPosition = position;
    if (_mapController != null) {
      await _mapController!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: position, zoom: zoom),
        ),
      );
    }
    await _updatePickedLocation(position);
  }
  
  void _setMarker(LatLng position) {
    setState(() {
      _markers = {
        Marker(
          markerId: const MarkerId('pickedLocation'),
          position: position,
          infoWindow: InfoWindow(title: 'Picked Location', snippet: _address),
        ),
      };
    });
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      // Return error but proceed to use default location
      print('Location services are disabled.');
      await _updateMapAndLocation(_defaultInitialCameraPosition);
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        print('Location permissions are denied');
        await _updateMapAndLocation(_defaultInitialCameraPosition);
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      print('Location permissions are permanently denied, cannot request permissions.');
      await _updateMapAndLocation(_defaultInitialCameraPosition);
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      LatLng currentPosition = LatLng(position.latitude, position.longitude);
      
      // Check if current position is within bounds, otherwise use default
      if (_mountainProvinceBounds.contains(currentPosition)) {
          await _updateMapAndLocation(currentPosition);
      } else {
          print('Current location is outside Mountain Province bounds, using default.');
          await _updateMapAndLocation(_defaultInitialCameraPosition);
      }
    } catch (e) {
      // If error, fall back to the default position
      await _updateMapAndLocation(_defaultInitialCameraPosition);
      print("Error getting current location: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _updatePickedLocation(LatLng position) async {
    setState(() {
      _pickedLocation = position;
      _address = 'Loading address...';
    });
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        String address = [
          place.street,
          place.subLocality,
          place.locality,
          place.administrativeArea, 
          place.country,
        ].where((element) => element != null && element.isNotEmpty).join(', ');

        setState(() {
          _address = address.isNotEmpty ? address : 'Address not found. Tap Confirm.';
        });
      } else {
        setState(() {
          _address = 'No address found. Using coordinates.';
        });
      }
    } catch (e) {
      setState(() {
        _address = 'Lat: ${position.latitude.toStringAsFixed(4)}, Lng: ${position.longitude.toStringAsFixed(4)}';
      });
      print("Error during reverse geocoding: $e");
    }
    _setMarker(position);
  }


  void _onMapTap(LatLng position) {
    if (_isLoading) return; 
    
    if (!_mountainProvinceBounds.contains(position)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cannot pick location outside the allowed map area (Mountain Province).')),
      );
      return;
    }
    
    _updatePickedLocation(position);
    _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
            CameraPosition(target: position, zoom: 16.0)));
  }


  void _searchPlace(String query) async {
    if (query.isEmpty) return;

    FocusScope.of(context).unfocus();

    // Check for coordinate search (e.g., 17.09, 120.97)
    final parts = query.split(',').map((s) => double.tryParse(s.trim())).toList();
    if (parts.length == 2 && parts[0] != null && parts[1] != null) {
      final latLng = LatLng(parts[0]!, parts[1]!);
      
      if (_mountainProvinceBounds.contains(latLng)) {
        _updateMapAndLocation(latLng);
      } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Coordinates found, but it is outside the allowed map area (Mountain Province).')),
          );
          setState(() {
            _address = 'Out of Bounds: Lat: ${parts[0]!}, Lng: ${parts[1]!}';
          });
      }
      return;
    } 

    // Regular address search
    try {
      setState(() {
        _address = 'Searching for "$query"...';
      });
      List<Location> locations = await locationFromAddress(query);

      if (locations.isNotEmpty) {
        Location firstLocation = locations.first;
        LatLng newPosition = LatLng(firstLocation.latitude, firstLocation.longitude);
        
        if (_mountainProvinceBounds.contains(newPosition)) {
          await _updateMapAndLocation(newPosition);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location found, but it is outside the allowed map area (Mountain Province).')),
          );
          setState(() {
            _address = 'Out of Bounds: ${query}';
          });
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not find a location for "$query".')),
        );
        setState(() {
          _address = 'Search failed. Tap a new location on the map.';
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('An error occurred during search.')),
      );
      print("Error during address geocoding: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = const Color(0xFF1565C0);
    final initialCameraPosition = CameraPosition(
      target: _cameraPosition,
      zoom: 12,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pin Property Location', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : GoogleMap(
                  mapType: _mapType, 
                  initialCameraPosition: initialCameraPosition,
                  cameraTargetBounds: CameraTargetBounds(_mountainProvinceBounds), 
                  onMapCreated: (controller) {
                    _mapController = controller;
                    // Ensure the map starts centered on the desired location if one was passed
                    if (widget.initialLat != null && widget.initialLng != null) {
                       _updateMapAndLocation(_cameraPosition, zoom: 16.0);
                    }
                  },
                  onTap: _onMapTap,
                  markers: _markers,
                  myLocationButtonEnabled: false,
                ),

          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: Card(
              elevation: 6,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search Address or Coordinates...',
                        prefixIcon: const Icon(Icons.search, color: Color(0xFF1565C0)),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.send, color: Color(0xFF1565C0)),
                          onPressed: () => _searchPlace(_searchController.text),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Colors.grey),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: primaryColor, width: 2),
                        ),
                      ),
                      onSubmitted: _searchPlace,
                    ),
                    
                    const SizedBox(height: 12),
                    const Divider(height: 1),

                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Row(
                        children: [
                          Icon(Icons.my_location, color: primaryColor, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _address,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          Positioned(
            right: 10,
            bottom: 100, 
            child: Column(
              children: [
                FloatingActionButton(
                  heroTag: 'mapType',
                  onPressed: () {
                    setState(() {
                      _mapType = _mapType == MapType.normal ? MapType.satellite : MapType.normal;
                    });
                  },
                  backgroundColor: Colors.white,
                  foregroundColor: primaryColor,
                  mini: true,
                  child: Icon(_mapType == MapType.normal ? Icons.satellite : Icons.map),
                ),
                const SizedBox(height: 10),
                FloatingActionButton(
                  heroTag: 'myLocation',
                  onPressed: _determinePosition,
                  backgroundColor: Colors.white,
                  foregroundColor: primaryColor,
                  mini: true,
                  child: const Icon(Icons.gps_fixed),
                ),
              ],
            ),
          ),

          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: ElevatedButton.icon(
              onPressed: _pickedLocation == null || _isLoading
                  ? null
                  : () {
                      Navigator.pop(
                        context,
                        LocationResult(
                          latitude: _pickedLocation!.latitude,
                          longitude: _pickedLocation!.longitude,
                          address: _address.contains('Lat:') 
                              ? 'Picked Coordinates' 
                              : _address,
                        ),
                      );
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 5,
              ),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Confirm Location', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}