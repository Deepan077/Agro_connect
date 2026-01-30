import 'package:flutter/foundation.dart';
import 'package:agro_connect/core/models/user.dart';
import 'package:agro_connect/core/enums/user_role.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'package:hive_flutter/hive_flutter.dart';

class AuthProvider extends ChangeNotifier {
  static const String _authBox = 'auth_box';
  static const String _userKey = 'current_user';

  User? _currentUser;
  bool _isLoading = false;
  final SupabaseService _supabaseService = SupabaseService();

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  /// Check authentication status with detailed logging
  void checkAuthStatus() {
    debugPrint('=== Authentication Status Check ===');
    debugPrint('Current user: ${_currentUser?.email ?? 'None'}');
    debugPrint('Is authenticated: $isAuthenticated');
    debugPrint('User role: ${_currentUser?.role.name ?? 'None'}');

    try {
      final session = Supabase.instance.client.auth.currentSession;
      debugPrint('Supabase session: ${session?.user.email ?? 'None'}');
    } catch (e) {
      debugPrint('Supabase session check failed: $e');
    }
    debugPrint('===================================');
  }

  AuthProvider() {
    _loadUser();
  }

  Future<void> _loadUser() async {
    try {
      debugPrint('Loading cached user data...');
      final box = await Hive.openBox(_authBox);
      final userData = box.get(_userKey);
      if (userData != null) {
        _currentUser = User.fromJson(Map<String, dynamic>.from(userData));
        debugPrint(
          'Cached user loaded: ${_currentUser?.email} (${_currentUser?.role.name})',
        );
        notifyListeners();
      } else {
        debugPrint('No cached user data found');
      }

      // Also check Supabase session if network is available
      try {
        final session = Supabase.instance.client.auth.currentSession;
        if (session != null) {
          debugPrint(
            'Active Supabase session found for: ${session.user.email}',
          );
        } else {
          debugPrint('No active Supabase session');
        }
      } catch (e) {
        debugPrint(
          'Could not check Supabase session (likely network issue): $e',
        );
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  Future<void> signIn(String email, String password) async {
    _setLoading(true);
    try {
      debugPrint('Attempting login with email: $email');

      // Sign in with Supabase Auth
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      debugPrint('Login response: ${response.user?.id}');

      if (response.user != null) {
        // Get the user profile from our users table
        final userProfile = await _supabaseService.getUserProfile(
          response.user!.id,
        );
        if (userProfile != null) {
          _currentUser = userProfile;

          // Save to local storage
          final box = await Hive.openBox(_authBox);
          await box.put(_userKey, _currentUser!.toJson());

          notifyListeners();
        } else {
          debugPrint(
            'User profile not found for auth user ${response.user!.id}. Attempting to create minimal profile...',
          );

          // Build a minimal profile from auth user data and attempt to upsert
          final authUser = response.user!;
          final nameFromMeta =
              authUser.userMetadata?['name'] as String? ??
              authUser.email?.split('@').first ??
              'User';

          final fallbackUser = User(
            id: authUser.id,
            email: authUser.email ?? '',
            name: nameFromMeta,
            phoneNumber:
                authUser.userMetadata?['phone_number'] as String? ?? '',
            role: UserRole.farmer, // default role when unknown
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

          final created = await _supabaseService.updateUserProfile(
            fallbackUser,
          );
          if (created) {
            debugPrint('Fallback user profile created for ${authUser.id}');
            _currentUser = fallbackUser;

            // Save to local storage
            final box = await Hive.openBox(_authBox);
            await box.put(_userKey, _currentUser!.toJson());

            notifyListeners();
          } else {
            throw Exception('User profile not found in database');
          }
        }
      } else {
        throw Exception('Authentication failed - no user returned');
      }

      _setLoading(false);
    } catch (e) {
      _setLoading(false);
      debugPrint('Login error: $e');

      // Provide more specific error messages
      String errorMessage = 'Login failed';

      if (e.toString().contains('Invalid login credentials')) {
        errorMessage =
            'Invalid email or password. Please check your credentials.';
      } else if (e.toString().contains('Email not confirmed')) {
        errorMessage =
            'Please check your email and confirm your account before logging in.';
      } else if (e.toString().contains('400')) {
        errorMessage =
            'Invalid email format or credentials. Please check and try again.';
      } else if (e.toString().contains('User not found')) {
        errorMessage =
            'No account found with this email. Please register first.';
      } else {
        errorMessage = 'Login failed: ${e.toString()}';
      }

      throw Exception(errorMessage);
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
  }) async {
    _setLoading(true);
    try {
      debugPrint('=== REGISTRATION START ===');
      debugPrint('Registering user: $name ($email)');
      debugPrint('Selected role: ${role.name} (${role.label})');

      // Sign up with Supabase Auth with email confirmation disabled for dev
      final response = await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
        data: {'name': name, 'role': role.label, 'phone_number': phone},
        emailRedirectTo: null, // Disable email confirmation redirect
      );

      debugPrint('Auth signup response: ${response.user?.id}');
      debugPrint('Auth user metadata: ${response.user?.userMetadata}');

      if (response.user != null) {
        // Test database connection first
        debugPrint('Testing database connection...');
        await _supabaseService.testDatabaseConnection();

        // Wait a moment for the trigger to create the user profile
        debugPrint(
          'Auth user created, waiting for trigger to create profile...',
        );
        await Future.delayed(const Duration(milliseconds: 500));

        // Try to get the user profile created by the trigger
        final userProfile = await _supabaseService.getUserProfile(
          response.user!.id,
        );

        if (userProfile != null) {
          debugPrint('✅ User profile created successfully by trigger');
          debugPrint('Profile role: ${userProfile.role}');
          _currentUser = userProfile;

          // Save to local storage
          final box = await Hive.openBox(_authBox);
          await box.put(_userKey, _currentUser!.toJson());

          notifyListeners();
        } else {
          // If trigger failed, create manually as fallback
          debugPrint('❌ Trigger failed, creating user profile manually...');
          debugPrint('Auth user ID: ${response.user!.id}');
          debugPrint('Auth user email: ${response.user!.email}');
          debugPrint('Auth user metadata: ${response.user!.userMetadata}');

          final newUser = User(
            id: response.user!.id, // Use exact auth user ID
            email: email,
            name: name,
            phoneNumber: phone,
            role: role,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

          debugPrint('Creating user with data: ${newUser.toJson()}');
          debugPrint('Role value being sent: ${role.label}');
          debugPrint('UserRole enum: ${role.name}');

          final success = await _supabaseService.updateUserProfile(newUser);
          if (success) {
            debugPrint('Manual user profile creation successful');
            _currentUser = newUser;

            // Save to local storage
            final box = await Hive.openBox(_authBox);
            await box.put(_userKey, _currentUser!.toJson());

            notifyListeners();
          } else {
            debugPrint('Regular upsert failed, trying database function...');
            // Try using the database function as final fallback
            final functionSuccess = await _supabaseService
                .createUserProfileWithFunction(newUser);
            if (functionSuccess) {
              debugPrint(
                '✅ User profile created successfully using database function',
              );
              _currentUser = newUser;

              // Save to local storage
              final box = await Hive.openBox(_authBox);
              await box.put(_userKey, _currentUser!.toJson());

              notifyListeners();
            } else {
              debugPrint('❌ All user profile creation methods failed');
              throw Exception(
                'Failed to create user profile - please contact support',
              );
            }
          }
        }
      }

      _setLoading(false);
    } catch (e) {
      _setLoading(false);
      rethrow;
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      // Sign out from Supabase
      await Supabase.instance.client.auth.signOut();

      // Clear local storage
      final box = await Hive.openBox(_authBox);
      await box.delete(_userKey);

      _currentUser = null;
      notifyListeners();
      _setLoading(false);
    } catch (e) {
      _setLoading(false);
      rethrow;
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
