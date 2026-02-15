import 'package:flutter/material.dart';
import '../widgets/landlord_sidebar.dart';
import '../widgets/ReportDialog.dart';
import 'package:url_launcher/url_launcher.dart';

class LandlordHelp extends StatefulWidget {
  const LandlordHelp({super.key});

  @override
  State<LandlordHelp> createState() => _LandlordHelpState();
}

class _LandlordHelpState extends State<LandlordHelp> with TickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isDesktop = constraints.maxWidth > 900;

        return Scaffold(
          key: _scaffoldKey,
          // Mobile Sidebar (Drawer)
          drawer: !isDesktop ? const LandlordSideBar() : null,
          body: Row(
            children: [
              // Desktop Sidebar (Permanent)
              if (isDesktop) const SizedBox(width: 260, child: LandlordSidePanel()),
              
              Expanded(
                child: Stack(
                  children: [
                    // --- Background Decorative Image ---
                    Container(
                      decoration: const BoxDecoration(
                        image: DecorationImage(
                          image: NetworkImage(
                            'https://mindtrip.ai/cdn-cgi/image/format=webp,w=720/https://iorigin.mindtrip.ai/attractions/9d5f/2340/8695/53b6/e19f/2f26/7c87/468a',
                          ),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    // Semi-transparent overlay to make text readable
                    Container(color: Colors.white.withOpacity(0.94)),
                    
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: SafeArea(
                        child: Column(
                          children: [
                            // --- Top Header Bar ---
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                              child: Row(
                                children: [
                                  if (!isDesktop)
                                    IconButton(
                                      icon: const Icon(Icons.menu, size: 30, color: Color(0xFF1565C0)),
                                      onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                                    ),
                                  const Text(
                                    'Landlord Help Center',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1565C0),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // --- Scrollable Content ---
                            Expanded(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLandlordHero(),
                                    const SizedBox(height: 32),
                                    _buildQuickActions(isDesktop, constraints.maxWidth),
                                    const SizedBox(height: 32),
                                    _buildFAQSection(),
                                    const SizedBox(height: 32),
                                    _buildContactSection(),
                                    const SizedBox(height: 40),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLandlordHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF1E88E5)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1565C0).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Welcome Partner,",
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
          SizedBox(height: 8),
          Text(
            "How can we support your property management today?",
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(bool isDesktop, double width) {
    int crossAxisCount = isDesktop ? 3 : (width < 600 ? 1 : 2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Quick Assistance", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          childAspectRatio: 2.8,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [
            _buildActionCard(
              'Ticket Support',
              'Open a business ticket',
              Icons.confirmation_number_outlined,
              Colors.blue,
              () => _showContactSupportDialog(),
            ),
            _buildActionCard(
              'Report Bug',
              'Report system errors',
              Icons.bug_report_outlined,
              Colors.red,
              () => showReportDialog(context),
            ),
            _buildActionCard(
              'System Status',
              'Check platform status',
              Icons.sensors,
              Colors.green,
              () => _showComingSoonDialog('System Status Checker'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(String title, String sub, IconData icon, Color col, VoidCallback tap) {
    return InkWell(
      onTap: tap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: col.withOpacity(0.1)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: Row(
          children: [
            CircleAvatar(radius: 18, backgroundColor: col.withOpacity(0.1), child: Icon(icon, color: col, size: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis),
                  Text(sub, style: TextStyle(fontSize: 11, color: Colors.grey.shade600), overflow: TextOverflow.ellipsis),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildFAQSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Landlord FAQs", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _buildFAQItem("How do I list a new property?", "Navigate to the 'My Properties' page and click the 'Add' button. Ensure you upload a valid Business Permit for verification."),
        _buildFAQItem("What happens after I approve a reservation?", "Once approved, the client is notified. You can then use the 'Messages' tab to coordinate check-in details with them."),
        _buildFAQItem("Can I edit a property after it is listed?", "Yes, you can edit your listings anytime from the 'My Properties' dashboard. Major changes may trigger a quick re-review."),
      ],
    );
  }

  Widget _buildFAQItem(String q, String a) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade200)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Text(q, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(a, style: TextStyle(color: Colors.grey.shade700, height: 1.5)),
          )
        ],
      ),
    );
  }

  Widget _buildContactSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Direct Support", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 20),
          _buildContactRow(Icons.email_outlined, "landlord-support@bontoclink.com", () => _launchEmail("landlord-support@bontoclink.com")),
          const Divider(height: 32),
          _buildContactRow(Icons.phone_outlined, "+63 912 345 6789", () => _launchPhone("+639123456789")),
        ],
      ),
    );
  }

  Widget _buildContactRow(IconData icon, String text, VoidCallback? tap) {
    return InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF1565C0)),
            const SizedBox(width: 16),
            // --- THE OVERFLOW FIX ---
            Expanded(
              child: Text(
                text,
                style: const TextStyle(fontSize: 15),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            const SizedBox(width: 8),
            if (tap != null)
              const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }

  // --- Utility Methods ---

  void _showContactSupportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('New Support Ticket'),
        content: const TextField(
          maxLines: 4,
          decoration: InputDecoration(
            hintText: "Describe your business inquiry...",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ticket submitted successfully!')));
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  void _showComingSoonDialog(String feature) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(feature),
        content: const Text('This administrative module is currently under maintenance.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
      ),
    );
  }

  Future<void> _launchEmail(String email) async {
    final Uri emailUri = Uri(scheme: 'mailto', path: email);
    if (await canLaunchUrl(emailUri)) await launchUrl(emailUri);
  }

  Future<void> _launchPhone(String phone) async {
    final Uri phoneUri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(phoneUri)) await launchUrl(phoneUri);
  }
}