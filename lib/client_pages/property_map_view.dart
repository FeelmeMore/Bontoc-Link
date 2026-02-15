import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../data/Property.dart';

class PropertyMapView extends StatefulWidget {
  final Property property; // ✅ changed from List<Property>

  const PropertyMapView({super.key, required this.property});

  @override
  State<PropertyMapView> createState() => _PropertyMapViewState();
}

class _PropertyMapViewState extends State<PropertyMapView> {
  GoogleMapController? _controller;
  Marker? _marker;

  @override
  void initState() {
    super.initState();
    _createMarker();
  }

  void _createMarker() {
    final property = widget.property;

    // Skip invalid coordinates
    if (property.lat == 0.0 || property.lng == 0.0) {
      print("⚠ Property has no pinned coordinates.");
      return;
    }

    _marker = Marker(
      markerId: MarkerId(property.id),
      position: LatLng(property.lat, property.lng),
      infoWindow: InfoWindow(
        title: property.title,
        snippet: property.location,
      ),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      onTap: () => _focusProperty(),
    );

    setState(() {});
  }

  void _focusProperty() {
    final property = widget.property;

    if (_controller == null) return;

    _controller!.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(property.lat, property.lng),
          zoom: 16,
        ),
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Showing ${property.title}"),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final property = widget.property;

    final initialPos = LatLng(property.lat, property.lng);

    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: initialPos,
        zoom: property.lat == 0 && property.lng == 0 ? 10 : 16,
      ),
      markers: _marker != null ? { _marker! } : {},
      myLocationEnabled: true,
      zoomControlsEnabled: true,
      onMapCreated: (controller) {
        _controller = controller;
        if (_marker != null) _focusProperty();
      },
    );
  }
}
