import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import '../data/Property.dart';
import 'ReportDialog.dart'; 
import 'full_screen_image_page.dart'; 
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

class PropertiesCard extends StatelessWidget {
  final Property property;

  // Admin/Owner Callbacks
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onApprove;
  final VoidCallback? onDenied;

  // Client Callbacks
  final VoidCallback? onReview;
  final VoidCallback? onReserve;
  final VoidCallback? onChat;
  final VoidCallback? onViewDetails;
  final VoidCallback? onBookmark;
  final VoidCallback? onReport;
  final VoidCallback? onViewOnMap;
  final VoidCallback? onOwnerClick;

  final bool isBookmarked;
  final bool showReportButton;

  const PropertiesCard({
    super.key,
    required this.property,
    this.onEdit,
    this.onDelete,
    this.onApprove,
    this.onDenied,
    this.onReview,
    this.onReserve,
    this.onChat,
    this.onViewDetails,
    this.onBookmark,
    this.onReport,
    this.isBookmarked = false,
    this.showReportButton = true,
    this.onViewOnMap,
    this.onOwnerClick,
  });

  Future<List<String>> _getAllImageUrls() async {
    List<String> paths = [];
    if (property.coverImage.isNotEmpty) {
      paths.add(property.coverImage);
    }

    paths.addAll(property.images.where((img) => img.isNotEmpty));
    paths = paths.toSet().toList();

    if (paths.isEmpty) return ['https://via.placeholder.com/400x220'];

    List<Future<String>> urlFutures = paths.map((path) {
      if (path.startsWith('http')) {
        return Future.value(path);
      } else {
        return _fetchImageUrlWithRetry(path);
      }
    }).toList();

    return await Future.wait(urlFutures);
  }

  bool _isValidUrl(String path) {
    return path.startsWith('http://') || path.startsWith('https://');
  }

  bool _isBase64(String path) {
    return path.length > 100 &&
        !path.startsWith('http') &&
        !path.startsWith('gs://') &&
        !path.contains('/');
  }

