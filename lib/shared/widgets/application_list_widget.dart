import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/models/job_application.dart';
import 'package:agro_connect/core/models/job_post.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';

class ApplicationListWidget extends StatefulWidget {
  final String? jobPostId; // Optional: filter applications for specific job
  final bool isForFarmer; // true for farmer view, false for worker view

  const ApplicationListWidget({
    super.key,
    this.jobPostId,
    this.isForFarmer = true,
  });

  @override
  State<ApplicationListWidget> createState() => _ApplicationListWidgetState();
}

class _ApplicationListWidgetState extends State<ApplicationListWidget> {
  final SupabaseService _supabaseService = SupabaseService();
  List<JobApplication> _applications = [];
  final Map<String, JobPost> _jobPostsCache = {};
  bool _isLoading = true;
  ApplicationStatus? _selectedStatus;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadApplications();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadApplications() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final authProvider = context.read<AuthProvider>();
      final currentUser = authProvider.currentUser;

      if (currentUser == null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
        return;
      }

      List<JobApplication> applications;

      if (widget.jobPostId != null) {
        // Load applications for specific job
        applications = await _supabaseService.getApplicationsForJobPost(
          widget.jobPostId!,
        );
      } else if (widget.isForFarmer) {
        // Load applications for all farmer's jobs
        debugPrint(
          '=== LOADING APPLICATIONS FOR FARMER (ApplicationListWidget) ===',
        );
        debugPrint('Farmer ID: ${currentUser.id}');
        debugPrint('Farmer Name: ${currentUser.name}');
        debugPrint('Farmer Role: ${currentUser.role}');

        // Try direct approach first - get all applications and filter locally
        debugPrint('🔄 Trying direct approach to load applications...');

        try {
          applications = await _supabaseService.getApplicationsByFarmer(
            currentUser.id,
          );
        } catch (error) {
          debugPrint('❌ getApplicationsByFarmer failed: $error');
          // Fallback: try to get all applications and filter manually
          debugPrint('🔄 Falling back to manual filtering...');

          // Get all applications for now (temporary debug approach)
          final allApplications = await _supabaseService.getJobApplications();

          debugPrint('📊 Total applications found: ${allApplications.length}');
          for (var app in allApplications) {
            debugPrint(
              '  📝 App: ${app.id} - Worker: ${app.workerName} - Job: ${app.jobPostId}',
            );
          }

          applications =
              allApplications; // Show all for now to see if any exist
        }

        debugPrint(
          '✅ ApplicationListWidget loaded ${applications.length} applications for farmer',
        );

        if (applications.isEmpty) {
          debugPrint('❌ No applications found - possible reasons:');
          debugPrint('1. No workers have applied to this farmer\'s jobs');
          debugPrint('2. Farmer has no active job posts');
          debugPrint(
            '3. Database relationship issue between jobs and applications',
          );
          debugPrint('4. RLS policy blocking access to applications');
        } else {
          for (var app in applications) {
            debugPrint(
              '  📄 App: ${app.id} - Worker: ${app.workerName} - Job: ${app.jobPostId}',
            );
          }
        }
      } else {
        // Load worker's applications
        applications = await _supabaseService.getApplicationsByWorker(
          currentUser.id,
        );
      }

      // Cache job posts for display
      for (final application in applications) {
        if (!_jobPostsCache.containsKey(application.jobPostId)) {
          final jobPost = await _supabaseService.getJobPost(
            application.jobPostId,
          );
          if (jobPost != null) {
            _jobPostsCache[application.jobPostId] = jobPost;
          }
        }
      }

