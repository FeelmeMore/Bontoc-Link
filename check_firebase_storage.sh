#!/bin/bash

echo "🔍 Firebase Storage Diagnostic Tool"
echo "===================================="
echo ""

# Check if gsutil is installed
if ! command -v gsutil &> /dev/null; then
    echo "❌ gsutil is not installed"
    echo ""
    echo "📦 Install Google Cloud SDK:"
    echo "   brew install google-cloud-sdk"
    echo ""
    exit 1
fi

echo "✅ gsutil is installed"
echo ""

# Check authentication
echo "🔐 Checking authentication..."
if gcloud auth list --filter="status:ACTIVE" --format="value(account)" | grep -q "@"; then
    ACCOUNT=$(gcloud auth list --filter="status:ACTIVE" --format="value(account)")
    echo "✅ Authenticated as: $ACCOUNT"
else
    echo "❌ Not authenticated with Google Cloud"
    echo ""
    echo "🔑 To authenticate, run:"
    echo "   gcloud auth login"
    echo ""
    exit 1
fi

echo ""

# Check project
echo "📁 Checking project configuration..."
PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
if [ "$PROJECT_ID" = "bontocdb" ]; then
    echo "✅ Project is set to: $PROJECT_ID"
else
    echo "⚠️  Project is set to: $PROJECT_ID"
    echo "   Expected: bontocdb"
    echo ""
    echo "🔧 To set project, run:"
    echo "   gcloud config set project bontocdb"
    echo ""
fi

echo ""

# Check CORS configuration
echo "🌐 Checking CORS configuration..."
if gsutil cors get gs://bontocdb.firebasestorage.app 2>/dev/null | grep -q "origin"; then
    echo "✅ CORS is configured"
    echo ""
    echo "Current CORS configuration:"
    gsutil cors get gs://bontocdb.firebasestorage.app
else
    echo "❌ CORS is NOT configured"
    echo ""
    echo "🔧 To configure CORS, run:"
    echo "   gsutil cors set cors.json gs://bontocdb.firebasestorage.app"
    echo ""
fi

echo ""
echo "📊 Summary:"
echo "==========="
if [ "$PROJECT_ID" = "bontocdb" ] && gsutil cors get gs://bontocdb.firebasestorage.app 2>/dev/null | grep -q "origin"; then
    echo "✅ Everything looks good!"
    echo ""
    echo "Next steps:"
    echo "1. Run: flutter clean && flutter pub get"
    echo "2. Run: flutter run -d chrome"
    echo "3. Images should now load properly"
else
    echo "⚠️  Some issues found. Follow the instructions above to fix them."
fi
echo ""
