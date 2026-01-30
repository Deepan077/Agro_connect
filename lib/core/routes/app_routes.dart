import 'package:flutter/material.dart';
import 'package:agro_connect/features/auth/screens/splash_screen.dart';
import 'package:agro_connect/features/auth/screens/login_screen.dart';
import 'package:agro_connect/features/auth/screens/register_screen.dart';
import 'package:agro_connect/features/home/screens/home_screen.dart';
import 'package:agro_connect/features/profile/screens/profile_screen.dart';
import 'package:agro_connect/features/farmer/hire_workers_screen.dart';
import 'package:agro_connect/features/farmer/rent_equipment_screen.dart';
import 'package:agro_connect/features/farmer/sell_crops_screen.dart';
import 'package:agro_connect/features/farmer/my_job_posts_screen.dart';
import 'package:agro_connect/features/worker/available_jobs_screen.dart';
import 'package:agro_connect/features/equipment/my_equipment_screen.dart';
import 'package:agro_connect/features/shop/my_store_screen.dart';
import 'package:agro_connect/features/buyer/order_history_screen.dart';
import 'package:agro_connect/features/setup/database_setup_screen.dart';
import 'package:agro_connect/features/diagnostics/network_diagnostics_screen.dart';
import 'package:agro_connect/features/reviews/screens/reviews_screen.dart';
import 'package:agro_connect/features/examples/farmers_list_screen.dart';
import 'package:agro_connect/features/reviews/screens/all_users_list_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String databaseSetup = '/database-setup';
  static const String networkDiagnostics = '/network-diagnostics';

  // Farmer routes
  static const String hireWorkers = '/hire-workers';
  static const String rentEquipment = '/rent-equipment';
  static const String sellCrops = '/sell-crops';
  static const String myJobPosts = '/my-job-posts';

  // Worker routes
  static const String availableJobs = '/available-jobs';

  // Equipment holder routes
  static const String myEquipment = '/my-equipment';

  // Shop owner routes
  static const String myStore = '/my-store';
  static const String productDebug = '/product-debug';

  // Buyer routes
  static const String orderHistory = '/order-history';
  
  // Reviews routes
  static const String reviews = '/reviews';
  
  // Example routes
  static const String farmersList = '/farmers-list';
  static const String allUsersList = '/all-users-list';
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case home:
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case profile:
        return MaterialPageRoute(builder: (_) => const ProfileScreen());
      case databaseSetup:
        return MaterialPageRoute(builder: (_) => const DatabaseSetupScreen());
      case networkDiagnostics:
        return MaterialPageRoute(
          builder: (_) => const NetworkDiagnosticsScreen(),
        );

      // Farmer routes
      case hireWorkers:
        return MaterialPageRoute(builder: (_) => const HireWorkersScreen());
      case myJobPosts:
        return MaterialPageRoute(builder: (_) => const MyJobPostsScreen());
      case rentEquipment:
        return MaterialPageRoute(builder: (_) => const RentEquipmentScreen());
      case sellCrops:
        return MaterialPageRoute(builder: (_) => const SellCropsScreen());

      // Worker routes
      case availableJobs:
        return MaterialPageRoute(builder: (_) => const AvailableJobsScreen());

      // Equipment holder routes
      case myEquipment:
        return MaterialPageRoute(builder: (_) => const MyEquipmentScreen());

      // Shop owner routes
      case myStore:
        return MaterialPageRoute(builder: (_) => const MyStoreScreen());
      case productDebug:
        return MaterialPageRoute(
          builder:
              (_) => Scaffold(
                appBar: AppBar(title: const Text('Product Debug')),
                body: const Center(
                  child: Text('Product debug screen not implemented'),
                ),
              ),
        );
      // Buyer routes
      case orderHistory:
        return MaterialPageRoute(builder: (_) => OrderHistoryScreen());
        
      // Reviews routes
      case reviews:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => ReviewsScreen(
            userId: args?['userId'] ?? '',
            userName: args?['userName'] ?? 'User',
            userType: args?['userType'],
            canWriteReview: args?['canWriteReview'] ?? false,
          ),
        );
        
      // Example routes
      case farmersList:
        return MaterialPageRoute(builder: (_) => const FarmersListScreen());
      case allUsersList:
        return MaterialPageRoute(builder: (_) => const AllUsersListScreen());
      default:
        return MaterialPageRoute(
          builder:
              (_) => Scaffold(
                body: Center(
                  child: Text('No route defined for ${settings.name}'),
                ),
              ),
        );
    }
  }
}
