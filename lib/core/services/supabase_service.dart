import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/interaction.dart';
import '../models/daily_status.dart';
import '../models/job_post.dart';
import '../models/job_application.dart';
import '../models/notification.dart';
import '../models/activity.dart';
import '../models/user.dart';
import '../models/equipment.dart';
import '../enums/user_role.dart';
import '../config/supabase_config.dart';

/// Service for handling business-specific interactions (hiring, orders, rentals)
/// Note: General chat/messaging functionality has been removed
class SupabaseService {
  final _client = supabase;
  String? lastError;

  // ============================================
  // CONNECTIVITY METHODS
  // ============================================

  /// Test connectivity to Supabase
  Future<bool> testConnectivity() async {
    try {
      debugPrint('Testing Supabase connectivity...');
      final response = await _client.from('users').select('id').limit(1);
      debugPrint(
        'Connectivity test successful: ${response.length} rows returned',
      );
      return true;
    } catch (error) {
      debugPrint('Connectivity test failed: $error');
      return false;
    }
  }

  /// Comprehensive network and application submission test
  Future<Map<String, dynamic>> testApplicationSubmission() async {
    final results = <String, dynamic>{};

    try {
      // Test 1: Basic connectivity
      debugPrint('🔍 Test 1: Basic connectivity...');
      final connectivityTest = await testConnectivity();
      results['connectivity'] = connectivityTest;

      if (!connectivityTest) {
        results['error'] = 'Basic connectivity failed';
        return results;
      }

      // Test 2: Job applications table access
      debugPrint('🔍 Test 2: Job applications table access...');
      final tableTest = await testJobApplicationsTable();
      results['table_access'] = tableTest;

      // Test 3: Get current user
      debugPrint('🔍 Test 3: Current user authentication...');
      final currentUser = _client.auth.currentUser;
      results['user_authenticated'] = currentUser != null;
      results['user_id'] = currentUser?.id;

      // Test 4: Try to fetch jobs
      debugPrint('🔍 Test 4: Fetching available jobs...');
      final jobs = await getJobPosts();
      results['jobs_count'] = jobs.length;
      results['sample_job'] =
          jobs.isNotEmpty
              ? {
                'id': jobs.first.id,
                'title': jobs.first.title,
                'description': jobs.first.description,
                'farmer_id': jobs.first.farmerId,
              }
              : null;

      // Test 5: Check if user can submit application (simulate)
      if (jobs.isNotEmpty && currentUser != null) {
        debugPrint('🔍 Test 5: Testing application creation structure...');
        final testApplication = {
          'job_id': jobs.first.id,
          'applicant_id': currentUser.id,
          'status': 'pending',
          'message': 'Test application message',
          'expected_wage': 100,
          'availability': 'full-time',
        };
        results['test_application_structure'] = testApplication;
      }

      results['success'] = true;
      debugPrint('✅ All application submission tests completed successfully');
    } catch (error) {
      debugPrint('❌ Application submission test failed: $error');
      results['error'] = error.toString();
      results['success'] = false;
    }

    return results;
  }

  /// Test job applications table access
  Future<bool> testJobApplicationsTable() async {
    try {
      debugPrint('Testing job_applications table access...');
      final response = await _client
          .from('job_applications')
          .select('id')
          .limit(1);
      debugPrint(
        'Job applications table test successful: ${response.length} rows returned',
      );
      return true;
    } catch (error) {
      debugPrint('Job applications table test failed: $error');
      return false;
    }
  }

