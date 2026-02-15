// lib/admin_pages/admin_properties.dart
import 'package:flutter/material.dart';
import '../data/Property.dart';
import '../data/session.dart';
import '../repository/PropertiesRepository.dart';
import '../widgets/PropertiesCard.dart';
import '../widgets/admin_sidebar.dart';

class AdminPropertiesPage extends StatefulWidget {
  const AdminPropertiesPage({super.key});

  @override
  State<AdminPropertiesPage> createState() => _AdminPropertiesPageState();
}

class _AdminPropertiesPageState extends State<AdminPropertiesPage> {
  final PropertiesRepositoryImpl _propertiesRepository =
      PropertiesRepositoryImpl();
  final Session _session = Session();

  List<Property> property = [];

  Stream<List<Property>> propertiesStream() {
    final user = Session.currentUser;
    String userId = user?.id ?? 'unknown';

    print('User ID: $userId');
    return _propertiesRepository.getProperties();
  }

  @override
  void initState() {
    super.initState();
    propertiesStream().listen((props) {
      setState(() {
        property = props;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final props = property;
    double screenWidth = MediaQuery.of(context).size.width;
    bool isLargeScreen = screenWidth > 800;
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      drawer: !isLargeScreen ? const Drawer(child: AdminSidePanel()) : null,
      appBar: !isLargeScreen
          ? AppBar(
              title: const Text('Properties'),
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
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Properties',
                                style: TextStyle(fontSize: 30, color: Colors.black)),
                          ),
                        ),
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              'assets/icon/logo.jpeg',
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: Colors.grey[200],
                                  child: const Icon(
                                    Icons.image_not_supported,
                                    color: Colors.grey,
                                    size: 30,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: props.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.home_work, size: 64, color: Colors.grey),
                                SizedBox(height: 16),
                                Text(
                                  'No properties found',
                                  style: TextStyle(fontSize: 18, color: Colors.grey),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Properties will appear here when landlords add them',
                                  style: TextStyle(fontSize: 14, color: Colors.grey),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: props.length,
                            itemBuilder: (context, index) {
                              final p = props[index];
                              return PropertiesCard(
                                property: p,
                                onDelete: () async {
                                  bool confirmed = await showDialog(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('Delete Property?'),
                                          content: Text(
                                              'Are you sure you want to delete "${p.title}"? This action cannot be undone.'),
                                          actions: [
                                            TextButton(
                                                onPressed: () => Navigator.pop(ctx, false),
                                                child: const Text('Cancel')),
                                            ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.red,
                                                ),
                                                onPressed: () => Navigator.pop(ctx, true),
                                                child: const Text('Delete', style: TextStyle(color: Colors.white))),
                                          ],
                                        ),
                                      ) ??
                                      false;
                                  if (confirmed) {
                                    bool isDeleted = await _propertiesRepository.deleteProperty(p.id);
                                    if (isDeleted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Property "${p.title}" deleted successfully'),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Failed to delete property'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  }
                                },
                                onEdit: null,
                                onApprove: null,
                                onDenied: null,
                                showReportButton: false,
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}