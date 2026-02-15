import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../widgets/client_sidebar.dart';
import '../data/Bookmark.dart';
import '../data/session.dart';
import '../repository/BookmarkRepository.dart';
import '../repository/PropertiesRepository.dart';
import '../client_pages/property_details.dart';
import '../data/Property.dart';

class ClientBookmark extends StatefulWidget {
  const ClientBookmark({super.key});

  @override
  State<ClientBookmark> createState() => _ClientBookmarkState();
}

class _ClientBookmarkState extends State<ClientBookmark> {
  final BookmarkRepositoryImpl _bookmarkRepository = BookmarkRepositoryImpl();
  // ignore: unused_field
  final PropertiesRepositoryImpl _propertiesRepository = PropertiesRepositoryImpl();
  
  String _sortBy = 'date'; // date, title, price
  bool _isLoading = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final user = Session.currentUser;
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isDesktop = screenWidth > 900;

    if (user == null) {
      return _buildLoginPrompt(isDesktop);
    }

    final theme = Theme.of(context);

    return Scaffold(
      key: _scaffoldKey,
      appBar: isDesktop
          ? null
          : AppBar(
              backgroundColor: Colors.white,
              elevation: 2,
              leading: IconButton(
                icon: const Icon(Icons.menu, color: Colors.black),
                onPressed: () {
                  _scaffoldKey.currentState?.openDrawer();
                },
              ),
              title: const Text(
                'My Bookmarks',
                style: TextStyle(color: Colors.black),
              ),
            ),
      // On mobile, show sidebar as a drawer
      drawer: !isDesktop
          ? const Drawer(child: ClientSidePanel())
          : null,
      body: Row(
        children: [
          // On Desktop, show sidebar as a permanent panel
          if (isDesktop)
            SizedBox(
              width: 250, // Fixed width is usually better for sidebars than %
              child: const ClientSidePanel(),
            ),
          
          // Main Content Area
          Expanded(
            child: SafeArea(
              child: Column(
                children: [
                  // Only show the custom header on Desktop (AppBar handles it on mobile)
                  if (isDesktop) _buildHeader(theme),

                  // Bookmarks List
                  Expanded(
                    child: _buildBookmarksList(user.id),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginPrompt(bool isDesktop) {
    return Scaffold(
      appBar: !isDesktop ? AppBar(title: const Text("Bookmarks")) : null,
      drawer: !isDesktop ? const Drawer(child: ClientSidePanel()) : null,
      body: Row(
        children: [
          if (isDesktop)
            const SizedBox(
              width: 250,
              child: ClientSidePanel(),
            ),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.bookmark_border,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Please log in to view your bookmarks',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pushReplacementNamed(context, '/login');
                    },
                    child: const Text('Go to Login'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            Icons.bookmark,
            size: 32,
            color: theme.primaryColor,
          ),
          const SizedBox(width: 12),
          Text(
            'My Bookmarks',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          // Sort Options wrapped in Flexible to prevent overflow on smaller desktop windows
          Flexible(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              children: [
                DropdownButton<String>(
                  value: _sortBy,
                  underline: Container(), // Remove ugly underline
                  items: const [
                    DropdownMenuItem(value: 'date', child: Text('Sort by Date')),
                    DropdownMenuItem(value: 'title', child: Text('Sort by Title')),
                    DropdownMenuItem(value: 'price', child: Text('Sort by Price')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _sortBy = value ?? 'date';
                    });
                  },
                ),
                TextButton.icon(
                  onPressed: _showClearAllDialog,
                  icon: const Icon(Icons.clear_all, color: Colors.red),
                  label: const Text('Clear All', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookmarksList(String userId) {
    return StreamBuilder<List<Bookmark>>(
      stream: _bookmarkRepository.getUserBookmarksStream(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return _buildErrorState(snapshot.error.toString());
        }

        List<Bookmark> bookmarks = snapshot.data ?? [];

        // Apply sorting
        bookmarks = _sortBookmarks(bookmarks);

        if (bookmarks.isEmpty) {
          return _buildEmptyState();
        }

        // LayoutBuilder allows us to check the width of the content area specifically
        return LayoutBuilder(
          builder: (context, constraints) {
            return GridView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: bookmarks.length,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 400, // Maximum width of a card before it splits to next column
                childAspectRatio: 0.8, // Adjust ratio to fit image + text content
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
              ),
              itemBuilder: (context, index) {
                return _buildBookmarkCard(bookmarks[index]);
              },
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bookmark_border,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No bookmarks yet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start exploring properties and bookmark your favorites!',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              Navigator.pushReplacementNamed(context, '/client_home');
            },
            child: const Text('Browse Properties'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 80,
            color: Colors.red[300],
          ),
          const SizedBox(height: 16),
          Text(
            'Error loading bookmarks',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.red[700],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => setState(() {}),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildBookmarkCard(Bookmark bookmark) {
    final theme = Theme.of(context);
    final bookmarkDate = bookmark.dateBookmarked;
    final formattedDate =
        '${bookmarkDate.day}/${bookmarkDate.month}/${bookmarkDate.year}';

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () => _viewPropertyDetails(bookmark),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Property Image - Expanded helps it fill available height in grid
            Expanded(
              flex: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(16)),
                    child: CachedNetworkImage(
                      imageUrl: bookmark.propertyImageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Colors.grey[200],
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                      errorWidget: (context, error, stackTrace) => Container(
                        color: Colors.grey[300],
                        child: const Icon(Icons.broken_image,
                            size: 40, color: Colors.grey),
                      ),
                    ),
                  ),
                  // Price Badge
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.green.shade600,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '₱${bookmark.propertyPrice}/mo',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  // Property Type Badge
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade600,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        bookmark.propertyType,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Property Information
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bookmark.propertyTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              size: 14,
                              color: Colors.red.shade400,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                bookmark.propertyLocation,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.grey[600],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    
                    // Bookmark Date & Actions
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Added: $formattedDate',
                            style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 10,
                                color: Colors.grey[500]),
                          ),
                        ),
                        InkWell(
                          onTap: () => _removeBookmark(bookmark),
                          child: const Padding(
                            padding: EdgeInsets.all(4.0),
                            child: Icon(Icons.delete_outline,
                                size: 20, color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Bookmark> _sortBookmarks(List<Bookmark> bookmarks) {
    switch (_sortBy) {
      case 'title':
        bookmarks.sort((a, b) => a.propertyTitle.compareTo(b.propertyTitle));
        break;
      case 'price':
        bookmarks.sort((a, b) {
          double priceA = double.tryParse(
                  a.propertyPrice.replaceAll(RegExp(r'[^0-9.]'), '')) ??
              0;
          double priceB = double.tryParse(
                  b.propertyPrice.replaceAll(RegExp(r'[^0-9.]'), '')) ??
              0;
          return priceA.compareTo(priceB);
        });
        break;
      case 'date':
      default:
        bookmarks.sort((a, b) => b.dateBookmarked.compareTo(a.dateBookmarked));
        break;
    }
    return bookmarks;
  }

  Future<void> _removeBookmark(Bookmark bookmark) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Bookmark'),
        content: Text('Remove "${bookmark.propertyTitle}" from your bookmarks?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _isLoading = true;
      });

      bool success = await _bookmarkRepository.removeBookmark(
          bookmark.userId, bookmark.propertyId);

      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success
                ? 'Bookmark removed successfully'
                : 'Failed to remove bookmark'),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showClearAllDialog() async {
    final user = Session.currentUser;
    if (user == null) return;

    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Bookmarks'),
        content: const Text(
            'Are you sure you want to remove all bookmarks? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _isLoading = true;
      });

      bool success = await _bookmarkRepository.clearAllBookmarks(user.id);

      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success
                ? 'All bookmarks cleared successfully'
                : 'Failed to clear bookmarks'),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _viewPropertyDetails(Bookmark bookmark) async {
    try {
      final propertyData =
          await _bookmarkRepository.getPropertyData(bookmark.propertyId);

      if (propertyData == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Property details not found'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Extract images safely
      final List<String> images =
          List<String>.from(propertyData['images'] ?? []);

      final List<String> interiorImages =
          List<String>.from(propertyData['interiorImages'] ?? []);

      // Get correct image
      final String coverImage = images.isNotEmpty
          ? images.first
          : bookmark.propertyImageUrl.isNotEmpty
              ? bookmark.propertyImageUrl
              : 'https://via.placeholder.com/300';

      final property = Property(
        id: bookmark.propertyId,
        title: propertyData['Title'] ?? bookmark.propertyTitle,
        type: propertyData['Type'] ?? bookmark.propertyType,
        price: propertyData['Price'] ?? bookmark.propertyPrice,
        location: propertyData['Location'] ?? bookmark.propertyLocation,
        description: propertyData['Description'] ?? '',

        imageUrl: coverImage,
        images: images,
        interiorImages: interiorImages,

        birDocument: propertyData['BirDocument'] ?? '',
        ownerEmail: propertyData['OwnerEmail'] ?? '',
        downloadUrl: propertyData['DownloadUrl'] ?? '',
        propertiesLink: propertyData['PropertyLink'] ?? '',
        fileType: propertyData['FileType'] ?? '',
        lat: (propertyData['Latitude'] ?? 0).toDouble(),
        lng: (propertyData['Longitude'] ?? 0).toDouble(),
        isApproved: propertyData['isApproved'] ?? false,
        ownerId: propertyData['OwnerID'] ?? '',

        // Fixed syntax error here: these were outside the constructor in original code
        street: propertyData['Street'] ?? '',
        barangay: propertyData['Barangay'] ?? '',
        municipality: propertyData['Municipality'] ?? '',
        province: propertyData['Province'] ?? '',
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PropertyDetailsPage(property: property),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading property details: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}