import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../data/Reviews.dart';
import '../repository/ReviewRepository.dart';
import '../widgets/admin_sidebar.dart';

class ReviewsManagementPage extends StatefulWidget {
  const ReviewsManagementPage({super.key});

  @override
  State<ReviewsManagementPage> createState() => _ReviewsManagementPageState();
}

class _ReviewsManagementPageState extends State<ReviewsManagementPage> {
  final ReviewRepositoryImpl _reviewRepository = ReviewRepositoryImpl();
  Map<String, dynamic>? _statistics;
  String _selectedFilter = 'all'; // all, flagged, recent, high_rated, low_rated

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    final stats = await _reviewRepository.getReviewStatistics();
    setState(() {
      _statistics = stats;
    });
  }

  Future<void> _flagReview(Review review, bool flagged) async {
    bool success = await _reviewRepository.flagReview(
        review.propertyId, review.id, flagged);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(flagged ? 'Review flagged' : 'Review unflagged'),
          backgroundColor: flagged ? Colors.orange : Colors.green,
        ),
      );
      _loadStatistics(); // Refresh statistics
    }
  }

  Future<void> _deleteReview(Review review) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Review'),
        content: const Text(
            'Are you sure you want to delete this review? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      bool success =
          await _reviewRepository.deleteReview(review.propertyId, review.id);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review deleted successfully'),
            backgroundColor: Colors.red,
          ),
        );
        _loadStatistics(); // Refresh statistics
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isLargeScreen = screenWidth > 800;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      drawer: !isLargeScreen ? const Drawer(child: AdminSidePanel()) : null,
      appBar: !isLargeScreen
          ? AppBar(
              title: const Text('Reviews Management'),
              backgroundColor: const Color(0xFF1565C0),
              foregroundColor: Colors.white,
              iconTheme: const IconThemeData(color: Colors.white),
            )
          : null,
      body: Row(
        children: [
          if (isLargeScreen)
            SizedBox(
              width: screenWidth * 0.2,
              child: const AdminSidePanel(),
            ),
          Expanded(
            child: SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Icon(
                            Icons.rate_review,
                            size: 32,
                            color: theme.primaryColor,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Reviews Management',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: _loadStatistics,
                            icon: const Icon(Icons.refresh),
                            tooltip: 'Refresh Statistics',
                          ),
                        ],
                      ),
                    ),

                    // Statistics Cards
                    if (_statistics != null) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _buildStatisticsCards(theme),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Filter Options
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _buildFilterOptions(theme),
                    ),
                    const SizedBox(height: 20),

                    // Reviews List
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.7,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _buildReviewsList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsCards(ThemeData theme) {
    final stats = _statistics!;

    return GridView.count(
      shrinkWrap: true,
      crossAxisCount: 4,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard(
          'Total Reviews',
          stats['totalReviews'].toString(),
          Icons.rate_review,
          Colors.blue,
          theme,
        ),
        _buildStatCard(
          'Average Rating',
          stats['averageRating'].toStringAsFixed(1),
          Icons.star,
          Colors.amber,
          theme,
        ),
        _buildStatCard(
          'Flagged Reviews',
          stats['flaggedReviews'].toString(),
          Icons.flag,
          Colors.red,
          theme,
        ),
        _buildStatCard(
          'Recent Reviews',
          '${stats['recentReviews']} (30d)',
          Icons.schedule,
          Colors.green,
          theme,
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
    ThemeData theme,
  ) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterOptions(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filter Reviews',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                _buildFilterChip('All Reviews', 'all'),
                _buildFilterChip('Flagged Only', 'flagged'),
                _buildFilterChip('Recent (30d)', 'recent'),
                _buildFilterChip('High Rated (4-5⭐)', 'high_rated'),
                _buildFilterChip('Low Rated (1-2⭐)', 'low_rated'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    return FilterChip(
      label: Text(label),
      selected: _selectedFilter == value,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
        });
      },
    );
  }

  Widget _buildReviewsList() {
    return StreamBuilder<List<Review>>(
      stream: _reviewRepository.getAllReviewsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error, size: 64, color: Colors.red[300]),
                const SizedBox(height: 16),
                Text(
                  'Error loading reviews',
                  style: TextStyle(color: Colors.red[700]),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () => setState(() {}),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        List<Review> reviews = snapshot.data ?? [];

        // Apply filters
        reviews = _applyFilters(reviews);

        if (reviews.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.rate_review_outlined,
                    size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  'No reviews found',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Try adjusting your filters',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[500],
                      ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: reviews.length,
          itemBuilder: (context, index) {
            return _buildReviewCard(reviews[index]);
          },
        );
      },
    );
  }

  List<Review> _applyFilters(List<Review> reviews) {
    switch (_selectedFilter) {
      case 'flagged':
        return reviews.where((r) => r.flagged).toList();
      case 'recent':
        DateTime thirtyDaysAgo =
            DateTime.now().subtract(const Duration(days: 30));
        return reviews.where((r) {
          DateTime reviewDate =
              DateTime.tryParse(r.timestamp) ?? DateTime.now();
          return reviewDate.isAfter(thirtyDaysAgo);
        }).toList();
      case 'high_rated':
        return reviews.where((r) => r.rating >= 4).toList();
      case 'low_rated':
        return reviews.where((r) => r.rating <= 2).toList();
      default:
        return reviews;
    }
  }

  Widget _buildReviewCard(Review review) {
    final theme = Theme.of(context);
    final reviewDate = DateTime.tryParse(review.timestamp);
    final formattedDate = reviewDate != null
        ? '${reviewDate.day}/${reviewDate.month}/${reviewDate.year} ${reviewDate.hour}:${reviewDate.minute.toString().padLeft(2, '0')}'
        : 'Unknown date';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: _getRatingColor(review.rating).withOpacity(0.1),
          child: Text(
            review.rating.toString(),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: _getRatingColor(review.rating),
            ),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    review.propertyTitle ?? 'Unknown Property',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'by ${review.clientName}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            if (review.flagged)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.flag, size: 14, color: Colors.red),
                    SizedBox(width: 4),
                    Text(
                      'Flagged',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                ...List.generate(5, (index) {
                  return Icon(
                    index < review.rating ? Icons.star : Icons.star_border,
                    size: 16,
                    color: Colors.amber,
                  );
                }),
                const SizedBox(width: 8),
                Text(
                  formattedDate,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
            if (review.propertyLocation?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.location_on, size: 14, color: Colors.grey[500]),
                  const SizedBox(width: 4),
                  Text(
                    review.propertyLocation!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Property Image
                if (review.propertyImageUrl?.isNotEmpty == true) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: review.propertyImageUrl!,
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        height: 120,
                        color: Colors.grey[200],
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                      errorWidget: (context, error, stackTrace) => Container(
                        height: 120,
                        color: Colors.grey[300],
                        child: const Center(
                          child: Icon(Icons.broken_image, color: Colors.grey),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Review Comment
                Text(
                  'Review Comment:',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Text(
                    review.comment.isNotEmpty
                        ? review.comment
                        : 'No comment provided',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontStyle:
                          review.comment.isEmpty ? FontStyle.italic : null,
                      color: review.comment.isEmpty ? Colors.grey[500] : null,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Action Buttons
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _flagReview(review, !review.flagged),
                      icon: Icon(
                        review.flagged ? Icons.flag : Icons.flag_outlined,
                        size: 18,
                      ),
                      label: Text(review.flagged ? 'Unflag' : 'Flag'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            review.flagged ? Colors.green : Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: () => _deleteReview(review),
                      icon: const Icon(Icons.delete, size: 18),
                      label: const Text('Delete'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Property ID: ${review.propertyId}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey[500],
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getRatingColor(int rating) {
    switch (rating) {
      case 5:
        return Colors.green;
      case 4:
        return Colors.lightGreen;
      case 3:
        return Colors.orange;
      case 2:
        return Colors.deepOrange;
      case 1:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
