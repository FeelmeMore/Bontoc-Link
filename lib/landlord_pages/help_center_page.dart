import 'package:flutter/material.dart';

class HelpCenterPage extends StatefulWidget {
  const HelpCenterPage({super.key});

  @override
  State<HelpCenterPage> createState() => _HelpCenterPageState();
}

class _HelpCenterPageState extends State<HelpCenterPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<Map<String, String>> _faqItems = [
    {
      'question': 'How do I add or edit my rental listings?',
      'answer':
          'Go to the “My Properties” section, then tap “Add Property” or select an existing property to edit details like price, images, and availability.'
    },
    {
      'question': 'How do I manage bookings and reservations?',
      'answer':
          'Open the “Reservations” page to view current and upcoming bookings. You can accept or decline requests and message tenants directly.'
    },
    {
      'question': 'How do payments work?',
      'answer':
          'Payments are processed securely through our integrated system. You can view transactions under “Earnings & Payments” in your dashboard.'
    },
    {
      'question': 'How can I contact support?',
      'answer':
          'If you need help, go to “Settings” > “Help Center” > “Contact Support.” You can send us an email or chat with a live agent during business hours.'
    },
  ];

  @override
  Widget build(BuildContext context) {
    final filteredFaqs = _faqItems
        .where((item) =>
            item['question']!.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            item['answer']!.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Help Center'),
        backgroundColor: Colors.teal,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search help articles...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[200],
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),

          Expanded(
            child: filteredFaqs.isEmpty
                ? const Center(
                    child: Text(
                      'No results found.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filteredFaqs.length,
                    itemBuilder: (context, index) {
                      final faq = filteredFaqs[index];
                      return ExpansionTile(
                        leading: const Icon(Icons.question_answer_outlined),
                        title: Text(
                          faq['question']!,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            child: Text(
                              faq['answer']!,
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),

          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                backgroundColor: Colors.teal,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                _showContactSupportDialog(context);
              },
              icon: const Icon(Icons.support_agent),
              label: const Text('Contact Support'),
            ),
          ),
        ],
      ),
    );
  }

  void _showContactSupportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contact Support'),
        content: const Text(
          'You can reach our support team at:\n\n'
          '📧 support@yourapp.com\n'
          '📞 +63 912 345 6789\n\n'
          'We’ll get back to you as soon as possible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
