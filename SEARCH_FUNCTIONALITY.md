# Search Functionality Documentation

This document explains the search functionality implemented in the Bontoc Link property finder app.

## 🔍 **Features Implemented**

### **Address Search**
- ✅ **Real-time Search**: Search as you type with debouncing (500ms delay)
- ✅ **Global Coverage**: Uses OpenStreetMap Nominatim for worldwide address search
- ✅ **Smart Results**: Up to 5 relevant results per search
- ✅ **Location Bias**: Prioritizes results near Bontoc area when possible
- ✅ **User Location Bias**: Uses your location to improve search relevance

### **Search Results**
- ✅ **Formatted Display**: Clean, readable address formatting
- ✅ **Visual Icons**: Different icons for different place types (city, road, building, etc.)
- ✅ **Quick Selection**: Tap any result to zoom to location
- ✅ **Detailed Info**: Shows coordinates, place type, and formatted address

### **Map Integration**
- ✅ **Auto Zoom**: Automatically zooms to appropriate level based on place type
- ✅ **Smart Zoom Levels**:
  - Cities/Municipalities: Zoom 12
  - Villages/Towns: Zoom 14
  - Suburbs/Neighborhoods: Zoom 15
  - Roads/Streets: Zoom 16
  - Houses/Buildings: Zoom 18

### **Route Integration**
- ✅ **Get Directions**: Direct route planning from search results
- ✅ **Visual Routes**: Shows route line on map
- ✅ **Distance/Time**: Displays travel information

## 🛠️ **Technical Implementation**

### **Search Service**
Uses `OpenStreetService` class which integrates with OpenStreetMap Nominatim API:
- **Endpoint**: `https://nominatim.openstreetmap.org/search`
- **Format**: JSON with address details
- **Limit**: 5 results per search
- **Features**: Address details, coordinates, place classification

### **Search Helper Architecture**
- **SearchHelper**: Singleton class managing search operations
- **SearchLocation**: Data model for search results
- **SearchResult**: Result wrapper with success/error handling
- **SearchResultsList**: UI widget for displaying results

### **Key Components**

#### **SearchHelper Methods:**
```dart
Future<SearchResult> searchAddress(String query)
Future<SearchResult> searchAddressWithBias(String query, LatLng biasLocation)
double getZoomLevelForPlace(String placeType)
```

#### **Smart Features:**
- **Debounced Search**: Prevents excessive API calls
- **Location Bias**: Uses user location to improve relevance
- **Error Handling**: Graceful fallbacks and user feedback
- **Result Formatting**: Clean, readable address display

## 📱 **User Interface**

### **Search Field**
- **Enhanced Design**: White background with shadow
- **Visual Indicators**: Loading spinner, clear button
- **Smart Placeholder**: "Search for places, addresses..."
- **Real-time Feedback**: Shows search progress

### **Search Results Panel**
- **Dropdown Style**: Appears below search field
- **Result Count**: Shows number of results found
- **Formatted Items**: Icon, title, and address for each result
- **Quick Actions**: Tap to select, X to dismiss

### **Location Info Dialog**
- **Comprehensive Details**: Address, coordinates, place type
- **Action Buttons**: Close, Get Directions
- **Integration**: Works with existing route system

## 🌍 **Search Coverage**

### **Supported Locations**
- **Worldwide**: OpenStreetMap covers the entire globe
- **High Quality**: Detailed coverage for urban and rural areas
- **Local Focus**: Biased toward Bontoc, Mountain Province, Philippines
- **Multiple Languages**: Supports various address formats

### **Place Types Recognized**
- **Administrative**: Cities, municipalities, villages
- **Infrastructure**: Roads, streets, buildings
- **Commercial**: Shops, amenities, businesses
- **Residential**: Houses, neighborhoods, suburbs

## 🎯 **Usage Examples**

### **Local Searches (Bontoc Area)**
- "Bontoc Municipal Hall"
- "Samoki Elementary School"
- "Poblacion"
- "Central School"

### **General Searches**
- "SM City Baguio"
- "Baguio Cathedral"
- "University of the Philippines Baguio"
- "Burnham Park"

### **Address Searches**
- "123 Main Street, Bontoc"
- "Provincial Capitol, Mountain Province"
- "Chico River, Bontoc"

## ⚡ **Performance Optimizations**

### **Debouncing**
- **500ms Delay**: Prevents excessive API calls while typing
- **Cancellation**: Previous requests cancelled when new search starts
- **Smooth UX**: Responsive but not overwhelming

### **Result Caching** (Future Enhancement)
- Store recent searches locally
- Instant results for repeated queries
- Reduced API calls

### **Progressive Enhancement**
- **Basic Search**: Works without user location
- **Enhanced Search**: Better results with location bias
- **Fallback Handling**: Graceful error recovery

## 🔧 **Configuration**

### **API Settings**
No API key required - uses free OpenStreetMap Nominatim service:
- **Rate Limits**: Respectful usage (debounced requests)
- **Attribution**: Automatically handled by OpenStreetMap
- **Terms**: Follow OpenStreetMap usage policy

### **Customization Options**
- **Result Limit**: Currently set to 5 (configurable)
- **Debounce Delay**: 500ms (adjustable)
- **Zoom Levels**: Customizable per place type
- **Search Bias**: Location-based result prioritization

## 🚀 **Future Enhancements**

### **Potential Improvements**
- **Search History**: Remember recent searches
- **Favorites**: Save frequently searched locations
- **Offline Search**: Cache common local places
- **Voice Search**: Speech-to-text integration
- **Category Filters**: Search by place type (restaurants, schools, etc.)

The search functionality provides a comprehensive address search experience that enhances the property finder app's usability and helps users easily navigate to any location!