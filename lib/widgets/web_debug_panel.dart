import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../helpers/web_debug_helper.dart';

class WebDebugPanel extends StatelessWidget {
  const WebDebugPanel({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.all(16),
      child: Card(
        color: Colors.blue.shade50,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ExpansionTile(
          leading: Icon(
            kIsWeb ? Icons.web : Icons.bug_report,
            color: Colors.blue.shade700,
          ),
          title: Text(
            kIsWeb ? 'Web Debug Console' : 'Debug Panel',
            style: TextStyle(
              color: Colors.blue.shade700,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            kIsWeb ? 'Firebase Console & Browser Tools' : 'Debug Tools',
            style: TextStyle(
              color: Colors.blue.shade600,
              fontSize: 12,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWebOptimizedSection(),
                  const SizedBox(height: 16),
                  _buildFirebaseSection(),
                  const SizedBox(height: 16),
                  _buildCollectionSection(),
                  const SizedBox(height: 16),
                  _buildWebToolsSection(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWebOptimizedSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.web, color: Colors.blue.shade700, size: 20),
            const SizedBox(width: 8),
            Text(
              'Web Deployment Tools',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildWebButton(
              'Open Firebase Console',
              Icons.open_in_new,
              () {
                WebDebugHelper.openFirebaseConsoleWeb(WebDebugType.general);
                WebDebugHelper.logWebDeploymentInfo();
              },
              primary: true,
            ),
            _buildWebButton(
              'Browser Console Logs',
              Icons.terminal,
              () {
                WebDebugHelper.setupWebDebugShortcuts();
                _showWebConsoleInstructions();
              },
            ),
            _buildWebButton(
              'Setup Debug Shortcuts',
              Icons.shortcut,
              () => WebDebugHelper.setupWebDebugShortcuts(),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFirebaseSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.storage, color: Colors.orange.shade700, size: 20),
            const SizedBox(width: 8),
            Text(
              'Firebase Console Access',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.orange.shade700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildWebButton(
              'Firestore Database',
              Icons.storage,
              () => WebDebugHelper.openFirebaseConsoleWeb(WebDebugType.general),
            ),
            _buildWebButton(
              'Indexes (IMPORTANT)',
              Icons.list,
              () => WebDebugHelper.openFirebaseConsoleWeb(WebDebugType.indexes),
              important: true,
            ),
            _buildWebButton(
              'Security Rules',
              Icons.security,
              () => WebDebugHelper.openFirebaseConsoleWeb(WebDebugType.rules),
            ),
            _buildWebButton(
              'Usage & Quotas',
              Icons.analytics,
              () => WebDebugHelper.openFirebaseConsoleWeb(WebDebugType.usage),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCollectionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.folder_open, color: Colors.green.shade700, size: 20),
            const SizedBox(width: 8),
            Text(
              'Firestore Collections',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.green.shade700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildWebButton(
              'Conversations',
              Icons.chat,
              () => WebDebugHelper.openFirebaseConsoleWeb(
                WebDebugType.collection,
                'Conversations',
              ),
            ),
            _buildWebButton(
              'Messages',
              Icons.message,
              () => WebDebugHelper.openFirebaseConsoleWeb(
                WebDebugType.collection,
                'Messages',
              ),
            ),
            _buildWebButton(
              'Bookmarks',
              Icons.bookmark,
              () => WebDebugHelper.openFirebaseConsoleWeb(
                WebDebugType.collection,
                'Bookmarks',
              ),
            ),
            _buildWebButton(
              'Properties',
              Icons.home,
              () => WebDebugHelper.openFirebaseConsoleWeb(
                WebDebugType.collection,
                'Properties',
              ),
            ),
            _buildWebButton(
              'Users',
              Icons.people,
              () => WebDebugHelper.openFirebaseConsoleWeb(
                WebDebugType.collection,
                'Users',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWebToolsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.build, color: Colors.purple.shade700, size: 20),
            const SizedBox(width: 8),
            Text(
              'Web Development Tools',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.purple.shade700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildWebButton(
              'Log Web Info',
              Icons.info,
              () => WebDebugHelper.logWebDeploymentInfo(),
            ),
            _buildWebButton(
              'Browser DevTools',
              Icons.developer_mode,
              () => _showWebDevToolsInstructions(),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '💡 Web Deployment Tips:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '• Press F12 to open browser developer tools\n'
                '• Check Console tab for detailed Firebase logs\n'
                '• Use Network tab to monitor Firestore requests\n'
                '• Click debug links in console to open Firebase',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.blue.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWebButton(
    String label,
    IconData icon,
    VoidCallback onPressed, {
    bool primary = false,
    bool important = false,
  }) {
    Color backgroundColor;
    Color foregroundColor;

    if (important) {
      backgroundColor = Colors.red.shade100;
      foregroundColor = Colors.red.shade700;
    } else if (primary) {
      backgroundColor = Colors.blue.shade600;
      foregroundColor = Colors.white;
    } else {
      backgroundColor = Colors.grey.shade100;
      foregroundColor = Colors.grey.shade700;
    }

    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        textStyle: const TextStyle(fontSize: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  void _showWebConsoleInstructions() {
    WebDebugHelper.logWithWebConsole(
      message: 'Web Console Instructions',
      type: WebDebugType.general,
    );

    print('🌐 WEB CONSOLE INSTRUCTIONS:');
    print('1. Press F12 to open Browser Developer Tools');
    print('2. Click on "Console" tab');
    print('3. Look for Firebase debug logs with clickable links');
    print('4. Use Ctrl+Click to open Firebase links in new tabs');
    print('5. Check Network tab for Firestore request details');
    print('─' * 60);
  }

  void _showWebDevToolsInstructions() {
    print('🛠️ WEB DEVELOPER TOOLS GUIDE:');
    print('');
    print('📱 BROWSER DEVELOPER TOOLS (F12):');
    print('  • Console: Debug logs and Firebase links');
    print('  • Network: Firestore API requests and responses');
    print('  • Application: Session storage and local data');
    print('  • Performance: App performance monitoring');
    print('');
    print('🔥 FIREBASE CONSOLE FEATURES:');
    print('  • Firestore Database: View and edit data');
    print('  • Indexes: Create composite indexes for queries');
    print('  • Rules: Configure security rules');
    print('  • Usage: Monitor quotas and performance');
    print('');
    print('⚡ QUICK DEBUGGING WORKFLOW:');
    print('  1. Reproduce the issue in web app');
    print('  2. Check browser console for Firebase errors');
    print('  3. Click auto-generated Firebase links');
    print('  4. Create missing indexes in Firebase console');
    print('  5. Verify fix by testing the feature again');
    print('─' * 60);
  }
}

class WebDebugFAB extends StatelessWidget {
  const WebDebugFAB({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    return FloatingActionButton(
      mini: true,
      backgroundColor: kIsWeb ? Colors.blue.shade600 : Colors.red,
      onPressed: () => _showWebDebugDialog(context),
      child: const Icon(
        kIsWeb ? Icons.web : Icons.bug_report,
        color: Colors.white,
      ),
    );
  }

  void _showWebDebugDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 500,
          constraints: const BoxConstraints(maxHeight: 600),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade600, Colors.blue.shade400],
                  ),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      kIsWeb ? Icons.web : Icons.bug_report,
                      color: Colors.white,
                      size: 24,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            kIsWeb ? 'Web Debug Console' : 'Debug Console',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            kIsWeb
                                ? 'Firebase Console & Browser Tools'
                                : 'Firebase Console Access',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildQuickActions(),
                      const SizedBox(height: 16),
                      if (kIsWeb) _buildWebSpecificActions(),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        WebDebugHelper.logWebDeploymentInfo();
                        Navigator.pop(context);
                      },
                      child: const Text('Log Info & Close'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Firebase Access:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildQuickButton(
              'Firestore Console',
              Icons.storage,
              () => WebDebugHelper.openFirebaseConsoleWeb(WebDebugType.general),
            ),
            _buildQuickButton(
              'Fix Indexes',
              Icons.list,
              () => WebDebugHelper.openFirebaseConsoleWeb(WebDebugType.indexes),
              important: true,
            ),
            _buildQuickButton(
              'Chat Data',
              Icons.chat,
              () => WebDebugHelper.openFirebaseConsoleWeb(
                WebDebugType.collection,
                'Conversations',
              ),
            ),
            _buildQuickButton(
              'Messages',
              Icons.message,
              () => WebDebugHelper.openFirebaseConsoleWeb(
                WebDebugType.collection,
                'Messages',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWebSpecificActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Web Development Tools:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildQuickButton(
              'Browser Console (F12)',
              Icons.terminal,
              () {
                WebDebugHelper.setupWebDebugShortcuts();
                print('💻 Press F12 and check Console tab for enhanced logs');
              },
            ),
            _buildQuickButton(
              'Setup Debug Shortcuts',
              Icons.shortcut,
              () => WebDebugHelper.setupWebDebugShortcuts(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Text(
            '💡 Web Debug Tips:\n'
            '• Open Browser DevTools (F12) for enhanced debugging\n'
            '• Check Console tab for clickable Firebase links\n'
            '• Use Network tab to monitor Firestore requests\n'
            '• Missing indexes show auto-fix links in errors',
            style: TextStyle(
              fontSize: 12,
              color: Colors.blue.shade700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickButton(
    String label,
    IconData icon,
    VoidCallback onPressed, {
    bool important = false,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: important ? Colors.red.shade100 : Colors.blue.shade100,
        foregroundColor: important ? Colors.red.shade700 : Colors.blue.shade700,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        textStyle: const TextStyle(fontSize: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}
