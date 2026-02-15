import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Helper class for handling geolocation services in Flutter Web
class LocationHelper {
  static LocationHelper? _instance;
  
  // Singleton pattern
  static LocationHelper get instance {
    _instance ??= LocationHelper._();
    return _instance!;
  }
  
  LocationHelper._();

  /// Check if location services are available and enabled
  Future<bool> isLocationServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (e) {
      print('Error checking location service: $e');
      return false;
    }
  }

  /// Check current permission status
  Future<LocationPermission> checkPermission() async {
    try {
      return await Geolocator.checkPermission();
    } catch (e) {
      print('Error checking permission: $e');
      return LocationPermission.denied;
    }
  }

  /// Request location permission
  Future<LocationPermission> requestPermission() async {
    try {
      return await Geolocator.requestPermission();
    } catch (e) {
      print('Error requesting permission: $e');
      return LocationPermission.denied;
    }
  }

  /// Get current position with timeout and error handling
  Future<LatLng?> getCurrentPosition({
    Duration timeLimit = const Duration(seconds: 10),
    LocationAccuracy accuracy = LocationAccuracy.high,
  }) async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: accuracy,
        timeLimit: timeLimit,
      );
      return LatLng(position.latitude, position.longitude);
    } catch (e) {
      print('Error getting current position: $e');
      return null;
    }
  }

  /// Complete location flow with permission handling
  /// Returns LocationResult with success status and data
  Future<LocationResult> getLocationWithPermissions({
    Duration timeLimit = const Duration(seconds: 10),
    LocationAccuracy accuracy = LocationAccuracy.high,
  }) async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await isLocationServiceEnabled();
      if (!serviceEnabled) {
        return LocationResult.error(
          LocationError.serviceDisabled,
          'Location services are not available in this browser.',
        );
      }

      // Check and request permissions
      LocationPermission permission = await checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await requestPermission();
        if (permission == LocationPermission.denied) {
          return LocationResult.error(
            LocationError.permissionDenied,
            'Location access denied. Please allow location access in your browser.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return LocationResult.error(
          LocationError.permissionDeniedForever,
          'Location access permanently denied. Please enable location in browser settings.',
        );
      }

      // Get location
      LatLng? location = await getCurrentPosition(
        timeLimit: timeLimit,
        accuracy: accuracy,
      );

      if (location != null) {
        return LocationResult.success(location);
      } else {
        return LocationResult.error(
          LocationError.unknown,
          'Failed to get location. Please try again.',
        );
      }
    } catch (e) {
      String errorMessage = _getErrorMessage(e);
      return LocationResult.error(LocationError.unknown, errorMessage);
    }
  }

  /// Helper method to parse error messages
  String _getErrorMessage(dynamic error) {
    String errorString = error.toString().toLowerCase();
    
    if (errorString.contains('timeout')) {
      return 'Location request timed out. Please try again.';
    } else if (errorString.contains('denied')) {
      return 'Location access denied by browser.';
    } else if (errorString.contains('unavailable')) {
      return 'Location service unavailable. Please check your browser settings.';
    } else if (errorString.contains('network')) {
      return 'Network error while getting location. Please check your connection.';
    } else {
      return 'Error getting location: $error';
    }
  }

  /// Get distance between two coordinates in meters
  double getDistanceBetween(LatLng start, LatLng end) {
    return Geolocator.distanceBetween(
      start.latitude,
      start.longitude,
      end.latitude,
      end.longitude,
    );
  }

  /// Format coordinates for display
  String formatCoordinates(LatLng coordinates, {int precision = 6}) {
    return 'Lat: ${coordinates.latitude.toStringAsFixed(precision)}, '
           'Lng: ${coordinates.longitude.toStringAsFixed(precision)}';
  }
}

/// Enum for different types of location errors
enum LocationError {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  unknown,
}

/// Result class for location operations
class LocationResult {
  final bool isSuccess;
  final LatLng? location;
  final LocationError? error;
  final String? errorMessage;

  LocationResult._({
    required this.isSuccess,
    this.location,
    this.error,
    this.errorMessage,
  });

  /// Factory constructor for successful result
  factory LocationResult.success(LatLng location) {
    return LocationResult._(
      isSuccess: true,
      location: location,
    );
  }

  /// Factory constructor for error result
  factory LocationResult.error(LocationError error, String message) {
    return LocationResult._(
      isSuccess: false,
      error: error,
      errorMessage: message,
    );
  }

  /// Check if the result is an error
  bool get isError => !isSuccess;

  /// Get user-friendly error message with web-specific guidance
  String get webErrorMessage {
    if (errorMessage == null) return 'Unknown error occurred';
    
    String baseMessage = errorMessage!;
    String webGuidance = '\n\nFor web browsers:\n'
        '• Make sure location services are enabled\n'
        '• Allow location access when prompted\n'
        '• Use HTTPS connection for location access\n'
        '• Check browser location settings';
    
    return baseMessage + webGuidance;
  }
}