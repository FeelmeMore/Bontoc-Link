// Example usage of LocationHelper in other parts of the application

import 'package:flutter/material.dart';
import '../helpers/location_helper.dart';
import 'package:latlong2/latlong.dart';

class LocationExampleUsage {
  final LocationHelper _locationHelper = LocationHelper.instance;

  /// Example: Get user location with simple error handling
  Future<void> getLocationSimple() async {
    LocationResult result = await _locationHelper.getLocationWithPermissions();

    if (result.isSuccess) {
      LatLng userLocation = result.location!;
      print(
          'User location: ${_locationHelper.formatCoordinates(userLocation)}');
    } else {
      print('Error: ${result.errorMessage}');
    }
  }

  /// Example: Check if location services are available
  Future<bool> checkLocationAvailability() async {
    return await _locationHelper.isLocationServiceEnabled();
  }

  /// Example: Calculate distance between user and a property
  Future<double?> getDistanceToProperty(LatLng propertyLocation) async {
    LocationResult result = await _locationHelper.getLocationWithPermissions();

    if (result.isSuccess) {
      return _locationHelper.getDistanceBetween(
          result.location!, propertyLocation);
    }
    return null;
  }

  /// Example: Get location with custom timeout
  Future<LatLng?> getLocationWithCustomTimeout() async {
    LocationResult result = await _locationHelper.getLocationWithPermissions(
      timeLimit: const Duration(seconds: 15),
    );

    return result.isSuccess ? result.location : null;
  }
}

/// Example widget showing how to integrate location helper
class LocationAwareWidget extends StatefulWidget {
  const LocationAwareWidget({super.key});

  @override
  _LocationAwareWidgetState createState() => _LocationAwareWidgetState();
}

class _LocationAwareWidgetState extends State<LocationAwareWidget> {
  final LocationHelper _locationHelper = LocationHelper.instance;
  LatLng? userLocation;
  bool isLoading = false;

  Future<void> _getLocation() async {
    setState(() => isLoading = true);

    LocationResult result = await _locationHelper.getLocationWithPermissions();

    setState(() {
      isLoading = false;
      if (result.isSuccess) {
        userLocation = result.location;
      }
    });

    if (result.isError) {
      _showError(result.errorMessage!);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (isLoading)
          const CircularProgressIndicator()
        else
          ElevatedButton(
            onPressed: _getLocation,
            child: const Text('Get My Location'),
          ),
        if (userLocation != null)
          Text(_locationHelper.formatCoordinates(userLocation!)),
      ],
    );
  }
}
