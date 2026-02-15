import 'dart:async';

import 'package:bondoc_link_house_and_venue/data/Property.dart';
import 'package:bondoc_link_house_and_venue/data/session.dart';
import 'package:bondoc_link_house_and_venue/repository/PropertiesRepository.dart';
import 'package:bondoc_link_house_and_venue/widgets/PropertiesCard.dart';
import 'package:flutter/material.dart';

import '../widgets/landlord_sidebar.dart';
import '../data/data_store.dart';
import 'PropertyForm.dart';
import '../repository/ReservationRepository.dart'; 

class LandlordPropertyListing extends StatefulWidget {
  const LandlordPropertyListing({super.key});

  @override
  State<LandlordPropertyListing> createState() =>
      _LandlordPropertyListingState();
}

class _LandlordPropertyListingState extends State<LandlordPropertyListing> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final PropertiesRepositoryImpl _propertiesRepository =
      PropertiesRepositoryImpl();
      
  final ReservationRepositoryImpl _reservationRepository =
      ReservationRepositoryImpl();

  List<Property> property = [];
  late final StreamSubscription<List<Property>> _subscription;

  Stream<List<Property>> propertiesStream() {
    final user = Session.currentUser;
    String userId = user?.id ?? 'unknown';
    return _propertiesRepository.getProperties().map((allProps) {
      return allProps.where((p) => p.ownerId == userId).toList();
    });
  }

  @override
  void initState() {
    super.initState();
    _subscription = propertiesStream().listen((props) {
      setState(() {
        property = props;
        DataRepository.properties = props;
      });
    });
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  Future<void> _editProperty(Property p) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PropertyForm(
          property: p,
          onSave: (updatedProperty) async {
            bool success = await _propertiesRepository.updateProperty(
              p.id,
              updatedProperty.toJson(),
            );
            if (success) {
              setState(() {});
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Property updated successfully.')),
                );
                Navigator.pop(context);
              }
            } else {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Failed to update property.')),
                );
              }
            }
          },
        ),
      ),
    );
  }

  @override
  Future<void> _deleteProperty(int index) async { 
    final p = property[index];

    final hasApproved =
        await _reservationRepository.hasApprovedReservations(p.id);

    if (hasApproved) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  '❌ Cannot delete property: It has approved reservations.')),
        );
      }
      return; 
    }

    if (!mounted) return;

    bool confirmed = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete property?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    ) ?? false;

    if (confirmed) {
      bool isDeleted = await _propertiesRepository.deleteProperty(p.id);
      if (mounted) {
        if (isDeleted) {
          setState(() {
            property.removeAt(index);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Property deleted successfully.')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('❌ Failed to delete property.')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final props = property;

    return LayoutBuilder(
      builder: (context, constraints) {
        bool isDesktop = constraints.maxWidth > 800;

        return Scaffold(
          key: _scaffoldKey,
          // Removed all Route parameters to ensure NO HIGHLIGHTS
          drawer: !isDesktop ? const LandlordSideBar() : null,

          body: Row(
            children: [
              if (isDesktop)
                const SizedBox(
                  width: 260, 
                  child: LandlordSidePanel(),
                ),
              
              Expanded(
                child: SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            if (!isDesktop)
                              Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: IconButton(
                                  icon: const Icon(Icons.menu, size: 30),
                                  onPressed: () {
                                    _scaffoldKey.currentState?.openDrawer();
                                  },
                                ),
                              ),
                            const Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text('Your Properties',
                                    style: TextStyle(
                                        fontSize: 30, color: Colors.black)),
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
                      Expanded(
                        child: props.isEmpty
                            ? const Center(child: Text('No properties yet.'))
                            : ListView.builder(
                                itemCount: props.length,
                                itemBuilder: (context, index) {
                                  final p = props[index];
                                  return PropertiesCard(
                                    property: p,
                                    onDelete: () => _deleteProperty(index),
                                    onEdit: () => _editProperty(p),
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
      },
    );
  }
}