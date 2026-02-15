import 'package:bondoc_link_house_and_venue/api_service/MaptilerService.dart';
import 'package:bondoc_link_house_and_venue/data/Property.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import '../data/session.dart';
import '../repository/PropertiesRepository.dart';
import '../widgets/client_sidebar.dart';
import '../helpers/location_helper.dart';
import '../helpers/image_helper.dart';
import '../helpers/route_helper.dart';
import '../helpers/search_helper.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class ClientNearby extends StatefulWidget {
  const ClientNearby({super.key});

  @override
  State<ClientNearby> createState() => _ClientNearbyState();
}

class _ClientNearbyState extends State<ClientNearby> {
  String area = 'Bontoc';
  static const LatLng _center = LatLng(17.0908, 120.9780);

  final PropertiesRepositoryImpl _propertiesRepository =
      PropertiesRepositoryImpl();

  List<Property> property = [];
  List<Marker> markers = []; // Initialize as empty list
  late StreamSubscription<List<Property>> _streamSubscription;
  LatLng? userLocation; // Store user's current location
  final MapController _mapController = MapController();
  final LocationHelper _locationHelper = LocationHelper.instance;
  final RouteHelper _routeHelper = RouteHelper.instance;
  final SearchHelper _searchHelper = SearchHelper.instance;

  // Route-related state
  RouteResult? currentRoute;
  List<Polyline> routePolylines = [];
  Property? selectedProperty;

  // Search-related state
  final TextEditingController _searchController = TextEditingController();
  List<SearchLocation> searchResults = [];
  bool isSearching = false;
  Timer? _searchDebounceTimer;
  
  // Pinned search locations
  List<SearchLocation> pinnedLocations = [];

  Stream<List<Property>> propertiesStream() {
    final user = Session.currentUser;
    String userId = user?.id ?? 'unknown';

    print('User ID: $userId');
    return _propertiesRepository.getProperties();
  }

  void _createMarkers() {
    try {
      List<Marker> allMarkers = [];

      // Add property markers
      List<Marker> propertyMarkers = property
          .where((p) => p.lat != null) // Filter out properties with null lat/lng
          .map((p) => Marker(
                width: 40,
                height: 40,
                point: LatLng(p.lat, p.lng),
                child: GestureDetector(
                  onTap: () {
                    _showPropertyDetails(context, p);
                  },
                  child: const Icon(
                    Icons.location_on,
                    color: Colors.red,
                    size: 36,
                  ),
                ),
              ))
          .toList();
      allMarkers.addAll(propertyMarkers);

      // Add pinned search location markers
      List<Marker> searchMarkers = pinnedLocations.map((location) => Marker(
            width: 45,
            height: 45,
            point: location.coordinates,
            child: GestureDetector(
              onTap: () {
                _showPinnedLocationDetails(location);
              },
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.place,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ],
              ),
            ),
          )).toList();
      allMarkers.addAll(searchMarkers);

      // Add user location marker if available
      if (userLocation != null) {
        allMarkers.add(
          Marker(
            width: 50,
            height: 50,
            point: userLocation!,
            child: GestureDetector(
              onTap: () {
                _showUserLocationInfo();
              },
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: const Icon(
                  Icons.person_pin_circle,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ),
        );
      }

      markers = allMarkers;
    } catch (e) {
      print('Error creating markers: $e');
      markers = []; // Fallback to empty list on error
    }
  }

  @override
  void initState() {
    super.initState();
    // Initialize markers with empty list before starting stream
    _createMarkers();

    // Get user location
    _getCurrentLocation();

    _streamSubscription = propertiesStream().listen((props) {
      if (mounted) {
        // Check if widget is still mounted
        setState(() {
          property = props;
          _createMarkers(); // Create markers when properties change
        });
      }
    });
  }

  @override
  void dispose() {
    _streamSubscription.cancel(); // Cancel subscription to prevent memory leaks
    _searchController.dispose();
    _searchDebounceTimer?.cancel();
    super.dispose();
  }

  /// Perform address search with debouncing
  void _performSearch(String query) {
    // Cancel previous timer
    _searchDebounceTimer?.cancel();

    if (query.trim().isEmpty) {
      setState(() {
        searchResults = [];
        isSearching = false;
      });
      return;
    }

    // Add debouncing to avoid too many API calls
    _searchDebounceTimer = Timer(const Duration(milliseconds: 500), () {
      _executeSearch(query);
    });
  }

