import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../data/Property.dart';
import '../widgets/PropertyReviewsList.dart';
import '../widgets/ReviewDialog.dart';
import '../widgets/ReservationDialog.dart';
import '../data/session.dart';
import '../repository/ReviewRepository.dart';
import '../repository/ProfileRepository.dart';
import '../data/Reviews.dart';
import '../helpers/chat_helper.dart';
import '../signup.dart';
import '../full_screen_image_page.dart';

class PropertyDetailsPage extends StatefulWidget {
  final Property property;

  const PropertyDetailsPage({super.key, required this.property});

  @override
  State<PropertyDetailsPage> createState() => _PropertyDetailsPageState();
}

class _PropertyDetailsPageState extends State<PropertyDetailsPage> {
  final ReviewRepository _reviewRepository = ReviewRepositoryImpl();
  final ProfileRepository _profileRepository = ProfileRepositoryImpl();

  bool get _isGuest =>
      Session.currentUser == null || Session.currentUser!.role == 'guest';

  void _requireSignUp() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Up Required'),
        content: const Text(
            'You need to sign up to perform this action. Would you like to create an account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SignUpPage()),
              );
            },
            child: const Text('Sign Up'),
          ),
        ],
      ),
    );
  }

  Future<void> _showLandlordInfo() async {
    final ownerId = widget.property.ownerId;
    final data = await _profileRepository.profileData(ownerId);

    if (data.isEmpty) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Owner Info"),
          content: const Text("No profile information available."),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK"))
          ],
        ),
      );
      return;
    }

    final imageUrl = data['ProfileImage'] as String?;
    final firstName = (data['FirstName'] as String?) ?? '';
    final lastName = (data['LastName'] as String?) ?? '';
    final name = [firstName, lastName].where((e) => e.isNotEmpty).join(' ');
    final mobile = (data['Mobile'] as String?) ?? 'No number';
    final gender = (data['Gender'] as String?) ?? 'Not specified';
    final age = (data['Age']?.toString()) ?? 'Not specified';
    final address = [
      data['Sitio'] as String?,
      data['Barangay'] as String?,
      data['Municipality'] as String?,
      data['Province'] as String?
    ].where((e) => e != null && e.isNotEmpty).join(', ');

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 50,
                backgroundColor: Colors.grey.shade300,
                backgroundImage:
                    imageUrl != null && imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
                child: (imageUrl == null || imageUrl.isEmpty)
                    ? const Icon(Icons.person, size: 50, color: Colors.white)
                    : null,
              ),
              const SizedBox(height: 16),
              Text(
                name.isNotEmpty ? name : 'No Name Provided',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _buildInfoChip(Icons.phone, mobile),
                  _buildInfoChip(Icons.male, gender),
                  _buildInfoChip(Icons.cake, age),
                  _buildInfoChip(Icons.home, address.isNotEmpty ? address : 'No address'),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  minimumSize: const Size(double.infinity, 45),
                ),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Chip(
      avatar: Icon(icon, size: 18, color: Colors.white),
      label: Text(text, style: const TextStyle(color: Colors.white)),
      backgroundColor: Colors.blueAccent,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  void _openFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FullScreenImagePage(imageUrl: imageUrl),
      ),
    );
  }

  String get fullAddress {
    final p = widget.property;
    return [
      p.street,
      p.barangay,
      p.municipality,
      p.province,
    ].where((e) => e.isNotEmpty).join(', ');
  }

  Widget _buildInfoCard(BuildContext context, String title, String value,
      IconData icon, Color color, bool isDark) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[800] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.grey[700]! : Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(title,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: isDark ? Colors.grey[400] : Colors.grey[600])),
          const SizedBox(height: 4),
          Text(value,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.grey[800],
              )),
        ],
      ),
    );
  }

  Widget _buildSectionCard(BuildContext context, String title, bool isDark,
      {required Widget child}) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[800] : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.grey[700]! : Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.grey[800],
              )),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: FloatingActionButton.extended(
              onPressed: () {
                if (_isGuest) {
                  _requireSignUp();
                  return;
                }
                showDialog(
                  context: context,
                  builder: (context) =>
                      ReservationDialog(property: widget.property, onReservationCreated: () => setState(() {})),
                );
              },
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              label: const Text('Reserve Now'),
              icon: const Icon(Icons.calendar_today),
            ),
          ),
          const SizedBox(width: 16),
          FloatingActionButton(
            onPressed: () {
              if (_isGuest) {
                _requireSignUp();
                return;
              }
              showDialog(
                context: context,
                builder: (context) =>
                    ReviewDialog(property: widget.property, onReviewAdded: () => setState(() {})),
              );
            },
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
            child: const Icon(Icons.star),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 400,
            pinned: true,
            backgroundColor: theme.primaryColor,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: GestureDetector(
                onTap: () => _openFullScreenImage(context, widget.property.coverImage),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: widget.property.coverImage,
                      fit: BoxFit.cover,
                      placeholder: (context, url) =>
                          Container(color: Colors.grey[200], child: const Center(child: CircularProgressIndicator())),
                      errorWidget: (context, error, stackTrace) =>
                          Container(color: Colors.grey[300], child: const Center(child: Icon(Icons.broken_image, size: 80, color: Colors.grey))),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // TITLE & ADDRESS
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.property.title,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.grey[800],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.location_on, size: 20, color: Colors.red.shade400),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    fullAddress.isNotEmpty
                                        ? fullAddress
                                        : 'No address provided',
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: isDark ? Colors.grey[300] : Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // TYPE & RATING
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoCard(
                          context,
                          'Type',
                          widget.property.type,
                          Icons.home,
                          Colors.blue,
                          isDark,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StreamBuilder<List<Review>>(
                          stream: _reviewRepository.getPropertyReviewsStream(widget.property.id),
                          builder: (context, snapshot) {
                            final reviews = snapshot.data ?? [];
                            double avgRating = 0.0;
                            if (reviews.isNotEmpty) {
                              final total = reviews.fold<int>(0, (sum, r) => sum + r.rating);
                              avgRating = total / reviews.length;
                            }
                            return _buildInfoCard(
                              context,
                              'Rating',
                              reviews.isNotEmpty ? avgRating.toStringAsFixed(1) : 'No ratings',
                              Icons.star,
                              Colors.amber,
                              isDark,
                            );
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // OWNER / CONTACT
                  _buildSectionCard(
                    context,
                    'Property Owner / Contact Info',
                    isDark,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              if (_isGuest) {
                                _requireSignUp();
                                return;
                              }
                              _showLandlordInfo();
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: theme.primaryColor.withOpacity(0.1),
                                  backgroundImage:
                                      (widget.property.ownerProfileImage != null &&
                                              widget.property.ownerProfileImage!.isNotEmpty)
                                          ? NetworkImage(widget.property.ownerProfileImage!)
                                          : null,
                                  child: (widget.property.ownerProfileImage == null ||
                                          widget.property.ownerProfileImage!.isEmpty)
                                      ? Icon(Icons.person, color: theme.primaryColor)
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.property.ownerEmail,
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: isDark ? Colors.white : Colors.grey[800],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Tap to view owner info',
                                        style: theme.textTheme.bodySmall?.copyWith(color: Colors.blue),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Contact Person",
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.grey[900],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.only(left: 8.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Name: ${widget.property.contactName}',
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                                      ),
                                    ),
                                    Text(
                                      'Number: ${widget.property.contactNumber}',
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                                      ),
                                    ),
                                    Text(
                                      'Email: ${widget.property.contactEmail}',
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // INTERIOR IMAGES
                  _buildSectionCard(
                    context,
                    'Interior Images',
                    isDark,
                    child: widget.property.interiorImages.isNotEmpty
                        ? SizedBox(
                            height: 150,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: widget.property.interiorImages.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 10),
                              itemBuilder: (context, index) {
                                final imageUrl = widget.property.interiorImages[index];
                                return GestureDetector(
                                  onTap: () => _openFullScreenImage(context, imageUrl),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: CachedNetworkImage(
                                      imageUrl: imageUrl,
                                      width: 150,
                                      height: 150,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => Container(
                                        color: Colors.grey[200],
                                        child: const Center(
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        ),
                                      ),
                                      errorWidget: (context, url, error) => Container(
                                        width: 150,
                                        color: Colors.grey[300],
                                        child: const Center(
                                          child: Icon(Icons.broken_image, color: Colors.grey),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          )
                        : Text(
                            'No interior images available.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                            ),
                          ),
                  ),

                  const SizedBox(height: 24),

                  // DESCRIPTION
                  _buildSectionCard(
                    context,
                    'Description',
                    isDark,
                    child: Text(
                      widget.property.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                        height: 1.6,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // BUSINESS PERMIT
                  _buildSectionCard(
                    context,
                    'Business Permit',
                    isDark,
                    child: widget.property.birDocument.isNotEmpty
                        ? GestureDetector(
                            onTap: () => _openFullScreenImage(context, widget.property.birDocument),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: CachedNetworkImage(
                                imageUrl: widget.property.birDocument,
                                height: 200,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(
                                  height: 200,
                                  color: Colors.grey[200],
                                  child: const Center(
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                ),
                                errorWidget: (context, url, error) => Container(
                                  height: 200,
                                  color: Colors.grey[300],
                                  child: const Center(
                                    child: Icon(Icons.broken_image, size: 50, color: Colors.grey),
                                  ),
                                ),
                              ),
                            ),
                          )
                        : Container(
                            height: 200,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Center(
                              child: Text('No business permit available'),
                            ),
                          ),
                  ),

                  const SizedBox(height: 24),

                  // REVIEWS
                  _buildSectionCard(
                    context,
                    'Reviews',
                    isDark,
                    child: PropertyReviewsList(propertyId: widget.property.id),
                  ),

                  const SizedBox(height: 32),

                  // ACTION BUTTONS
                  _buildActionButtons(context),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
