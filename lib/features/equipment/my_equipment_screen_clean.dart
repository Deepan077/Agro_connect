import 'package:flutter/material.dart';
import 'package:agro_connect/core/utils/role_access.dart';
import 'package:agro_connect/core/enums/user_role.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:agro_connect/core/models/equipment.dart';

class MyEquipmentScreen extends StatefulWidget {
  const MyEquipmentScreen({super.key});

  @override
  State<MyEquipmentScreen> createState() => _MyEquipmentScreenState();
}

class _MyEquipmentScreenState extends State<MyEquipmentScreen> {
  List<MyEquipment> _equipment = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadEquipment();
  }

  Future<void> _loadEquipment() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final authProvider = context.read<AuthProvider>();
      final currentUser = authProvider.currentUser;

      if (currentUser == null) {
        setState(() {
          _error = 'User not authenticated';
          _isLoading = false;
        });
        return;
      }

      // Load equipment owned by this equipment holder
      final supabaseService = SupabaseService();
      final equipment = await supabaseService.getEquipmentByOwner(
        currentUser.id,
      );

      // Convert Equipment to MyEquipment
      final myEquipment =
          equipment.map((eq) => MyEquipment.fromEquipment(eq)).toList();

      setState(() {
        _equipment = myEquipment;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading equipment: $e');
      setState(() {
        _error = 'Failed to load equipment: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Check if user is an equipment holder
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;
    debugPrint('MyEquipmentScreen - Current user: ${user?.email}');
    debugPrint('MyEquipmentScreen - User role: ${user?.role}');
    debugPrint(
      'MyEquipmentScreen - Is equipment holder: ${user?.role == UserRole.equipmentHolder}',
    );

    if (!RoleAccess.hasSpecificRole(context, UserRole.equipmentHolder)) {
      debugPrint(
        'MyEquipmentScreen - Access denied for user role: ${user?.role}',
      );
      return RoleAccess.accessDeniedWidget(context, 'Equipment Holders');
    }

    debugPrint('MyEquipmentScreen - Access granted for equipment holder');

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('My Equipment'),
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('My Equipment'),
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'Error Loading Equipment',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadEquipment,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Equipment'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: _showAnalytics,
          ),
        ],
      ),
      body:
          _equipment.isEmpty
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.agriculture, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text(
                      'No Equipment Added Yet',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add your first equipment to start renting it out',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _addNewEquipment,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Equipment'),
                    ),
                  ],
                ),
              )
              : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _equipment.length,
                itemBuilder: (context, index) {
                  final equipment = _equipment[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color:
                                      Theme.of(
                                        context,
                                      ).colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  _getEquipmentIcon(equipment.type),
                                  size: 30,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      equipment.name,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      equipment.model,
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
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
                                  color: _getStatusColor(equipment.status),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  equipment.status,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            equipment.description,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 8),
                          if (equipment.features.isNotEmpty)
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children:
                                  equipment.features.map((feature) {
                                    return Chip(
                                      label: Text(
                                        feature,
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      backgroundColor:
                                          Theme.of(
                                            context,
                                          ).colorScheme.secondaryContainer,
                                    );
                                  }).toList(),
                            ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color:
                                  Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    Column(
                                      children: [
                                        Text(
                                          'Daily',
                                          style:
                                              Theme.of(
                                                context,
                                              ).textTheme.bodySmall,
                                        ),
                                        Text(
                                          '₹${equipment.dailyRate.toStringAsFixed(0)}',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium?.copyWith(
                                            color:
                                                Theme.of(
                                                  context,
                                                ).colorScheme.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        Text(
                                          'Weekly',
                                          style:
                                              Theme.of(
                                                context,
                                              ).textTheme.bodySmall,
                                        ),
                                        Text(
                                          '₹${equipment.weeklyRate.toStringAsFixed(0)}',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium?.copyWith(
                                            color:
                                                Theme.of(
                                                  context,
                                                ).colorScheme.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        Text(
                                          'Monthly',
                                          style:
                                              Theme.of(
                                                context,
                                              ).textTheme.bodySmall,
                                        ),
                                        Text(
                                          '₹${equipment.monthlyRate.toStringAsFixed(0)}',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium?.copyWith(
                                            color:
                                                Theme.of(
                                                  context,
                                                ).colorScheme.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _editEquipment(equipment),
                                  icon: const Icon(Icons.edit),
                                  label: const Text('Edit'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _viewBookings(equipment),
                                  icon: const Icon(Icons.calendar_today),
                                  label: const Text('Bookings'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed:
                                      equipment.status == 'Available'
                                          ? () => _toggleAvailability(equipment)
                                          : null,
                                  icon: Icon(
                                    equipment.status == 'Available'
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                  ),
                                  label: Text(
                                    equipment.status == 'Available'
                                        ? 'Hide'
                                        : 'Show',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addNewEquipment,
        child: const Icon(Icons.add),
      ),
    );
  }

  IconData _getEquipmentIcon(String type) {
    switch (type) {
      case 'Tractor':
        return Icons.agriculture;
      case 'Irrigation':
        return Icons.water_drop;
      case 'Planter':
        return Icons.grass;
      case 'Harvester':
        return Icons.agriculture;
      case 'Sprayer':
        return Icons.science;
      default:
        return Icons.build;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'available':
        return Colors.green;
      case 'rented':
        return Colors.blue;
      case 'maintenance':
        return Colors.orange;
      case 'unavailable':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _editEquipment(MyEquipment equipment) {
    // TODO: Implement edit equipment dialog
  }

  void _viewBookings(MyEquipment equipment) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('${equipment.name} Bookings'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: const Text('Green Valley Farm'),
                  subtitle: const Text('July 25-28, 2025'),
                ),
                ListTile(
                  title: const Text('Sunny Acres Farm'),
                  subtitle: const Text('August 10-15, 2025'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  void _toggleAvailability(MyEquipment equipment) {
    setState(() {
      equipment.status =
          equipment.status == 'Available' ? 'Hidden' : 'Available';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${equipment.name} is now ${equipment.status == 'Available' ? 'visible' : 'hidden'}',
        ),
      ),
    );
  }

  void _addNewEquipment() {
    // TODO: Implement add new equipment dialog
  }

  void _showAnalytics() {
    // TODO: Implement analytics dialog
  }
}

class MyEquipment {
  final String id;
  final String name;
  final String model;
  final String type;
  final double dailyRate;
  final double weeklyRate;
  final double monthlyRate;
  String status;
  final String description;
  final List<String> features;
  final int totalBookings;
  final double revenue;
  final DateTime? nextBooking;

  MyEquipment({
    required this.id,
    required this.name,
    required this.model,
    required this.type,
    required this.dailyRate,
    required this.weeklyRate,
    required this.monthlyRate,
    required this.status,
    required this.description,
    required this.features,
    required this.totalBookings,
    required this.revenue,
    this.nextBooking,
  });

  factory MyEquipment.fromEquipment(Equipment equipment) {
    return MyEquipment(
      id: equipment.id,
      name: equipment.name,
      model: equipment.model ?? 'Unknown Model',
      type: equipment.type,
      dailyRate: equipment.ratePerDay ?? 0.0,
      weeklyRate: (equipment.ratePerDay ?? 0.0) * 7,
      monthlyRate: (equipment.ratePerDay ?? 0.0) * 30,
      status: equipment.availabilityStatus,
      description: equipment.description ?? 'No description available',
      features:
          equipment.specifications != null
              ? equipment.specifications!.keys.toList()
              : [],
      totalBookings: 0, // TODO: Calculate from bookings
      revenue: 0.0, // TODO: Calculate from completed bookings
      nextBooking: null, // TODO: Get from upcoming bookings
    );
  }
}
