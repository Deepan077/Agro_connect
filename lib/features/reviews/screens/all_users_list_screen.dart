import 'package:flutter/material.dart';
import 'package:agro_connect/features/reviews/reviews.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AllUsersListScreen extends StatefulWidget {
  const AllUsersListScreen({super.key});

  @override
  State<AllUsersListScreen> createState() => _AllUsersListScreenState();
}

class _AllUsersListScreenState extends State<AllUsersListScreen> {
  List<Map<String, dynamic>> allUsers = [];
  bool isLoading = true;
  String selectedUserType = 'All';
  
  final List<String> userTypes = [
    'All',
    'Farmer', 
    'Worker',
    'Equipment Holder',
    'Shop Owner',
    'Buyer'
  ];

  @override
  void initState() {
    super.initState();
    _loadAllUsers();
  }

  Future<void> _loadAllUsers() async {
    setState(() => isLoading = true);
    try {
      // Get all users from your database
      final response = await Supabase.instance.client
          .from('users')
          .select('id, name, role, phone_number, created_at')
          .order('name');
      
      setState(() {
        allUsers = List<Map<String, dynamic>>.from(response);
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading users: $e')),
        );
      }
    }
  }

  List<Map<String, dynamic>> get filteredUsers {
    if (selectedUserType == 'All') return allUsers;
    return allUsers.where((user) {
      final role = user['role']?.toString().toLowerCase() ?? '';
      final filter = selectedUserType.toLowerCase().replaceAll(' ', '');
      
      switch (filter) {
        case 'farmer':
          return role == 'farmer';
        case 'worker':
          return role == 'worker';
        case 'equipmentholder':
          return role == 'equipmentholder' || role == 'equipment holder';
        case 'shopowner':
          return role == 'shopowner' || role == 'shop owner';
        case 'buyer':
          return role == 'buyer';
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Users - Write Reviews'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: userTypes.map((type) {
                  final isSelected = selectedUserType == type;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilterChip(
                      label: Text(type),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() => selectedUserType = type);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAllUsers,
              child: filteredUsers.isEmpty
                  ? const Center(
                      child: Text(
                        'No users found',
                        style: TextStyle(fontSize: 16),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filteredUsers.length,
                      itemBuilder: (context, index) {
                        final user = filteredUsers[index];
                        final userType = ReviewIntegration.getUserTypeFromString(user['role']);
                        
                        return ReviewIntegration.buildUserListTile(
                          userId: user['id'] ?? '',
                          userName: user['name'] ?? 'Unknown User',
                          userType: userType,
                          subtitle: '${user['role'] ?? 'Unknown Role'} • Member since ${_formatDate(user['created_at'])}',
                          showRating: true,
                          showReviewButton: true,
                          onTap: () {
                            // Show user profile with reviews
                            Navigator.pushNamed(
                              context,
                              '/reviews',
                              arguments: {
                                'userId': user['id'],
                                'userName': user['name'] ?? 'Unknown',
                                'userType': userType,
                                'canWriteReview': true,
                              },
                            );
                          },

                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Review Anyone!'),
              content: const Text(
                'Browse through all users in the AgroConnect community and share your experience by writing reviews. '
                'Your honest feedback helps build trust and improves our agricultural network.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Got it!'),
                ),
              ],
            ),
          );
        },
        icon: const Icon(Icons.info),
        label: const Text('How Reviews Work'),
      ),
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.year}';
    } catch (e) {
      return 'Unknown';
    }
  }
}

/// Search widget for finding specific users
class UserSearchDelegate extends SearchDelegate<Map<String, dynamic>?> {
  final List<Map<String, dynamic>> users;

  UserSearchDelegate(this.users);

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        onPressed: () => query = '',
        icon: const Icon(Icons.clear),
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      onPressed: () => close(context, null),
      icon: const Icon(Icons.arrow_back),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return buildSuggestions(context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestions = users.where((user) {
      final name = user['name']?.toString().toLowerCase() ?? '';
      final role = user['role']?.toString().toLowerCase() ?? '';
      final searchQuery = query.toLowerCase();
      
      return name.contains(searchQuery) || role.contains(searchQuery);
    }).toList();

    return ListView.builder(
      itemCount: suggestions.length,
      itemBuilder: (context, index) {
        final user = suggestions[index];
        final userType = ReviewIntegration.getUserTypeFromString(user['role']);
        
        return ReviewIntegration.buildUserListTile(
          userId: user['id'] ?? '',
          userName: user['name'] ?? 'Unknown User',
          userType: userType,
          subtitle: user['role'] ?? 'Unknown Role',
          showRating: true,
          showReviewButton: true,
          onTap: () {
            close(context, user);
            Navigator.pushNamed(
              context,
              '/reviews',
              arguments: {
                'userId': user['id'],
                'userName': user['name'] ?? 'Unknown',
                'userType': userType,
                'canWriteReview': true,
              },
            );
          },
        );
      },
    );
  }
}