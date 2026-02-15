import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

// --- FullScreenImagePage ---
class FullScreenImagePage extends StatelessWidget {
  final String imageUrl;

  const FullScreenImagePage({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        // InteractiveViewer allows for panning and zooming the image
        child: InteractiveViewer(
          panEnabled: true,
          minScale: 0.8,
          maxScale: 4.0,
          child: CachedNetworkImage(
            imageUrl: imageUrl.isNotEmpty
                ? imageUrl
                : 'https://via.placeholder.com/400x300?text=No+Image',
            fit: BoxFit.contain, // Use BoxFit.contain to ensure the image fits the screen on initial load
            placeholder: (context, url) =>
                const Center(child: CircularProgressIndicator(color: Colors.white)),
            errorWidget: (context, error, stackTrace) => const Center(
              child: Icon(Icons.broken_image, size: 100, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}