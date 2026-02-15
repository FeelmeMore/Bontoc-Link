#!/bin/bash

# Firebase Storage Fix Setup Script
# This script helps fix the Firebase Storage retry-limit-exceeded error

echo "🔥 Firebase Storage Fix Setup"
echo "================================"
echo ""

# Check if Firebase CLI is installed
if ! command -v firebase &> /dev/null; then
    echo "❌ Firebase CLI not found. Installing..."
    npm install -g firebase-tools
else
    echo "✅ Firebase CLI found"
fi

echo ""
echo "📋 Step 1: Login to Firebase"
echo "================================"
firebase login

echo ""
echo "📋 Step 2: Set Firebase Project"
echo "================================"
firebase use bontocdb

echo ""
echo "📋 Step 3: Deploy Storage Rules"
echo "================================"
firebase deploy --only storage:rules

echo ""
echo "🎉 Setup Complete!"
echo "================================"
echo ""
echo "⚠️  IMPORTANT: CORS Configuration Required"
echo ""
echo "The CORS configuration cannot be applied via Firebase CLI."
echo "You need to use Google Cloud SDK (gsutil) or manually configure it."
echo ""
echo "Option 1: Install Google Cloud SDK (Recommended)"
echo "  1. Install: brew install google-cloud-sdk"
echo "  2. Login: gcloud auth login"
echo "  3. Set project: gcloud config set project bontocdb"
echo "  4. Apply CORS: gsutil cors set cors.json gs://bontocdb.firebasestorage.app"
echo ""
echo "Option 2: Manual Configuration via Firebase Console"
echo "  1. Go to: https://console.firebase.google.com/project/bontocdb/storage"
echo "  2. This option is limited - gsutil is strongly recommended"
echo ""
echo "Next Steps:"
echo "  1. Complete CORS configuration (see above)"
echo "  2. Run: flutter clean && flutter pub get"
echo "  3. Run: flutter run -d chrome"
echo "  4. Check browser console for any remaining errors"
echo ""
