import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/review.dart';
import '../services/review_service.dart';

class ReviewForm extends StatefulWidget {
  final String revieweeId;
  final String? transactionId;
  final String revieweeName;
  final UserType? revieweeType;
  final ReviewService reviewService;
  final VoidCallback? onReviewSubmitted;
  final String? revieweeRole;

  const ReviewForm({
    super.key,
    required this.revieweeId,
    required this.revieweeName,
    required this.reviewService,
    this.transactionId,
    this.revieweeType,
    this.onReviewSubmitted,
    this.revieweeRole,
  });

  @override
  State<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  int _rating = 5;
  final _commentController = TextEditingController();
  bool _isLoading = false;
  UserType? _revieweeType;

  // Category ratings based on user type
  Map<String, double> _categoryRatings = {};

  @override
  void initState() {
    super.initState();
    _initializeCategoryRatings();
  }

  void _initializeCategoryRatings() {
    _revieweeType = widget.revieweeType;
    if (_revieweeType != null) {
      for (String category in _revieweeType!.reviewCategories) {
        _categoryRatings[category] = 5.0;
      }
    } else {
      // Default categories if type is unknown
      _categoryRatings = {
        'Quality': 5.0,
        'Communication': 5.0,
        'Reliability': 5.0,
        'Value': 5.0,
      };
    }
  }

  Widget _buildStarRating() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Overall Rating',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (index) {
            return GestureDetector(
              onTap: () => setState(() => _rating = index + 1),
              child: Icon(
                index < _rating ? Icons.star : Icons.star_border,
                color: Colors.amber,
                size: 32,
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(
            _getRatingText(_rating),
            style: TextStyle(
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  String _getRatingText(int rating) {
    switch (rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very Good';
      case 5:
        return 'Excellent';
      default:
        return '';
    }
  }

  Widget _buildCategoryRating(String category) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              category,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            Text(
              '${_categoryRatings[category]!.toInt()}/5',
              style: TextStyle(
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: Colors.amber,
            thumbColor: Colors.amber,
            overlayColor: Colors.amber.withOpacity(0.2),
            trackHeight: 4,
          ),
          child: Slider(
            value: _categoryRatings[category]!,
            min: 1,
            max: 5,
            divisions: 4,
            onChanged: (value) {
              setState(() => _categoryRatings[category] = value);
            },
          ),
        ),
      ],
    );
  }

  Future<void> _submitReview() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final review = Review(
        id: const Uuid().v4(),
        reviewerId: '', // Will be set by service
        revieweeId: widget.revieweeId,
        rating: _rating,
        categoryRatings: _categoryRatings,
        comment: _commentController.text.trim().isEmpty 
            ? null 
            : _commentController.text.trim(),
        transactionId: widget.transactionId,
        reviewerName: 'Current User', // Placeholder - not used in DB insert
        revieweeName: widget.revieweeName,
        reviewerType: 'user', // Will be updated by service
        revieweeType: widget.revieweeRole ?? 'user',
      );

      await widget.reviewService.submitReview(review);
      
      if (mounted) {
        widget.onReviewSubmitted?.call();
        Navigator.of(context).pop(true);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                const Text('Review submitted successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text('Failed to submit review: ${e.toString()}')),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    _revieweeType?.icon ?? '👤',
                    style: const TextStyle(fontSize: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Write a Review',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'for ${widget.revieweeName}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            
            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStarRating(),
                    const SizedBox(height: 24),
                    
                    if (_categoryRatings.isNotEmpty) ...[
                      const Text(
                        'Category Ratings',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                      ),
                      const SizedBox(height: 12),
                      ..._categoryRatings.keys.map((category) => 
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: _buildCategoryRating(category),
                        )
                      ),
                      const SizedBox(height: 20),
                    ],
                    
                    const Text(
                      'Comments',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _commentController,
                      decoration: InputDecoration(
                        hintText: 'Share your experience... (Optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Theme.of(context).primaryColor),
                        ),
                      ),
                      maxLines: 4,
                      maxLength: 500,
                    ),
                  ],
                ),
              ),
            ),
            
            // Actions
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submitReview,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text('Submit Review'),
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

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }
}