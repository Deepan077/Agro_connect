import 'package:flutter/material.dart';
import 'package:agro_connect/shared/widgets/daily_status_display_widget.dart';
import 'package:agro_connect/shared/widgets/application_list_widget.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:agro_connect/core/models/job_post.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';
import 'package:agro_connect/core/utils/role_access.dart';
import 'package:agro_connect/core/enums/user_role.dart';

class HireWorkersScreen extends StatefulWidget {
  const HireWorkersScreen({super.key});

  @override
  State<HireWorkersScreen> createState() => _HireWorkersScreenState();
}

class _HireWorkersScreenState extends State<HireWorkersScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Check if user is a farmer
    if (!RoleAccess.hasSpecificRole(context, UserRole.farmer)) {
      return RoleAccess.accessDeniedWidget(context, 'Farmers');
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hire Workers'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.list_alt),
            tooltip: 'My Job Posts',
            onPressed: () => Navigator.pushNamed(context, '/my-job-posts'),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.work), text: 'Browse Jobs'),
            Tab(icon: Icon(Icons.access_time), text: 'Live Status'),
            Tab(icon: Icon(Icons.assignment), text: 'Applications'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _JobPostListTab(
            onRefresh: () {
              // Trigger a refresh of the job list
              setState(() {});
            },
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.live_help,
                              color: Theme.of(context).primaryColor,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Live Worker Availability',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'See real-time availability status of workers in your area. Workers update their status daily to show when they\'re available for work.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Debug button to test applications loading
                ElevatedButton.icon(
                  onPressed: () async {
                    final auth = Provider.of<AuthProvider>(
                      context,
                      listen: false,
                    );
                    final supabase = SupabaseService();
                    final currentUser = auth.currentUser;

                    if (currentUser == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please login first')),
                      );
                      return;
                    }

                    try {
                      debugPrint('=== TESTING APPLICATION LOADING ===');
                      debugPrint(
                        'Current user: ${currentUser.id} - ${currentUser.name}',
                      );
                      debugPrint('User role: ${currentUser.role}');

                      // Run comprehensive tests
                      await supabase.testApplicationsTable();
                      await supabase.testFarmerApplicationRelationship(
                        currentUser.id,
                      );

                      final applications = await supabase
                          .getApplicationsByFarmer(currentUser.id);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Found ${applications.length} applications. Check debug console for details.',
                          ),
                          backgroundColor:
                              applications.isEmpty
                                  ? Colors.orange
                                  : Colors.green,
                        ),
                      );

                      for (var app in applications) {
                        debugPrint(
                          'Application: ${app.id} - Worker: ${app.workerName} - Job: ${app.jobPostId}',
                        );
                      }
                    } catch (error) {
                      debugPrint('Error loading applications: $error');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error: $error'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.bug_report),
                  label: const Text('Test Applications Loading'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                  ),
                ),
                const SizedBox(height: 16),
                const DailyStatusDisplayWidget(
                  filterStatus: null, // Show all statuses for farmers
                ),
              ],
            ),
          ),
          // Application Management Tab
          const ApplicationListWidget(isForFarmer: true),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showPostJobDialog(context),
        tooltip: 'Post Job',
        child: const Icon(Icons.add_business),
      ),
    );
  }

  void _showPostJobDialog(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final supabase = SupabaseService();

    String title = '';
    String description = '';
    String location = '';
    double payRate = 500.0;
    JobCategory category = JobCategory.generalLabor;
    JobUrgency urgency = JobUrgency.medium;
    PayFrequency payFrequency = PayFrequency.hourly;
    DateTime startDate = DateTime.now().add(const Duration(days: 3));

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setState) => AlertDialog(
                  title: const Text('Post a Job'),
                  contentPadding: const EdgeInsets.all(20),
                  content: SizedBox(
                    width: MediaQuery.of(context).size.width * 0.9,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            decoration: const InputDecoration(
                              labelText: 'Job Title',
                              border: OutlineInputBorder(),
                              hintText: 'e.g. Harvesting help needed',
                            ),
                            onChanged: (v) => title = v,
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            decoration: const InputDecoration(
                              labelText: 'Location',
                              border: OutlineInputBorder(),
                              hintText: 'e.g. Village, District',
                            ),
                            onChanged: (v) => location = v,
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            decoration: const InputDecoration(
                              labelText: 'Job Description',
                              border: OutlineInputBorder(),
                            ),
                            maxLines: 3,
                            onChanged: (v) => description = v,
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Pay Rate (₹)',
                              border: OutlineInputBorder(),
                              hintText: '500',
                            ),
                            onChanged:
                                (v) => payRate = double.tryParse(v) ?? payRate,
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<JobCategory>(
                            initialValue: category,
                            decoration: const InputDecoration(
                              labelText: 'Job Category',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (v) => setState(() => category = v!),
                            items:
                                JobCategory.values
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(c.displayText),
                                      ),
                                    )
                                    .toList(),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<JobUrgency>(
                            initialValue: urgency,
                            decoration: const InputDecoration(
                              labelText: 'Urgency',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (v) => setState(() => urgency = v!),
                            items:
                                JobUrgency.values
                                    .map(
                                      (u) => DropdownMenuItem(
                                        value: u,
                                        child: Text(u.displayText),
                                      ),
                                    )
                                    .toList(),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<PayFrequency>(
                            initialValue: payFrequency,
                            decoration: const InputDecoration(
                              labelText: 'Pay Frequency',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (v) => setState(() => payFrequency = v!),
                            items:
                                PayFrequency.values
                                    .map(
                                      (p) => DropdownMenuItem(
                                        value: p,
                                        child: Text(p.displayText),
                                      ),
                                    )
                                    .toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        if (title.trim().isEmpty ||
                            description.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please provide title and description',
                              ),
                            ),
                          );
                          return;
                        }

                        if (location.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please provide location'),
                            ),
                          );
                          return;
                        }

                        final currentUser = auth.currentUser;
                        if (currentUser == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please sign in to post a job'),
                            ),
                          );
                          return;
                        }

                        // Capture the context references before closing dialog
                        final scaffoldMessenger = ScaffoldMessenger.of(context);
                        final navigator = Navigator.of(context);

                        // Close the dialog first
                        navigator.pop();

                        // Show loading indicator
                        scaffoldMessenger.showSnackBar(
                          const SnackBar(content: Text('Posting job...')),
                        );

                        try {
                          // Let the database generate the UUID automatically
                          final job = JobPost(
                            id: '', // Empty ID - database will generate UUID
                            farmerId: currentUser.id,
                            title: title.trim(),
                            description: description.trim(),
                            category: category,
                            requirements: [],
                            location: location.trim(),
                            payRate: payRate,
                            payFrequency: payFrequency,
                            estimatedHours: 8,
                            estimatedDays: 1,
                            startDate: startDate,
                            endDate: null,
                            applicationDeadline: DateTime.now().add(
                              const Duration(days: 7),
                            ),
                            urgency: urgency,
                            status: JobPostStatus.active,
                            maxWorkers: 1,
                            skills: [],
                            contactInfo:
                                currentUser.phoneNumber.isNotEmpty
                                    ? currentUser.phoneNumber
                                    : currentUser.email,
                            providesTransport: false,
                            providesFood: false,
                            providesAccommodation: false,
                            createdAt: DateTime.now(),
                          );

                          debugPrint('Attempting to create job post...');
                          debugPrint('Job data: ${job.toMap()}');

                          // Test connectivity first
                          final connectivityTest =
                              await supabase.testConnectivity();
                          if (!connectivityTest) {
                            if (!mounted) return;
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: const Text(
                                  'No internet connection. Please check your network and try again.',
                                ),
                                backgroundColor: Colors.orange,
                                action: SnackBarAction(
                                  label: 'Retry',
                                  onPressed: () {
                                    // Retry by calling the same method
                                  },
                                ),
                              ),
                            );
                            return;
                          }

                          final success = await supabase.createJobPost(job);
                          debugPrint('Job post creation result: $success');

                          if (success) {
                            if (!mounted) return;
                            Navigator.of(context).pop(); // Close the dialog
                            scaffoldMessenger.showSnackBar(
                              const SnackBar(
                                content: Text('✅ Job posted successfully!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                            // Trigger a refresh of the job list by switching tabs
                            // This is a simple way to force the tab to refresh its data
                            // Switch to the job list tab to show the new post
                            _tabController.animateTo(0);
                          } else {
                            if (!mounted) return;
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: const Text(
                                  '❌ Failed to post job. Please try again.',
                                ),
                                backgroundColor: Colors.red,
                                action: SnackBarAction(
                                  label: 'Retry',
                                  textColor: Colors.white,
                                  onPressed: () {
                                    // You can retry the submission
                                  },
                                ),
                              ),
                            );
                          }
                        } catch (error) {
                          debugPrint('Unexpected error posting job: $error');
                          if (!mounted) return;
                          scaffoldMessenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Unexpected error: ${error.toString()}',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      },
                      child: const Text('Post Job'),
                    ),
                  ],
                ),
          ),
    );
  }
}

