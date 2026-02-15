import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math';

/// Helper class for handling route guidance and directions
class RouteHelper {
  static RouteHelper? _instance;

  // Singleton pattern
  static RouteHelper get instance {
    _instance ??= RouteHelper._();
    return _instance!;
  }

  RouteHelper._();

  /// Get route between two points using OSRM (Open Source Routing Machine)
  /// This is free and doesn't require API keys!
  Future<RouteResult> getRoute(LatLng start, LatLng end) async {
    try {
      // Using OSRM (OpenStreetMap Routing Machine) - FREE, no API key needed!
      final url = Uri.parse('https://router.project-osrm.org/route/v1/driving/'
          '${start.longitude},${start.latitude};'
          '${end.longitude},${end.latitude}'
          '?overview=full&geometries=geojson&steps=true');

      print('Requesting route from OSRM: $url');

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('OSRM Response: ${data.toString().substring(0, 200)}...');
        return _parseOSRMResponse(data);
      } else {
        print('OSRM API error: ${response.statusCode} - ${response.body}');
        // Fallback to straight line if API fails
        return _createStraightLineRoute(start, end);
      }
    } catch (e) {
      print('Error getting route from OSRM: $e');
      // Fallback to straight line route
      return _createStraightLineRoute(start, end);
    }
  }

  /// Parse the API response into route data
  RouteResult _parseRouteResponse(Map<String, dynamic> data) {
    try {
      final features = data['features'] as List;
      if (features.isEmpty) {
        throw Exception('No route found');
      }

      final geometry = features[0]['geometry'];
      final coordinates = geometry['coordinates'] as List;

      List<LatLng> points =
          coordinates.map((coord) => LatLng(coord[1], coord[0])).toList();

      final properties = features[0]['properties'];
      final summary = properties['summary'];

      return RouteResult(
        isSuccess: true,
        points: points,
        distance: (summary['distance'] as num).toDouble(),
        duration: (summary['duration'] as num).toDouble(),
        instructions: _extractInstructions(properties),
      );
    } catch (e) {
      throw Exception('Failed to parse route response: $e');
    }
  }

  /// Parse OSRM response (OpenStreetMap Routing Machine)
  RouteResult _parseOSRMResponse(Map<String, dynamic> data) {
    try {
      final routes = data['routes'] as List;
      if (routes.isEmpty) {
        throw Exception('No route found');
      }

      final route = routes[0];
      final geometry = route['geometry'];
      final coordinates = geometry['coordinates'] as List;

      List<LatLng> points =
          coordinates.map((coord) => LatLng(coord[1], coord[0])).toList();

      final distance = (route['distance'] as num).toDouble(); // in meters
      final duration = (route['duration'] as num).toDouble(); // in seconds

      return RouteResult(
        isSuccess: true,
        points: points,
        distance: distance,
        duration: duration,
        instructions: _extractOSRMInstructions(route),
        isStraightLine: false, // This is a real road route!
      );
    } catch (e) {
      print('Failed to parse OSRM response: $e');
      throw Exception('Failed to parse OSRM route response: $e');
    }
  }

  /// Extract turn-by-turn instructions
  List<RouteInstruction> _extractInstructions(Map<String, dynamic> properties) {
    try {
      final segments = properties['segments'] as List;
      List<RouteInstruction> instructions = [];

      for (var segment in segments) {
        final steps = segment['steps'] as List;
        for (var step in steps) {
          instructions.add(RouteInstruction(
            text: step['instruction'] ?? 'Continue straight',
            distance: (step['distance'] as num?)?.toDouble() ?? 0,
            duration: (step['duration'] as num?)?.toDouble() ?? 0,
          ));
        }
      }

      return instructions;
    } catch (e) {
      return [
        RouteInstruction(
            text: 'Follow the route to destination', distance: 0, duration: 0)
      ];
    }
  }

  /// Extract instructions from OSRM response
  List<RouteInstruction> _extractOSRMInstructions(Map<String, dynamic> route) {
    try {
      final legs = route['legs'] as List;
      List<RouteInstruction> instructions = [];

      for (var leg in legs) {
        final steps = leg['steps'] as List;
        for (var step in steps) {
          final maneuver = step['maneuver'];
          String instruction = _getOSRMInstruction(maneuver);

          instructions.add(RouteInstruction(
            text: instruction,
            distance: (step['distance'] as num?)?.toDouble() ?? 0,
            duration: (step['duration'] as num?)?.toDouble() ?? 0,
          ));
        }
      }

      return instructions.isNotEmpty
          ? instructions
          : [
              RouteInstruction(
                  text: 'Follow the route to destination',
                  distance: 0,
                  duration: 0)
            ];
    } catch (e) {
      return [
        RouteInstruction(
            text: 'Follow the route to destination', distance: 0, duration: 0)
      ];
    }
  }

  /// Convert OSRM maneuver types to readable instructions
  String _getOSRMInstruction(Map<String, dynamic> maneuver) {
    final type = maneuver['type'] ?? '';
    final modifier = maneuver['modifier'] ?? '';

    switch (type) {
      case 'depart':
        return 'Start your journey';
      case 'arrive':
        return 'You have arrived at your destination';
      case 'turn':
        return 'Turn $modifier';
      case 'merge':
        return 'Merge $modifier';
      case 'continue':
        return 'Continue straight';
      case 'roundabout':
        return 'Take the roundabout';
      default:
        return 'Continue on route';
    }
  }

  /// Create a simple straight-line route as fallback
  RouteResult _createStraightLineRoute(LatLng start, LatLng end) {
    final distance = _calculateDistance(start, end);

    return RouteResult(
      isSuccess: true,
      points: [start, end],
      distance: distance,
      duration: distance / 50 * 3600, // Assume 50 km/h average speed
      instructions: [
        RouteInstruction(
          text: 'Head straight to destination',
          distance: distance,
          duration: distance / 50 * 3600,
        ),
      ],
      isStraightLine: true,
    );
  }

  /// Calculate distance between two points in meters
  double _calculateDistance(LatLng start, LatLng end) {
    const double earthRadius = 6371000; // Earth's radius in meters

    double lat1Rad = start.latitude * pi / 180;
    double lat2Rad = end.latitude * pi / 180;
    double deltaLatRad = (end.latitude - start.latitude) * pi / 180;
    double deltaLngRad = (end.longitude - start.longitude) * pi / 180;

    double a = sin(deltaLatRad / 2) * sin(deltaLatRad / 2) +
        cos(lat1Rad) *
            cos(lat2Rad) *
            sin(deltaLngRad / 2) *
            sin(deltaLngRad / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c;
  }

  /// Format distance for display
  String formatDistance(double distanceInMeters) {
    if (distanceInMeters < 1000) {
      return '${distanceInMeters.round()} m';
    } else {
      return '${(distanceInMeters / 1000).toStringAsFixed(1)} km';
    }
  }

  /// Format duration for display
  String formatDuration(double durationInSeconds) {
    int hours = (durationInSeconds / 3600).floor();
    int minutes = ((durationInSeconds % 3600) / 60).floor();

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }

  /// Create polyline for route display
  Polyline createRoutePolyline(List<LatLng> points) {
    return Polyline(
      points: points,
      strokeWidth: 4.0,
      color: Colors.blue,
      borderStrokeWidth: 2.0,
      borderColor: Colors.white,
    );
  }

  /// Open external navigation app (for web, opens Google Maps)
  void openExternalNavigation(LatLng start, LatLng end) {
    final url = 'https://www.google.com/maps/dir/'
        '${start.latitude},${start.longitude}/'
        '${end.latitude},${end.longitude}';

    // For web, this will open in a new tab
    // You might want to use url_launcher package for better handling
    print('Open navigation URL: $url');
  }
}

