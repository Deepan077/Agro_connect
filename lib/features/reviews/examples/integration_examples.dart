import 'package:flutter/material.dart';
import 'package:agro_connect/features/reviews/reviews.dart';

/// Example of how to integrate reviews into your existing screens
class ProfileScreenWithReviews extends StatelessWidget {
  final String userId;
  final String userName;
  final String? userType;

  const ProfileScreenWithReviews({
    super.key,
    required this.userId,
    required this.userName,
    this.userType,
  });

  @override
  Widget build(BuildContext context) {
    final reviewUserType = ReviewIntegration.getUserTypeFromString(userType);
    
    return Scaffold(
      appBar: AppBar(
        title: Text('$userName\'s Profile'),
        actions: [
          // Quick access to write a review
          IconButton(
            onPressed: () => ReviewIntegration.showQuickReviewSheet(
              context,
              userId: userId,
              userName: userName,
              userType: reviewUserType,
            ),
            icon: const Icon(Icons.rate_review),
            tooltip: 'Write Review',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Header
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Theme.of(context).primaryColor,
                      child: Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      userName,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (reviewUserType != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '${reviewUserType.icon} ${reviewUserType.name}',
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    
                    // Rating widget
                    ReviewIntegration.buildFullRating(userId, showDetails: true),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => ReviewIntegration.showReviewForm(
                      context,
                      revieweeId: userId,
                      revieweeName: userName,
                      revieweeType: reviewUserType,
                    ),
                    icon: const Icon(Icons.rate_review),
                    label: const Text('Write Review'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => ReviewIntegration.showUserReviews(
                      context,
                      userId: userId,
                      userName: userName,
                      userType: reviewUserType,
                      canWriteReview: true,
                    ),
                    icon: const Icon(Icons.reviews),
                    label: const Text('View Reviews'),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Recent Reviews Section
            const Text(
              'Recent Reviews',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            
            // Reviews list (limited to 3 recent reviews)
            SizedBox(
              height: 300,
              child: ReviewsList(
                userId: userId,
                reviewService: ReviewService(),
                showSummary: false,
              ),
            ),
            
            const SizedBox(height: 16),
            
            // View all reviews button
            Center(
              child: TextButton.icon(
                onPressed: () => ReviewIntegration.showUserReviews(
                  context,
                  userId: userId,
                  userName: userName,
                  userType: reviewUserType,
                  canWriteReview: true,
                ),
                icon: const Icon(Icons.arrow_forward),
                label: const Text('View All Reviews'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Example of how to add reviews to a user list (like farmers, workers, etc.)
class UserListWithReviews extends StatelessWidget {
  final List<Map<String, dynamic>> users;

  const UserListWithReviews({super.key, required this.users});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Users'),
      ),
      body: ListView.builder(
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];
          final userType = ReviewIntegration.getUserTypeFromString(user['user_type']);
          
          return ReviewIntegration.buildUserListTile(
            userId: user['id'] ?? '',
            userName: user['name'] ?? 'Unknown',
            avatarUrl: user['avatar_url'],
            userType: userType,
            subtitle: user['description'] ?? userType?.name,
            showRating: true,
            showReviewButton: true,
            onTap: () {
              // Navigate to user profile
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProfileScreenWithReviews(
                    userId: user['id'],
                    userName: user['name'] ?? 'Unknown',
                    userType: user['user_type'],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Example of marketplace item with seller reviews
class MarketplaceItemWithReviews extends StatelessWidget {
  final Map<String, dynamic> item;

  const MarketplaceItemWithReviews({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final seller = item['seller'] ?? {};
    final sellerType = ReviewIntegration.getUserTypeFromString(seller['user_type']);
    
    return Scaffold(
      appBar: AppBar(title: Text(item['name'] ?? 'Product')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product details would go here
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['name'] ?? 'Product',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '\$${item['price'] ?? '0'}',
                      style: const TextStyle(fontSize: 20, color: Colors.green),
                    ),
                    if (item['description'] != null) ...[
                      const SizedBox(height: 12),
                      Text(item['description']),
                    ],
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Seller information with reviews
            const Text(
              'Seller Information',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            
            ReviewIntegration.buildProfileCard(
              userId: seller['id'] ?? '',
              userName: seller['name'] ?? 'Unknown Seller',
              avatarUrl: seller['avatar_url'],
              userType: sellerType,
              description: 'Seller since ${seller['created_at'] ?? 'Unknown'}',
              showReviewButton: true,
              showRating: true,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProfileScreenWithReviews(
                      userId: seller['id'],
                      userName: seller['name'] ?? 'Unknown',
                      userType: seller['user_type'],
                    ),
                  ),
                );
              },
            ),
            
            const SizedBox(height: 16),
            
            // Purchase button with review integration
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  // After purchase, show quick review option
                  _handlePurchase(context, seller);
                },
                icon: const Icon(Icons.shopping_cart),
                label: const Text('Purchase Now'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  void _handlePurchase(BuildContext context, Map<String, dynamic> seller) {
    // Simulate purchase process
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Purchase Successful!'),
        content: const Text('Your order has been placed successfully.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Show review form after purchase
              ReviewIntegration.showQuickReviewSheet(
                context,
                userId: seller['id'],
                userName: seller['name'] ?? 'Seller',
                userType: ReviewIntegration.getUserTypeFromString(seller['user_type']),
                transactionId: 'transaction_123', // Use actual transaction ID
              );
            },
            child: const Text('Rate Seller'),
          ),
        ],
      ),
    );
  }
}