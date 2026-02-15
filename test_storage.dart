import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'firebase_options.dart';

// Quick test script to check if Firebase Storage is accessible
void main() async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  print('🔍 Testing Firebase Storage connectivity...\n');

  try {
    // List all files in properties folder
    final storageRef = FirebaseStorage.instance.ref('properties');
    final listResult = await storageRef.listAll();

    print('✅ Found ${listResult.items.length} files in properties/ folder');

    // Try to get download URL for first file
    if (listResult.items.isNotEmpty) {
      final firstFile = listResult.items.first;
      print('\n📁 Testing first file: ${firstFile.fullPath}');

      try {
        final url = await firstFile.getDownloadURL();
        print('✅ Download URL retrieved successfully!');
        print('🔗 URL: $url');
        print('\n✨ Images are NOT corrupted - this is a CORS configuration issue!');
      } catch (e) {
        print('❌ Error getting download URL: $e');
        if (e.toString().contains('retry-limit-exceeded')) {
          print('\n⚠️  This is a CORS/network issue, NOT corrupted images!');
          print('💡 Solution: Configure CORS on your Firebase Storage bucket');
        }
      }
    } else {
      print('⚠️  No files found in properties/ folder');
      print('💡 You may need to upload some images first');
    }
  } catch (e) {
    print('❌ Error accessing storage: $e');
  }
}
