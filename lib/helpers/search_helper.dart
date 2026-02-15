import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../api_service/OpenStreetService.dart';

/// Helper class for handling address search and geocoding
class SearchHelper {
  static SearchHelper? _instance;

  // Singleton pattern
  static SearchHelper get instance {
    _instance ??= SearchHelper._();
    return _instance!;
  }

  SearchHelper._();

  final OpenStreetService _openStreetService = OpenStreetService();

  /// Search for addresses using OpenStreetMap Nominatim
  Future<SearchResult> searchAddress(String query) async {
    try {
      if (query.trim().isEmpty) {
        return SearchResult.error('Please enter a search query');
      }

      // Add location bias for Bontoc area to get more relevant results
      String biasedQuery = '$query, Bontoc, Mountain Province, Philippines';

      List<Map<String, dynamic>> results =
          await _openStreetService.fetchOpenStreet(biasedQuery);

      if (results.isEmpty) {
        // Try without bias if no results
        results = await _openStreetService.fetchOpenStreet(query);
      }

      if (results.isEmpty) {
        return SearchResult.error('No results found for "$query"');
      }

      List<SearchLocation> locations = results.map((result) {
        return SearchLocation.fromNominatimResult(result);
      }).toList();

      return SearchResult.success(locations);
    } catch (e) {
      print('Search error: $e');
      return SearchResult.error('Search failed: ${e.toString()}');
    }
  }

  /// Search for addresses with custom bias location
  Future<SearchResult> searchAddressWithBias(
      String query, LatLng biasLocation) async {
    try {
      if (query.trim().isEmpty) {
        return SearchResult.error('Please enter a search query');
      }

      // Add coordinate bias to the search
      String biasedQuery =
          '$query&lat=${biasLocation.latitude}&lon=${biasLocation.longitude}&radius=10000';

      List<Map<String, dynamic>> results =
          await _openStreetService.fetchOpenStreet(biasedQuery);

      if (results.isEmpty) {
        return SearchResult.error('No results found for "$query"');
      }

      List<SearchLocation> locations = results.map((result) {
        return SearchLocation.fromNominatimResult(result);
      }).toList();

      return SearchResult.success(locations);
    } catch (e) {
      print('Search error: $e');
      return SearchResult.error('Search failed: ${e.toString()}');
    }
  }

  /// Get the best zoom level based on the place type
  double getZoomLevelForPlace(String placeType) {
    switch (placeType.toLowerCase()) {
      case 'city':
      case 'municipality':
        return 12.0;
      case 'village':
      case 'town':
        return 14.0;
      case 'suburb':
      case 'neighbourhood':
        return 15.0;
      case 'road':
      case 'street':
        return 16.0;
      case 'house':
      case 'building':
        return 18.0;
      default:
        return 15.0;
    }
  }
}

/// Represents a search location result
class SearchLocation {
  final String displayName;
  final LatLng coordinates;
  final String? placeType;
  final String? category;
  final Map<String, dynamic>? address;
  final double? importance;

  SearchLocation({
    required this.displayName,
    required this.coordinates,
    this.placeType,
    this.category,
    this.address,
    this.importance,
  });

  factory SearchLocation.fromNominatimResult(Map<String, dynamic> result) {
    double lat = double.parse(result['lat'].toString());
    double lon = double.parse(result['lon'].toString());

    return SearchLocation(
      displayName: result['display_name'] ?? 'Unknown Location',
      coordinates: LatLng(lat, lon),
      placeType: result['type'],
      category: result['category'],
      address: result['address'],
      importance: result['importance']?.toDouble(),
    );
  }

  String get shortName {
    // Extract a shorter name from the display name
    List<String> parts = displayName.split(',');
    if (parts.length > 2) {
      return '${parts[0]}, ${parts[1]}';
    }
    return parts.first;
  }

  String get formattedAddress {
    if (address == null) return displayName;

    List<String> addressParts = [];

    // Build a more readable address
    if (address!['house_number'] != null && address!['road'] != null) {
      addressParts.add('${address!['house_number']} ${address!['road']}');
    } else if (address!['road'] != null) {
      addressParts.add(address!['road']);
    }

    if (address!['neighbourhood'] != null) {
      addressParts.add(address!['neighbourhood']);
    }

    if (address!['city'] != null) {
      addressParts.add(address!['city']);
    } else if (address!['town'] != null) {
      addressParts.add(address!['town']);
    } else if (address!['village'] != null) {
      addressParts.add(address!['village']);
    }

    return addressParts.join(', ');
  }
}

/// Result class for search operations
class SearchResult {
  final bool isSuccess;
  final List<SearchLocation> locations;
  final String? errorMessage;

  SearchResult({
    required this.isSuccess,
    this.locations = const [],
    this.errorMessage,
  });

  factory SearchResult.success(List<SearchLocation> locations) {
    return SearchResult(
      isSuccess: true,
      locations: locations,
    );
  }

  factory SearchResult.error(String message) {
    return SearchResult(
      isSuccess: false,
      errorMessage: message,
    );
  }

  bool get isError => !isSuccess;
}

/// Widget to display search results
class SearchResultsList extends StatelessWidget {
  final List<SearchLocation> locations;
  final Function(SearchLocation) onLocationSelected;
  final VoidCallback? onDismiss;

  const SearchResultsList({
    super.key,
    required this.locations,
    required this.onLocationSelected,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 300),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.search, color: Colors.blue.shade700, size: 20),
                const SizedBox(width: 8),
                Text(
                  '${locations.length} search result${locations.length != 1 ? 's' : ''}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade700,
                  ),
                ),
                const Spacer(),
                if (onDismiss != null)
                  GestureDetector(
                    onTap: onDismiss,
                    child: Icon(Icons.close,
                        color: Colors.blue.shade700, size: 20),
                  ),
              ],
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: locations.length,
              separatorBuilder: (context, index) =>
                  Divider(height: 1, color: Colors.grey.shade200),
              itemBuilder: (context, index) {
                final location = locations[index];
                return ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getIconForPlaceType(location.placeType),
                      color: Colors.blue.shade700,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    location.shortName,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    location.formattedAddress,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Icon(Icons.arrow_forward_ios,
                      size: 16, color: Colors.grey.shade400),
                  onTap: () => onLocationSelected(location),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  IconData _getIconForPlaceType(String? placeType) {
    if (placeType == null) return Icons.place;

    switch (placeType.toLowerCase()) {
      case 'city':
      case 'municipality':
      case 'town':
        return Icons.location_city;
      case 'village':
        return Icons.home_work;
      case 'road':
      case 'street':
        return Icons.route;
      case 'house':
      case 'building':
        return Icons.home;
      case 'shop':
      case 'amenity':
        return Icons.store;
      default:
        return Icons.place;
    }
  }
}
