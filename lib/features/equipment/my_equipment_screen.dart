import 'package:flutter/material.dart';
import 'package:agro_connect/core/utils/role_access.dart';
import 'package:agro_connect/core/enums/user_role.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:agro_connect/core/models/equipment.dart';
import 'package:agro_connect/core/config/supabase_config.dart';

class MyEquipmentScreen extends StatefulWidget {
  const MyEquipmentScreen({super.key});

  @override
  State<MyEquipmentScreen> createState() => _MyEquipmentScreenState();
}

class _MyEquipmentScreenState extends State<MyEquipmentScreen> {
  List<MyEquipment> _equipment = [];
  bool _isLoading = false;
  String? _error;
  bool _hasLoaded = false;

  @override
  void initState() {
    super.initState();
    // Don't load here, wait for didChangeDependencies
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Load equipment after dependencies are available
    if (!_hasLoaded) {
      _hasLoaded = true;
      _loadEquipment();
    }
  }

  Future<void> _loadEquipment() async {
    if (!mounted) return;

    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentUser = authProvider.currentUser;

      debugPrint(
        'MyEquipmentScreen: Loading equipment for user: ${currentUser?.email}',
      );
      debugPrint('MyEquipmentScreen: User ID: ${currentUser?.id}');
      debugPrint('MyEquipmentScreen: User role: ${currentUser?.role}');

      if (currentUser == null) {
        debugPrint('MyEquipmentScreen: User not authenticated');
        if (mounted) {
          setState(() {
            _error = 'User not authenticated';
            _isLoading = false;
          });
        }
        return;
      }

      if (currentUser.role != UserRole.equipmentHolder) {
        debugPrint(
          'MyEquipmentScreen: User is not an equipment holder, role: ${currentUser.role}',
        );
        if (mounted) {
          setState(() {
            _error =
                'Access denied: You need to be an equipment holder to view this page.\n\nYour current role: ${currentUser.role}';
            _isLoading = false;
          });
        }
        return;
      }

      // Load equipment owned by this equipment holder
      debugPrint(
        'MyEquipmentScreen: Calling getEquipmentByOwner with ownerId: ${currentUser.id}',
      );
      final supabaseService = SupabaseService();
      final equipment = await supabaseService.getEquipmentByOwner(
        currentUser.id,
      );

      debugPrint(
        'MyEquipmentScreen: Retrieved ${equipment.length} equipment items',
      );

      // Convert Equipment to MyEquipment
      final myEquipment =
          equipment.map((eq) => MyEquipment.fromEquipment(eq)).toList();

      debugPrint(
        'MyEquipmentScreen: Converted to ${myEquipment.length} MyEquipment items',
      );

      if (mounted) {
        setState(() {
          _equipment = myEquipment;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('MyEquipmentScreen: Error loading equipment: $e');

      String errorMessage = 'Failed to load equipment';
      if (e.toString().contains('JWT')) {
        errorMessage = 'Authentication error. Please log in again.';
      } else if (e.toString().contains('permission') ||
          e.toString().contains('policy')) {
        errorMessage = 'Access denied. Please check your permissions.';
      } else if (e.toString().contains('connection') ||
          e.toString().contains('network')) {
        errorMessage = 'Network error. Please check your connection.';
      }

      if (mounted) {
        setState(() {
          _error = '$errorMessage\n\nDetails: $e';
          _isLoading = false;
        });
      }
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
    // Show equipment edit dialog
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Edit ${equipment.name} details'),
        duration: const Duration(seconds: 2),
        action: SnackBarAction(label: 'OK', onPressed: () {}),
      ),
    );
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
    final List<String> equipmentTypes = [
      'tractor',
      'harvester',
      'plough',
      'sprayer',
      'seeder',
      'cultivator',
      'thresher',
      'pump',
      'other',
    ];

    String name = '';
    String type = equipmentTypes.first;
    double dailyRate = 0.0;
    String location = '';
    String description = '';

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Add New Equipment'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Equipment Name *',
                    ),
                    onChanged: (v) => name = v,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    items:
                        equipmentTypes
                            .map(
                              (t) => DropdownMenuItem(value: t, child: Text(t)),
                            )
                            .toList(),
                    onChanged: (v) => type = v ?? type,
                    decoration: const InputDecoration(labelText: 'Type *'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    decoration: const InputDecoration(labelText: 'Location'),
                    onChanged: (v) => location = v,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Daily Rate (₹) *',
                    ),
                    onChanged: (v) => dailyRate = double.tryParse(v) ?? 0.0,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Description'),
                    onChanged: (v) => description = v,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final scaffoldMessenger = ScaffoldMessenger.of(context);

                  if (name.trim().isEmpty) {
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(
                        content: Text('Please enter equipment name'),
                      ),
                    );
                    return;
                  }