      if (mounted) {
        setState(() {
          _applications = applications;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading applications: $error'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<JobApplication> _getFilteredApplications() {
    return _applications.where((application) {
      // Search filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final jobPost = _jobPostsCache[application.jobPostId];

        if (!application.workerName.toLowerCase().contains(query) &&
            !application.coverLetter.toLowerCase().contains(query) &&
            !(jobPost?.title.toLowerCase().contains(query) ?? false)) {
          return false;
        }
      }

      // Status filter
      if (_selectedStatus != null && application.status != _selectedStatus) {
        return false;
      }

      return true;
    }).toList();
  }

  Future<void> _updateApplicationStatus(
    JobApplication application,
    ApplicationStatus newStatus, {
    String? notes,
    double? rating,
  }) async {
    final success = await _supabaseService.updateApplicationStatus(
      application.id,
      newStatus,
      farmerNotes: notes,
      rating: rating,
    );

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ Application status updated to ${newStatus.displayText}',
            ),
            backgroundColor: Colors.green,
          ),
        );
        _loadApplications(); // Refresh the list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Failed to update application status'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showApplicationDetails(JobApplication application) {
    final jobPost = _jobPostsCache[application.jobPostId];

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
                (context, scrollController) => ApplicationDetailBottomSheet(
                  application: application,
                  jobPost: jobPost,
                  scrollController: scrollController,
                  isForFarmer: widget.isForFarmer,
                  onStatusUpdate:
                      (status, notes, rating) => _updateApplicationStatus(
                        application,
                        status,
                        notes: notes,
                        rating: rating,
                      ),
                ),
          ),
    );
  }

  void _showBulkActions() {
    // Get selected applications from filtered list
    final filteredApplications = _getFilteredApplications();
    final pendingApplications =
        filteredApplications
            .where((app) => app.status == ApplicationStatus.pending)
            .toList();

    if (pendingApplications.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No pending applications to update')),
      );
      return;
    }

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Bulk Actions'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${pendingApplications.length} pending applications'),
                const SizedBox(height: 16),
                ListTile(
                  leading: Icon(
                    ApplicationStatus.reviewing.icon,
                    color: ApplicationStatus.reviewing.color,
                  ),
                  title: Text(
                    'Mark as ${ApplicationStatus.reviewing.displayText}',
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _bulkUpdateStatus(
                      pendingApplications,
                      ApplicationStatus.reviewing,
                    );
                  },
                ),
                ListTile(
                  leading: Icon(
                    ApplicationStatus.rejected.icon,
                    color: ApplicationStatus.rejected.color,
                  ),
                  title: Text(
                    'Mark as ${ApplicationStatus.rejected.displayText}',
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _bulkUpdateStatus(
                      pendingApplications,
                      ApplicationStatus.rejected,
                    );
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
    );
  }

  Future<void> _bulkUpdateStatus(
    List<JobApplication> applications,
    ApplicationStatus status,
  ) async {
    final applicationIds = applications.map((app) => app.id).toList();

    final success = await _supabaseService.bulkUpdateApplicationStatus(
      applicationIds,
      status,
    );

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ Updated ${applications.length} applications to ${status.displayText}',
            ),
            backgroundColor: Colors.green,
          ),
        );
        _loadApplications();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Failed to update applications'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredApplications = _getFilteredApplications();

    return Column(
      children: [
        // Header with search and filters
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Search Bar
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText:
                      widget.isForFarmer
                          ? 'Search applications by worker name, job title...'
                          : 'Search your applications...',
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
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
              const SizedBox(height: 12),

              // Filter Row
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<ApplicationStatus?>(
                      initialValue: _selectedStatus,
                      decoration: InputDecoration(
                        labelText: 'Filter by Status',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<ApplicationStatus?>(
                          value: null,
                          child: Text('All Statuses'),
                        ),
                        ...ApplicationStatus.values.map(
                          (status) => DropdownMenuItem(
                            value: status,
                            child: Row(
                              children: [
                                Icon(
                                  status.icon,
                                  size: 16,
                                  color: status.color,
                                ),
                                const SizedBox(width: 8),
                                Text(status.displayText),
                              ],
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedStatus = value;
                        });
                      },
                    ),
                  ),
                  if (widget.isForFarmer) ...[
                    const SizedBox(width: 12),
                    IconButton(
                      icon: const Icon(Icons.more_vert),
                      onPressed: _showBulkActions,
                      tooltip: 'Bulk Actions',
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),

        // Statistics Cards
        if (widget.isForFarmer) _buildStatisticsCards(),

        // Manual Refresh Button (for debugging)
        if (widget.isForFarmer && !_isLoading)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      debugPrint('🔄 Manual refresh triggered by farmer');
                      await _loadApplications();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh Applications'),
                  ),
                ),
              ],
            ),
          ),

        // Results Summary
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                '${filteredApplications.length} application${filteredApplications.length == 1 ? '' : 's'} found',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadApplications,
                tooltip: 'Refresh',
              ),
            ],
          ),
        ),

        // Applications List
        Expanded(
          child:
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredApplications.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                    onRefresh: _loadApplications,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filteredApplications.length,
                      itemBuilder: (context, index) {
                        final application = filteredApplications[index];
                        final jobPost = _jobPostsCache[application.jobPostId];
                        return ApplicationCard(
                          application: application,
                          jobPost: jobPost,
                          isForFarmer: widget.isForFarmer,
                          onTap: () => _showApplicationDetails(application),
                          onQuickAction:
                              widget.isForFarmer
                                  ? (status) => _updateApplicationStatus(
                                    application,
                                    status,
                                  )
                                  : null,
                        );
                      },
                    ),
                  ),
        ),
      ],
    );
  }

  Widget _buildStatisticsCards() {
    final stats = ApplicationStats.fromApplications(_applications);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              'Total',
              stats.totalApplications.toString(),
              Icons.inbox,
              Colors.blue,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              'Pending',
              stats.pendingApplications.toString(),
              Icons.hourglass_empty,
              Colors.orange,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              'Accepted',
              stats.acceptedApplications.toString(),
              Icons.check_circle,
              Colors.green,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              'Rating',
              stats.averageRating.toStringAsFixed(1),
              Icons.star,
              Colors.amber,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            widget.isForFarmer ? Icons.inbox_outlined : Icons.work_outline,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            widget.isForFarmer
                ? 'No applications yet'
                : 'No applications found',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            widget.isForFarmer
                ? 'Applications will appear here when workers apply for your jobs'
                : 'Apply for jobs to track your applications here',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
          if (widget.isForFarmer) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                final authProvider = context.read<AuthProvider>();
                final currentUser = authProvider.currentUser;

                if (currentUser == null) return;

                try {
                  debugPrint('=== TESTING APPLICATIONS FROM EMPTY STATE ===');

                  // Test the applications table and relationships
                  await _supabaseService.testApplicationsTable();
                  await _supabaseService.testFarmerApplicationRelationship(
                    currentUser.id,
                  );

                  // Try to reload applications
                  await _loadApplications();

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Debug test completed. Check console for details.',
                      ),
                      backgroundColor: Colors.blue,
                    ),
                  );
                } catch (error) {
                  debugPrint('Debug test error: $error');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Debug error: $error'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.bug_report),
              label: const Text('Debug Applications'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ApplicationCard extends StatelessWidget {
  final JobApplication application;
  final JobPost? jobPost;
  final bool isForFarmer;
  final VoidCallback onTap;
  final Function(ApplicationStatus)? onQuickAction;

  const ApplicationCard({
    super.key,
    required this.application,
    this.jobPost,
    required this.isForFarmer,
    required this.onTap,
    this.onQuickAction,
  });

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
                  CircleAvatar(
                    backgroundColor: application.status.color.withOpacity(0.2),
                    child: Icon(
                      application.status.icon,
                      color: application.status.color,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isForFarmer
                              ? application.workerName
                              : (jobPost?.title ?? 'Unknown Job'),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          isForFarmer
                              ? (jobPost?.title ?? 'Unknown Job')
                              : 'Applied ${application.timeAgo}',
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
                      color: application.status.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: application.status.color.withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      application.status.displayText,
                      style: TextStyle(
                        color: application.status.color,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Application Details
              if (isForFarmer) ...[
                Row(
                  children: [
                    Icon(Icons.phone, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(application.workerPhone),
                    const SizedBox(width: 16),
                    Icon(Icons.work, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text('${application.yearsOfExperience} years exp.'),
                  ],
                ),
                const SizedBox(height: 8),
              ],

              if (application.expectedPayRate != null) ...[
                Row(
                  children: [
                    Icon(Icons.payments, size: 16, color: Colors.green[600]),
                    const SizedBox(width: 4),
                    Text(
                      'Expected: ₹${application.expectedPayRate}/${application.payFrequencyPreference ?? 'hour'}',
                      style: TextStyle(
                        color: Colors.green[600],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],

              // Cover Letter Preview
              Text(
                application.coverLetter,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),

              // Skills Preview
              if (application.skills.isNotEmpty)
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children:
                      application.skills
                          .take(3)
                          .map(
                            (skill) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                skill,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                ),

              const SizedBox(height: 12),

              // Footer Row
              Row(
                children: [
                  Text(
                    'Applied ${application.timeAgo}',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                  const Spacer(),
                  if (isForFarmer &&
                      onQuickAction != null &&
                      application.status == ApplicationStatus.pending) ...[
                    _buildQuickActionButton(
                      'Accept',
                      ApplicationStatus.accepted,
                      Colors.green,
                    ),
                    const SizedBox(width: 8),
                    _buildQuickActionButton(
                      'Review',
                      ApplicationStatus.reviewing,
                      Colors.blue,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionButton(
    String label,
    ApplicationStatus status,
    Color color,
  ) {
    return InkWell(
      onTap: () => onQuickAction?.call(status),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class ApplicationDetailBottomSheet extends StatefulWidget {
  final JobApplication application;
  final JobPost? jobPost;
  final ScrollController scrollController;
  final bool isForFarmer;
  final Function(ApplicationStatus, String?, double?)? onStatusUpdate;

  const ApplicationDetailBottomSheet({
    super.key,
    required this.application,
    this.jobPost,
    required this.scrollController,
    required this.isForFarmer,
    this.onStatusUpdate,
  });

  @override
  State<ApplicationDetailBottomSheet> createState() =>
      _ApplicationDetailBottomSheetState();
}

class _ApplicationDetailBottomSheetState
    extends State<ApplicationDetailBottomSheet> {
  final TextEditingController _notesController = TextEditingController();
  double _rating = 3.0;

  @override
  void initState() {
    super.initState();
    _notesController.text = widget.application.farmerNotes ?? '';
    _rating = widget.application.rating ?? 3.0;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _updateStatus(ApplicationStatus status) {
    widget.onStatusUpdate?.call(
      status,
      _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      status == ApplicationStatus.accepted ? _rating : null,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ListView(
        controller: widget.scrollController,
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
              CircleAvatar(
                backgroundColor: widget.application.status.color.withOpacity(
                  0.2,
                ),
                radius: 25,
                child: Icon(
                  widget.application.status.icon,
                  color: widget.application.status.color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.application.workerName,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      widget.jobPost?.title ?? 'Unknown Job',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: widget.application.status.color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        widget.application.status.displayText,
                        style: TextStyle(
                          color: widget.application.status.color,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Quick Info Cards
          Row(
            children: [
              Expanded(
                child: _buildInfoCard(
                  'Experience',
                  '${widget.application.yearsOfExperience} years',
                  Icons.work,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoCard(
                  'Expected Pay',
                  widget.application.expectedPayRate != null
                      ? '₹${widget.application.expectedPayRate}'
                      : 'Not specified',
                  Icons.payments,
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Contact Information
          _buildSection(
            'Contact Information',
            Icons.contact_phone,
            child: Column(
              children: [
                _buildContactItem(Icons.phone, widget.application.workerPhone),
                if (widget.application.workerEmail != null)
                  _buildContactItem(
                    Icons.email,
                    widget.application.workerEmail!,
                  ),
                if (widget.application.currentLocation != null)
                  _buildContactItem(
                    Icons.location_on,
                    widget.application.currentLocation!,
                  ),
              ],
            ),
          ),

          // Cover Letter
          _buildSection(
            'Cover Letter',
            Icons.description,
            child: Text(
              widget.application.coverLetter,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),

          // Skills
          if (widget.application.skills.isNotEmpty)
            _buildSection(
              'Skills',
              Icons.star,
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children:
                    widget.application.skills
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

          // Experience Details
          if (widget.application.experience.isNotEmpty)
            _buildSection(
              'Experience Details',
              Icons.timeline,
              child: Column(
                children:
                    widget.application.experience
                        .map(
                          (exp) => Padding(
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
                                Expanded(child: Text(exp)),
                              ],
                            ),
                          ),
                        )
                        .toList(),
              ),
            ),

          // Certifications
          if (widget.application.certifications.isNotEmpty)
            _buildSection(
              'Certifications',
              Icons.verified,
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children:
                    widget.application.certifications
                        .map(
                          (cert) => Chip(
                            label: Text(cert),
                            backgroundColor: Colors.green.withOpacity(0.1),
                            avatar: const Icon(Icons.verified, size: 16),
                          ),
                        )
                        .toList(),
              ),
            ),

          // Additional Information
          if (widget.application.additionalNotes != null)
            _buildSection(
              'Additional Notes',
              Icons.note,
              child: Text(
                widget.application.additionalNotes!,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),

          // Farmer Actions Section (only for farmers)
          if (widget.isForFarmer) ...[
            const SizedBox(height: 20),
            _buildSection(
              'Review & Actions',
              Icons.rate_review,
              child: Column(
                children: [
                  TextField(
                    controller: _notesController,
                    decoration: const InputDecoration(
                      labelText: 'Notes for this applicant',
                      hintText: 'Add your feedback or comments...',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),

                  // Rating slider
                  Row(
                    children: [
                      const Text('Rating:'),
                      Expanded(
                        child: Slider(
                          value: _rating,
                          min: 1,
                          max: 5,
                          divisions: 4,
                          label: _rating.toString(),
                          onChanged: (value) => setState(() => _rating = value),
                        ),
                      ),
                      Text('${_rating.toStringAsFixed(1)} ⭐'),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Action Buttons
                  Row(
                    children: [
                      if (widget.application.status ==
                          ApplicationStatus.pending) ...[
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed:
                                () =>
                                    _updateStatus(ApplicationStatus.reviewing),
                            icon: const Icon(Icons.visibility),
                            label: const Text('Start Review'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (widget.application.status.isActive) ...[
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed:
                                () => _updateStatus(ApplicationStatus.accepted),
                            icon: const Icon(Icons.check),
                            label: const Text('Accept'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed:
                                () => _updateStatus(ApplicationStatus.rejected),
                            icon: const Icon(Icons.close),
                            label: const Text('Reject'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    String title,
    String value,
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
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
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
              Icon(icon, size: 20, color: Theme.of(context).primaryColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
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

  Widget _buildContactItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Text(text),
        ],
      ),
    );
  }
}
