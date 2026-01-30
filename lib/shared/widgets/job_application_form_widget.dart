import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/models/job_post.dart';
import 'package:agro_connect/core/models/job_application.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';

class JobApplicationFormWidget extends StatefulWidget {
  final JobPost jobPost;
  final VoidCallback? onApplicationSubmitted;

  const JobApplicationFormWidget({
    super.key,
    required this.jobPost,
    this.onApplicationSubmitted,
  });

  @override
  State<JobApplicationFormWidget> createState() =>
      _JobApplicationFormWidgetState();
}

class _JobApplicationFormWidgetState extends State<JobApplicationFormWidget> {
  final SupabaseService _supabaseService = SupabaseService();

  bool _isLoading = false;
  bool _hasAlreadyApplied = false;

  @override
  void initState() {
    super.initState();
    _checkExistingApplication();
  }

  Future<void> _checkExistingApplication() async {
    final authProvider = context.read<AuthProvider>();
    final currentUser = authProvider.currentUser;

    if (currentUser != null) {
      debugPrint(
        '🔍 Checking if worker ${currentUser.id} has already applied to job ${widget.jobPost.id}',
      );
      final hasApplied = await _supabaseService.hasWorkerAppliedForJob(
        currentUser.id,
        widget.jobPost.id,
      );
      debugPrint('🔍 hasWorkerAppliedForJob result: $hasApplied');

      if (mounted) {
        setState(() {
          _hasAlreadyApplied = hasApplied;
        });
      }
    }
  }

  /// Simple one-click apply method
  Future<void> _applyNow() async {
    final authProvider = context.read<AuthProvider>();
    final currentUser = authProvider.currentUser;

    if (currentUser == null) {
      debugPrint('❌ NO USER LOGGED IN');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to apply for jobs'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    debugPrint('🚀 STARTING APPLY NOW PROCESS');
    debugPrint('👤 Current User: ${currentUser.name} (${currentUser.id})');
    debugPrint('💼 Job Post: ${widget.jobPost.title} (${widget.jobPost.id})');

    setState(() {
      _isLoading = true;
    });

    try {
      debugPrint('📝 CREATING APPLICATION OBJECT...');

      // Double-check if already applied before submitting
      debugPrint('🔍 Double-checking existing application...');
      final alreadyApplied = await _supabaseService.hasWorkerAppliedForJob(
        currentUser.id,
        widget.jobPost.id,
      );

      if (alreadyApplied) {
        debugPrint('❌ WORKER HAS ALREADY APPLIED TO THIS JOB');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You have already applied to this job.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
        return;
      }

      // Create minimal application with basic info
      final application = JobApplication(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        jobPostId: widget.jobPost.id,
        workerId: currentUser.id,
        workerName: currentUser.name,
        workerPhone: currentUser.phoneNumber,
        workerEmail: currentUser.email,
        coverLetter: 'I am interested in this job opportunity.',
        skills: ['General Labor'],
        experience: ['Willing to Learn'],
        yearsOfExperience: 0,
        availability: 'Available',
        expectedPayRate: widget.jobPost.payRate,
        payFrequencyPreference: widget.jobPost.payFrequency.value,
        canProvideReferences: false,
        references: <String>[],
        currentLocation: 'Local Area',
        hasOwnTransport: false,
        maxTravelDistance: 10,
        willingToStayOnSite: false,
        additionalNotes: null,
        certifications: <String>[],
        portfolioUrl: null,
        appliedAt: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      debugPrint('✅ APPLICATION OBJECT CREATED');
      debugPrint('📊 Application Data: ${application.toMap()}');
      debugPrint('📤 CALLING SUPABASE SERVICE...');

      // Direct submission
      final success = await _supabaseService.createJobApplication(application);

      debugPrint('📥 SUPABASE SERVICE RESPONSE: $success');

      if (mounted) {
        if (success) {
          debugPrint('✅ APPLICATION SUBMITTED SUCCESSFULLY!');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '✅ Application submitted successfully! The farmer will see your application.',
              ),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 4),
            ),
          );
          widget.onApplicationSubmitted?.call();
          Navigator.pop(context);
        } else {
          debugPrint(
            '❌ APPLICATION SUBMISSION FAILED - SERVICE RETURNED FALSE',
          );
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '❌ Failed to submit application. Please check your connection and try again.',
              ),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (error, stackTrace) {
      debugPrint('🚨 APPLY NOW ERROR CAUGHT IN WIDGET');
      debugPrint('❌ Error: $error');
      debugPrint('📋 Stack Trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting application: ${error.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasAlreadyApplied) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Job Application'),
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, size: 64, color: Colors.green[600]),
              const SizedBox(height: 16),
              Text(
                'Already Applied',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'You have already applied for this job.',
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Apply for Job'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Job Details Card
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.jobPost.title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.jobPost.description,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 16,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          widget.jobPost.location,
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.attach_money,
                          size: 16,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '₹${widget.jobPost.payRate} per ${widget.jobPost.payFrequency.displayText}',
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(
                            color: Colors.green,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            // Apply Now Button
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _applyNow,
                icon:
                    _isLoading
                        ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : const Icon(Icons.send, size: 28),
                label: Text(
                  _isLoading ? 'Applying...' : 'Apply Now',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
