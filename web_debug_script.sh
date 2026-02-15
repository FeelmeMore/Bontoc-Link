#!/bin/zsh

# Web Notification Debug Script for Bontoc Link
# This script helps debug and test the notification system on web deployment

echo "🌐 BONTOC LINK WEB NOTIFICATION TESTING SCRIPT"
echo "═══════════════════════════════════════════════"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Project directory
PROJECT_DIR="/Users/wendevlife/AndroidStudioProjects/Bontoc Link-House and Venue Finder"

cd "$PROJECT_DIR" || {
    echo "${RED}❌ Error: Could not navigate to project directory${NC}"
    exit 1
}

echo "${BLUE}📂 Current directory: $(pwd)${NC}"

# Function to print section headers
print_header() {
    echo ""
    echo "${BLUE}$1${NC}"
    echo "${BLUE}$(printf '%.0s─' {1..${#1}})${NC}"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Step 1: Environment Check
print_header "🔍 ENVIRONMENT CHECK"

if command_exists flutter; then
    echo "${GREEN}✅ Flutter is installed${NC}"
    flutter --version | head -n 1
else
    echo "${RED}❌ Flutter is not installed${NC}"
    exit 1
fi

if command_exists firebase; then
    echo "${GREEN}✅ Firebase CLI is installed${NC}"
    firebase --version
else
    echo "${YELLOW}⚠️  Firebase CLI is not installed. Install with: npm install -g firebase-tools${NC}"
fi

# Step 2: Clean and Get Dependencies
print_header "🧹 CLEANING PROJECT"

echo "${BLUE}Cleaning Flutter project...${NC}"
flutter clean

echo "${BLUE}Getting dependencies...${NC}"
flutter pub get

# Step 3: Build for Web Debug
print_header "🔨 BUILDING FOR WEB (DEBUG)"

echo "${BLUE}Building web debug version with enhanced logging...${NC}"
flutter build web --debug --source-maps --dart-define=DEBUG=true

if [ $? -eq 0 ]; then
    echo "${GREEN}✅ Web debug build completed successfully${NC}"
else
    echo "${RED}❌ Web debug build failed${NC}"
    exit 1
fi

# Step 4: Check Firebase Configuration
print_header "🔥 FIREBASE CONFIGURATION CHECK"

if [ -f "firestore.indexes.json" ]; then
    echo "${GREEN}✅ Firestore indexes file found${NC}"
    echo "${BLUE}Notification indexes:${NC}"
    grep -A 20 "ChatNotifications" firestore.indexes.json | head -20
else
    echo "${RED}❌ Firestore indexes file not found${NC}"
fi

if [ -f "firebase.json" ]; then
    echo "${GREEN}✅ Firebase configuration found${NC}"
else
    echo "${YELLOW}⚠️  Firebase configuration not found${NC}"
fi

# Step 5: Deploy Firestore Indexes
print_header "📊 DEPLOYING FIRESTORE INDEXES"

if command_exists firebase; then
    echo "${BLUE}Deploying Firestore indexes...${NC}"
    firebase deploy --only firestore:indexes
    
    if [ $? -eq 0 ]; then
        echo "${GREEN}✅ Firestore indexes deployed successfully${NC}"
    else
        echo "${YELLOW}⚠️  Index deployment may have failed. Check Firebase console.${NC}"
    fi
else
    echo "${YELLOW}⚠️  Firebase CLI not available. Please deploy indexes manually.${NC}"
fi

# Step 6: Run Local Development Server
print_header "🌐 STARTING LOCAL WEB SERVER"

echo "${BLUE}Starting Flutter web development server...${NC}"
echo "${YELLOW}💡 This will start the server on http://localhost:8080${NC}"
echo "${YELLOW}💡 Press Ctrl+C to stop the server${NC}"
echo ""
echo "${GREEN}🔧 WEB DEBUGGING INSTRUCTIONS:${NC}"
echo "1. Open http://localhost:8080 in your browser"
echo "2. Login as a client or landlord"
echo "3. Go to Notifications page"
echo "4. Look for the orange bug button (🐛) to test notifications"
echo "5. Open browser Developer Tools (F12) and check Console tab"
echo "6. Look for debug logs with 🔔 and 🌐 emojis"
echo "7. Click Firebase console links in the debug output"
echo ""
echo "${BLUE}📱 TEST NOTIFICATION FEATURES:${NC}"
echo "• Send messages between users"
echo "• Check if notifications appear"
echo "• Test notification marking as read"
echo "• Verify real-time updates"
echo ""
echo "${BLUE}🔗 QUICK FIREBASE LINKS:${NC}"
echo "• Main Console: https://console.firebase.google.com/project/bontocdb/firestore"
echo "• Notifications: https://console.firebase.google.com/project/bontocdb/firestore/data/ChatNotifications"
echo "• Indexes: https://console.firebase.google.com/project/bontocdb/firestore/indexes"
echo ""

# Step 7: Optional Production Build
print_header "🚀 PRODUCTION BUILD (OPTIONAL)"

echo "${YELLOW}Do you want to build for production deployment? (y/N)${NC}"
read -r response

if [[ "$response" =~ ^[Yy]$ ]]; then
    echo "${BLUE}Building production web version...${NC}"
    flutter build web --release
    
    if [ $? -eq 0 ]; then
        echo "${GREEN}✅ Production build completed successfully${NC}"
        echo "${BLUE}📦 Build output is in: build/web/${NC}"
        echo "${BLUE}🌐 You can deploy this to any web hosting service${NC}"
        
        if command_exists firebase; then
            echo "${YELLOW}Deploy to Firebase Hosting? (y/N)${NC}"
            read -r deploy_response
            
            if [[ "$deploy_response" =~ ^[Yy]$ ]]; then
                echo "${BLUE}Deploying to Firebase Hosting...${NC}"
                firebase deploy --only hosting
            fi
        fi
    else
        echo "${RED}❌ Production build failed${NC}"
    fi
fi

echo ""
echo "${GREEN}🎉 SETUP COMPLETE!${NC}"
echo "${BLUE}Start the development server with: flutter run -d chrome --web-port 8080${NC}"
echo "${BLUE}Or serve the production build with: firebase serve --only hosting${NC}"