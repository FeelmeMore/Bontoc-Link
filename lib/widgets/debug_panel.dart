import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../helpers/debug_helper.dart';

class DebugPanel extends StatelessWidget {
  const DebugPanel({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.all(16),
      child: Card(
        color: Colors.red.shade50,
        child: ExpansionTile(
          leading: const Icon(Icons.bug_report, color: Colors.red),
          title: const Text(
            'Debug Panel',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Firebase Console Links',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildDebugButton(
                        'Firestore Database',
                        Icons.storage,
                        () => DebugHelper.openFirebaseConsole(
                            FirebaseDebugType.general),
                      ),
                      _buildDebugButton(
                        'Indexes',
                        Icons.list,
                        () => DebugHelper.openFirebaseConsole(
                            FirebaseDebugType.indexes),
                      ),
                      _buildDebugButton(
                        'Security Rules',
                        Icons.security,
                        () => DebugHelper.openFirebaseConsole(
                            FirebaseDebugType.rules),
                      ),
                      _buildDebugButton(
                        'Usage Stats',
                        Icons.analytics,
                        () => DebugHelper.openFirebaseConsole(
                            FirebaseDebugType.usage),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Collection Links',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildDebugButton(
                        'Conversations',
                        Icons.chat,
                        () => DebugHelper.openFirebaseConsole(
                          FirebaseDebugType.collection,
                          'Conversations',
                        ),
                      ),
                      _buildDebugButton(
                        'Messages',
                        Icons.message,
                        () => DebugHelper.openFirebaseConsole(
                          FirebaseDebugType.collection,
                          'Messages',
                        ),
                      ),
                      _buildDebugButton(
                        'Bookmarks',
                        Icons.bookmark,
                        () => DebugHelper.openFirebaseConsole(
                          FirebaseDebugType.collection,
                          'Bookmarks',
                        ),
                      ),
                      _buildDebugButton(
                        'Properties',
                        Icons.home,
                        () => DebugHelper.openFirebaseConsole(
                          FirebaseDebugType.collection,
                          'Properties',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Debug Actions',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildDebugButton(
                        'Log Project Info',
                        Icons.info,
                        () => DebugHelper.logProjectInfo(),
                      ),
                      _buildDebugButton(
                        'Show Tips',
                        Icons.lightbulb,
                        () => DebugHelper.logDebuggingTips(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '💡 Check browser console for clickable Firebase links',
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDebugButton(
    String label,
    IconData icon,
    VoidCallback onPressed,
  ) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red.shade100,
        foregroundColor: Colors.red.shade700,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        textStyle: const TextStyle(fontSize: 12),
      ),
    );
  }
}

class DebugFAB extends StatelessWidget {
  const DebugFAB({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    return FloatingActionButton(
      mini: true,
      backgroundColor: Colors.red,
      onPressed: () => _showDebugDialog(context),
      child: const Icon(Icons.bug_report, color: Colors.white),
    );
  }

  void _showDebugDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.bug_report, color: Colors.red),
            SizedBox(width: 8),
            Text('Debug Console'),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Quick Firebase Console Access:'),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildQuickButton(
                    'Firestore',
                    Icons.storage,
                    () => DebugHelper.openFirebaseConsole(
                        FirebaseDebugType.general),
                  ),
                  _buildQuickButton(
                    'Indexes',
                    Icons.list,
                    () => DebugHelper.openFirebaseConsole(
                        FirebaseDebugType.indexes),
                  ),
                  _buildQuickButton(
                    'Chat',
                    Icons.chat,
                    () => DebugHelper.openFirebaseConsole(
                      FirebaseDebugType.collection,
                      'Conversations',
                    ),
                  ),
                  _buildQuickButton(
                    'Messages',
                    Icons.message,
                    () => DebugHelper.openFirebaseConsole(
                      FirebaseDebugType.collection,
                      'Messages',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  DebugHelper.logProjectInfo();
                  DebugHelper.logDebuggingTips();
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.info),
                label: const Text('Log Debug Info to Console'),
              ),
            ],
          ),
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

  Widget _buildQuickButton(
    String label,
    IconData icon,
    VoidCallback onPressed,
  ) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red.shade100,
        foregroundColor: Colors.red.shade700,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        textStyle: const TextStyle(fontSize: 12),
      ),
    );
  }
}