/// Result class for route operations
class RouteResult {
  final bool isSuccess;
  final List<LatLng> points;
  final double distance; // in meters
  final double duration; // in seconds
  final List<RouteInstruction> instructions;
  final bool isStraightLine;
  final String? errorMessage;

  RouteResult({
    required this.isSuccess,
    this.points = const [],
    this.distance = 0,
    this.duration = 0,
    this.instructions = const [],
    this.isStraightLine = false,
    this.errorMessage,
  });

  factory RouteResult.error(String message) {
    return RouteResult(
      isSuccess: false,
      errorMessage: message,
    );
  }

  bool get isError => !isSuccess;
}

/// Route instruction for turn-by-turn navigation
class RouteInstruction {
  final String text;
  final double distance;
  final double duration;

  RouteInstruction({
    required this.text,
    required this.distance,
    required this.duration,
  });
}

/// Widget to display route information
class RouteInfoWidget extends StatelessWidget {
  final RouteResult route;
  final VoidCallback? onClose;
  final VoidCallback? onOpenExternal;

  const RouteInfoWidget({
    super.key,
    required this.route,
    this.onClose,
    this.onOpenExternal,
  });

  @override
  Widget build(BuildContext context) {
    if (route.isError) {
      return Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          children: [
            const Icon(Icons.error, color: Colors.red),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                route.errorMessage ?? 'Route error',
                style: TextStyle(color: Colors.red.shade700),
              ),
            ),
            if (onClose != null)
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close),
              ),
          ],
        ),
      );
    }

    final helper = RouteHelper.instance;

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.directions, color: Colors.blue.shade700),
              const SizedBox(width: 8),
              const Text(
                'Route to Property',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Spacer(),
              if (onClose != null)
                IconButton(
                  onPressed: onClose,
                  icon: const Icon(Icons.close),
                  iconSize: 20,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildInfoChip(
                  icon: Icons.straighten,
                  label: 'Distance',
                  value: helper.formatDistance(route.distance),
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildInfoChip(
                  icon: Icons.access_time,
                  label: 'Duration',
                  value: helper.formatDuration(route.duration),
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          if (route.isStraightLine) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info, size: 16, color: Colors.amber.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Straight-line route shown. Tap "Open Navigation" for detailed directions.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.amber.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle,
                      size: 16, color: Colors.green.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Real road route calculated following actual roads and paths.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onOpenExternal,
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('Open Navigation'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: color.withOpacity(0.8),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
