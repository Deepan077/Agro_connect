import 'package:flutter/material.dart';
import 'package:agro_connect/core/models/job_post.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:agro_connect/shared/widgets/job_posting_widget.dart';

class JobListingWidget extends StatefulWidget {
  final bool isForFarmer; // true for farmer view, false for worker view
  final String? farmerId; // Optional farmer ID to filter jobs

  const JobListingWidget({super.key, this.isForFarmer = false, this.farmerId});

  @override
  State<JobListingWidget> createState() => _JobListingWidgetState();
}

class _JobListingWidgetState extends State<JobListingWidget> {
  final SupabaseService _supabaseService = SupabaseService();
  List<JobPost> _jobPosts = [];
  bool _isLoading = true;
  String _searchQuery = '';
  JobCategory? _selectedCategory;
  JobUrgency? _selectedUrgency;
  final TextEditingController _searchController = TextEditingController();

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
    setState(() {
      _isLoading = true;
    });

    try {
      List<JobPost> jobPosts;

      if (widget.isForFarmer && widget.farmerId != null) {
        // Load jobs for specific farmer
        jobPosts = await _supabaseService.getJobPostsByFarmer(widget.farmerId!);
      } else {
        // Load all active jobs
        jobPosts = await _supabaseService.getJobPosts();
      }

      setState(() {
        _jobPosts = jobPosts;
        _isLoading = false;
      });
    } catch (error) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading jobs: $error'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<JobPost> _getFilteredJobs() {
    return _jobPosts.where((job) {
      // Search filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        if (!job.title.toLowerCase().contains(query) &&
            !job.description.toLowerCase().contains(query) &&
            !job.location.toLowerCase().contains(query)) {
          return false;
        }
      }

      // Category filter
      if (_selectedCategory != null && job.category != _selectedCategory) {
        return false;
      }

      // Urgency filter
      if (_selectedUrgency != null && job.urgency != _selectedUrgency) {
        return false;
      }

