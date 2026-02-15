import 'package:flutter/material.dart';
import '../data/Property.dart';
import '../repository/PropertiesRepository.dart';
import '../repository/BookmarkRepository.dart';
import '../widgets/PropertiesCard.dart';
import '../widgets/client_sidebar.dart';
import '../widgets/ReviewDialog.dart';
import '../widgets/ReservationDialog.dart';
import '../widgets/ReportDialog.dart';
import '../client_pages/property_details.dart';
import '../data/session.dart';
import '../helpers/chat_helper.dart';
import '../client_pages/property_map_view.dart';
import '../signup.dart';

class ClientProperties extends StatefulWidget {
  final bool isGuest;

  const ClientProperties({super.key, this.isGuest = false});

  @override
  State<ClientProperties> createState() => _ClientPropertiesState();
}

class _ClientPropertiesState extends State<ClientProperties> {
  final PropertiesRepositoryImpl _propertiesRepository = PropertiesRepositoryImpl();
  final BookmarkRepositoryImpl _bookmarkRepository = BookmarkRepositoryImpl();
  final TextEditingController _searchController = TextEditingController();

  List<Property> property = [];
  Set<String> _bookmarkedProperties = {};

  String _selectedCategory = 'All';
  String _searchTerm = '';
  final List<String> _categories = [
    'All',
    'Hotel',
    'Apartment',
    'Event Space',
    'Boarding House'
  ];

  bool _showMap = false;
  Property? _mapSelectedProperty;

  @override
  void initState() {
    super.initState();
    _propertiesRepository.getProperties().listen((props) {
      if (mounted) {
        setState(() {
          property = props;
        });
      }
    });

    if (!widget.isGuest) {
      _loadBookmarkedProperties();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadBookmarkedProperties() async {
    final user = Session.currentUser;
    if (user != null) {
      try {
        List<String> bookmarkedIds =
            await _bookmarkRepository.getBookmarkedPropertyIds(user.id);
        if (mounted) {
          setState(() {
            _bookmarkedProperties = bookmarkedIds.toSet();
          });
        }
      } catch (e) {
        debugPrint('Error loading bookmarks: $e');
      }
    }
  }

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

  Future<void> _toggleBookmark(Property property) async {
    if (widget.isGuest) {
      _requireSignUp();
      return;
    }

    final user = Session.currentUser;
    if (user == null) return;

    try {
      Map<String, dynamic> propertyData = {
        'title': property.title,
        'location': property.location,
        'imageUrl': property.imageUrl,
        'price': property.price,
        'type': property.type,
      };

      bool success = await _bookmarkRepository.toggleBookmark(
        user.id,
        property.id,
        propertyData,
      );

      if (success && mounted) {
        setState(() {
          if (_bookmarkedProperties.contains(property.id)) {
            _bookmarkedProperties.remove(property.id);
          } else {
            _bookmarkedProperties.add(property.id);
          }
        });
      }
    } catch (e) {
      debugPrint('Bookmark error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 900;

    final filtered = _selectedCategory == 'All'
        ? property
        : property
            .where((p) => p.type.toLowerCase() == _selectedCategory.toLowerCase())
            .toList();

    final props = _searchTerm.isEmpty
        ? filtered
        : filtered
            .where((p) =>
                p.title.toLowerCase().contains(_searchTerm) ||
                p.location.toLowerCase().contains(_searchTerm) ||
                p.type.toLowerCase().contains(_searchTerm))
            .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      // Only show drawer on mobile for logged-in users
      drawer: (!isDesktop && !widget.isGuest) 
          ? const Drawer(child: ClientSidePanel()) 
          : null,
      appBar: !isDesktop 
          ? AppBar(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              title: Text(_showMap ? 'Map View' : 'Properties'),
              elevation: 0,
              actions: [
                if (widget.isGuest)
                  Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: TextButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignUpPage())),
                      child: const Text('Sign Up'),
                    ),
                  ),
              ],
            )
          : null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop && !widget.isGuest)
            const SizedBox(width: 280, child: ClientSidePanel()),
          