  /// Execute the actual search
  Future<void> _executeSearch(String query) async {
    setState(() {
      isSearching = true;
    });

    try {
      SearchResult result;

      // Use location bias if user location is available
      if (userLocation != null) {
        result =
            await _searchHelper.searchAddressWithBias(query, userLocation!);
      } else {
        result = await _searchHelper.searchAddress(query);
      }

      if (mounted) {
        setState(() {
          isSearching = false;
          if (result.isSuccess) {
            searchResults = result.locations;
          } else {
            searchResults = [];
            _showSearchError(result.errorMessage ?? 'Search failed');
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isSearching = false;
          searchResults = [];
        });
        _showSearchError('Search error: $e');
      }
    }
  }

  /// Handle location selection from search results
  void _onLocationSelected(SearchLocation location) {
    setState(() {
      searchResults = []; // Clear search results
      _searchController.text = location.shortName; // Update search field
      
      // Add to pinned locations if not already pinned
      bool alreadyPinned = pinnedLocations.any((pinned) =>
        pinned.coordinates.latitude == location.coordinates.latitude &&
        pinned.coordinates.longitude == location.coordinates.longitude);
      
      if (!alreadyPinned) {
        pinnedLocations.add(location);
      }
      
      _createMarkers(); // Recreate markers to include the new pinned location
    });

    // Zoom to the selected location
    double zoomLevel = _searchHelper.getZoomLevelForPlace(location.placeType ?? 'unknown');
    _mapController.move(location.coordinates, zoomLevel);

    // Show location info popup
    _showLocationInfo(location);
  }

  /// Clear search results
  void _clearSearchResults() {
    setState(() {
      searchResults = [];
      isSearching = false;
    });
  }

  /// Clear search field and results
  void _clearSearch() {
    _searchController.clear();
    setState(() {
      searchResults = [];
      isSearching = false;
    });
  }

  /// Show search error
  void _showSearchError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        action: SnackBarAction(
          label: 'OK',
          textColor: Colors.white,
          onPressed: () {},
        ),
      ),
    );
  }

  /// Show location information
  void _showLocationInfo(SearchLocation location) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                Icons.place,
                color: Colors.green.shade700,
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  location.shortName,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (location.formattedAddress != location.shortName) ...[
                const Text(
                  'Address:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(location.formattedAddress),
                const SizedBox(height: 12),
              ],
              const Text(
                'Coordinates:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                _locationHelper.formatCoordinates(location.coordinates),
                style: const TextStyle(fontFamily: 'monospace'),
              ),
              if (location.placeType != null) ...[
                const SizedBox(height: 12),
                const Text(
                  'Type:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(location.placeType!),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            if (userLocation != null)
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  _getDirectionsToSearchLocation(location);
                },
                icon: const Icon(Icons.directions, size: 18),
                label: const Text('Get Route'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                _openExternalNavigationToLocation(location.coordinates);
              },
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Open in Maps'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }

  /// Show pinned location details (for markers on map)
  void _showPinnedLocationDetails(SearchLocation location) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.push_pin,
                  color: Colors.green.shade700,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Pinned: ${location.shortName}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        location.formattedAddress,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _locationHelper.formatCoordinates(location.coordinates),
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      if (userLocation != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.straighten, color: Colors.blue.shade700, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              'Distance: ${_routeHelper.formatDistance(_locationHelper.getDistanceBetween(userLocation!, location.coordinates))}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.blue.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                // Remove from pinned locations
                setState(() {
                  pinnedLocations.removeWhere((pinned) => 
                    pinned.coordinates.latitude == location.coordinates.latitude &&
                    pinned.coordinates.longitude == location.coordinates.longitude);
                  _createMarkers();
                });
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Removed "${location.shortName}" from map'),
                    backgroundColor: Colors.orange,
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              child: const Text('Remove Pin', style: TextStyle(color: Colors.red)),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                _openExternalNavigationToLocation(location.coordinates);
              },
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Open in Maps'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
            if (userLocation != null)
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  _getDirectionsToSearchLocation(location);
                },
                icon: const Icon(Icons.directions, size: 18),
                label: const Text('Get Directions'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
          ],
        );
      },
    );
  }

  /// Open external navigation to any location
  void _openExternalNavigationToLocation(LatLng destination) {
    String url;
    if (userLocation != null) {
      // Navigation from user location to destination
      url = 'https://www.google.com/maps/dir/'
          '${userLocation!.latitude},${userLocation!.longitude}/'
          '${destination.latitude},${destination.longitude}';
    } else {
      // Just show the destination location
      url = 'https://www.google.com/maps/search/?api=1&query=${destination.latitude},${destination.longitude}';
    }
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  /// Get directions to search location
  Future<void> _getDirectionsToSearchLocation(SearchLocation location) async {
    if (userLocation == null) {
      _showLocationError('Please get your location first');
      return;
    }

    _showRouteLoading();

    try {
      RouteResult route =
          await _routeHelper.getRoute(userLocation!, location.coordinates);

      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog

        setState(() {
          currentRoute = route;
          selectedProperty = null; // Clear property selection
          if (route.isSuccess && route.points.isNotEmpty) {
            routePolylines = [_routeHelper.createRoutePolyline(route.points)];
            _fitMapToShowRoute();
          }
        });
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        _showLocationError('Failed to get route: $e');
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    // Show loading dialog
    _showLocationLoading();

    try {
      // Use location helper to get location with permissions
      LocationResult result =
          await _locationHelper.getLocationWithPermissions();

      // Close loading dialog
      if (mounted) Navigator.of(context).pop();

      if (result.isSuccess && result.location != null) {
        // Success - update state and UI
        if (mounted) {
          setState(() {
            userLocation = result.location;
            _createMarkers();
          });

          _showLocationSuccess();
          _centerMapOnUserLocation();
        }
      } else {
        // Handle error
        _showLocationError(result.errorMessage ?? 'Unknown error occurred');
      }
    } catch (e) {
      // Close loading dialog if open
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      _showLocationError('Unexpected error: $e');
    }
  }

  void _showUserLocationInfo() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person_pin_circle,
                  color: Colors.blue.shade700,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Text('Your Location'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          color: Colors.blue.shade700,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Current Position',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (userLocation != null) ...[
                      Text(
                        _locationHelper.formatCoordinates(userLocation!),
                        style: TextStyle(
                          fontFamily: 'monospace',
                          color: Colors.grey.shade700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tap "Center Map" to focus the map on your location',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _centerMapOnUserLocation();
              },
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.center_focus_strong, size: 18),
                  SizedBox(width: 4),
                  Text('Center Map'),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _centerMapOnUserLocation() {
    if (userLocation != null) {
      _mapController.move(userLocation!, 15.0);
    }
  }

  /// Show route to selected property
  Future<void> _showRouteToProperty(Property property) async {
    if (userLocation == null) {
      _showLocationError('Please get your location first');
      return;
    }

    setState(() {
      selectedProperty = property;
    });

    _showRouteLoading();

    try {
      LatLng propertyLocation = LatLng(property.lat, property.lng);
      RouteResult route =
          await _routeHelper.getRoute(userLocation!, propertyLocation);

      if (mounted) {
        // Close loading dialog
        Navigator.of(context).pop();

        setState(() {
          currentRoute = route;
          if (route.isSuccess && route.points.isNotEmpty) {
            routePolylines = [_routeHelper.createRoutePolyline(route.points)];
            // Fit map to show both user location and property
            _fitMapToShowRoute();
          }
        });
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        _showLocationError('Failed to get route: $e');
      }
    }
  }

  /// Clear current route
  void _clearRoute() {
    setState(() {
      currentRoute = null;
      routePolylines = [];
      selectedProperty = null;
    });
  }

  /// Fit map to show the entire route
  void _fitMapToShowRoute() {
    if (currentRoute == null ||
        currentRoute!.points.isEmpty ||
        userLocation == null) {
      return;
    }

    List<LatLng> allPoints = [userLocation!, ...currentRoute!.points];

    double minLat =
        allPoints.map((p) => p.latitude).reduce((a, b) => a < b ? a : b);
    double maxLat =
        allPoints.map((p) => p.latitude).reduce((a, b) => a > b ? a : b);
    double minLng =
        allPoints.map((p) => p.longitude).reduce((a, b) => a < b ? a : b);
    double maxLng =
        allPoints.map((p) => p.longitude).reduce((a, b) => a > b ? a : b);

    LatLng center = LatLng(
      (minLat + maxLat) / 2,
      (minLng + maxLng) / 2,
    );

    _mapController.move(center, 13.0);
  }

  /// Open external navigation app
  void _openExternalNavigation() {
    if (userLocation != null && selectedProperty != null) {
      final propertyLocation =
          LatLng(selectedProperty!.lat, selectedProperty!.lng);
      final url = 'https://www.google.com/maps/dir/'
          '${userLocation!.latitude},${userLocation!.longitude}/'
          '${propertyLocation.latitude},${propertyLocation.longitude}';

      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  void _showRouteLoading() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const AlertDialog(
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text('Getting route...'),
            ],
          ),
        );
      },
    );
  }

  void _showLocationLoading() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const AlertDialog(
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text('Getting your location...'),
            ],
          ),
        );
      },
    );
  }

  void _showLocationSuccess() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Location found successfully!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showLocationError(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Location Error'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message),
                const SizedBox(height: 15),
                const Text(
                  'Web Browser Tips:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const Text('• Make sure location services are enabled'),
                const Text('• Allow location access when prompted'),
                const Text('• Use HTTPS connection for location access'),
                const Text('• Check browser location settings'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _getCurrentLocation(); // Retry
              },
              child: const Text('Retry'),
            ),
          ],
        );
      },
    );
  }

  void _showPropertyDetails(BuildContext context, Property property) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(property.title),
          content: PropertyDialogContent(
            title: property.title,
            imageUrl: property.imageUrl,
            location: property.location,
            price: property.price,
            type: property.type,
            description: property.description,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            if (userLocation != null)
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  _showRouteToProperty(property);
                },
                icon: const Icon(Icons.directions, size: 18),
                label: const Text('Get Directions'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              )
            else
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  // You can add navigation to property details page here
                  // Navigator.pushNamed(context, '/property-details', arguments: property);
                },
                child: const Text('View Details'),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isLargeScreen = screenWidth > 800;

    return Scaffold(
      body: Row(
        children: [
          SizedBox(
            width: screenWidth * (isLargeScreen ? 0.2 : 0.5),
            child: const ClientSidePanel(),
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: const MapOptions(
                    initialCenter: _center,
                    initialZoom: 13.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://api.maptiler.com/maps/streets/{z}/{x}/{y}.png?key=${MaptilerService.apiKey}',
                      userAgentPackageName: 'com.example.app',
                    ),
                    // Route polylines (show before markers so they appear behind)
                    if (routePolylines.isNotEmpty)
                      PolylineLayer(
                        polylines: routePolylines,
                      ),
                    MarkerLayer(
                      markers: markers, // Provide fallback empty list
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      // Enhanced search field
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextFormField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            labelText: 'Search for places, addresses...',
                            hintText: 'e.g. Bontoc Municipal Hall',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            prefixIcon: Icon(
                              Icons.search,
                              color: isSearching
                                  ? Colors.blue
                                  : Colors.grey.shade600,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (isSearching)
                                        Container(
                                          width: 20,
                                          height: 20,
                                          margin:
                                              const EdgeInsets.only(right: 8),
                                          child:
                                              const CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      IconButton(
                                        onPressed: _clearSearch,
                                        icon: const Icon(Icons.clear),
                                        color: Colors.grey.shade600,
                                      ),
                                    ],
                                  )
                                : null,
                          ),
                          onChanged: _performSearch,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Search results
                      if (searchResults.isNotEmpty)
                        SearchResultsList(
                          locations: searchResults,
                          onLocationSelected: _onLocationSelected,
                          onDismiss: _clearSearchResults,
                        ),

                      // Route information widget
                      if (currentRoute != null &&
                          (selectedProperty != null || searchResults.isEmpty))
                        RouteInfoWidget(
                          route: currentRoute!,
                          onClose: _clearRoute,
                          onOpenExternal: _openExternalNavigation,
                        ),
                    ],
                  ),
                ),
                // Floating action button for location
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FloatingActionButton(
                        heroTag: "location",
                        onPressed: _getCurrentLocation,
                        backgroundColor:
                            userLocation != null ? Colors.green : Colors.blue,
                        tooltip: 'Get My Location',
                        child: Icon(
                          userLocation != null
                              ? Icons.location_on
                              : Icons.my_location,
                          color: Colors.white,
                        ),
                      ),
                      if (userLocation != null) ...[
                        const SizedBox(height: 10),
                        FloatingActionButton(
                          heroTag: "center",
                          onPressed: _centerMapOnUserLocation,
                          backgroundColor: Colors.orange,
                          tooltip: 'Center on My Location',
                          child: const Icon(Icons.center_focus_strong,
                              color: Colors.white),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