      return true;
    }).toList();
  }

  Future<void> _deleteJobPost(String jobId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Delete Job Post'),
            content: const Text(
              'Are you sure you want to delete this job post? This action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Delete'),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      final success = await _supabaseService.deleteJobPost(jobId);
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Job post deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
          _loadJobPosts(); // Refresh the list
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Failed to delete job post'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _editJobPost(JobPost jobPost) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => JobPostingWidget(
              existingJobPost: jobPost,
              onJobPosted: _loadJobPosts,
            ),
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
            initialChildSize: 0.8,
            maxChildSize: 0.95,
            minChildSize: 0.5,
            expand: false,
            builder:
                (context, scrollController) => JobDetailsBottomSheet(
                  jobPost: jobPost,
                  scrollController: scrollController,
                  isForFarmer: widget.isForFarmer,
                  onEdit: () => _editJobPost(jobPost),
                  onDelete: () => _deleteJobPost(jobPost.id),
                ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredJobs = _getFilteredJobs();

    return Column(
      children: [
        // Search and Filter Section
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Search Bar
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search jobs...',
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
                    child: DropdownButtonFormField<JobCategory?>(
                      initialValue: _selectedCategory,
                      decoration: InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<JobCategory?>(
                          value: null,
                          child: Text('All Categories'),
                        ),
                        ...JobCategory.values.map(
                          (category) => DropdownMenuItem(
                            value: category,
                            child: Row(
                              children: [
                                Icon(
                                  category.icon,
                                  size: 16,
                                  color: category.color,
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(category.displayText)),
                              ],
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedCategory = value;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<JobUrgency?>(
                      initialValue: _selectedUrgency,
                      decoration: InputDecoration(
                        labelText: 'Urgency',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<JobUrgency?>(
                          value: null,
                          child: Text('All Urgencies'),
                        ),
                        ...JobUrgency.values.map(
                          (urgency) => DropdownMenuItem(
                            value: urgency,
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: urgency.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(urgency.displayText),
                              ],
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedUrgency = value;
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
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                '${filteredJobs.length} job${filteredJobs.length == 1 ? '' : 's'} found',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
              ),
              const Spacer(),
              if (widget.isForFarmer)
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadJobPosts,
                  tooltip: 'Refresh',
                ),
            ],
          ),
        ),

        // Job List
        Expanded(
          child:
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredJobs.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                    onRefresh: _loadJobPosts,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filteredJobs.length,
                      itemBuilder: (context, index) {
                        final jobPost = filteredJobs[index];
                        return JobPostCard(
                          jobPost: jobPost,
                          isForFarmer: widget.isForFarmer,
                          onTap: () => _showJobDetails(jobPost),
                          onEdit:
                              widget.isForFarmer
                                  ? () => _editJobPost(jobPost)
                                  : null,
                          onDelete:
                              widget.isForFarmer
                                  ? () => _deleteJobPost(jobPost.id)
                                  : null,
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
          Icon(
            widget.isForFarmer ? Icons.agriculture : Icons.work_outline,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            widget.isForFarmer ? 'No job posts yet' : 'No jobs available',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            widget.isForFarmer
                ? 'Create your first job post to find workers'
                : 'Check back later for new opportunities',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
          if (widget.isForFarmer) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) =>
                            JobPostingWidget(onJobPosted: _loadJobPosts),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Post a Job'),
            ),
          ],
        ],
      ),
    );
  }
}

class JobPostCard extends StatelessWidget {
  final JobPost jobPost;
  final bool isForFarmer;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const JobPostCard({
    super.key,
    required this.jobPost,
    required this.isForFarmer,
    required this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final daysUntilDeadline =
        jobPost.applicationDeadline.difference(DateTime.now()).inDays;
    final isUrgent = daysUntilDeadline <= 2;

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
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      jobPost.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (isForFarmer && (onEdit != null || onDelete != null))
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit' && onEdit != null) {
                          onEdit!();
                        } else if (value == 'delete' && onDelete != null) {
                          onDelete!();
                        }
                      },
                      itemBuilder:
                          (context) => [
                            if (onEdit != null)
                              const PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit, size: 18),
                                    SizedBox(width: 8),
                                    Text('Edit'),
                                  ],
                                ),
                              ),
                            if (onDelete != null)
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete,
                                      size: 18,
                                      color: Colors.red,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Delete',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // Job Details
              Row(
                children: [
                  Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      jobPost.location,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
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
              const SizedBox(height: 8),

              // Pay Rate and Duration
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
                  Icon(Icons.schedule, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    '${jobPost.estimatedHours}h/day × ${jobPost.estimatedDays} days',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Description Preview
              Text(
                jobPost.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),

              // Footer Row
              Row(
                children: [
                  Icon(Icons.person, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    '${jobPost.maxWorkers} worker${jobPost.maxWorkers == 1 ? '' : 's'} needed',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  const Spacer(),
                  if (isUrgent)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.warning, size: 12, color: Colors.red[600]),
                          const SizedBox(width: 4),
                          Text(
                            'Apply soon!',
                            style: TextStyle(
                              color: Colors.red[600],
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      '$daysUntilDeadline day${daysUntilDeadline == 1 ? '' : 's'} left',
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class JobDetailsBottomSheet extends StatelessWidget {
  final JobPost jobPost;
  final ScrollController scrollController;
  final bool isForFarmer;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const JobDetailsBottomSheet({
    super.key,
    required this.jobPost,
    required this.scrollController,
    required this.isForFarmer,
    this.onEdit,
    this.onDelete,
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

          // Title and Actions
          Row(
            children: [
              Icon(
                jobPost.category.icon,
                color: jobPost.category.color,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  jobPost.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (isForFarmer && (onEdit != null || onDelete != null))
                PopupMenuButton<String>(
                  onSelected: (value) {
                    Navigator.pop(context);
                    if (value == 'edit' && onEdit != null) {
                      onEdit!();
                    } else if (value == 'delete' && onDelete != null) {
                      onDelete!();
                    }
                  },
                  itemBuilder:
                      (context) => [
                        if (onEdit != null)
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit, size: 18),
                                SizedBox(width: 8),
                                Text('Edit'),
                              ],
                            ),
                          ),
                        if (onDelete != null)
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, size: 18, color: Colors.red),
                                SizedBox(width: 8),
                                Text(
                                  'Delete',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ],
                            ),
                          ),
                      ],
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Key Information Cards
          Row(
            children: [
              Expanded(
                child: _buildInfoCard(
                  context,
                  icon: Icons.payments,
                  iconColor: Colors.green,
                  title: 'Pay Rate',
                  value: '₹${jobPost.payRate}',
                  subtitle: jobPost.payFrequency.displayText,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoCard(
                  context,
                  icon: Icons.schedule,
                  iconColor: Colors.blue,
                  title: 'Duration',
                  value: '${jobPost.estimatedDays} days',
                  subtitle: '${jobPost.estimatedHours}h/day',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildInfoCard(
                  context,
                  icon: Icons.group,
                  iconColor: Colors.orange,
                  title: 'Workers',
                  value: '${jobPost.maxWorkers}',
                  subtitle: 'needed',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoCard(
                  context,
                  icon: Icons.warning,
                  iconColor: jobPost.urgency.color,
                  title: 'Urgency',
                  value: jobPost.urgency.displayText,
                  subtitle: _getDeadlineText(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Description Section
          _buildSection(
            context,
            'Job Description',
            Icons.description,
            child: Text(
              jobPost.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),

          // Location Section
          _buildSection(
            context,
            'Location',
            Icons.location_on,
            child: Text(
              jobPost.location,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),

          // Requirements Section
          if (jobPost.requirements.isNotEmpty)
            _buildSection(
              context,
              'Requirements',
              Icons.checklist,
              child: Column(
                children:
                    jobPost.requirements
                        .map(
                          (req) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 8),
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).primaryColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    req,
                                    style:
                                        Theme.of(context).textTheme.bodyLarge,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
              ),
            ),

          // Skills Section
          if (jobPost.skills.isNotEmpty)
            _buildSection(
              context,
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

          // Benefits Section
          if (jobPost.providesTransport ||
              jobPost.providesFood ||
              jobPost.providesAccommodation)
            _buildSection(
              context,
              'Benefits Provided',
              Icons.star_border,
              child: Column(
                children: [
                  if (jobPost.providesTransport)
                    _buildBenefitItem(Icons.directions_bus, 'Transportation'),
                  if (jobPost.providesFood)
                    _buildBenefitItem(Icons.restaurant, 'Food'),
                  if (jobPost.providesAccommodation)
                    _buildBenefitItem(Icons.bed, 'Accommodation'),
                ],
              ),
            ),

          // Contact Information
          _buildSection(
            context,
            'Contact Information',
            Icons.contact_phone,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      jobPost.farmerName ?? 'Unknown Farmer',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.phone, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      jobPost.farmerPhone ?? 'Not provided',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
                if (jobPost.contactInfo != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.info, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          jobPost.contactInfo!,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Action Button (for workers)
          if (!isForFarmer)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  // Navigate to job application in available jobs screen
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Go to Available Jobs to apply for positions',
                      ),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                icon: const Icon(Icons.work),
                label: const Text('Apply for this Job'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: iconColor.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 24),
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
              color: iconColor,
            ),
          ),
          Text(
            subtitle,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context,
    String title,
    IconData icon, {
    required Widget child,
  }) {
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

  Widget _buildBenefitItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.green),
          const SizedBox(width: 8),
          Text(text),
        ],
      ),
    );
  }

  String _getDeadlineText() {
    final daysLeft =
        jobPost.applicationDeadline.difference(DateTime.now()).inDays;
    if (daysLeft < 0) return 'Expired';
    if (daysLeft == 0) return 'Today';
    if (daysLeft == 1) return 'Tomorrow';
    return '$daysLeft days left';
  }
}
