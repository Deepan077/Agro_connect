import 'package:flutter/material.dart';
import 'package:agro_connect/features/reviews/reviews.dart';

/// Example screen showing farmers with integrated review system
class FarmersListScreen extends StatefulWidget {
  const FarmersListScreen({super.key});

  @override
  State<FarmersListScreen> createState() => _FarmersListScreenState();
}

class _FarmersListScreenState extends State<FarmersListScreen> {
  // Mock data - replace with actual data from your backend
  final List<Map<String, dynamic>> _farmers = [
    {
      'id': 'farmer_1',
      'name': 'John Smith',
      'location': 'Punjab, India',
      'crops': 'Wheat, Rice, Cotton',
      'experience': '15 years',
      'user_type': 'farmer',
      'avatar_url': null,
      'phone': '+91 98765 43210',
    },
    {
      'id': 'farmer_2', 
      'name': 'Priya Patel',
      'location': 'Gujarat, India',
      'crops': 'Cotton, Sugarcane, Vegetables',
      'experience': '12 years',
      'user_type': 'farmer',
      'avatar_url': null,
      'phone': '+91 98765 43211',
    },
    {
      'id': 'farmer_3',
      'name': 'Rajesh Kumar',
      'location': 'Haryana, India', 
      'crops': 'Wheat, Mustard, Barley',
      'experience': '20 years',
      'user_type': 'farmer',
      'avatar_url': null,
      'phone': '+91 98765 43212',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Farmers'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _farmers.length,
        itemBuilder: (context, index) {
          final farmer = _farmers[index];
          
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: Column(
              children: [
                // Use the review integration helper to build user list tile
                ReviewIntegration.buildUserListTile(
                  userId: farmer['id'],
                  userName: farmer['name'],
                  avatarUrl: farmer['avatar_url'],
                  userType: UserType.farmer,
                  subtitle: '${farmer['location']} • ${farmer['experience']} experience',
                  showRating: true,
                  showReviewButton: true,
                  onTap: () {
                    _showFarmerDetails(context, farmer);
                  },
                ),
                
                // Additional farmer info
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.agriculture, color: Colors.green, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Crops: ${farmer['crops']}',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.phone, color: Colors.blue, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            farmer['phone'],
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      
                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                // Contact farmer
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Calling ${farmer['name']}...'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.phone),
                              label: const Text('Contact'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                // After successful interaction, show review option
                                _showHireOptions(context, farmer);
                              },
                              icon: const Icon(Icons.handshake),
                              label: const Text('Hire'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showFarmerDetails(BuildContext context, Map<String, dynamic> farmer) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              
              // Farmer profile with reviews
              Text(
                farmer['name'],
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                farmer['location'],
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
              
              // Rating widget
              ReviewIntegration.buildFullRating(
                farmer['id'],
                showDetails: true,
              ),
              const SizedBox(height: 20),
              
              // Farmer details
              _buildDetailRow('Experience', farmer['experience']),
              _buildDetailRow('Crops', farmer['crops']),
              _buildDetailRow('Phone', farmer['phone']),
              const SizedBox(height: 20),
              
              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        ReviewIntegration.showUserReviews(
                          context,
                          userId: farmer['id'],
                          userName: farmer['name'],
                          userType: UserType.farmer,
                          canWriteReview: true,
                        );
                      },
                      icon: const Icon(Icons.reviews),
                      label: const Text('View Reviews'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        ReviewIntegration.showReviewForm(
                          context,
                          revieweeId: farmer['id'],
                          revieweeName: farmer['name'],
                          revieweeType: UserType.farmer,
                        );
                      },
                      icon: const Icon(Icons.rate_review),
                      label: const Text('Write Review'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Recent reviews section
              Text(
                'Recent Reviews',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              
              Expanded(
                child: ReviewsList(
                  userId: farmer['id'],
                  reviewService: ReviewService(),
                  showSummary: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  void _showHireOptions(BuildContext context, Map<String, dynamic> farmer) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hire ${farmer['name']}'),
        content: const Text('Select the type of work you want to hire this farmer for:'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _simulateHiring(context, farmer);
            },
            child: const Text('Hire for Seasonal Work'),
          ),
        ],
      ),
    );
  }

  void _simulateHiring(BuildContext context, Map<String, dynamic> farmer) {
    // Simulate hiring process
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hiring Successful!'),
        content: Text('You have successfully hired ${farmer['name']} for seasonal work.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // After hiring, show option to review
              ReviewIntegration.showQuickReviewSheet(
                context,
                userId: farmer['id'],
                userName: farmer['name'],
                userType: UserType.farmer,
                transactionId: 'hire_${DateTime.now().millisecondsSinceEpoch}',
              );
            },
            child: const Text('Rate Experience'),
          ),
        ],
      ),
    );
  }
}