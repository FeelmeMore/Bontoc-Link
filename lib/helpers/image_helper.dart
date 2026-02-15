import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// Helper widget for displaying property images with consistent styling
class PropertyImageWidget extends StatelessWidget {
  final String imageUrl;
  final double? height;
  final double? width;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? placeholder;
  final Widget? errorWidget;

  const PropertyImageWidget({
    super.key,
    required this.imageUrl,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return _buildErrorWidget();
    }

    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(8),
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        height: height,
        width: width,
        fit: fit,
        placeholder: (context, url) => placeholder ?? _buildPlaceholder(),
        errorWidget: (context, url, error) => errorWidget ?? _buildErrorWidget(),
        fadeInDuration: const Duration(milliseconds: 300),
        fadeOutDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: borderRadius ?? BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 8),
          Text(
            'Loading image...',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: borderRadius ?? BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_not_supported,
            size: height != null ? (height! * 0.25).clamp(30, 60) : 50,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 8),
          Text(
            'Image not available',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  /// Factory constructor for property list items
  factory PropertyImageWidget.listItem({
    required String imageUrl,
    double height = 120,
  }) {
    return PropertyImageWidget(
      imageUrl: imageUrl,
      height: height,
      width: double.infinity,
      borderRadius: BorderRadius.circular(8),
    );
  }

  /// Factory constructor for property detail dialog
  factory PropertyImageWidget.dialog({
    required String imageUrl,
    double height = 200,
  }) {
    return PropertyImageWidget(
      imageUrl: imageUrl,
      height: height,
      width: double.infinity,
      borderRadius: BorderRadius.circular(8),
    );
  }

  /// Factory constructor for property thumbnails
  factory PropertyImageWidget.thumbnail({
    required String imageUrl,
    double size = 80,
  }) {
    return PropertyImageWidget(
      imageUrl: imageUrl,
      height: size,
      width: size,
      borderRadius: BorderRadius.circular(8),
    );
  }
}

/// Helper widget for property dialog with enhanced image display
class PropertyDialogContent extends StatelessWidget {
  final String title;
  final String imageUrl;
  final String location;
  final String price;
  final String type;
  final String description;
  final VoidCallback? onViewDetails;

  const PropertyDialogContent({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.location,
    required this.price,
    required this.type,
    required this.description,
    this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.maxFinite,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Property Image
          if (imageUrl.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 15),
              child: PropertyImageWidget.dialog(imageUrl: imageUrl),
            ),
          
          // Property Details
          _buildDetailRow(
            context: context,
            icon: Icons.location_on,
            iconColor: Colors.red,
            label: 'Location',
            value: location,
            fontWeight: FontWeight.w500,
          ),
          const SizedBox(height: 8),
          
          _buildDetailRow(
            context: context,
            icon: Icons.attach_money,
            iconColor: Colors.green,
            label: 'Price',
            value: '₱$price/month',
            fontWeight: FontWeight.bold,
            valueColor: Colors.green,
          ),
          const SizedBox(height: 8),
          
          _buildDetailRow(
            context: context,
            icon: Icons.home,
            iconColor: Colors.blue,
            label: 'Type',
            value: type,
            fontWeight: FontWeight.w500,
          ),
          
          if (description.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Description:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Text(
                description,
                style: TextStyle(color: Colors.grey.shade700),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    FontWeight? fontWeight,
    Color? valueColor,
    required BuildContext context,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 4),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: DefaultTextStyle.of(context).style,
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.normal),
                ),
                TextSpan(
                  text: value,
                  style: TextStyle(
                    fontWeight: fontWeight ?? FontWeight.normal,
                    color: valueColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}