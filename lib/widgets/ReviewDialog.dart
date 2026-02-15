import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/Property.dart';
import '../data/Reviews.dart';
import '../data/session.dart';

class ReviewDialog extends StatefulWidget {
  final Property property;
  final VoidCallback? onReviewAdded;

  const ReviewDialog({
    super.key,
    required this.property,
    this.onReviewAdded,
  });

  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  final TextEditingController _commentController = TextEditingController();
  int _rating = 5;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    final user = Session.currentUser;
    if (user == null) {
      _showSnackBar('Please log in to submit a review', isError: true);
      return;
    }

    final comment = _commentController.text.trim();
    if (comment.isEmpty) {
      _showSnackBar('Please enter a comment', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final reviewId = const Uuid().v4();

      final reviewData = {
        'id': reviewId,
        'propertyId': widget.property.id,
        'clientName': user.displayName.isNotEmpty ? user.displayName : user.email,
        'rating': _rating,
        'comment': comment,
        'timestamp': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('Properties')
          .doc(widget.property.id)
          .collection('Reviews')
          .doc(reviewId)
          .set(reviewData);

      final propertyDoc = await FirebaseFirestore.instance
          .collection('Properties')
          .doc(widget.property.id)
          .get();

      if (propertyDoc.exists) {
        final ownerId = propertyDoc['OwnerID'] ?? '';
        final propertyTitle = propertyDoc['Title'] ?? 'Property';

        if (ownerId.isNotEmpty) {
          await FirebaseFirestore.instance.collection("Notifications").add({
            'userId': ownerId,
            'title': 'New Review Received',
            'message': '${reviewData['clientName']} left a $_rating-star review for "$propertyTitle".',
            'timestamp': FieldValue.serverTimestamp(),
            'isRead': false,
            'propertyId': widget.property.id,
            'reviewId': reviewId,
            'type': 'review',
          });
        }
      }

      widget.onReviewAdded?.call();

      if (mounted) {
        Navigator.of(context).pop();
        _showSnackBar('Review submitted successfully!');
      }
    } catch (e) {
      print('Error submitting review: $e');
      _showSnackBar('Failed to submit review. Please try again.', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Column(
        children: [
          Text(
            'Review Property',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.grey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.property.title,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isDark ? Colors.grey[300] : Colors.grey[600],
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rating',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (index) {
                return GestureDetector(
                  onTap: () => setState(() => _rating = index + 1),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Icon(
                      index < _rating ? Icons.star : Icons.star_border,
                      size: 32,
                      color: Colors.amber,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            Text(
              'Comment',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _commentController,
              maxLines: 4,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: 'Share your experience with this property...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.primaryColor, width: 2),
                ),
                counterText: '${_commentController.text.length}/500',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600]),
          ),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submitReview,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                )
              : const Text('Submit Review'),
        ),
      ],
    );
  }
}