class _JobPostListTab extends StatefulWidget {
  final VoidCallback onRefresh;

  const _JobPostListTab({required this.onRefresh});

  @override
  State<_JobPostListTab> createState() => _JobPostListTabState();
}

class _JobPostListTabState extends State<_JobPostListTab> {
  final SupabaseService _supabaseService = SupabaseService();
  List<JobPost> _jobPosts = [];
  bool _isLoading = true;
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _categoryFilters = [
    'All',
    'Harvesting',
    'Planting',
    'Irrigation',
    'Crop Management',
    'Pest Control',
    'Equipment Operation',
    'General Labor',
  ];

  @override
  void initState() {
    super.initState();
    _loadJobPosts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadJobPosts() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final jobPosts = await _supabaseService.getJobPosts();
      if (!mounted) return;

      setState(() {
        _jobPosts = jobPosts;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error loading job posts: $error',
            ), //hhhhhhhhhhhhnnnnnnnnnn
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<JobPost> _getFilteredJobPosts() {
    return _jobPosts.where((jobPost) {
      // Search filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        if (!jobPost.title.toLowerCase().contains(query) &&
            !jobPost.description.toLowerCase().contains(query) &&
            !jobPost.location.toLowerCase().contains(query)) {
          return false;
        }
      }

      // Category filter
      if (_selectedCategory != 'All') {
        if (jobPost.category.displayText != _selectedCategory) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredJobPosts = _getFilteredJobPosts();

    return Column(
      children: [
        // Filter Section
        Container(
          padding: const EdgeInsets.all(16),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search Bar
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search jobs by title, description, location...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon:
                      _searchQuery.isNotEmpty
                          ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                          : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
              const SizedBox(height: 12),

              // Category Filter
              Row(
                children: [
                  Text(
                    'Filter by Category:',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedCategory,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      items:
                          _categoryFilters.map((category) {
                            return DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            );
                          }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedCategory = value!;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Results Summary
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Text(
                '${filteredJobPosts.length} job${filteredJobPosts.length == 1 ? '' : 's'} found',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadJobPosts,
                tooltip: 'Refresh',
              ),
            ],
          ),
        ),

        // Job Posts List
        Expanded(
          child:
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredJobPosts.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                    onRefresh: _loadJobPosts,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filteredJobPosts.length,
                      itemBuilder: (context, index) {
                        final jobPost = filteredJobPosts[index];
                        return _JobPostCard(
                          jobPost: jobPost,
                          onTap: () => _showJobDetails(jobPost),
                        );
                      },
                    ),
                  ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.work_outline, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No job posts found',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your search or filter criteria',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _showJobDetails(JobPost jobPost) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder:
          (context) => DraggableScrollableSheet(
            initialChildSize: 0.9,
            maxChildSize: 0.95,
            minChildSize: 0.5,
            expand: false,
            builder:
                (context, scrollController) => _JobDetailSheet(
                  jobPost: jobPost,
                  scrollController: scrollController,
                ),
          ),
    );
  }
}

class _JobPostCard extends StatelessWidget {
  final JobPost jobPost;
  final VoidCallback onTap;

  const _JobPostCard({required this.jobPost, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                children: [
                  Icon(
                    jobPost.category.icon,
                    color: jobPost.category.color,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          jobPost.title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          jobPost.location,
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: jobPost.urgency.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: jobPost.urgency.color.withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      jobPost.urgency.displayText,
                      style: TextStyle(
                        color: jobPost.urgency.color,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Description
              Text(
                jobPost.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),

              // Pay and Category
              Row(
                children: [
                  Icon(Icons.payments, size: 16, color: Colors.green[600]),
                  const SizedBox(width: 4),
                  Text(
                    '₹${jobPost.payRate}/${jobPost.payFrequency.displayText}',
                    style: TextStyle(
                      color: Colors.green[600],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.category, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(jobPost.category.displayText),
                ],
              ),
              const SizedBox(height: 12),

              // Footer
              Row(
                children: [
                  Text(
                    'Posted ${_timeAgo(jobPost.createdAt)}',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: onTap,
                    child: const Text('View Details'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _timeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }
}

class _JobDetailSheet extends StatelessWidget {
  final JobPost jobPost;
  final ScrollController scrollController;

  const _JobDetailSheet({
    required this.jobPost,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ListView(
        controller: scrollController,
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
          const SizedBox(height: 16),

          // Header
          Row(
            children: [
              Icon(
                jobPost.category.icon,
                color: jobPost.category.color,
                size: 32,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      jobPost.title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      jobPost.location,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Quick Info
          Row(
            children: [
              Expanded(
                child: _buildInfoCard(
                  'Pay Rate',
                  '₹${jobPost.payRate}',
                  jobPost.payFrequency.displayText,
                  Icons.payments,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoCard(
                  'Urgency',
                  jobPost.urgency.displayText,
                  '',
                  Icons.schedule,
                  jobPost.urgency.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Description
          _buildSection(
            'Job Description',
            Icons.description,
            child: Text(
              jobPost.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),

          // Requirements
          if (jobPost.requirements.isNotEmpty)
            _buildSection(
              'Requirements',
              Icons.checklist,
              child: Column(
                children:
                    jobPost.requirements
                        .map(
                          (req) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 6),
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).primaryColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(req)),
                              ],
                            ),
                          ),
                        )
                        .toList(),
              ),
            ),

          // Skills
          if (jobPost.skills.isNotEmpty)
            _buildSection(
              'Required Skills',
              Icons.star,
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children:
                    jobPost.skills
                        .map(
                          (skill) => Chip(
                            label: Text(skill),
                            backgroundColor: Theme.of(
                              context,
                            ).primaryColor.withOpacity(0.1),
                          ),
                        )
                        .toList(),
              ),
            ),

          // Contact Info
          if (jobPost.contactInfo != null)
            _buildSection(
              'Contact Information',
              Icons.contact_phone,
              child: Text(
                jobPost.contactInfo!,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
          if (subtitle.isNotEmpty)
            Text(
              subtitle,
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, IconData icon, {required Widget child}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Colors.blue),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