  /// Get job applications table schema info
  Future<void> testJobApplicationsSchema() async {
    try {
      debugPrint('Testing job_applications table schema...');

      // Try to insert a minimal test record to see what columns are accepted
      final testData = {
        'job_post_id': 'test-id',
        'worker_id': 'test-worker-id',
        'worker_name': 'Test Worker',
        'status': 'pending',
        'cover_letter': 'Test cover letter',
        'applied_at': DateTime.now().toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      debugPrint('Testing with minimal data: $testData');

      // This will fail but show us what columns exist
      await _client.from('job_applications').insert(testData).select();
    } catch (error) {
      debugPrint('Schema test error (expected): $error');

      // Parse the error to understand what columns are missing/extra
      final errorStr = error.toString();
      if (errorStr.contains('column')) {
        debugPrint('COLUMN ERROR DETECTED - This tells us about the schema');
      }
      if (errorStr.contains('constraint')) {
        debugPrint('CONSTRAINT ERROR - This tells us about required fields');
      }
    }
  }

  // ============================================
  // USER PROFILE METHODS
  // ============================================

  /// Get user profile by ID
  Future<User?> getUserProfile(String userId) async {
    try {
      // Use maybeSingle to avoid throwing when no row exists
      final response =
          await _client.from('users').select().eq('id', userId).maybeSingle();

      if (response == null) {
        debugPrint('No user profile found for id: $userId');
        return null;
      }

      return User.fromJson(response);
    } catch (error) {
      debugPrint('Error fetching user profile for $userId: $error');
      return null;
    }
  }

  /// Update or insert user profile
  Future<bool> updateUserProfile(User user) async {
    try {
      debugPrint('Attempting to insert user profile: ${user.toJson()}');
      debugPrint('Current auth user: ${_client.auth.currentUser?.id}');
      debugPrint('User ID to insert: ${user.id}');

      // Try inserting with detailed error info
      final response =
          await _client.from('users').upsert(user.toJson()).select();

      debugPrint('User profile inserted successfully: $response');
      return true;
    } catch (error) {
      debugPrint('Error updating user profile: $error');
      debugPrint('Error type: ${error.runtimeType}');
      debugPrint('User data attempted: ${user.toJson()}');

      // Try to get more specific error information
      if (error.toString().contains('duplicate key')) {
        debugPrint('Duplicate key error - user might already exist');
        return true; // User already exists, that's fine
      } else if (error.toString().contains('violates row-level security')) {
        debugPrint('RLS policy violation - this is the main issue!');
        debugPrint(
          'SOLUTION: Run "ALTER TABLE users DISABLE ROW LEVEL SECURITY;" in Supabase SQL Editor',
        );
      } else if (error.toString().contains('violates check constraint')) {
        debugPrint('Check constraint violation - likely role value issue');
        debugPrint('Role sent: ${user.role.label}');
        debugPrint(
          'Valid roles: Farmer, Worker, Buyer, Shop Owner, Equipment Holder',
        );

        // Try with a default valid role
        if (![
          'Farmer',
          'Worker',
          'Buyer',
          'Shop Owner',
          'Equipment Holder',
        ].contains(user.role.label)) {
          debugPrint('Attempting with default Farmer role...');
          final fixedUser = user.copyWith(role: UserRole.farmer);
          try {
            final retryResponse =
                await _client.from('users').upsert(fixedUser.toJson()).select();
            debugPrint('User profile inserted with fixed role: $retryResponse');
            return true;
          } catch (retryError) {
            debugPrint('Retry with fixed role also failed: $retryError');
          }
        }
      } else if (error.toString().contains('JWT')) {
        debugPrint(
          'JWT/Authentication error - user not properly authenticated',
        );
      } else {
        debugPrint('Unknown error type - full error: $error');
      }

      return false;
    }
  }

  /// Create user profile using database function (bypasses RLS)
  Future<bool> createUserProfileWithFunction(User user) async {
    try {
      debugPrint(
        'Attempting to create user profile using database function...',
      );
      debugPrint('User data: ${user.toJson()}');

      final response = await _client.rpc(
        'create_user_profile',
        params: {
          'user_id': user.id,
          'user_email': user.email ?? '',
          'user_name': user.name,
          'user_role': user.role.label,
          'user_phone': user.phoneNumber,
        },
      );

      debugPrint('Database function response: $response');

      if (response == true) {
        debugPrint(
          '✅ User profile created successfully using database function',
        );
        return true;
      } else {
        debugPrint('❌ Database function returned false');
        return false;
      }
    } catch (error) {
      debugPrint('Error creating user profile with database function: $error');
      return false;
    }
  }

  /// Test database connection and permissions
  Future<bool> testDatabaseConnection() async {
    try {
      debugPrint('Testing database connection...');

      // Test basic read access
      final response = await _client.from('users').select('count').limit(1);
      debugPrint('Database connection test successful: $response');

      // Test current user auth
      final currentUser = _client.auth.currentUser;
      debugPrint('Current auth user: ${currentUser?.id}');
      debugPrint('Current auth role: ${currentUser?.role}');

      return true;
    } catch (error) {
      debugPrint('Database connection test failed: $error');
      return false;
    }
  }

  // ============================================
  // INTERACTION METHODS
  // ============================================

  /// Fetch hiring-related interactions for a user
  Future<List<Interaction>> getHiringInteractions(String userId) async {
    try {
      final response = await _client
          .from('interactions')
          .select()
          .or('sender_id.eq.$userId,receiver_id.eq.$userId')
          .inFilter('interaction_type', ['hire_request', 'hire_response'])
          .order('created_at', ascending: true);

      final data = response as List<dynamic>;
      return data
          .map((e) => Interaction.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (error) {
      debugPrint('Error fetching hiring interactions: $error');
      return [];
    }
  }

  /// Fetch order-related interactions for a user
  Future<List<Interaction>> getOrderInteractions(String userId) async {
    try {
      final response = await _client
          .from('interactions')
          .select()
          .or('sender_id.eq.$userId,receiver_id.eq.$userId')
          .inFilter('interaction_type', ['order_request', 'order_response'])
          .order('created_at', ascending: true);

      final data = response as List<dynamic>;
      return data
          .map((e) => Interaction.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (error) {
      debugPrint('Error fetching order interactions: $error');
      return [];
    }
  }

  /// Fetch rental-related interactions for a user
  Future<List<Interaction>> getRentalInteractions(String userId) async {
    try {
      final response = await _client
          .from('interactions')
          .select()
          .or('sender_id.eq.$userId,receiver_id.eq.$userId')
          .inFilter('interaction_type', ['rental_request', 'rental_response'])
          .order('created_at', ascending: true);

      final data = response as List<dynamic>;
      return data
          .map((e) => Interaction.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (error) {
      debugPrint('Error fetching rental interactions: $error');
      return [];
    }
  }

  /// Send a business interaction (hire/order/rental request/response)
  Future<bool> sendBusinessInteraction({
    required String senderId,
    required String receiverId,
    required String message,
    required InteractionType interactionType,
    String status = 'pending',
    Map<String, dynamic>? metadata,
  }) async {
    try {
      await _client.from('interactions').insert({
        'sender_id': senderId,
        'receiver_id': receiverId,
        'message': message,
        'interaction_type': interactionType.value,
        'status': status,
        'metadata': metadata,
      });
      return true;
    } catch (error) {
      debugPrint('Error sending business interaction: $error');
      return false;
    }
  }

  /// Update interaction status (accept, reject, complete, etc.)
  Future<bool> updateInteractionStatus(
    String interactionId,
    String newStatus,
  ) async {
    try {
      await _client
          .from('interactions')
          .update({'status': newStatus})
          .eq('id', interactionId);
      return true;
    } catch (error) {
      debugPrint('Error updating interaction status: $error');
      return false;
    }
  }

  /// Get business requests for a specific user (incoming requests)
  Future<List<Interaction>> getIncomingRequests(String userId) async {
    try {
      final response = await _client
          .from('interactions')
          .select()
          .eq('receiver_id', userId)
          .inFilter('interaction_type', [
            'hire_request',
            'order_request',
            'rental_request',
          ])
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      final data = response as List<dynamic>;
      return data
          .map((e) => Interaction.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (error) {
      debugPrint('Error fetching incoming requests: $error');
      return [];
    }
  }

  /// Get list of conversations (other users who exchanged messages with this user)
  Future<List<Map<String, dynamic>>> getConversations(String userId) async {
    try {
      // Query interactions table for distinct other user ids
      final response = await _client
          .from('interactions')
          .select('sender_id, receiver_id')
          .or('sender_id.eq.$userId,receiver_id.eq.$userId');

      final data = response as List<dynamic>;

      final Map<String, String> people = {};
      for (final item in data) {
        final sender = item['sender_id'] as String?;
        final receiver = item['receiver_id'] as String?;

        if (sender != null && sender != userId) people[sender] = sender;
        if (receiver != null && receiver != userId) people[receiver] = receiver;
      }

      // Return list of maps with id and placeholder name (UI may fetch user details separately)
      return people.keys.map((id) => {'id': id, 'name': id}).toList();
    } catch (error) {
      debugPrint('Error fetching conversations: $error');
      return [];
    }
  }

  /// Get interactions (messages) for a user
  Future<List<Interaction>> getInteractionsForUser(String userId) async {
    try {
      final response = await _client
          .from('interactions')
          .select('*')
          .or('sender_id.eq.$userId,receiver_id.eq.$userId')
          .order('created_at', ascending: true);

      final data = response as List<dynamic>;
      return data
          .map((e) => Interaction.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (error) {
      debugPrint('Error fetching interactions for user: $error');
      return [];
    }
  }

  /// Send a simple interaction/message between users
  Future<bool> sendInteraction({
    required String senderId,
    required String receiverId,
    required String message,
    String interactionType = 'message',
  }) async {
    try {
      await _client.from('interactions').insert({
        'sender_id': senderId,
        'receiver_id': receiverId,
        'message': message,
        'interaction_type': interactionType,
        'status': 'sent',
      });
      return true;
    } catch (error) {
      debugPrint('Error sending interaction: $error');
      return false;
    }
  }

  // ===== DAILY STATUS METHODS =====

  /// Update or create daily status for a user
  Future<bool> updateDailyStatus({
    required String userId,
    required AvailabilityStatus status,
    String? availableFrom,
    String? availableUntil,
    String? notes,
  }) async {
    try {
      final today = DateTime.now().toIso8601String().split('T')[0];

      // Check if status already exists for today
      final existing =
          await _client
              .from('daily_status')
              .select()
              .eq('user_id', userId)
              .eq('date', today)
              .maybeSingle();

      if (existing != null) {
        // Update existing status
        await _client
            .from('daily_status')
            .update({
              'status': status.value,
              'available_from': availableFrom,
              'available_until': availableUntil,
              'notes': notes,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('user_id', userId)
            .eq('date', today);
      } else {
        // Create new status
        await _client.from('daily_status').insert({
          'user_id': userId,
          'status': status.value,
          'date': today,
          'available_from': availableFrom,
          'available_until': availableUntil,
          'notes': notes,
        });
      }

      return true;
    } catch (error) {
      debugPrint('Error updating daily status: $error');
      return false;
    }
  }

  /// Get daily status for a specific user
  Future<DailyStatus?> getUserDailyStatus(
    String userId, {
    DateTime? date,
  }) async {
    try {
      final targetDate =
          (date ?? DateTime.now()).toIso8601String().split('T')[0];

      final response =
          await _client
              .from('daily_status')
              .select()
              .eq('user_id', userId)
              .eq('date', targetDate)
              .maybeSingle();

      if (response != null) {
        return DailyStatus.fromMap(response);
      }
      return null;
    } catch (error) {
      debugPrint('Error fetching user daily status: $error');
      return null;
    }
  }

  /// Get all daily statuses for today (for farmers to see availability)
  Future<List<DailyStatus>> getTodayStatuses({
    List<String>? userTypes,
    String? location,
  }) async {
    try {
      final today = DateTime.now().toIso8601String().split('T')[0];

      var query = _client
          .from('daily_status')
          .select('''
            *,
            users:user_id (
              id,
              name,
              mobile,
              role,
              location
            )
          ''')
          .eq('date', today);

      final response = await query;
      final data = response as List<dynamic>;

      return data
          .map((e) => DailyStatus.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (error) {
      debugPrint('Error fetching today statuses: $error');
      return [];
    }
  }

  /// Get live stream of daily statuses
  Stream<List<DailyStatus>> watchTodayStatuses({List<String>? userTypes}) {
    final today = DateTime.now().toIso8601String().split('T')[0];

    return _client
        .from('daily_status')
        .stream(primaryKey: ['id'])
        .eq('date', today)
        .map((data) => data.map((e) => DailyStatus.fromMap(e)).toList());
  }

  Future<Map<String, int>> getAvailabilityCount() async {
    try {
      final today = DateTime.now().toIso8601String().split('T')[0];

      final response = await _client
          .from('daily_status')
          .select('status, users:user_id(role)')
          .eq('date', today);

      final data = response as List<dynamic>;

      Map<String, int> counts = {
        'workers_available': 0,
        'workers_busy': 0,
        'shops_open': 0,
        'shops_closed': 0,
        'equipment_available': 0,
        'equipment_busy': 0,
      };

      for (final item in data) {
        final status = item['status'] as String;
        final userRole = item['users']['role'] as String;

        if (userRole == 'Worker') {
          if (status == 'available' || status == 'partial') {
            counts['workers_available'] = counts['workers_available']! + 1;
          } else {
            counts['workers_busy'] = counts['workers_busy']! + 1;
          }
        } else if (userRole == 'Shop Owner') {
          if (status == 'available' || status == 'partial') {
            counts['shops_open'] = counts['shops_open']! + 1;
          } else {
            counts['shops_closed'] = counts['shops_closed']! + 1;
          }
        } else if (userRole == 'Equipment Holder') {
          if (status == 'available' || status == 'partial') {
            counts['equipment_available'] = counts['equipment_available']! + 1;
          } else {
            counts['equipment_busy'] = counts['equipment_busy']! + 1;
          }
        }
      }

      return counts;
    } catch (error) {
      debugPrint('Error getting availability count: $error');
      return {};
    }
  }

  Future<bool> createJobPost(JobPost jobPost) async {
    try {
      debugPrint('=== CREATING JOB POST ===');
      debugPrint('Farmer ID: ${jobPost.farmerId}');
      debugPrint('Title: ${jobPost.title}');
      debugPrint('Category: ${jobPost.category.value}');
      debugPrint('Location: ${jobPost.location}');
      debugPrint('Pay Rate: ${jobPost.payRate}');
      debugPrint('Pay Frequency: ${jobPost.payFrequency.value}');

      // Validate required fields
      if (jobPost.farmerId.isEmpty) {
        debugPrint('ERROR: Missing farmer ID');
        return false;
      }
      if (jobPost.title.isEmpty) {
        debugPrint('ERROR: Missing job title');
        return false;
      }

      // Map JobPost data to the database schema
      final jobData = {
        'farmer_id': jobPost.farmerId,
        'title': jobPost.title,
        'description': jobPost.description,
        'category': jobPost.category.value,
        'location': jobPost.location.isNotEmpty ? jobPost.location : null,
        'wage_per_hour':
            jobPost.payFrequency == PayFrequency.hourly
                ? jobPost.payRate
                : null,
        'wage_per_day':
            jobPost.payFrequency == PayFrequency.daily ? jobPost.payRate : null,
        'wage_type': jobPost.payFrequency.value,
        'start_date':
            jobPost.startDate.toIso8601String().split('T')[0], // Date only
        'end_date': jobPost.endDate?.toIso8601String().split('T')[0],
        'requirements':
            jobPost.requirements.isNotEmpty ? jobPost.requirements : [],
        'skills_required': jobPost.skills.isNotEmpty ? jobPost.skills : [],
        'status': _mapJobPostStatusToDbStatus(jobPost.status),
        'applications_count': 0,
        'created_at': jobPost.createdAt.toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      debugPrint('Database payload: $jobData');

      final response = await _client.from('jobs').insert(jobData).select();

      debugPrint('✅ Job post created successfully!');
      debugPrint('Response: $response');
      return true;
    } catch (error, stackTrace) {
      debugPrint('❌ ERROR CREATING JOB POST');
      debugPrint('Error: $error');
      debugPrint('Stack trace: $stackTrace');
      debugPrint('Failed job data: ${jobPost.toMap()}');

      // Check specific error types
      final errorString = error.toString().toLowerCase();
      if (errorString.contains('network') ||
          errorString.contains('socket') ||
          errorString.contains('connection')) {
        debugPrint('NETWORK ERROR DETECTED');
      } else if (errorString.contains('unauthorized') ||
          errorString.contains('forbidden')) {
        debugPrint('AUTHENTICATION ERROR DETECTED');
      } else if (errorString.contains('constraint') ||
          errorString.contains('foreign key')) {
        debugPrint('DATABASE CONSTRAINT ERROR DETECTED');
      }

      return false;
    }
  }

  /// Map JobPost status to database status values
  String _mapJobPostStatusToDbStatus(JobPostStatus status) {
    switch (status) {
      case JobPostStatus.active:
        return 'open';
      case JobPostStatus.paused:
        return 'open'; // Map paused to open since DB doesn't have paused
      case JobPostStatus.filled:
        return 'completed';
      case JobPostStatus.expired:
        return 'cancelled';
      case JobPostStatus.cancelled:
        return 'cancelled';
    }
  }

  /// Map database status to JobPost status values
  JobPostStatus _mapDbStatusToJobPostStatus(String dbStatus) {
    switch (dbStatus) {
      case 'open':
        return JobPostStatus.active;
      case 'in_progress':
        return JobPostStatus.active; // Map in_progress to active
      case 'completed':
        return JobPostStatus.filled;
      case 'cancelled':
        return JobPostStatus.cancelled;
      default:
        return JobPostStatus.active;
    }
  }

  /// Map database job data to JobPost model
  JobPost _mapDatabaseJobToJobPost(Map<String, dynamic> data) {
    return JobPost(
      id: data['id'] ?? '',
      farmerId: data['farmer_id'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      category: JobCategory.fromString(data['category'] ?? 'general_labor'),
      requirements: List<String>.from(data['requirements'] ?? []),
      location:
          data['location'] is Map
              ? (data['location']['address'] ?? '')
              : data['location']?.toString() ?? '',
      payRate:
          (data['wage_per_hour'] ?? data['wage_per_day'] ?? 0.0).toDouble(),
      payFrequency: PayFrequency.fromString(data['wage_type'] ?? 'hourly'),
      estimatedHours: 8,
      estimatedDays: 1,
      startDate:
          data['start_date'] != null
              ? DateTime.parse(data['start_date'])
              : DateTime.now(),
      endDate:
          data['end_date'] != null ? DateTime.parse(data['end_date']) : null,
      applicationDeadline: DateTime.now().add(
        const Duration(days: 7),
      ), // Default since not in schema
      urgency: JobUrgency.medium, // Default since not in schema
      status: _mapDbStatusToJobPostStatus(data['status'] ?? 'open'),
      maxWorkers: 1, // Default since not in schema
      skills: List<String>.from(data['skills_required'] ?? []),
      contactInfo: null, // Not in schema
      providesTransport: false, // Default since not in schema
      providesFood: false, // Default since not in schema
      providesAccommodation: false, // Default since not in schema
      createdAt:
          data['created_at'] != null
              ? DateTime.parse(data['created_at'])
              : DateTime.now(),
      updatedAt:
          data['updated_at'] != null
              ? DateTime.parse(data['updated_at'])
              : null,
    );
  }

  /// Create a marketplace item
  Future<bool> createMarketplaceItem(Map<String, dynamic> item) async {
    try {
      // Try inserting into marketplace_items table. If your DB table is named differently,
      // adjust the table name accordingly (e.g. 'marketplace' or 'crops').
      await _client.from('marketplace_items').insert(item);
      return true;
    } catch (error) {
      debugPrint(
        'Error creating marketplace item in marketplace_items: $error',
      );

      // Fallback: some projects use a `crops` table for marketplace listings. Try to map fields
      // from the incoming `item` to the crops schema and insert there.
      try {
        final cropsMap = <String, dynamic>{
          // crops expects a farmer_id field
          'farmer_id':
              item['seller_id'] ??
              item['farmer_id'] ??
              item['seller'] ??
              item['user_id'],
          'name': item['name'] ?? item['title'] ?? 'Item',
          'variety': item['category'] ?? item['variety'],
          'quantity': item['quantity'] ?? item['amount'] ?? 1,
          'unit': item['unit'] ?? item['measure_unit'] ?? 'kg',
          'price_per_unit': item['price'] ?? item['price_per_unit'] ?? 0,
          'harvest_date': item['harvest_date'],
          'expiry_date': item['expiry_date'],
          'quality_grade': item['quality_grade'],
          'organic': item['organic'] ?? false,
          'location': item['location'] ?? item['seller_location'],
          'description': item['description'] ?? item['notes'] ?? '',
          'images': item['images'] ?? [],
          'status': item['status'] ?? 'available',
          'created_at': item['created_at'] ?? DateTime.now().toIso8601String(),
        };

        await _client.from('crops').insert(cropsMap);
        debugPrint(
          'Inserted marketplace item into crops table as fallback: $cropsMap',
        );
        return true;
      } catch (fallbackError) {
        debugPrint('Fallback insert into crops failed: $fallbackError');
        return false;
      }
    }
  }

  /// Get marketplace items with optional category filter
  Future<List<Map<String, dynamic>>> getMarketplaceItems({
    String? category,
    String? sellerId,
  }) async {
    try {
      // Fetch crops from farmers
      var cropsQuery = _client
          .from('crops')
          .select('''
        *,
        farmer:users!farmer_id (
          id,
          name,
          email
        )
      ''')
          .eq('status', 'available');

      if (category != null && category != 'All') {
        cropsQuery = cropsQuery.eq('variety', category);
      }

      if (sellerId != null) {
        cropsQuery = cropsQuery.eq('farmer_id', sellerId);
      }

      final cropsResponse = await cropsQuery.order(
        'created_at',
        ascending: false,
      );

      // Fetch products from shop owners. Attempt to use dedicated `products`
      // table but gracefully fall back to `users.products` JSON if the
      // table is not available (for users who don't want to run SQL).
      List<dynamic> productsResponse = [];
      try {
        var productsQuery = _client
            .from('products')
            .select('''
        *,
        seller:users!seller_id (
          id,
          name,
          email
        )
      ''')
            .eq('status', 'available');

        if (category != null && category != 'All') {
          productsQuery = productsQuery.eq('category', category);
        }

        if (sellerId != null) {
          productsQuery = productsQuery.eq('seller_id', sellerId);
        }

        productsResponse = await productsQuery.order(
          'created_at',
          ascending: false,
        );
      } catch (productsTableError) {
        debugPrint(
          'Products table unavailable, falling back to users.products JSON: $productsTableError',
        );

        // Read products stored inside users.products JSON arrays.
        try {
          final usersWithProducts = await _client
              .from('users')
              .select('id, name, products');

          // Flatten users' products into productsResponse list and attach seller info
          for (final u in usersWithProducts as List<dynamic>) {
            final sellerIdFromUser = u['id'];
            final sellerName = u['name'] ?? 'Unknown Seller';
            final userProducts = u['products'];
            if (userProducts is List) {
              for (final p in userProducts) {
                final map = Map<String, dynamic>.from(p as Map);
                map['seller_id'] = sellerIdFromUser;
                map['seller'] = {'id': sellerIdFromUser, 'name': sellerName};
                productsResponse.add(map);
              }
            }
          }
          // Filter by status (available only)
          productsResponse =
              productsResponse
                  .where(
                    (p) =>
                        (p['status'] ?? 'available').toString().toLowerCase() ==
                        'available',
                  )
                  .toList();

          // Optionally filter by category / sellerId
          if (category != null && category != 'All') {
            productsResponse =
                productsResponse
                    .where((p) => (p['category'] ?? '') == category)
                    .toList();
          }
          if (sellerId != null) {
            productsResponse =
                productsResponse
                    .where(
                      (p) => p['seller_id']?.toString() == sellerId.toString(),
                    )
                    .toList();
          }

          // Sort by created_at if present
          productsResponse.sort((a, b) {
            try {
              final da = DateTime.parse(
                a['created_at']?.toString() ?? DateTime.now().toIso8601String(),
              );
              final db = DateTime.parse(
                b['created_at']?.toString() ?? DateTime.now().toIso8601String(),
              );
              return db.compareTo(da);
            } catch (_) {
              return 0;
            }
          });
        } catch (userProductsError) {
          debugPrint(
            'Failed to read users.products fallback: $userProductsError',
          );
          productsResponse = [];
        }
      }

      // Map crops data to marketplace format
      final cropsItems =
          cropsResponse.map((crop) {
            return {
              'id': 'crop_${crop['id']}', // Prefix to avoid ID conflicts
              'name': crop['name'],
              'description': crop['description'] ?? '',
              'price': crop['price_per_unit'] ?? 0,
              'unit': crop['unit'] ?? 'kg',
              'category': crop['variety'] ?? 'Other',
              'seller_id': crop['farmer_id'],
              'seller_name': crop['farmer']?['name'] ?? 'Unknown Seller',
              'created_at': crop['created_at'],
              'image_url':
                  crop['images']?.isNotEmpty == true ? crop['images'][0] : null,
              'quantity': crop['quantity'] ?? 0,
              'location': crop['location'] ?? '',
              'quality': crop['quality_grade'] ?? '',
              'type': 'crop', // Identify as crop item
            };
          }).toList();

      // Map products data to marketplace format
      final productsItems =
          productsResponse.map((product) {
            return {
              'id': 'product_${product['id']}', // Prefix to avoid ID conflicts
              'name': product['name'],
              'description': product['description'] ?? '',
              'price': product['price'] ?? 0,
              'unit': product['unit'] ?? 'piece',
              'category': product['category'] ?? 'Other',
              'seller_id': product['seller_id'],
              'seller_name':
                  (product['seller'] is Map)
                      ? (product['seller']['name'] ?? 'Unknown Seller')
                      : (product['seller_name'] ?? 'Unknown Seller'),
              'created_at':
                  product['created_at'] ??
                  product['createdAt'] ??
                  DateTime.now().toIso8601String(),
              'image_url':
                  product['images'] is List && product['images'].isNotEmpty
                      ? product['images'][0]
                      : null,
              'quantity': product['stock_quantity'] ?? product['stock'] ?? 0,
              'location': '', // Products don't have location
              'quality': '', // Products don't have quality grade
              'type': 'product', // Identify as product item
            };
          }).toList();

      // Combine both lists and sort by created_at
      final allItems = [...cropsItems, ...productsItems];
      allItems.sort(
        (a, b) => DateTime.parse(
          b['created_at'],
        ).compareTo(DateTime.parse(a['created_at'])),
      );

      debugPrint(
        'Marketplace: Found ${cropsItems.length} crops and ${productsItems.length} products, total: ${allItems.length}',
      );
      return allItems;
    } catch (error) {
      debugPrint('Error fetching marketplace items: $error');
      return [];
    }
  }

  /// Get crop listings for a specific farmer
  Future<List<Map<String, dynamic>>> getCropListings({String? farmerId}) async {
    try {
      var query = _client.from('crops').select('''
        *,
        farmer:users!farmer_id (
          id,
          name,
          email
        )
      ''');

      if (farmerId != null) {
        query = query.eq('farmer_id', farmerId);
      }

      final response = await query.order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (error) {
      debugPrint('Error fetching crop listings: $error');
      return [];
    }
  }

  /// Create a crop listing
  Future<bool> createCropListing(Map<String, dynamic> crop) async {
    try {
      await _client.from('crops').insert(crop);
      return true;
    } catch (error) {
      debugPrint('Error creating crop listing: $error');
      return false;
    }
  }

  /// Update crop listing status
  Future<bool> updateCropListingStatus(String cropId, String status) async {
    try {
      await _client.from('crops').update({'status': status}).eq('id', cropId);
      return true;
    } catch (error) {
      debugPrint('Error updating crop listing status: $error');
      return false;
    }
  }

  /// Create an equipment listing with comprehensive validation and error handling
  Future<bool> createEquipment(Map<String, dynamic> equipment) async {
    try {
      debugPrint(
        'SupabaseService: createEquipment called with data: $equipment',
      );

      // Step 1: Validate user authentication
      final currentUser = _client.auth.currentUser;
      if (currentUser == null) {
        debugPrint('SupabaseService: No authenticated user found');
        return false;
      }
      debugPrint('SupabaseService: User authenticated: ${currentUser.id}');

      // Step 2: Ensure user profile exists in database
      try {
        debugPrint('SupabaseService: Checking if user profile exists...');
        await _client
            .from('users')
            .select('id')
            .eq('id', currentUser.id)
            .single();

        debugPrint('SupabaseService: User profile exists');
      } catch (profileError) {
        debugPrint('SupabaseService: User profile not found, creating...');
        // Create user profile if it doesn't exist
        final userProfile = {
          'id': currentUser.id,
          'email': currentUser.email ?? '',
          'name':
              currentUser.userMetadata?['full_name'] ??
              currentUser.email?.split('@').first ??
              'Unknown User',
          'role': 'Equipment Holder', // Must match database enum values
          'phone_number': currentUser.userMetadata?['phone'],
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        };

        try {
          await _client.from('users').insert(userProfile);
          debugPrint('SupabaseService: User profile created successfully');
        } catch (createError) {
          debugPrint(
            'SupabaseService: Error creating user profile: $createError',
          );
          // Continue with equipment creation even if profile creation fails
        }
      }

      // Step 3: Prepare equipment data with proper field mapping
      final equipmentData = {
        'owner_id': currentUser.id,
        'name': equipment['name'],
        'type': equipment['type'],
        'description': equipment['description'],
        'specifications': equipment['specifications'] ?? {},
        'hourly_rate': equipment['hourly_rate'],
        'daily_rate': equipment['daily_rate'],
        'location': equipment['location'],
        'availability_status': equipment['availability_status'] ?? 'available',
        'images': equipment['images'] ?? [],
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      debugPrint('SupabaseService: Final equipment data: $equipmentData');

      // Step 4: Insert into equipment table
      final response = await _client.from('equipment').insert(equipmentData);
      debugPrint(
        'SupabaseService: createEquipment successful, response: $response',
      );

      return true;
    } catch (error, stackTrace) {
      debugPrint('SupabaseService: Error creating equipment listing: $error');
      debugPrint('SupabaseService: Stack trace: $stackTrace');

      // Provide more specific error information
      if (error.toString().contains('duplicate key')) {
        debugPrint(
          'SupabaseService: Duplicate key error - equipment may already exist',
        );
      } else if (error.toString().contains('foreign key')) {
        debugPrint(
          'SupabaseService: Foreign key constraint error - check owner_id',
        );
      } else if (error.toString().contains('permission denied')) {
        debugPrint('SupabaseService: Permission denied - check RLS policies');
      }

      return false;
    }
  }

  /// Get all active job posts with optional filtering
  Future<List<JobPost>> getJobPosts({
    JobCategory? category,
    String? location,
    JobUrgency? urgency,
    double? minPayRate,
    double? maxPayRate,
  }) async {
    try {
      var query = _client
          .from('jobs')
          .select()
          .eq('status', 'open')
          .order('created_at', ascending: false);

      // Apply filters based on the first query
      final response = await query;
      final data = response as List<dynamic>;
      var jobPosts =
          data
              .map((e) => _mapDatabaseJobToJobPost(e as Map<String, dynamic>))
              .toList();

      // Apply client-side filtering for complex conditions
      if (category != null) {
        jobPosts = jobPosts.where((job) => job.category == category).toList();
      }
      if (location != null) {
        jobPosts =
            jobPosts
                .where(
                  (job) => job.location.toLowerCase().contains(
                    location.toLowerCase(),
                  ),
                )
                .toList();
      }
      if (urgency != null) {
        jobPosts = jobPosts.where((job) => job.urgency == urgency).toList();
      }
      if (minPayRate != null) {
        jobPosts = jobPosts.where((job) => job.payRate >= minPayRate).toList();
      }
      if (maxPayRate != null) {
        jobPosts = jobPosts.where((job) => job.payRate <= maxPayRate).toList();
      }

      return jobPosts;
    } catch (error) {
      debugPrint('Error fetching job posts: $error');
      return [];
    }
  }

  /// Get job posts by a specific farmer
  Future<List<JobPost>> getJobPostsByFarmer(String farmerId) async {
    try {
      final response = await _client
          .from('jobs')
          .select()
          .eq('farmer_id', farmerId)
          .order('created_at', ascending: false);

      final data = response as List<dynamic>;
      return data
          .map((e) => _mapDatabaseJobToJobPost(e as Map<String, dynamic>))
          .toList();
    } catch (error) {
      debugPrint('Error fetching farmer job posts: $error');
      return [];
    }
  }

  /// Update an existing job post
  Future<bool> updateJobPost(String jobId, Map<String, dynamic> updates) async {
    try {
      updates['updated_at'] = DateTime.now().toIso8601String();
      await _client.from('jobs').update(updates).eq('id', jobId);
      return true;
    } catch (error) {
      debugPrint('Error updating job post: $error');
      return false;
    }
  }

  /// Delete a job post
  Future<bool> deleteJobPost(String jobId) async {
    try {
      await _client.from('jobs').delete().eq('id', jobId);
      return true;
    } catch (error) {
      debugPrint('Error deleting job post: $error');
      return false;
    }
  }

  /// Get a specific job post by ID
  Future<JobPost?> getJobPost(String jobId) async {
    try {
      final response =
          await _client.from('jobs').select().eq('id', jobId).single();

      return _mapDatabaseJobToJobPost(response);
    } catch (error) {
      debugPrint('Error fetching job post: $error');
      return null;
    }
  }

  /// Update job post status
  Future<bool> updateJobPostStatus(String jobId, JobPostStatus status) async {
    try {
      await _client
          .from('jobs')
          .update({
            'status': _mapJobPostStatusToDbStatus(status),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', jobId);
      return true;
    } catch (error) {
      debugPrint('Error updating job post status: $error');
      return false;
    }
  }

  /// Watch job posts for real-time updates
  Stream<List<JobPost>> watchJobPosts({JobCategory? category}) {
    var query = _client
        .from('jobs')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false);

    return query.map((data) {
      var jobPosts =
          data
              .map((e) => _mapDatabaseJobToJobPost(e))
              .where((job) => job.status == JobPostStatus.active)
              .toList();

      if (category != null) {
        jobPosts = jobPosts.where((job) => job.category == category).toList();
      }

      return jobPosts;
    });
  }

  /// Get job posts count by category
  Future<Map<String, int>> getJobPostsCountByCategory() async {
    try {
      final response = await _client
          .from('jobs')
          .select('category')
          .eq('status', 'open');

      final data = response as List<dynamic>;
      final counts = <String, int>{};

      for (final item in data) {
        final category = item['category'] as String;
        counts[category] = (counts[category] ?? 0) + 1;
      }

      return counts;
    } catch (error) {
      debugPrint('Error getting job posts count: $error');
      return {};
    }
  }

  // ================================
  // JOB APPLICATION METHODS
  // ================================

  /// Creates a new job application
  Future<bool> createJobApplication(JobApplication application) async {
    try {
      debugPrint('=== CREATING JOB APPLICATION ===');
      debugPrint('Job Post ID: ${application.jobPostId}');
      debugPrint('Worker ID: ${application.workerId}');
      debugPrint('Worker Name: ${application.workerName}');

      // Create data matching EXACT database schema - only include fields that exist
      Map<String, dynamic> applicationData = {
        // Don't include 'id' - it's auto-generated by database
        'job_id': application.jobPostId,
        'worker_id': application.workerId,
        'worker_name': application.workerName,
        'status': application.status.value,
        'cover_letter': application.coverLetter,
        // Don't include 'applied_at' - database has default value
      };

      // Add optional fields that exist in database
      if (application.workerPhone.isNotEmpty) {
        applicationData['worker_phone'] = application.workerPhone;
      }
      if (application.workerEmail != null &&
          application.workerEmail!.isNotEmpty) {
        applicationData['worker_email'] = application.workerEmail;
      }
      if (application.skills.isNotEmpty) {
        applicationData['skills'] = application.skills;
      }
      // Database uses 'expected_wage' not 'expected_pay_rate'
      if (application.expectedPayRate != null) {
        applicationData['expected_wage'] = application.expectedPayRate;
      }
      if (application.availability != null &&
          application.availability!.isNotEmpty) {
        applicationData['availability'] = application.availability;
      }
      // Database uses 'worker_references' not 'references'
      if (application.references.isNotEmpty) {
        applicationData['worker_references'] = application.references;
      }
      // Database 'experience' is a single text field, convert list to string
      if (application.experience.isNotEmpty) {
        applicationData['experience'] = application.experience.join(', ');
      }

      // Remove fields that don't exist in database schema
      // type, priority, years_of_experience, pay_frequency_preference, can_provide_references,
      // current_location, has_own_transport, max_travel_distance, willing_to_stay_on_site,
      // additional_notes, certifications, portfolio_url, attachments, reviewed_at,
      // interview_date, response_date, farmer_notes, rejection_reason, rating,
      // created_at, updated_at, is_active are NOT in the database

      debugPrint('Database-accurate application data: $applicationData');

      debugPrint('🔄 INSERTING INTO DATABASE...');
      final response =
          await _client
              .from('job_applications')
              .insert(applicationData)
              .select();

      debugPrint('✅ INSERT RESPONSE RECEIVED');
      debugPrint('📊 Response data: $response');

      if (response.isEmpty) {
        debugPrint('❌ INSERT FAILED - EMPTY RESPONSE');
        return false;
      }

      debugPrint('✅ Job application created successfully!');
      debugPrint('Response: $response');
      return true;
    } catch (error, stackTrace) {
      debugPrint('❌ ERROR CREATING JOB APPLICATION');
      debugPrint('Error: $error');
      debugPrint('Stack trace: $stackTrace');

      // Check specific error types
      final errorString = error.toString().toLowerCase();
      if (errorString.contains('network') ||
          errorString.contains('socket') ||
          errorString.contains('connection')) {
        debugPrint('NETWORK ERROR DETECTED');
      } else if (errorString.contains('column') ||
          errorString.contains('pgrst204')) {
        debugPrint('DATABASE SCHEMA ERROR DETECTED');
      } else if (errorString.contains('unauthorized') ||
          errorString.contains('forbidden')) {
        debugPrint('AUTHENTICATION ERROR DETECTED');
      } else if (errorString.contains('duplicate') ||
          errorString.contains('unique')) {
        debugPrint(
          'DUPLICATE APPLICATION ERROR DETECTED - WORKER ALREADY APPLIED',
        );
      } else if (errorString.contains('foreign key') ||
          errorString.contains('violates foreign key constraint')) {
        debugPrint('FOREIGN KEY ERROR DETECTED - INVALID JOB OR WORKER ID');
      } else {
        debugPrint('UNKNOWN ERROR TYPE: $errorString');
      }

      return false;
    }
  }

  /// Test direct application insertion with minimal data
  Future<bool> testDirectApplicationInsert() async {
    try {
      debugPrint('🧪 TESTING DIRECT APPLICATION INSERT');

      final testData = {
        'job_id':
            '61fcd48f-e56e-4f10-8d38-a96a4ca4f44a', // Use the job ID from debug logs
        'worker_id':
            'df4c4371-99c3-412f-b92c-f3f9a7105559', // Use the worker ID from debug logs
        'worker_name': 'Test Worker',
        'status': 'pending',
        'cover_letter': 'Test application',
      };

      debugPrint('Test data: $testData');

      final response =
          await _client.from('job_applications').insert(testData).select();

      debugPrint('Test insert response: $response');
      return response.isNotEmpty;
    } catch (error) {
      debugPrint('Test insert failed: $error');
      return false;
    }
  }

  /// Gets all job applications with optional filtering
  Future<List<JobApplication>> getJobApplications({
    String? jobPostId,
    String? workerId,
    String? farmerId,
    ApplicationStatus? status,
    int? limit,
  }) async {
    try {
      var query = _client.from('job_applications').select('*');

      if (jobPostId != null) {
        // Database uses 'job_id' not 'job_post_id'
        query = query.eq('job_id', jobPostId);
      }

      if (workerId != null) {
        query = query.eq('worker_id', workerId);
      }

      if (status != null) {
        query = query.eq('status', status.value);
      }

      var finalQuery = query.order('applied_at', ascending: false);

      if (limit != null) {
        finalQuery = finalQuery.limit(limit);
      }

      final data = await finalQuery;

      final applications =
          data.map((item) => JobApplication.fromMap(item)).toList();

      debugPrint(
        'getJobApplications: Converted ${applications.length} raw records to JobApplication objects',
      );

      return applications;
    } catch (error) {
      debugPrint('Error getting job applications: $error');
      return [];
    }
  }

  /// Gets applications for a specific job post
  Future<List<JobApplication>> getApplicationsForJobPost(
    String jobPostId,
  ) async {
    return getJobApplications(jobPostId: jobPostId);
  }

  /// Gets applications by a specific worker
  Future<List<JobApplication>> getApplicationsByWorker(String workerId) async {
    return getJobApplications(workerId: workerId);
  }

  /// Gets applications for all jobs posted by a farmer
  Future<List<JobApplication>> getApplicationsByFarmer(String farmerId) async {
    try {
      debugPrint('=== LOADING APPLICATIONS FOR FARMER ===');
      debugPrint('Farmer ID: $farmerId');

      // First get all job IDs for this farmer
      debugPrint('Querying jobs table for farmer jobs...');
      final farmerJobs = await _client
          .from('jobs')
          .select('id, title, status')
          .eq('farmer_id', farmerId);

      debugPrint('Jobs query result: $farmerJobs');

      if (farmerJobs.isEmpty) {
        debugPrint('❌ No jobs found for farmer: $farmerId');
        debugPrint('This could mean:');
        debugPrint('1. Farmer has not posted any jobs yet');
        debugPrint('2. farmer_id column value does not match');
        debugPrint('3. Jobs table RLS policy is blocking access');
        return [];
      }

      final jobIds = farmerJobs.map((job) => job['id']).toList();
      debugPrint('✅ Found ${jobIds.length} jobs for farmer');
      debugPrint('Job IDs: $jobIds');

      debugPrint('Querying job_applications table...');
      // Then get all applications for those jobs
      final data = await _client
          .from('job_applications')
          .select('*')
          .inFilter('job_id', jobIds)
          .order('applied_at', ascending: false);

      debugPrint('Applications query result: $data');
      debugPrint('Raw applications count: ${data.length}');

      final applications =
          data.map((item) {
            debugPrint('Processing application: $item');
            return JobApplication.fromMap(item);
          }).toList();
      debugPrint('✅ Processed ${applications.length} applications for farmer');

      return applications;
    } catch (error) {
      debugPrint('❌ ERROR getting applications for farmer: $error');
      debugPrint('Error type: ${error.runtimeType}');
      debugPrint('Error details: $error');
      return [];
    }
  }

  /// Test method to check total applications in database and their relationships
  Future<void> testApplicationsTable() async {
    try {
      debugPrint('=== TESTING APPLICATIONS TABLE & RELATIONSHIPS ===');

      // Get all applications with their job relationships
      final allApps = await _client
          .from('job_applications')
          .select('id, job_id, worker_name, status, applied_at');
      debugPrint('All applications in database: ${allApps.length}');

      for (var app in allApps) {
        debugPrint(
          'App: ${app['id']} -> Job: ${app['job_id']} -> Worker: ${app['worker_name']}',
        );
      }

      // Get all jobs with farmer info
      final allJobs = await _client
          .from('jobs')
          .select('id, title, farmer_id, status');
      debugPrint('All jobs in database: ${allJobs.length}');

      for (var job in allJobs) {
        debugPrint(
          'Job: ${job['id']} -> Farmer: ${job['farmer_id']} -> Title: ${job['title']}',
        );
      }

      // Check for orphaned applications (applications with non-existent job IDs)
      final jobIds = allJobs.map((job) => job['id']).toSet();
      final orphanedApps =
          allApps.where((app) => !jobIds.contains(app['job_id'])).toList();

      if (orphanedApps.isNotEmpty) {
        debugPrint('❌ FOUND ${orphanedApps.length} ORPHANED APPLICATIONS:');
        for (var app in orphanedApps) {
          debugPrint(
            'Orphaned App: ${app['id']} references non-existent job: ${app['job_id']}',
          );
        }
      } else {
        debugPrint('✅ All applications have valid job references');
      }
    } catch (error) {
      debugPrint('❌ Error testing applications table: $error');
    }
  }

  /// Test farmer-application relationship specifically
  Future<void> testFarmerApplicationRelationship(String farmerId) async {
    try {
      debugPrint('=== TESTING FARMER-APPLICATION RELATIONSHIP ===');
      debugPrint('Testing for farmer: $farmerId');

      // Step 1: Get farmer's jobs
      final farmerJobs = await _client
          .from('jobs')
          .select('id, title, farmer_id')
          .eq('farmer_id', farmerId);

      debugPrint('✅ Farmer has ${farmerJobs.length} jobs');
      for (var job in farmerJobs) {
        debugPrint('  Job: ${job['id']} - ${job['title']}');
      }

      if (farmerJobs.isEmpty) {
        debugPrint(
          '❌ PROBLEM: Farmer has no jobs, so no applications can exist',
        );
        return;
      }

      // Step 2: Get applications for each job
      final jobIds = farmerJobs.map((job) => job['id']).toList();
      final applications = await _client
          .from('job_applications')
          .select('id, job_id, worker_name, status')
          .inFilter('job_id', jobIds);

      debugPrint(
        '✅ Found ${applications.length} applications for farmer\'s jobs',
      );
      for (var app in applications) {
        debugPrint(
          '  App: ${app['id']} - Worker: ${app['worker_name']} - Job: ${app['job_id']}',
        );
      }

      if (applications.isEmpty) {
        debugPrint('❌ PROBLEM: No applications found for farmer\'s jobs');
        debugPrint('This means either:');
        debugPrint('1. No workers have applied yet');
        debugPrint('2. Applications are stored with wrong job_id values');
        debugPrint('3. There\'s a database constraint blocking the query');
      }
    } catch (error) {
      debugPrint('❌ Error testing farmer-application relationship: $error');
    }
  }

  /// Gets a specific job application by ID
  Future<JobApplication?> getJobApplication(String applicationId) async {
    try {
      final data =
          await _client
              .from('job_applications')
              .select('*')
              .eq('id', applicationId)
              .single();

      return JobApplication.fromMap(data);
    } catch (error) {
      debugPrint('Error getting job application: $error');
      return null;
    }
  }

  /// Updates a job application
  Future<bool> updateJobApplication(
    String applicationId,
    Map<String, dynamic> updates,
  ) async {
    try {
      updates['updated_at'] = DateTime.now().toIso8601String();

      await _client
          .from('job_applications')
          .update(updates)
          .eq('id', applicationId);

      return true;
    } catch (error) {
      debugPrint('Error updating job application: $error');
      return false;
    }
  }

  /// Updates the status of a job application
  Future<bool> updateApplicationStatus(
    String applicationId,
    ApplicationStatus status, {
    String? farmerNotes,
    String? rejectionReason,
    double? rating,
    DateTime? interviewDate,
  }) async {
    try {
      final updates = <String, dynamic>{
        'status': status.value,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (status == ApplicationStatus.reviewing ||
          status == ApplicationStatus.shortlisted) {
        updates['reviewed_at'] = DateTime.now().toIso8601String();
      }

      if (status == ApplicationStatus.accepted ||
          status == ApplicationStatus.rejected) {
        updates['response_date'] = DateTime.now().toIso8601String();
      }

      if (farmerNotes != null) {
        updates['farmer_notes'] = farmerNotes;
      }

      if (rejectionReason != null) {
        updates['rejection_reason'] = rejectionReason;
      }

      if (rating != null) {
        updates['rating'] = rating;
      }

      if (interviewDate != null) {
        updates['interview_date'] = interviewDate.toIso8601String();
      }

      await _client
          .from('job_applications')
          .update(updates)
          .eq('id', applicationId);

      return true;
    } catch (error) {
      debugPrint('Error updating application status: $error');
      return false;
    }
  }

  /// Withdraws a job application (worker action)
  Future<bool> withdrawJobApplication(
    String applicationId,
    String reason,
  ) async {
    return updateApplicationStatus(
      applicationId,
      ApplicationStatus.withdrawn,
      rejectionReason: reason,
    );
  }

  /// Deletes a job application
  Future<bool> deleteJobApplication(String applicationId) async {
    try {
      await _client.from('job_applications').delete().eq('id', applicationId);

      return true;
    } catch (error) {
      debugPrint('Error deleting job application: $error');
      return false;
    }
  }

  /// Checks if a worker has already applied for a specific job
  Future<bool> hasWorkerAppliedForJob(String workerId, String jobPostId) async {
    try {
      final data = await _client
          .from('job_applications')
          .select('id')
          .eq('worker_id', workerId)
          .eq('job_id', jobPostId); // Database uses 'job_id' not 'job_post_id'

      // Database doesn't have 'is_active' column, so we don't filter by it
      return data.isNotEmpty;
    } catch (error) {
      debugPrint('Error checking application existence: $error');
      return false;
    }
  }

  /// Gets application statistics for a job post
  Future<ApplicationStats> getApplicationStatsForJob(String jobPostId) async {
    try {
      final applications = await getApplicationsForJobPost(jobPostId);
      return ApplicationStats.fromApplications(applications);
    } catch (error) {
      debugPrint('Error getting application stats: $error');
      return ApplicationStats();
    }
  }

  /// Gets application statistics for a farmer (across all their jobs)
  Future<ApplicationStats> getApplicationStatsForFarmer(String farmerId) async {
    try {
      final applications = await getApplicationsByFarmer(farmerId);
      return ApplicationStats.fromApplications(applications);
    } catch (error) {
      debugPrint('Error getting farmer application stats: $error');
      return ApplicationStats();
    }
  }

  /// Gets count of applications by status for a specific job
  Future<Map<String, int>> getApplicationCountByStatus(String jobPostId) async {
    try {
      final data = await _client
          .from('job_applications')
          .select('status')
          .eq('job_post_id', jobPostId);

      final Map<String, int> counts = {};

      for (final item in data) {
        final status = item['status'] as String;
        counts[status] = (counts[status] ?? 0) + 1;
      }

      return counts;
    } catch (error) {
      debugPrint('Error getting application count by status: $error');
      return {};
    }
  }

  /// Streams real-time updates for job applications
  Stream<List<JobApplication>> watchJobApplications({
    String? jobPostId,
    String? workerId,
    String? farmerId,
  }) {
    try {
      var query = _client.from('job_applications').stream(primaryKey: ['id']);

      return query.map((data) {
        List<JobApplication> applications = [];
        for (final item in data) {
          try {
            final application = JobApplication.fromMap(item);

            // Apply filters
            bool include = true;
            if (jobPostId != null && application.jobPostId != jobPostId) {
              include = false;
            }
            if (workerId != null && application.workerId != workerId) {
              include = false;
            }
            // Note: farmerId filtering would require additional job post lookup

            if (include) {
              applications.add(application);
            }
          } catch (e) {
            debugPrint('Error parsing application in stream: $e');
          }
        }

        // Sort by application date (newest first)
        applications.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
        return applications;
      });
    } catch (error) {
      debugPrint('Error watching job applications: $error');
      return Stream.value([]);
    }
  }

  /// Gets recent applications (last 7 days)
  Future<List<JobApplication>> getRecentApplications({
    String? farmerId,
    String? workerId,
    int days = 7,
  }) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: days));

      var query = _client
          .from('job_applications')
          .select('*')
          .gte('applied_at', cutoffDate.toIso8601String())
          .order('applied_at', ascending: false);

      final data = await query;

      List<JobApplication> applications = [];
      for (final item in data) {
        final application = JobApplication.fromMap(item);

        // Apply filters
        bool include = true;
        if (workerId != null && application.workerId != workerId) {
          include = false;
        }
        if (farmerId != null) {
          // Need to check if this application belongs to farmer's job
          final jobPost = await getJobPost(application.jobPostId);
          if (jobPost == null || jobPost.farmerId != farmerId) {
            include = false;
          }
        }

        if (include) {
          applications.add(application);
        }
      }

      return applications;
    } catch (error) {
      debugPrint('Error getting recent applications: $error');
      return [];
    }
  }

  /// Bulk update application statuses (for batch operations)
  Future<bool> bulkUpdateApplicationStatus(
    List<String> applicationIds,
    ApplicationStatus status, {
    String? farmerNotes,
  }) async {
    try {
      final updates = <String, dynamic>{
        'status': status.value,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (status == ApplicationStatus.reviewing ||
          status == ApplicationStatus.shortlisted) {
        updates['reviewed_at'] = DateTime.now().toIso8601String();
      }

      if (status == ApplicationStatus.accepted ||
          status == ApplicationStatus.rejected) {
        updates['response_date'] = DateTime.now().toIso8601String();
      }

      if (farmerNotes != null) {
        updates['farmer_notes'] = farmerNotes;
      }

      await _client
          .from('job_applications')
          .update(updates)
          .inFilter('id', applicationIds);

      return true;
    } catch (error) {
      debugPrint('Error bulk updating application status: $error');
      return false;
    }
  }

  // ================================
  // NOTIFICATION METHODS
  // ================================

  /// Creates a new notification
  Future<bool> createNotification(AppNotification notification) async {
    try {
      await _client.from('notifications').insert(notification.toMap());
      return true;
    } catch (error) {
      debugPrint('Error creating notification: $error');
      return false;
    }
  }

  /// Gets notifications for a user
  Future<List<AppNotification>> getNotifications({
    required String userId,
    bool? isRead,
    NotificationType? type,
    int? limit,
  }) async {
    try {
      var query = _client
          .from('notifications')
          .select('*')
          .eq('user_id', userId)
          .eq('is_archived', false);

      if (isRead != null) {
        query = query.eq('is_read', isRead);
      }

      if (type != null) {
        query = query.eq('type', type.value);
      }

      var finalQuery = query.order('created_at', ascending: false);

      if (limit != null) {
        finalQuery = finalQuery.limit(limit);
      }

      final data = await finalQuery;

      return data.map((item) => AppNotification.fromMap(item)).toList();
    } catch (error) {
      debugPrint('Error getting notifications: $error');
      return [];
    }
  }

  /// Gets unread notification count for a user
  Future<int> getUnreadNotificationCount(String userId) async {
    try {
      final data = await _client
          .from('notifications')
          .select('id')
          .eq('user_id', userId)
          .eq('is_read', false)
          .eq('is_archived', false);

      return data.length;
    } catch (error) {
      debugPrint('Error getting unread notification count: $error');
      return 0;
    }
  }

  /// Marks a notification as read
  Future<bool> markNotificationAsRead(String notificationId) async {
    try {
      await _client
          .from('notifications')
          .update({
            'is_read': true,
            'read_at': DateTime.now().toIso8601String(),
          })
          .eq('id', notificationId);

      return true;
    } catch (error) {
      debugPrint('Error marking notification as read: $error');
      return false;
    }
  }

  /// Marks all notifications as read for a user
  Future<bool> markAllNotificationsAsRead(String userId) async {
    try {
      await _client
          .from('notifications')
          .update({
            'is_read': true,
            'read_at': DateTime.now().toIso8601String(),
          })
          .eq('user_id', userId)
          .eq('is_read', false);

      return true;
    } catch (error) {
      debugPrint('Error marking all notifications as read: $error');
      return false;
    }
  }

  /// Archives a notification
  Future<bool> archiveNotification(String notificationId) async {
    try {
      await _client
          .from('notifications')
          .update({'is_archived': true})
          .eq('id', notificationId);

      return true;
    } catch (error) {
      debugPrint('Error archiving notification: $error');
      return false;
    }
  }

  /// Deletes old notifications (cleanup)
  Future<bool> deleteOldNotifications(String userId, {int daysOld = 30}) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysOld));

      await _client
          .from('notifications')
          .delete()
          .eq('user_id', userId)
          .lt('created_at', cutoffDate.toIso8601String());

      return true;
    } catch (error) {
      debugPrint('Error deleting old notifications: $error');
      return false;
    }
  }

  /// Gets notification statistics for a user
  Future<NotificationStats> getNotificationStats(String userId) async {
    try {
      final notifications = await getNotifications(userId: userId);
      return NotificationStats.fromNotifications(notifications);
    } catch (error) {
      debugPrint('Error getting notification stats: $error');
      return NotificationStats();
    }
  }

  /// Streams real-time notifications for a user
  Stream<List<AppNotification>> watchNotifications(String userId) {
    try {
      return _client.from('notifications').stream(primaryKey: ['id']).map((
        data,
      ) {
        // Filter on client side due to stream limitations
        return data
            .where(
              (item) =>
                  item['user_id'] == userId && item['is_archived'] == false,
            )
            .map((item) => AppNotification.fromMap(item))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      });
    } catch (error) {
      debugPrint('Error watching notifications: $error');
      return Stream.value([]);
    }
  }

  /// Creates and sends notification for job application
  Future<bool> sendJobApplicationNotification({
    required String farmerId,
    required String workerName,
    required String jobTitle,
    required String applicationId,
    required String jobId,
  }) async {
    final notification = NotificationFactory.createJobApplicationNotification(
      farmerId: farmerId,
      workerName: workerName,
      jobTitle: jobTitle,
      applicationId: applicationId,
      jobId: jobId,
    );

    return await createNotification(notification);
  }

  /// Creates and sends notification for status update
  Future<bool> sendStatusUpdateNotification({
    required String workerId,
    required String status,
    required String jobTitle,
    required String applicationId,
    required String jobId,
  }) async {
    final notification = NotificationFactory.createStatusUpdateNotification(
      workerId: workerId,
      status: status,
      jobTitle: jobTitle,
      applicationId: applicationId,
      jobId: jobId,
    );

    return await createNotification(notification);
  }

  /// Creates and sends notification for new job
  Future<bool> sendNewJobNotification({
    required List<String> workerIds,
    required String jobTitle,
    required String location,
    required String jobId,
    required String category,
  }) async {
    try {
      final notifications =
          workerIds
              .map(
                (workerId) =>
                    NotificationFactory.createNewJobNotification(
                      workerId: workerId,
                      jobTitle: jobTitle,
                      location: location,
                      jobId: jobId,
                      category: category,
                    ).toMap(),
              )
              .toList();

      await _client.from('notifications').insert(notifications);
      return true;
    } catch (error) {
      debugPrint('Error sending new job notifications: $error');
      return false;
    }
  }

  /// Bulk create notifications
  Future<bool> createBulkNotifications(
    List<AppNotification> notifications,
  ) async {
    try {
      final notificationMaps = notifications.map((n) => n.toMap()).toList();
      await _client.from('notifications').insert(notificationMaps);
      return true;
    } catch (error) {
      debugPrint('Error creating bulk notifications: $error');
      return false;
    }
  }

  // ================================
  // ACTIVITY FEED METHODS
  // ================================

  /// Creates a new activity item
  Future<bool> createActivity(ActivityItem activity) async {
    try {
      await _client.from('activities').insert(activity.toMap());
      return true;
    } catch (error) {
      debugPrint('Error creating activity: $error');
      return false;
    }
  }

  /// Gets activity feed items
  Future<List<ActivityItem>> getActivityFeed({
    ActivityType? type,
    String? userId,
    int? limit,
    DateTime? since,
  }) async {
    try {
      var query = _client.from('activities').select('*');

      if (type != null) {
        query = query.eq('type', type.value);
      }

      if (userId != null) {
        query = query.eq('user_id', userId);
      }

      if (since != null) {
        query = query.gte('created_at', since.toIso8601String());
      }

      var finalQuery = query.order('created_at', ascending: false);

      if (limit != null) {
        finalQuery = finalQuery.limit(limit);
      }

      final data = await finalQuery;

      return data.map((item) => ActivityItem.fromMap(item)).toList();
    } catch (error) {
      debugPrint('Error getting activity feed: $error');
      return [];
    }
  }

  /// Gets recent activities (last 24 hours)
  Future<List<ActivityItem>> getRecentActivities({int? limit}) async {
    final yesterday = DateTime.now().subtract(const Duration(hours: 24));
    return getActivityFeed(since: yesterday, limit: limit);
  }

  /// Gets activities by type
  Future<List<ActivityItem>> getActivitiesByType(
    ActivityType type, {
    int? limit,
  }) async {
    return getActivityFeed(type: type, limit: limit);
  }

  /// Gets activities for a specific user
  Future<List<ActivityItem>> getUserActivities(
    String userId, {
    int? limit,
  }) async {
    return getActivityFeed(userId: userId, limit: limit);
  }

  /// Gets activity statistics
  Future<ActivityStats> getActivityStats({DateTime? since}) async {
    try {
      final activities = await getActivityFeed(since: since);
      return ActivityStats.fromActivities(activities);
    } catch (error) {
      debugPrint('Error getting activity stats: $error');
      return ActivityStats();
    }
  }

  /// Streams real-time activity feed
  Stream<List<ActivityItem>> watchActivityFeed({int? limit}) {
    try {
      return _client.from('activities').stream(primaryKey: ['id']).map((data) {
        final activities =
            data.map((item) => ActivityItem.fromMap(item)).toList();
        // Sort by creation date (newest first)
        activities.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        if (limit != null && activities.length > limit) {
          return activities.take(limit).toList();
        }

        return activities;
      });
    } catch (error) {
      debugPrint('Error watching activity feed: $error');
      return Stream.value([]);
    }
  }

  /// Creates activity for job posting
  Future<bool> createJobPostedActivity({
    required String farmerId,
    required String farmerName,
    required String farmerLocation,
    required String jobTitle,
    required String jobCategory,
    required String jobId,
  }) async {
    final activity = ActivityFactory.createJobPostedActivity(
      farmerId: farmerId,
      farmerName: farmerName,
      farmerLocation: farmerLocation,
      jobTitle: jobTitle,
      jobCategory: jobCategory,
      jobId: jobId,
    );

    return await createActivity(activity);
  }

  /// Creates activity for job application
  Future<bool> createApplicationActivity({
    required String workerId,
    required String workerName,
    required String workerLocation,
    required String jobTitle,
    required String applicationId,
    required String jobId,
  }) async {
    final activity = ActivityFactory.createApplicationActivity(
      workerId: workerId,
      workerName: workerName,
      workerLocation: workerLocation,
      jobTitle: jobTitle,
      applicationId: applicationId,
      jobId: jobId,
    );

    return await createActivity(activity);
  }

  /// Creates activity for status update
  Future<bool> createStatusUpdateActivity({
    required String userId,
    required String userName,
    required String userRole,
    required String jobTitle,
    required String status,
    required String applicationId,
    required String jobId,
  }) async {
    final activity = ActivityFactory.createStatusUpdateActivity(
      userId: userId,
      userName: userName,
      userRole: userRole,
      jobTitle: jobTitle,
      status: status,
      applicationId: applicationId,
      jobId: jobId,
    );

    return await createActivity(activity);
  }

  /// Creates activity for worker availability
  Future<bool> createWorkerAvailableActivity({
    required String workerId,
    required String workerName,
    required String location,
    required String availability,
  }) async {
    final activity = ActivityFactory.createWorkerAvailableActivity(
      workerId: workerId,
      workerName: workerName,
      location: location,
      availability: availability,
    );

    return await createActivity(activity);
  }

  /// Deletes old activities (cleanup)
  Future<bool> deleteOldActivities({int daysOld = 90}) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysOld));

      await _client
          .from('activities')
          .delete()
          .lt('created_at', cutoffDate.toIso8601String());

      return true;
    } catch (error) {
      debugPrint('Error deleting old activities: $error');
      return false;
    }
  }

  /// Bulk create activities
  Future<bool> createBulkActivities(List<ActivityItem> activities) async {
    try {
      final activityMaps = activities.map((a) => a.toMap()).toList();
      await _client.from('activities').insert(activityMaps);
      return true;
    } catch (error) {
      debugPrint('Error creating bulk activities: $error');
      return false;
    }
  }

  /// Get all available equipment with optional filtering
  Future<List<Equipment>> getEquipment({
    String? type,
    String? location,
    double? maxRatePerDay,
    bool? verifiedOnly,
  }) async {
    try {
      // Build the query with proper typing
      dynamic query = _client
          .from('equipment')
          .select()
          .eq('availability_status', 'available');

      if (type != null && type != 'All') {
        query = query.eq('type', type.toLowerCase());
      }

      query = query.order('created_at', ascending: false);

      final response = await query;
      final data = response as List<dynamic>;

      var equipment =
          data
              .map((e) => Equipment.fromMap(e as Map<String, dynamic>))
              .toList();

      // Apply client-side filtering
      if (location != null && location.isNotEmpty) {
        equipment =
            equipment.where((eq) {
              final eqLocation = eq.displayLocation.toLowerCase();
              return eqLocation.contains(location.toLowerCase());
            }).toList();
      }

      if (maxRatePerDay != null) {
        equipment =
            equipment
                .where(
                  (eq) =>
                      eq.ratePerDay != null && eq.ratePerDay! <= maxRatePerDay,
                )
                .toList();
      }

      if (verifiedOnly == true) {
        equipment = equipment.where((eq) => eq.isVerified).toList();
      }

      return equipment;
    } catch (error) {
      debugPrint('Error getting equipment: $error');
      return [];
    }
  }

  Future<List<Equipment>> getEquipmentByOwner(String ownerId) async {
    try {
      debugPrint(
        'SupabaseService: getEquipmentByOwner called with ownerId: $ownerId',
      );

      // First, let's try a simpler query to test basic connectivity
      debugPrint('SupabaseService: Testing basic equipment table access...');
      await _client.from('equipment').select('count').limit(1);
      debugPrint('SupabaseService: Basic table access test successful');

      final response = await _client
          .from('equipment')
          .select()
          .eq('owner_id', ownerId)
          .order('created_at', ascending: false);

      debugPrint('SupabaseService: Query response received');
      final data = response as List<dynamic>;
      debugPrint('SupabaseService: Found ${data.length} equipment records');

      if (data.isNotEmpty) {
        debugPrint('SupabaseService: First record sample: ${data[0]}');
      }

      final equipment =
          data
              .map((e) => Equipment.fromMap(e as Map<String, dynamic>))
              .toList();

      debugPrint(
        'SupabaseService: Successfully converted ${equipment.length} equipment objects',
      );
      return equipment;
    } catch (error, stackTrace) {
      debugPrint('SupabaseService: Error getting equipment by owner: $error');
      debugPrint('SupabaseService: Stack trace: $stackTrace');
      return [];
    }
  }

  /// Create an equipment booking
  Future<bool> createEquipmentBooking({
    required String equipmentId,
    required String renterId,
    required String ownerId,
    required DateTime startDate,
    required DateTime endDate,
    required double totalCost,
  }) async {
    try {
      debugPrint('SupabaseService: Creating equipment booking...');

      final bookingData = {
        'equipment_id': equipmentId,
        'renter_id': renterId,
        'owner_id': ownerId,
        'start_date':
            startDate.toIso8601String().split('T').first, // YYYY-MM-DD format
        'end_date': endDate.toIso8601String().split('T').first,
        'total_cost': totalCost,
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      final response = await _client
          .from('equipment_bookings')
          .insert(bookingData);
      debugPrint(
        'SupabaseService: Equipment booking created successfully: $response',
      );

      return true;
    } catch (error, stackTrace) {
      debugPrint('SupabaseService: Error creating equipment booking: $error');
      debugPrint('SupabaseService: Stack trace: $stackTrace');
      return false;
    }
  }

  /// Get equipment bookings for a user (as renter)
  Future<List<Map<String, dynamic>>> getUserEquipmentBookings(
    String userId,
  ) async {
    try {
      debugPrint(
        'SupabaseService: Getting equipment bookings for user: $userId',
      );

      final response = await _client
          .from('equipment_bookings')
          .select('''
            *,
            equipment:equipment_id (
              id,
              name,
              type,
              daily_rate,
              hourly_rate,
              location,
              images
            ),
            owner:owner_id (
              id,
              name,
              email
            )
          ''')
          .eq('renter_id', userId)
          .order('created_at', ascending: false);

      debugPrint('SupabaseService: Found ${response.length} bookings for user');
      return response;
    } catch (error, stackTrace) {
      debugPrint(
        'SupabaseService: Error getting user equipment bookings: $error',
      );
      debugPrint('SupabaseService: Stack trace: $stackTrace');
      return [];
    }
  }

  /// Get equipment bookings for equipment owner
  Future<List<Map<String, dynamic>>> getOwnerEquipmentBookings(
    String ownerId,
  ) async {
    try {
      debugPrint(
        'SupabaseService: Getting equipment bookings for owner: $ownerId',
      );

      final response = await _client
          .from('equipment_bookings')
          .select('''
            *,
            equipment:equipment_id (
              id,
              name,
              type,
              daily_rate,
              hourly_rate,
              location,
              images
            ),
            renter:renter_id (
              id,
              name,
              email
            )
          ''')
          .eq('owner_id', ownerId)
          .order('created_at', ascending: false);

      debugPrint(
        'SupabaseService: Found ${response.length} bookings for owner',
      );
      return response;
    } catch (error, stackTrace) {
      debugPrint(
        'SupabaseService: Error getting owner equipment bookings: $error',
      );
      debugPrint('SupabaseService: Stack trace: $stackTrace');
      return [];
    }
  }

  /// Update equipment booking status
  Future<bool> updateEquipmentBookingStatus(
    String bookingId,
    String status,
  ) async {
    try {
      debugPrint(
        'SupabaseService: Updating booking $bookingId status to $status',
      );

      await _client
          .from('equipment_bookings')
          .update({
            'status': status,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', bookingId);

      debugPrint('SupabaseService: Booking status updated successfully');
      return true;
    } catch (error, stackTrace) {
      debugPrint('SupabaseService: Error updating booking status: $error');
      debugPrint('SupabaseService: Stack trace: $stackTrace');
      return false;
    }
  }

  /// Get user orders (for buyers)
  Future<List<Map<String, dynamic>>> getUserOrders(String userId) async {
    debugPrint('📦 Fetching orders for buyer: $userId');
    try {
      final response = await _client
          .from('orders')
          .select('''
            *,
            seller:users!seller_id (
              id,
              name,
              email
            ),
            crop:crops (
              id,
              name,
              variety,
              unit
            )
          ''')
          .eq('buyer_id', userId)
          .order('created_at', ascending: false);

      debugPrint('✅ Found ${response.length} orders in orders table');

      // If table has orders, return them
      if (response.isNotEmpty) {
        return List<Map<String, dynamic>>.from(response);
      }

      // If table is empty, try JSON fallback
      debugPrint('⚠️ Orders table empty, trying JSON fallback');
    } catch (error) {
      debugPrint('⚠️ Orders table error, trying JSON fallback: $error');
    }

    // FALLBACK: Try to get orders from users.orders JSON array
    try {
      final userData =
          await _client
              .from('users')
              .select('orders')
              .eq('id', userId)
              .maybeSingle();

      debugPrint('User data: $userData');

      if (userData != null && userData['orders'] != null) {
        List<Map<String, dynamic>> orders = List<Map<String, dynamic>>.from(
          (userData['orders'] as List).map((o) => Map<String, dynamic>.from(o)),
        );

        debugPrint('📦 Found ${orders.length} orders in JSON');

        // Filter only orders where this user is the buyer
        orders = orders.where((order) => order['buyer_id'] == userId).toList();

        debugPrint('📦 After filtering: ${orders.length} buyer orders');

        // Enrich orders with seller information
        for (var order in orders) {
          debugPrint('Processing order: ${order['id']}');
          if (order['seller_id'] != null) {
            try {
              final sellerData =
                  await _client
                      .from('users')
                      .select('id, name, email')
                      .eq('id', order['seller_id'])
                      .maybeSingle();

              if (sellerData != null) {
                order['seller'] = sellerData;
                debugPrint('✅ Added seller info for order ${order['id']}');
              }
            } catch (e) {
              debugPrint('Failed to fetch seller info: $e');
            }
          }
        }

        debugPrint('✅ Fetched ${orders.length} orders from JSON fallback');
        return orders;
      }
    } catch (jsonError) {
      debugPrint('JSON fallback also failed: $jsonError');
    }

    return [];
  }

  /// Get store products (for shop owners)
  Future<List<Map<String, dynamic>>> getStoreProducts(String sellerId) async {
    try {
      debugPrint('getStoreProducts: Fetching products for seller: $sellerId');

      // Try to get from products table first
      try {
        final response = await _client
            .from('products')
            .select('''
            *,
            seller:users!seller_id (
              id,
              name,
              email
            )
          ''')
            .eq('seller_id', sellerId)
            .order('created_at', ascending: false);

        debugPrint(
          'getStoreProducts: Found ${response.length} products from table',
        );
        if (response.isNotEmpty) {
          debugPrint('getStoreProducts: First product: ${response[0]}');
        }

        return List<Map<String, dynamic>>.from(response);
      } catch (tableError) {
        debugPrint('Products table not available: $tableError');
        debugPrint('Falling back to users.products collection...');

        // Fall back to getting from users.products JSON collection
        final userResponse =
            await _client
                .from('users')
                .select('products, id, name, email')
                .eq('id', sellerId)
                .single();

        if (userResponse['products'] != null) {
          final products = List<Map<String, dynamic>>.from(
            userResponse['products'].map((p) => Map<String, dynamic>.from(p)),
          );
          debugPrint(
            'getStoreProducts: Found ${products.length} products from collection',
          );
          return products;
        }

        return [];
      }
    } catch (error) {
      debugPrint('Error fetching store products: $error');
      return [];
    }
  }

  /// Create a new store product (for shop owners)
  /// Stores products as a JSON collection in users table
  Future<bool> createStoreProduct(Map<String, dynamic> productData) async {
    lastError = null;
    try {
      debugPrint('Creating store product with data: $productData');

      // Try to use products table first
      try {
        final response =
            await _client.from('products').insert(productData).select();
        debugPrint('Store product created in products table: $response');
        return response.isNotEmpty;
      } catch (tableError) {
        debugPrint('Products table not available: $tableError');
        debugPrint('Falling back to users.products JSON collection...');

        // Fall back to storing in users table as JSON collection
        final sellerId = productData['seller_id'];
        if (sellerId == null) {
          lastError = 'seller_id is required';
          return false;
        }

        // Get current products from user
        final userResponse =
            await _client
                .from('users')
                .select('products')
                .eq('id', sellerId)
                .single();

        List<dynamic> products = [];
        if (userResponse['products'] != null) {
          products = List<dynamic>.from(userResponse['products']);
        }

        // Add new product with generated ID
        final newProduct = {
          ...productData,
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'status':
              'available', // Ensure status is set for marketplace filtering
          'created_at': DateTime.now().toIso8601String(),
        };
        products.add(newProduct);

        // Update user's products collection
        await _client
            .from('users')
            .update({'products': products})
            .eq('id', sellerId);

        debugPrint('Product added to users.products collection');
        return true;
      }
    } catch (error, st) {
      debugPrint('Error creating store product: $error');
      debugPrint('Error type: ${error.runtimeType}');
      debugPrint('Stack trace: $st');
      lastError = error.toString();
      return false;
    }
  }

  /// Create store product and return detailed result for UI
  Future<Map<String, dynamic>> createStoreProductWithMessage(
    Map<String, dynamic> productData,
  ) async {
    try {
      debugPrint('Creating store product with data: $productData');

      final success = await createStoreProduct(productData);

      if (success) {
        return {
          'success': true,
          'message': '✅ Product created successfully!',
          'data': productData,
        };
      } else {
        final errorMsg = lastError ?? 'Failed to create product';

        // Check if products column doesn't exist
        if (errorMsg.contains('column users.products') &&
            errorMsg.contains('does not exist')) {
          return {
            'success': false,
            'message':
                '❌ Setup Required!\n\n'
                'Run this SQL in Supabase Dashboard:\n\n'
                'ALTER TABLE users ADD COLUMN products jsonb DEFAULT \'[]\'::jsonb;\n\n'
                'Or create products table using:\n'
                'database/ULTRA_SIMPLE_products.sql',
          };
        }

        // Check if products table doesn't exist
        if (errorMsg.contains('relation "public.products" does not exist') ||
            errorMsg.contains('Could not find the table')) {
          return {
            'success': false,
            'message':
                '❌ Products table missing!\n\n'
                'Run database/ULTRA_SIMPLE_products.sql in Supabase',
          };
        }

        return {
          'success': false,
          'message': '❌ Failed to create product.\n\n$errorMsg',
        };
      }
    } catch (error, st) {
      debugPrint('Error in createStoreProductWithMessage: $error');
      debugPrint('Stack trace: $st');

      return {'success': false, 'message': error.toString()};
    }
  }

  /// Update store product
  Future<bool> updateStoreProduct(
    String productId,
    Map<String, dynamic> updates,
  ) async {
    try {
      // Try updating the dedicated products table first
      final response =
          await _client
              .from('products')
              .update(updates)
              .eq('id', productId)
              .select();
      debugPrint(
        'Store product updated successfully in products table: $response',
      );
      return true;
    } catch (tableError) {
      debugPrint(
        'Products table update failed, trying JSON fallback: $tableError',
      );

      try {
        // Fetch all users with products arrays and update the matching product
        final users = await _client.from('users').select('id, products');
        for (final u in (users as List<dynamic>)) {
          final products = u['products'];
          if (products is List) {
            final idx = products.indexWhere(
              (p) => p != null && p['id']?.toString() == productId.toString(),
            );
            if (idx != -1) {
              final Map<String, dynamic> prod = Map<String, dynamic>.from(
                products[idx] as Map,
              );
              // Apply updates
              updates.forEach((k, v) {
                prod[k] = v;
              });
              prod['updated_at'] = DateTime.now().toIso8601String();
              products[idx] = prod;

              // Persist back to the user's products column
              final sellerId = u['id'];
              await _client
                  .from('users')
                  .update({'products': products})
                  .eq('id', sellerId);
              debugPrint(
                'Store product updated successfully in users.products JSON for seller $sellerId',
              );
              return true;
            }
          }
        }

        debugPrint('Product id $productId not found in users.products JSON');
        return false;
      } catch (jsonError) {
        debugPrint('Error updating product in JSON fallback: $jsonError');
        return false;
      }
    }
  }

  /// Get seller orders (for farmers selling crops)
  Future<List<Map<String, dynamic>>> getSellerOrders(String userId) async {
    debugPrint('📦 Fetching orders for seller: $userId');
    try {
      final response = await _client
          .from('orders')
          .select('''
            *,
            buyer:users!buyer_id (
              id,
              name,
              email
            ),
            crop:crops (
              id,
              name,
              variety,
              unit
            )
          ''')
          .eq('seller_id', userId)
          .order('created_at', ascending: false);

      debugPrint('✅ Found ${response.length} orders in orders table');

      // If table has orders, return them
      if (response.isNotEmpty) {
        return List<Map<String, dynamic>>.from(response);
      }

      // If table is empty, try JSON fallback
      debugPrint('⚠️ Orders table empty, trying JSON fallback');
    } catch (error) {
      debugPrint('⚠️ Orders table error, trying JSON fallback: $error');
    }

    // FALLBACK: Try to get orders from users.orders JSON array
    try {
      final userData =
          await _client
              .from('users')
              .select('orders')
              .eq('id', userId)
              .maybeSingle();

      debugPrint('Seller user data: $userData');

      if (userData != null && userData['orders'] != null) {
        List<Map<String, dynamic>> orders = List<Map<String, dynamic>>.from(
          (userData['orders'] as List).map((o) => Map<String, dynamic>.from(o)),
        );

        debugPrint('📦 Found ${orders.length} total orders in JSON');

        // Filter only orders where this user is the seller
        orders = orders.where((order) => order['seller_id'] == userId).toList();

        debugPrint('📦 After filtering: ${orders.length} seller orders');

        // Enrich orders with buyer information
        for (var order in orders) {
          debugPrint('Processing seller order: ${order['id']}');
          if (order['buyer_id'] != null) {
            try {
              final buyerData =
                  await _client
                      .from('users')
                      .select('id, name, email')
                      .eq('id', order['buyer_id'])
                      .maybeSingle();

              if (buyerData != null) {
                order['buyer'] = buyerData;
                debugPrint('✅ Added buyer info for order ${order['id']}');
              }
            } catch (e) {
              debugPrint('Failed to fetch buyer info: $e');
            }
          }
        }

        debugPrint(
          '✅ Fetched ${orders.length} seller orders from JSON fallback',
        );
        return orders;
      }
    } catch (jsonError) {
      debugPrint('JSON fallback also failed: $jsonError');
    }

    return [];
  }

  /// Create a new order from marketplace
  Future<bool> createOrder({
    required String buyerId,
    required String sellerId,
    required String itemId, // Can be crop ID or product ID
    required String itemType, // 'crop' or 'product'
    required double quantity,
    required double unitPrice,
    required double totalAmount,
    String? deliveryLocation,
    DateTime? deliveryDate,
  }) async {
    try {
      debugPrint('SupabaseService: Creating order for $itemType...');

      // First, validate and check inventory
      String actualItemId;
      int currentStock = 0;

      if (itemType == 'crop') {
        actualItemId =
            itemId.startsWith('crop_') ? itemId.substring(5) : itemId;

        // Check crop inventory
        final cropResponse =
            await _client
                .from('crops')
                .select('quantity')
                .eq('id', actualItemId)
                .single();

        currentStock = (cropResponse['quantity'] ?? 0).toInt();
        debugPrint(
          'SupabaseService: Crop $actualItemId has $currentStock stock, ordered: $quantity',
        );
      } else if (itemType == 'product') {
        actualItemId =
            itemId.startsWith('product_') ? itemId.substring(8) : itemId;

        // Try to check product inventory in products table first
        try {
          final productResponse =
              await _client
                  .from('products')
                  .select('stock_quantity')
                  .eq('id', actualItemId)
                  .single();

          currentStock = (productResponse['stock_quantity'] ?? 0).toInt();
          debugPrint(
            'SupabaseService: Product $actualItemId has $currentStock stock (from table), ordered: $quantity',
          );
        } catch (productTableError) {
          debugPrint(
            'Products table not available for inventory check, using JSON fallback: $productTableError',
          );

          // Fallback: search users.products arrays
          try {
            final users = await _client.from('users').select('id, products');
            bool found = false;
            for (final u in (users as List<dynamic>)) {
              final products = u['products'];
              if (products is List) {
                for (final p in products) {
                  if (p != null &&
                      p['id']?.toString() == actualItemId.toString()) {
                    currentStock =
                        (p['stock_quantity'] ?? p['stock'] ?? 0).toInt();
                    found = true;
                    break;
                  }
                }
              }
              if (found) break;
            }
            debugPrint(
              'SupabaseService: Product $actualItemId has $currentStock stock (from JSON fallback), ordered: $quantity',
            );
          } catch (jsonInventoryError) {
            debugPrint(
              'Error reading inventory from JSON fallback: $jsonInventoryError',
            );
            currentStock = 0;
          }
        }
      } else {
        throw Exception('Invalid item type: $itemType');
      }

      // Validate stock availability
      if (currentStock < quantity.toInt()) {
        throw Exception(
          'Insufficient stock. Available: $currentStock, Requested: $quantity',
        );
      }

      // Try to create order in orders table first
      String? orderId;

      try {
        // Build minimal order data
        final orderData = {
          'buyer_id': buyerId,
          'seller_id': sellerId,
          'quantity': quantity,
          'total_amount': totalAmount,
          'status': 'pending',
          'payment_status': 'pending',
        };

        // Try adding crop_id if it's a crop order
        if (itemType == 'crop') {
          orderData['crop_id'] = actualItemId;
        }

        // Create the order
        final response =
            await _client.from('orders').insert(orderData).select().single();
        orderId = response['id'];
        debugPrint('SupabaseService: Order created in table: $orderId');
      } catch (tableError) {
        debugPrint(
          '⚠️ Orders table not working, using JSON fallback: $tableError',
        );

        // FALLBACK: Store order as JSON in users table
        orderId = DateTime.now().millisecondsSinceEpoch.toString();
        final orderJson = {
          'id': orderId,
          'buyer_id': buyerId,
          'seller_id': sellerId,
          'item_id': actualItemId,
          'item_type': itemType,
          'quantity': quantity,
          'unit_price': unitPrice,
          'total_amount': totalAmount,
          'delivery_location': deliveryLocation,
          'delivery_date': deliveryDate?.toIso8601String(),
          'status': 'pending',
          'payment_status': 'pending',
          'created_at': DateTime.now().toIso8601String(),
        };

        // Add to buyer's orders array
        try {
          final buyerData =
              await _client
                  .from('users')
                  .select('orders')
                  .eq('id', buyerId)
                  .maybeSingle();

          List<dynamic> buyerOrders = [];
          if (buyerData != null && buyerData['orders'] != null) {
            buyerOrders = List.from(buyerData['orders']);
          }
          buyerOrders.insert(0, orderJson);

          await _client
              .from('users')
              .update({'orders': buyerOrders})
              .eq('id', buyerId);
          debugPrint('✅ Order stored in buyer JSON: $orderId');
        } catch (e) {
          debugPrint('Failed to store order in buyer JSON: $e');
        }

        // Add to seller's orders array
        try {
          final sellerData =
              await _client
                  .from('users')
                  .select('orders')
                  .eq('id', sellerId)
                  .maybeSingle();

          List<dynamic> sellerOrders = [];
          if (sellerData != null && sellerData['orders'] != null) {
            sellerOrders = List.from(sellerData['orders']);
          }
          sellerOrders.insert(0, orderJson);

          await _client
              .from('users')
              .update({'orders': sellerOrders})
              .eq('id', sellerId);
          debugPrint('✅ Order stored in seller JSON: $orderId');
        } catch (e) {
          debugPrint('Failed to store order in seller JSON: $e');
        }
      }

      // Update inventory after successful order creation
      final newStock = currentStock - quantity.toInt();

      if (itemType == 'crop') {
        await _client
            .from('crops')
            .update({'quantity': newStock})
            .eq('id', actualItemId);
        debugPrint(
          'SupabaseService: Updated crop $actualItemId stock to $newStock',
        );
      } else if (itemType == 'product') {
        // Try updating products table stock
        try {
          await _client
              .from('products')
              .update({'stock_quantity': newStock})
              .eq('id', actualItemId);
          debugPrint(
            'SupabaseService: Updated product $actualItemId stock to $newStock (table)',
          );
        } catch (updateTableError) {
          debugPrint(
            'Products table update failed, updating JSON fallback: $updateTableError',
          );
          try {
            // Find the user that owns this product and update their products array
            final users = await _client.from('users').select('id, products');
            for (final u in (users as List<dynamic>)) {
              final products = u['products'];
              if (products is List) {
                final idx = products.indexWhere(
                  (p) =>
                      p != null &&
                      p['id']?.toString() == actualItemId.toString(),
                );
                if (idx != -1) {
                  final prod = Map<String, dynamic>.from(products[idx] as Map);
                  prod['stock_quantity'] = newStock;
                  prod['updated_at'] = DateTime.now().toIso8601String();
                  products[idx] = prod;
                  final sellerId = u['id'];
                  await _client
                      .from('users')
                      .update({'products': products})
                      .eq('id', sellerId);
                  debugPrint(
                    'SupabaseService: Updated product $actualItemId stock to $newStock (JSON fallback) for seller $sellerId',
                  );
                  break;
                }
              }
            }
          } catch (jsonUpdateError) {
            debugPrint(
              'Failed to update product stock in JSON fallback: $jsonUpdateError',
            );
          }
        }
      }

      return true;
    } catch (error, stackTrace) {
      debugPrint('❌ SupabaseService: Error creating order: $error');
      debugPrint('Stack trace: $stackTrace');

      // Re-throw the error with more context so UI can show it
      if (error.toString().contains('relation') &&
          error.toString().contains('does not exist')) {
        throw Exception(
          'Database table missing. Please check orders table exists.',
        );
      } else if (error.toString().contains('violates not-null constraint')) {
        throw Exception('Missing required field: ${error.toString()}');
      } else if (error.toString().contains('violates foreign key constraint')) {
        throw Exception('Invalid reference: ${error.toString()}');
      } else {
        throw Exception('Order creation failed: ${error.toString()}');
      }
    }
  }
}
