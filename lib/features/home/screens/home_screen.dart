import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';
import 'package:agro_connect/core/routes/app_routes.dart';
import 'package:agro_connect/core/enums/user_role.dart';
import 'package:agro_connect/features/reviews/review_integration.dart';
import 'package:agro_connect/features/marketplace/screens/marketplace_screen.dart';
import 'package:agro_connect/features/farmer/my_rentals_screen.dart';
import 'package:agro_connect/features/equipment/equipment_bookings_screen.dart';
import 'package:agro_connect/features/equipment/rental_history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      _HomeTab(onNavigateToTab: _navigateToTab),
      const MarketplaceScreen(),
    ];
  }

  void _navigateToTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          const BottomNavigationBarItem(
            icon: Icon(Icons.store),
            label: 'Marketplace',
          ),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final Function(int) onNavigateToTab;

  const _HomeTab({required this.onNavigateToTab});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    if (user == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Session expired'),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushReplacementNamed(context, AppRoutes.login);
                },
                child: const Text('Login again'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Welcome, ${user.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.profile);
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authProvider.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, AppRoutes.login);
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),

            const SizedBox(height: 12),

            Text(
              'Features',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: _buildFeatureCards(context, user.role, user, onNavigateToTab),
            ),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildFeatureCards(
    BuildContext context,
    UserRole role,
    dynamic user,
    Function(int) onNavigateToTab,
  ) {
    final features = <Widget>[];

    switch (role) {
      case UserRole.farmer:
        features.addAll([
          _FeatureCard(
            icon: Icons.people,
            title: 'Hire Workers',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.hireWorkers);
            },
          ),
          _FeatureCard(
            icon: Icons.agriculture,
            title: 'Rent Equipment',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.rentEquipment);
            },
          ),
          _FeatureCard(
            icon: Icons.calendar_today,
            title: 'My Rentals',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const MyRentalsScreen(),
                ),
              );
            },
          ),
          _FeatureCard(
            icon: Icons.shopping_cart,
            title: 'Buy Supplies',
            onTap: () {
              // Navigate to marketplace tab
              onNavigateToTab(1);
            },
          ),
          _FeatureCard(
            icon: Icons.sell,
            title: 'Sell Crops',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.sellCrops);
            },
          ),
          _FeatureCard(
            icon: Icons.reviews,
            title: 'My Reviews',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.reviews, arguments: {
                'userId': user.id,
                'userName': user.name,
                'userType': ReviewIntegration.getUserTypeFromRole(user.role),
                'canWriteReview': false,
              });
            },
          ),
          _FeatureCard(
            icon: Icons.people_alt,
            title: 'Review Anyone',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.allUsersList);
            },
          ),
        ]);
      case UserRole.worker:
        features.addAll([
          _FeatureCard(
            icon: Icons.work,
            title: 'Available Jobs',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.availableJobs);
            },
          ),
          _FeatureCard(
            icon: Icons.history,
            title: 'Work History',
            onTap: () {
              // Navigate to work history/applications
              Navigator.pushNamed(context, AppRoutes.availableJobs);
            },
          ),
          _FeatureCard(
            icon: Icons.calendar_today,
            title: 'Schedule',
            onTap: () {
              // Show daily status/schedule
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Check your daily status in the feed'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          _FeatureCard(
            icon: Icons.reviews,
            title: 'My Reviews',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.reviews, arguments: {
                'userId': user.id,
                'userName': user.name,
                'userType': ReviewIntegration.getUserTypeFromRole(user.role),
                'canWriteReview': false,
              });
            },
          ),
          _FeatureCard(
            icon: Icons.reviews,
            title: 'My Reviews',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.reviews, arguments: {
                'userId': user.id,
                'userName': user.name,
                'userType': ReviewIntegration.getUserTypeFromRole(user.role),
                'canWriteReview': false,
              });
            },
          ),
        ]);
      case UserRole.equipmentHolder:
        features.addAll([
          _FeatureCard(
            icon: Icons.agriculture,
            title: 'My Equipment',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.myEquipment);
            },
          ),
          _FeatureCard(
            icon: Icons.book_online,
            title: 'Bookings',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const EquipmentBookingsScreen(),
                ),
              );
            },
          ),
          _FeatureCard(
            icon: Icons.history,
            title: 'Rental History',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RentalHistoryScreen(),
                ),
              );
            },
          ),
          _FeatureCard(
            icon: Icons.people,
            title: 'Browse Farmers',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.farmersList);
            },
          ),
        ]);
      case UserRole.shopOwner:
        features.addAll([
          _FeatureCard(
            icon: Icons.store,
            title: 'My Store',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.myStore);
            },
          ),
          _FeatureCard(
            icon: Icons.inventory,
            title: 'Inventory',
            onTap: () {
              // Navigate to My Store which shows inventory
              Navigator.pushNamed(context, AppRoutes.myStore);
            },
          ),
          _FeatureCard(
            icon: Icons.shopping_basket,
            title: 'Orders',
            onTap: () {
              // Navigate to order history
              Navigator.pushNamed(context, AppRoutes.orderHistory);
            },
          ),
          _FeatureCard(
            icon: Icons.people,
            title: 'Browse Farmers',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.farmersList);
            },
          ),
          _FeatureCard(
            icon: Icons.reviews,
            title: 'My Reviews',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.reviews, arguments: {
                'userId': user.id,
                'userName': user.name,
                'userType': ReviewIntegration.getUserTypeFromRole(user.role),
                'canWriteReview': false,
              });
            },
          ),
        ]);
      case UserRole.buyer:
        features.addAll([
          _FeatureCard(
            icon: Icons.shopping_cart,
            title: 'Buy Products',
            onTap: () {
              // Navigate to marketplace tab
              onNavigateToTab(1);
            },
          ),
          _FeatureCard(
            icon: Icons.agriculture,
            title: 'Rent Equipment',
            onTap: () {
              // Navigate to marketplace tab which now shows equipment
              onNavigateToTab(1);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Browse equipment in the marketplace'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          _FeatureCard(
            icon: Icons.history,
            title: 'Order History',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.orderHistory);
            },
          ),
          _FeatureCard(
            icon: Icons.people,
            title: 'Browse Farmers',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.farmersList);
            },
          ),
          _FeatureCard(
            icon: Icons.favorite,
            title: 'Favorites',
            onTap: () {
              // Navigate to marketplace to browse items
              onNavigateToTab(1);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Browse marketplace to find products'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          _FeatureCard(
            icon: Icons.reviews,
            title: 'My Reviews',
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.reviews, arguments: {
                'userId': user.id,
                'userName': user.name,
                'userType': ReviewIntegration.getUserTypeFromRole(user.role),
                'canWriteReview': false,
              });
            },
          ),
        ]);
    }

    return features;
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 36, color: theme.colorScheme.primary),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
