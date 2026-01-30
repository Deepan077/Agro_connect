import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/review.dart';
import '../services/review_service.dart';
import '../widgets/reviews_list.dart';
import '../widgets/review_form.dart';

class ReviewsScreen extends StatefulWidget {
  final String userId;
  final String userName;
  final UserType? userType;
  final bool canWriteReview;

  const ReviewsScreen({
    super.key,
    required this.userId,
    required this.userName,
    this.userType,
    this.canWriteReview = false,
  });

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ReviewService _reviewService = ReviewService();
  bool _canReview = false;
  bool _checkingReviewEligibility = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _checkReviewEligibility();
  }

  Future<void> _checkReviewEligibility() async {
    if (!widget.canWriteReview) {
      setState(() => _checkingReviewEligibility = false);
      return;
    }

    try {
      // Get current user ID (you'll need to implement this based on your auth system)
      final currentUserId = 'current_user_id'; // Replace with actual current user ID
      final canReview = await _reviewService.canUserReview(currentUserId, widget.userId);
      
      if (mounted) {
        setState(() {
          _canReview = canReview;
          _checkingReviewEligibility = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _canReview = false;
          _checkingReviewEligibility = false;
        });
      }
    }
  }

  void _showReviewForm() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => ReviewForm(
        revieweeId: widget.userId,
        revieweeName: widget.userName,
        revieweeType: widget.userType,
        reviewService: _reviewService,
        onReviewSubmitted: () {
          // Refresh the reviews list
          setState(() {});
        },
      ),
    );

    if (result == true) {
      // Review was submitted, refresh the screen
      setState(() {
        _canReview = false; // User can no longer review
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.userName}\'s Reviews',
              style: const TextStyle(fontSize: 18),
            ),
            if (widget.userType != null)
              Text(
                widget.userType!.name,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.normal,
                ),
              ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).primaryColor,
                Theme.of(context).primaryColor.withOpacity(0.8),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.reviews),
              text: 'Received Reviews',
            ),
            Tab(
              icon: Icon(Icons.rate_review),
              text: 'Give Review',
            ),
          ],
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
        ),
        actions: [
          // Always show "Browse Users" button
          IconButton(
            onPressed: () {
              Navigator.pushNamed(context, '/all-users-list');
            },
            icon: const Icon(Icons.people_alt),
            tooltip: 'Review Others',
          ),
          if (widget.canWriteReview && !_checkingReviewEligibility)
            _canReview
                ? IconButton(
                    onPressed: _showReviewForm,
                    icon: const Icon(Icons.add_comment),
                    tooltip: 'Write Review',
                  )
                : IconButton(
                    onPressed: null,
                    icon: Icon(
                      Icons.check_circle,
                      color: Colors.green[300],
                    ),
                    tooltip: 'Already Reviewed',
                  ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Received Reviews Tab
          ReviewsList(
            userId: widget.userId,
            reviewService: _reviewService,
            showSummary: true,
          ),
          
          // Give Review Tab - Show all users to review
          _AllUsersToReviewTab(),
        ],
      ),
      floatingActionButton: widget.canWriteReview && !_checkingReviewEligibility && _canReview
          ? FloatingActionButton.extended(
              onPressed: _showReviewForm,
              icon: const Icon(Icons.rate_review),
              label: const Text('Write Review'),
              backgroundColor: Theme.of(context).primaryColor,
            )
          : null,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}

class _AllUsersToReviewTab extends StatefulWidget {
  @override
  State<_AllUsersToReviewTab> createState() => _AllUsersToReviewTabState();
}

class _AllUsersToReviewTabState extends State<_AllUsersToReviewTab> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _filteredUsers = [];
  bool _isLoading = true;
  String? _error;
  String _selectedRole = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _roles = [
    'All',
    'Farmer',
    'Buyer', 
    'Worker',
    'Shop Owner',
    'Equipment Holder'
  ];

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final currentUserId = _supabase.auth.currentUser?.id;
      if (currentUserId == null) {
        throw Exception('User not authenticated');
      }

      final response = await _supabase
          .from('users')
          .select('id, name, role, email')
          .neq('id', currentUserId);

      if (mounted) {
        setState(() {
          _users = List<Map<String, dynamic>>.from(response);
          _filterUsers();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _filterUsers() {
    setState(() {
      _filteredUsers = _users.where((user) {
        final matchesRole = _selectedRole == 'All' || user['role'] == _selectedRole;
        final matchesSearch = _searchQuery.isEmpty ||
            (user['name']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
            (user['email']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
        return matchesRole && matchesSearch;
      }).toList();
    });
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
    _filterUsers();
  }

  void _onRoleChanged(String? role) {
    if (role != null) {
      setState(() {
        _selectedRole = role;
      });
      _filterUsers();
    }
  }

  String _formatRole(String role) {
    // Database already stores properly formatted role names
    return role;
  }

  Future<void> _navigateToWriteReview(Map<String, dynamic> user) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReviewForm(
          revieweeId: user['id'],
          revieweeName: user['name'] ?? 'Unknown User',
          reviewService: ReviewService(),
          revieweeRole: user['role'] ?? 'user',
        ),
      ),
    );

    // Refresh if a review was written
    if (result == true) {
      _loadUsers();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red[300],
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading users',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadUsers,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Search and Filter Section
        Container(
          padding: const EdgeInsets.all(16),
          color: Theme.of(context).cardColor,
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search users...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).scaffoldBackgroundColor,
                ),
                onChanged: _onSearchChanged,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                decoration: InputDecoration(
                  labelText: 'Filter by Role',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).scaffoldBackgroundColor,
                ),
                items: _roles.map((role) {
                  return DropdownMenuItem(
                    value: role,
                    child: Text(role == 'All' ? 'All Roles' : _formatRole(role)),
                  );
                }).toList(),
                onChanged: _onRoleChanged,
              ),
            ],
          ),
        ),
        
        // Users List
        Expanded(
          child: _filteredUsers.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _searchQuery.isNotEmpty || _selectedRole != 'All'
                            ? 'No users found'
                            : 'No users available',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _searchQuery.isNotEmpty || _selectedRole != 'All'
                            ? 'Try adjusting your search or filters'
                            : 'Users will appear here when available',
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadUsers,
                  child: ListView.builder(
                    itemCount: _filteredUsers.length,
                    itemBuilder: (context, index) {
                      final user = _filteredUsers[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context).primaryColor,
                            child: Text(
                              (user['name']?.toString().isNotEmpty == true)
                                  ? user['name'][0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            user['name'] ?? 'Unknown User',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_formatRole(user['role'] ?? 'unknown')),
                              if (user['email'] != null)
                                Text(
                                  user['email'],
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                            ],
                          ),
                          trailing: ElevatedButton.icon(
                            onPressed: () => _navigateToWriteReview(user),
                            icon: const Icon(Icons.rate_review, size: 18),
                            label: const Text('Review'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                          isThreeLine: user['email'] != null,
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}