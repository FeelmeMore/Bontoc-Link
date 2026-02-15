class BookmarkManager {
  static final List<Map<String, String>> _bookmarks = [];

  static List<Map<String, String>> get bookmarks => _bookmarks;

  static void addBookmark(Map<String, String> property) {
    if (!_bookmarks.contains(property)) {
      _bookmarks.add(property);
    }
  }

  static void removeBookmark(Map<String, String> property) {
    _bookmarks.remove(property);
  }

  static bool isBookmarked(Map<String, String> property) {
    return _bookmarks.contains(property);
  }
}