                  if (dailyRate <= 0) {
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(
                        content: Text('Please enter a valid daily rate'),
                      ),
                    );
                    return;
                  }

                  final authProvider = Provider.of<AuthProvider>(
                    context,
                    listen: false,
                  );
                  final currentUser = authProvider.currentUser;

                  if (currentUser == null) {
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(content: Text('User not authenticated')),
                    );
                    return;
                  }

                  debugPrint(
                    'MyEquipmentScreen: Adding equipment for user: ${currentUser.email}',
                  );
                  debugPrint('MyEquipmentScreen: User ID: ${currentUser.id}');
                  debugPrint(
                    'MyEquipmentScreen: User role: ${currentUser.role}',
                  );
                  debugPrint(
                    'MyEquipmentScreen: Supabase auth user: ${supabase.auth.currentUser?.email}',
                  );
                  debugPrint(
                    'MyEquipmentScreen: Supabase auth user ID: ${supabase.auth.currentUser?.id}',
                  );

                  // Check if user is authenticated with Supabase
                  if (supabase.auth.currentUser == null) {
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(
                        content: Text('Please log in to add equipment'),
                      ),
                    );
                    return;
                  }

                  // Check if the user IDs match
                  if (currentUser.id != supabase.auth.currentUser!.id) {
                    debugPrint(
                      'MyEquipmentScreen: User ID mismatch! AuthProvider: ${currentUser.id}, Supabase: ${supabase.auth.currentUser!.id}',
                    );
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Authentication error. Please log out and log back in.',
                        ),
                      ),
                    );
                    return;
                  }

                  // Ensure user exists in users table
                  debugPrint(
                    'MyEquipmentScreen: Checking if user exists in users table...',
                  );
                  final supabaseService = SupabaseService();
                  final userProfile = await supabaseService.getUserProfile(
                    currentUser.id,
                  );
                  if (userProfile == null) {
                    debugPrint(
                      'MyEquipmentScreen: User not found in users table - profile will be created by createEquipment method',
                    );
                  } else {
                    debugPrint('MyEquipmentScreen: User exists in users table');
                  }

                  // Capture all necessary data before popping dialog
                  // Note: id will be auto-generated by the database
                  final equipmentMap = {
                    'owner_id': currentUser.id,
                    'name': name,
                    'type': type,
                    // Note: model and year_manufactured not in current database schema
                    'description': description.isEmpty ? null : description,
                    'specifications': {},
                    'hourly_rate': null, // Not collected in UI yet
                    'daily_rate': dailyRate,
                    'location': location.isEmpty ? null : {'address': location},
                    'availability_status': 'available',
                    'images': [],
                    // created_at and updated_at will use database defaults
                  };

                  // Pop dialog immediately
                  Navigator.pop(context);

                  // Now perform async operations safely
                  if (!mounted) return;

                  setState(() => _isLoading = true);

                  try {
                    final supabaseService = SupabaseService();
                    final success = await supabaseService.createEquipment(
                      equipmentMap,
                    );

                    if (success) {
                      // Reload equipment to show the new item
                      await _loadEquipment();
                      if (mounted) {
                        scaffoldMessenger.showSnackBar(
                          const SnackBar(
                            content: Text('Equipment added successfully'),
                          ),
                        );
                      }
                    } else {
                      if (mounted) {
                        scaffoldMessenger.showSnackBar(
                          const SnackBar(
                            content: Text('Failed to add equipment'),
                          ),
                        );
                      }
                    }
                  } catch (error) {
                    debugPrint('Error adding equipment: $error');
                    if (mounted) {
                      scaffoldMessenger.showSnackBar(
                        SnackBar(
                          content: Text('Error adding equipment: $error'),
                        ),
                      );
                    }
                  } finally {
                    if (mounted) {
                      setState(() => _isLoading = false);
                    }
                  }
                },
                child: const Text('Add Equipment'),
              ),
            ],
          ),
    );
  }

  void _showAnalytics() {
    // Show equipment analytics
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Equipment Analytics'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total Equipment: ${_equipment.length}'),
                  const SizedBox(height: 8),
                  Text(
                    'Available: ${_equipment.where((e) => e.status == 'available').length}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Rented: ${_equipment.where((e) => e.status == 'rented').length}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Maintenance: ${_equipment.where((e) => e.status == 'maintenance').length}',
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Track your equipment performance and rental history here.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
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