  Future<String> _fetchImageUrlWithRetry(String path,
      {int maxRetries = 3}) async {
    if (_isValidUrl(path)) {
      return path;
    }

    if (_isBase64(path)) {
      return 'https://via.placeholder.com/400x220?text=Re-upload+Required';
    }

    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        final url = await FirebaseStorage.instance
            .ref(path)
            .getDownloadURL()
            .timeout(
              const Duration(seconds: 30),
              onTimeout: () {
                throw Exception(
                    'Download URL request timed out after 30 seconds');
              },
            );
        return url;
      } catch (e) {
        if (attempt < maxRetries) {
          await Future.delayed(Duration(milliseconds: 1000 * (attempt + 1)));
        } else {
          return 'https://via.placeholder.com/400x220?text=Image+Failed';
        }
      }
    }
    return 'https://via.placeholder.com/400x220?text=Image+Failed';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return Card(
      elevation: 4, // Slightly reduced elevation for cleaner look
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8), // Tighter margins
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onViewDetails,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min, // Vital: Allows card to shrink/grow based on content
          children: [
            // IMAGE CAROUSEL
            _buildImageCarousel(),

            // CONTENT SECTION
            // We removed the SizedBox(height: 160) constraint here.
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // TITLE
                  Text(
                    property.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 6),

                  // LOCATION
                  GestureDetector(
                    onTap: onViewOnMap,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Icon(Icons.location_on, size: 14, color: Colors.red),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${property.street}, ${property.barangay}, ${property.municipality}',
                            style: TextStyle(
                              fontSize: 12,
                              color: onViewOnMap != null ? Colors.blue : Colors.grey[700],
                              decoration: onViewOnMap != null ? TextDecoration.underline : TextDecoration.none,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 4),

                  // OWNER
                  GestureDetector(
                    onTap: onOwnerClick,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Icon(Icons.person, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'By ${property.ownerEmail}',
                            style: const TextStyle(
                              color: Colors.blue,
                              fontSize: 12,
                              decoration: TextDecoration.underline,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // DESCRIPTION
                  Text(
                    property.description,
                    style: TextStyle(
                      height: 1.3,
                      fontSize: 12,
                      color: isDark ? Colors.grey[300] : Colors.grey[800],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 12),

                  // RATINGS
                  if (property.reviews.isNotEmpty) ...[
                    _buildRatingSection(context, theme, isDark),
                    const SizedBox(height: 12),
                  ],

                  const Divider(height: 1),
                  const SizedBox(height: 12),

                  // ACTIONS
                  // Using Wrap instead of Row to prevent overflow
                  if (_hasClientActions())
                    _buildClientActionButtons(context, theme),
                  
                  if (_hasAdminActions())
                    _buildAdminActionButtons(context, theme),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- IMAGE CAROUSEL LOGIC ---
  Widget _buildImageCarousel() {
    return FutureBuilder<List<String>>(
      future: _getAllImageUrls(),
      builder: (context, snapshot) {
        final List<String> imageUrls =
            snapshot.data ?? ['https://via.placeholder.com/400x220'];
        final String heroTag = 'propertyImage-${property.id}';

        return Stack(
          children: [
            SizedBox(
              height: 180, // Fixed height for image area ensures consistency
              width: double.infinity,
              child: PageView.builder(
                itemCount: imageUrls.length,
                itemBuilder: (context, index) {
                  final imageUrl = imageUrls[index];

                  Widget imageWidget = CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    maxHeightDiskCache: 800,
                    maxWidthDiskCache: 800,
                    placeholder: (context, url) => Container(
                      color: Colors.grey[200],
                      child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: Colors.grey[300],
                      child: const Icon(Icons.broken_image, size: 50),
                    ),
                  );

                  if (index == 0) {
                    imageWidget = Hero(tag: heroTag, child: imageWidget);
                  }

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => FullScreenImagePage(
                            imageUrl: imageUrl,
                            tag: '$heroTag-$index',
                          ),
                        ),
                      );
                    },
                    child: imageWidget,
                  );
                },
              ),
            ),

            if (imageUrls.length > 1)
              Positioned(
                bottom: 8,
                left: 0,
                right: 0,
                child: _buildPageIndicator(imageUrls.length),
              ),

            // Type Label
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue.shade600,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4)
                  ],
                ),
                child: Text(
                  property.type,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            // Price Label
            if (property.type.toLowerCase() == 'event space')
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.shade600,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4)
                    ],
                  ),
                  child: Text(
                    '₱${property.price}/day',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),

            // Report Button
            if (showReportButton)
              Positioned(
                bottom: 8,
                left: 8,
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.white.withOpacity(0.9),
                  child: PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, size: 18, color: Colors.grey[600]),
                    padding: EdgeInsets.zero,
                    onSelected: (value) {
                      if (value == 'report') {
                        if (onReport != null) {
                          onReport!();
                        } else {
                          showReportDialog(
                            context,
                            targetId: property.id,
                            targetType: 'property',
                            targetTitle: property.title,
                            property: property,
                          );
                        }
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem<String>(
                        value: 'report',
                        child: Row(
                          children: [
                            Icon(Icons.report, color: Colors.red, size: 20),
                            SizedBox(width: 8),
                            Text('Report Property'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Bookmark Button
            if (onBookmark != null)
              Positioned(
                bottom: 8,
                right: 8,
                child: GestureDetector(
                  onTap: onBookmark,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.white.withOpacity(0.9),
                    child: Icon(
                      isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      color: isBookmarked ? Colors.red : Colors.grey,
                      size: 20,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildPageIndicator(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (index) {
        return Container(
          width: 6.0,
          height: 6.0,
          margin: const EdgeInsets.symmetric(horizontal: 3.0),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.8),
            boxShadow: [
               BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 2)
            ],
          ),
        );
      }),
    );
  }

  bool _hasClientActions() {
    return onReview != null ||
        onReserve != null ||
        onChat != null;
  }

  bool _hasAdminActions() {
    return onEdit != null ||
        onDelete != null ||
        onApprove != null ||
        onDenied != null;
  }

  Widget _buildRatingSection(
      BuildContext context, ThemeData theme, bool isDark) {
    final rating = property.averageRating;
    final count = property.reviews.length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[800] : Colors.grey[100],
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star, color: Colors.amber, size: 14),
          const SizedBox(width: 4),
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          const SizedBox(width: 4),
          Text("($count)", style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  // --- ACTIONS WITH WRAP ---
  Widget _buildClientActionButtons(BuildContext context, ThemeData theme) {
    return Wrap(
      spacing: 8, // Horizontal space between buttons
      runSpacing: 8, // Vertical space between lines
      alignment: WrapAlignment.start,
      children: [
        if (onReserve != null)
          _buildPrimaryActionButton(
            icon: Icons.calendar_today,
            label: 'Reserve',
            color: Colors.green,
            onTap: onReserve!,
          ),
        if (onChat != null)
          _buildPrimaryActionButton(
            icon: Icons.chat,
            label: 'Chat',
            color: Colors.blue,
            onTap: onChat!,
          ),
        if (onReview != null)
          _buildSecondaryActionButton(
            icon: Icons.star_border,
            label: 'Review',
            color: Colors.orange,
            onTap: onReview!,
          ),
      ],
    );
  }

  Widget _buildAdminActionButtons(BuildContext context, ThemeData theme) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (onEdit != null)
          _buildActionButton(
            icon: Icons.edit,
            label: 'Edit',
            color: Colors.blue,
            onTap: onEdit!,
          ),
        if (onDelete != null)
          _buildActionButton(
            icon: Icons.delete,
            label: 'Delete',
            color: Colors.red,
            onTap: onDelete!,
          ),
        if (onApprove != null)
          _buildActionButton(
            icon: Icons.check_circle,
            label: 'Approve',
            color: Colors.green,
            onTap: onApprove!,
          ),
        if (onDenied != null)
          _buildActionButton(
            icon: Icons.cancel,
            label: 'Deny',
            color: Colors.orange,
            onTap: onDenied!,
          ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: color.withOpacity(0.3)),
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: color, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
             BoxShadow(color: color.withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 4),
            Text(label,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildSecondaryActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), // Standard button shape
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8), // Match other buttons
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}