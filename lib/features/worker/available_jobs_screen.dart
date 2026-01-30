import 'package:flutter/material.dart';
import 'package:agro_connect/shared/widgets/daily_status_update_widget.dart';
import 'package:agro_connect/shared/widgets/application_list_widget.dart';
import 'package:agro_connect/shared/widgets/job_application_form_widget.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:agro_connect/core/models/job_post.dart';
import 'package:agro_connect/core/utils/role_access.dart';
import 'package:agro_connect/core/enums/user_role.dart';

class AvailableJobsScreen extends StatefulWidget {
  const AvailableJobsScreen({super.key});

  @override
  State<AvailableJobsScreen> createState() => _AvailableJobsScreenState();
}

class _AvailableJobsScreenState extends State<AvailableJobsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final SupabaseService _supabaseService = SupabaseService();
  List<JobPost> _availableJobs = [];
  bool _loading = true;
  String _selectedLocation = 'All';
  List<String> _locationFilters = ['All'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAvailableJobs();
  }

  Future<void> _loadAvailableJobs() async {
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      final jobs = await _supabaseService.getJobPosts();
      if (!mounted) return;

      // Extract unique locations for filter
      final locations =
          jobs
              .map((job) => job.location)
              .where((loc) => loc.isNotEmpty)
              .toSet()
              .toList();
      locations.sort();

      setState(() {
        _availableJobs = jobs;
        _locationFilters = ['All', ...locations];
        _loading = false;
      });
    } catch (error) {
      debugPrint('Error loading jobs: $error');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Check if user is a worker
    if (!RoleAccess.hasSpecificRole(context, UserRole.worker)) {
      return RoleAccess.accessDeniedWidget(context, 'Workers');
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Worker Dashboard'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.work), text: 'Available Jobs'),
            Tab(icon: Icon(Icons.schedule), text: 'My Status'),
            Tab(icon: Icon(Icons.assignment), text: 'My Applications'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _JobsListTab(
            availableJobs: _availableJobs,
            selectedLocation: _selectedLocation,
            locationFilters: _locationFilters,
            loading: _loading,
            onLocationChanged: (location) {
              setState(() {
                _selectedLocation = location;
              });
            },
            onRefresh: _loadAvailableJobs,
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
                              Icons.schedule,
                              color: Theme.of(context).primaryColor,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Update Your Daily Status',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Let farmers know when you\'re available for work. Update your status daily to get more job opportunities.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const DailyStatusUpdateWidget(),
              ],
            ),
          ),
          // Applications Management Tab
          const ApplicationListWidget(isForFarmer: false),
        ],
      ),
    );
  }
}

class _JobsListTab extends StatelessWidget {
  final List<JobPost> availableJobs;
  final String selectedLocation;
  final List<String> locationFilters;
  final bool loading;
  final Function(String) onLocationChanged;
  final VoidCallback onRefresh;

  const _JobsListTab({
    required this.availableJobs,
    required this.selectedLocation,
    required this.locationFilters,
    required this.loading,
    required this.onLocationChanged,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final filteredJobs =
        selectedLocation == 'All'
            ? availableJobs
            : availableJobs
                .where((job) => job.location == selectedLocation)
                .toList();

    return Column(
      children: [
        // Filter Section
        Container(
          padding: const EdgeInsets.all(16),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: selectedLocation,
                      decoration: const InputDecoration(
                        labelText: 'Location',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      items:
                          locationFilters.map((location) {
                            return DropdownMenuItem(
                              value: location,
                              child: Text(location),
                            );
                          }).toList(),
                      onChanged: (value) {
                        onLocationChanged(value!);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Jobs List
        Expanded(
          child:
              loading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredJobs.isEmpty
                  ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.work_off, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'No jobs available',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(color: Colors.grey[600]),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Check back later for new opportunities',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  )
                  : RefreshIndicator(
                    onRefresh: () async => onRefresh(),
                    child: Column(
                      children: [
                        // Connectivity test section
                        Container(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () async {
                                        final scaffoldMessenger =
                                            ScaffoldMessenger.of(context);
                                        final supabaseService =
                                            SupabaseService();

                                        try {
                                          final isConnected =
                                              await supabaseService
                                                  .testConnectivity();
                                          scaffoldMessenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                isConnected
                                                    ? '✅ Network connection successful!'
                                                    : '❌ Network connection failed!',
                                              ),
                                              backgroundColor:
                                                  isConnected
                                                      ? Colors.green
                                                      : Colors.red,
                                            ),
                                          );
                                        } catch (error) {
                                          scaffoldMessenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Connection error: $error',
                                              ),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                        }
                                      },
                                      icon: const Icon(Icons.wifi),
                                      label: const Text('Test Connection'),
                                      style: ElevatedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 8,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () async {
                                        final scaffoldMessenger =
                                            ScaffoldMessenger.of(context);
                                        final supabaseService =
                                            SupabaseService();

                                        try {
                                          debugPrint(
                                            'Testing job applications table...',
                                          );
                                          await supabaseService
                                              .testJobApplicationsSchema();

                                          final tableAccess =
                                              await supabaseService
                                                  .testJobApplicationsTable();
                                          scaffoldMessenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                tableAccess
                                                    ? '✅ Job applications table accessible!'
                                                    : '❌ Job applications table access failed!',
                                              ),
                                              backgroundColor:
                                                  tableAccess
                                                      ? Colors.green
                                                      : Colors.red,
                                            ),
                                          );
                                        } catch (error) {
                                          scaffoldMessenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Table test error: $error',
                                              ),
                                              backgroundColor: Colors.red,
                                            ),
                                          );
                                        }
                                      },
                                      icon: const Icon(Icons.table_chart),
                                      label: const Text('Test Job Apps Table'),
                                      style: ElevatedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 8,
                                        ),
                                        backgroundColor: Colors.orange,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            itemCount: filteredJobs.length,
                            padding: const EdgeInsets.all(16),
                            itemBuilder: (context, index) {
                              final job = filteredJobs[index];
                              return _JobCard(
                                job: job,
                                onApply: () => _showApplyDialog(context, job),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
        ),
      ],
    );
  }

  void _showApplyDialog(BuildContext context, JobPost job) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: JobApplicationFormWidget(
              jobPost: job,
              onApplicationSubmitted: () {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Application sent for ${job.title}!'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
            ),
          ),
    );
  }
}

class _JobCard extends StatelessWidget {
  final JobPost job;
  final VoidCallback onApply;

  const _JobCard({required this.job, required this.onApply});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        job.category.displayText,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (job.urgency == JobUrgency.urgent)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'URGENT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              job.description,
              style: Theme.of(context).textTheme.bodyMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    job.location.isNotEmpty
                        ? job.location
                        : 'Location not specified',
                  ),
                ),
                const SizedBox(width: 16),
                Icon(Icons.schedule, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(job.startDate.toString().split(' ')[0]),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.category, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(job.category.displayText),
                const Spacer(),
                Text(
                  '₹${job.payRate}/${job.payFrequency.displayText}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
            if (job.requirements.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Requirements: ${job.requirements.join(', ')}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onApply,
                child: const Text('Apply for Job'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