          Expanded(
            child: Column(
              children: [
                _buildStickyHeader(isDesktop),
                Expanded(
                  child: _showMap 
                      ? _buildMapView() 
                      : _buildResponsiveGrid(props),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStickyHeader(bool isDesktop) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 5))
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop) ...[
            Row(
              children: [
                if (_showMap)
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => setState(() => _showMap = false),
                  ),
                Expanded(
                  child: Text(
                    _showMap ? 'Map View' : 'Find Your Stay',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                ),
                _buildHeaderActions(),
              ],
            ),
            const SizedBox(height: 20),
          ],
          
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _searchTerm = v.toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search by name, location, or type...',
              prefixIcon: const Icon(Icons.search, color: Colors.blue),
              filled: true,
              fillColor: Colors.grey[100],
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          
          // Improved Category Chip List
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) => _buildCategoryChip(_categories[index]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResponsiveGrid(List<Property> props) {
    if (props.isEmpty) {
      return const Center(child: Text('No properties match your search.'));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(24),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 450, // Limits card width on large screens
        mainAxisExtent: 520,      // FORCED HEIGHT: Stops the 9.0/12.0px overflow
        mainAxisSpacing: 24,
        crossAxisSpacing: 24,
      ),
      itemCount: props.length,
      itemBuilder: (context, index) => _buildCard(props[index]),
    );
  }

  Widget _buildCard(Property p) {
    return PropertiesCard(
      property: p,
      isBookmarked: _bookmarkedProperties.contains(p.id),
      onBookmark: () => _toggleBookmark(p),
      onViewDetails: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => PropertyDetailsPage(property: p)),
      ),
      onReserve: () => widget.isGuest ? _requireSignUp() : _showReservation(p),
      onChat: () => widget.isGuest ? _requireSignUp() : ChatHelper.startChatWithLandlord(context: context, property: p),
      onReview: () => widget.isGuest ? _requireSignUp() : _showReview(p),
      onReport: () => widget.isGuest ? _requireSignUp() : _showReport(p),
      onViewOnMap: () => setState(() {
        _mapSelectedProperty = p;
        _showMap = true;
      }),
      showReportButton: true,
    );
  }

  Widget _buildHeaderActions() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(_showMap ? Icons.list : Icons.map_outlined, color: Colors.blue),
          onPressed: () => setState(() => _showMap = !_showMap),
          tooltip: _showMap ? 'Show List' : 'Show Map',
        ),
        if (widget.isGuest) ...[
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignUpPage())),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Create Account'),
          ),
        ],
        const SizedBox(width: 15),
        const CircleAvatar(
          radius: 18,
          backgroundImage: AssetImage('assets/icon/logo.jpeg'),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(String category) {
    final isSelected = _selectedCategory == category;
    return FilterChip(
      label: Text(category),
      selected: isSelected,
      onSelected: (val) => setState(() => _selectedCategory = category),
      selectedColor: Colors.blue,
      checkmarkColor: Colors.white,
      backgroundColor: Colors.grey[200],
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87, 
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 13,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  Widget _buildMapView() {
    if (_mapSelectedProperty == null && property.isNotEmpty) {
      _mapSelectedProperty = property.first;
    }
    return _mapSelectedProperty != null
        ? PropertyMapView(property: _mapSelectedProperty!)
        : const Center(child: Text("No properties available for map"));
  }

  void _showReservation(Property p) {
    showDialog(context: context, builder: (_) => ReservationDialog(property: p, onReservationCreated: () => setState(() {})));
  }
  void _showReview(Property p) {
    showDialog(context: context, builder: (_) => ReviewDialog(property: p, onReviewAdded: () => setState(() {})));
  }
  void _showReport(Property p) {
    showReportDialog(context, targetId: p.id, targetType: 'property', targetTitle: p.title, property: p);
  }
}