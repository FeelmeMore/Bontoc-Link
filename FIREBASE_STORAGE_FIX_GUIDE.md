# Firebase Storage Retry Limit Fix Guide

## 🔴 Problem
You're experiencing the following error when running your web app:
```
Error fetching image from Firebase: [firebase_storage/retry-limit-exceeded] 
Firebase Storage: Max retry time for operation exceeded, please try again.
```

## 🎯 Root Causes
1. **Missing CORS Configuration** - Firebase Storage needs CORS configured for web apps
2. **Network Timeout Issues** - Slow connections or large files
3. **Incorrect Storage Bucket URL** - Mismatched bucket configuration
4. **Missing Error Handling** - No retry logic or timeout handling

---

## ✅ Solutions Applied

### **1. CORS Configuration (CRITICAL)**

#### **Step 1: Install Google Cloud SDK**
If you haven't already, install the Google Cloud SDK:
```bash
# macOS
brew install google-cloud-sdk

# Or download from: https://cloud.google.com/sdk/docs/install
```

#### **Step 2: Login to Google Cloud**
```bash
gcloud auth login
```

#### **Step 3: Set Your Project**
```bash
gcloud config set project bontocdb
```

#### **Step 4: Apply CORS Configuration**
A `cors.json` file has been created in your project root. Apply it:
```bash
gsutil cors set cors.json gs://bontocdb.firebasestorage.app
```

#### **Step 5: Verify CORS Configuration**
```bash
gsutil cors get gs://bontocdb.firebasestorage.app
```

---

### **2. Update Firebase Storage Security Rules**

#### **Deploy Storage Rules via Firebase Console:**
1. Go to [Firebase Console](https://console.firebase.google.com/project/bontocdb/storage/rules)
2. Click on **"Rules"** tab
3. Replace the existing rules with the content from `storage.rules` file
4. Click **"Publish"**

#### **Or Deploy via Firebase CLI:**
```bash
# Install Firebase CLI if not already installed
npm install -g firebase-tools

# Login to Firebase
firebase login

# Deploy storage rules
firebase deploy --only storage:rules
```

---

### **3. Code Improvements Applied**

#### **Enhanced PropertiesCard.dart**
- ✅ Added retry logic (up to 3 attempts)
- ✅ Added 10-second timeout per request
- ✅ Exponential backoff between retries
- ✅ Better error logging
- ✅ Fallback to placeholder images

---

## 🧪 Testing the Fix

### **1. Clear Browser Cache**
```bash
# Chrome/Edge (macOS)
Cmd + Shift + Delete

# Firefox (macOS)
Cmd + Shift + Delete
```

### **2. Rebuild Your Web App**
```bash
# Clean build
flutter clean
flutter pub get

# Build for web
flutter build web --release
```

### **3. Run in Development Mode**
```bash
flutter run -d chrome --web-browser-flag="--disable-web-security"
```

### **4. Test the Changes**
1. Open your web app
2. Navigate to pages with property images
3. Check browser console (F12) for any errors
4. Verify images load successfully

---

## 🔍 Troubleshooting

### **Issue: CORS Still Not Working**

**Check your storage bucket URL:**
```dart
// In firebase_options.dart, verify:
storageBucket: 'bontocdb.firebasestorage.app'
```

**Try alternative CORS configuration for development:**
```bash
# Create a development-only CORS config
echo '[{"origin":["http://localhost:*"],"method":["GET"],"maxAgeSeconds":3600}]' > cors-dev.json
gsutil cors set cors-dev.json gs://bontocdb.firebasestorage.app
```

---

### **Issue: Images Still Not Loading**

**Check Firebase Storage Console:**
1. Go to [Firebase Storage](https://console.firebase.google.com/project/bontocdb/storage)
2. Verify files exist in the correct paths
3. Check file permissions

**Verify storage bucket in code:**
```dart
// Check if paths are correct:
debugPrint('Storage path: ${property.coverImage}');
debugPrint('Storage bucket: ${FirebaseStorage.instance.bucket}');
```

---

### **Issue: Timeout Errors Persist**

**Increase timeout duration:**
In `PropertiesCard.dart`, change:
```dart
.timeout(const Duration(seconds: 10))
// to
.timeout(const Duration(seconds: 30))
```

**Check your internet connection:**
```bash
# Test Firebase Storage connectivity
curl -I https://firebasestorage.googleapis.com/v0/b/bontocdb.firebasestorage.app/o/test
```

---

## 📊 Monitoring

### **Check Firebase Storage Usage**
1. Go to [Firebase Console - Storage Usage](https://console.firebase.google.com/project/bontocdb/storage/usage)
2. Monitor download bandwidth
3. Check for rate limiting

### **Browser Console Debugging**
Watch for these messages in browser console:
- ✅ `Attempt 1/2 failed for <path>` - Normal retry behavior
- ✅ `All retries failed for image: <path>` - Check specific file
- ❌ Persistent CORS errors - CORS not configured properly

---

## 🚀 Production Deployment

### **Before Deploying:**
1. ✅ Ensure CORS is configured on production bucket
2. ✅ Deploy storage rules to production
3. ✅ Test with production Firebase project
4. ✅ Use HTTPS for hosting

### **Recommended Hosting CORS Headers:**
If using Firebase Hosting, add to `firebase.json`:
```json
{
  "hosting": {
    "headers": [
      {
        "source": "**",
        "headers": [
          {
            "key": "Access-Control-Allow-Origin",
            "value": "*"
          },
          {
            "key": "Access-Control-Allow-Methods",
            "value": "GET, POST, OPTIONS"
          }
        ]
      }
    ]
  }
}
```

---

## 💡 Best Practices

### **1. Image Optimization**
- Compress images before upload
- Use appropriate image formats (WebP for web)
- Consider using Cloud Storage CDN

### **2. Error Handling**
- Always provide fallback images
- Implement proper loading states
- Log errors for monitoring

### **3. Performance**
- Cache download URLs when possible
- Use lazy loading for images
- Implement pagination for large lists

---

## 📚 Additional Resources

- [Firebase Storage CORS Configuration](https://firebase.google.com/docs/storage/web/download-files#cors_configuration)
- [Firebase Storage Security Rules](https://firebase.google.com/docs/storage/security)
- [Flutter Web Deployment](https://docs.flutter.dev/deployment/web)

---

## ✨ Summary

**Files Modified:**
- ✅ `lib/widgets/PropertiesCard.dart` - Added retry logic and timeout
- ✅ `cors.json` - Created CORS configuration
- ✅ `storage.rules` - Created security rules

**Next Steps:**
1. Apply CORS configuration using `gsutil` command
2. Deploy storage rules via Firebase Console or CLI
3. Rebuild and test your web app
4. Monitor browser console for any remaining errors

**Need Help?**
- Check [Firebase Status](https://status.firebase.google.com/)
- Review [Firebase Storage Quotas](https://firebase.google.com/docs/storage/quotas-pricing)
- Verify your Firebase project billing is active
