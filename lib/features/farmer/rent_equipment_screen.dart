import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';
import 'package:agro_connect/core/enums/user_role.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:agro_connect/core/utils/role_access.dart';
import 'package:agro_connect/core/models/equipment.dart';

class RentEquipmentScreen extends StatefulWidget {
  const RentEquipmentScreen({super.key});

  @override
  State<RentEquipmentScreen> createState() => _RentEquipmentScreenState();
}

class _RentEquipmentScreenState extends State<RentEquipmentScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  List<Equipment> _equipment = [];
  bool _loading = true;
  String _selectedType = 'All';

  final List<String> _typeFilters = [
    'All',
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

  @override
  void initState() {
    super.initState();
    _loadEquipment();
  }

  Future<void> _loadEquipment() async {
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      final equipment = await _supabaseService.getEquipment(
        type: _selectedType != 'All' ? _selectedType : null,
      );
      if (mounted) {
        setState(() {
          _equipment = equipment;
          _loading = false;
        });
      }
    } catch (error) {
      debugPrint('Error loading equipment: $error');
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load equipment')),
        );
      }
    }
  }

  Future<void> _filterEquipment() async {
    await _loadEquipment();
  }

  @override
  Widget build(BuildContext context) {
    // Check if user is a farmer
    if (!RoleAccess.hasSpecificRole(context, UserRole.farmer)) {
      return RoleAccess.accessDeniedWidget(context, 'Farmers');
    }

    final filteredEquipment =
        _selectedType == 'All'
            ? _equipment
            : _equipment
                .where((equipment) => equipment.type == _selectedType)
                .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rent Equipment'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      floatingActionButton: Builder(
        builder: (context) {
          final auth = Provider.of<AuthProvider?>(context);
          final role = auth?.currentUser?.role;
          if (role == UserRole.equipmentHolder) {
            return FloatingActionButton(
              onPressed: () => _showAddEquipmentDialog(context),
              tooltip: 'Add Equipment',
              child: const Icon(Icons.add),
            );
          }
          return const SizedBox.shrink();
        },
      ),
      body: Column(
        children: [
          // Filter Section
          Container(
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Filter by Equipment Type',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedType,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items:
                      _typeFilters.map((type) {
                        return DropdownMenuItem(value: type, child: Text(type));
                      }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedType = value!;
                    });
                    _filterEquipment();
                  },
                ),
              ],
            ),
          ),
          // Equipment List
          Expanded(
            child:
                _loading
                    ? Center(child: CircularProgressIndicator())
                    : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredEquipment.length,
                      itemBuilder: (context, index) {
                        final equipment = filteredEquipment[index];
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
                                        color:
                                            Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            equipment.name,
                                            style:
                                                Theme.of(
                                                  context,
                                                ).textTheme.titleMedium,
                                          ),
                                          Text(
                                            '${equipment.model ?? 'No model'} • Owner ID: ${equipment.ownerId}',
                                            style:
                                                Theme.of(
                                                  context,
                                                ).textTheme.bodySmall,
                                          ),
                                          Text(
                                            equipment.displayLocation,
                                            style:
                                                Theme.of(
                                                  context,
                                                ).textTheme.bodySmall,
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
                                        color:
                                            equipment.isAvailable
                                                ? Colors.green
                                                : Colors.red,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        equipment.isAvailable
                                            ? 'Available'
                                            : 'Booked',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  equipment.description ??
                                      'No description available',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children:
                                      (equipment.specifications ?? {}).entries
                                          .map((spec) {
                                            return Chip(
                                              label: Text(
                                                '${spec.key}: ${spec.value}',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                ),
                                              ),
                                              backgroundColor:
                                                  Theme.of(context)
                                                      .colorScheme
                                                      .secondaryContainer,
                                            );
                                          })
                                          .toList(),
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
                                  child: Row(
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
                                            equipment.ratePerDay != null
                                                ? '₹${equipment.ratePerDay!.toStringAsFixed(0)}'
                                                : 'N/A',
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
                                            equipment.ratePerDay != null
                                                ? '₹${(equipment.ratePerDay! * 7).toStringAsFixed(0)}'
                                                : 'N/A',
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
                                            equipment.ratePerDay != null
                                                ? '₹${(equipment.ratePerDay! * 30).toStringAsFixed(0)}'
                                                : 'N/A',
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
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed:
                                            () => _contactOwner(equipment),
                                        icon: const Icon(Icons.phone),
                                        label: const Text('Contact Owner'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed:
                                            equipment.availabilityStatus ==
                                                    'available'
                                                ? () =>
                                                    _rentEquipment(equipment)
                                                : null,
                                        icon: const Icon(Icons.calendar_today),
                                        label: const Text('Book Now'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                          foregroundColor: Colors.white,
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
          ),
        ],
      ),
    );
  }

  void _showAddEquipmentDialog(BuildContext context) {
    String name = '';
    String type = _typeFilters.first;
    String model = '';
    double daily = 0.0;
    String location = '';
    String year = '';
    String description = '';
    String hourly = '';
    String fuelType = '';
    String condition = '';

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Add Equipment'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    decoration: const InputDecoration(labelText: 'Name'),
                    onChanged: (v) => name = v,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    decoration: const InputDecoration(labelText: 'Model'),
                    onChanged: (v) => model = v,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    decoration: const InputDecoration(labelText: 'Location'),
                    onChanged: (v) => location = v,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Daily Rate'),
                    onChanged: (v) => daily = double.tryParse(v) ?? 0.0,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Hourly Rate (Optional)',
                    ),
                    onChanged: (v) => hourly = v,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Year Manufactured (Optional)',
                    ),
                    onChanged: (v) => year = v,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Fuel Type (Optional)',
                    ),
                    onChanged: (v) => fuelType = v,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Condition Rating 1-5 (Optional)',
                    ),
                    onChanged: (v) => condition = v,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description (Optional)',
                    ),
                    onChanged: (v) => description = v,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    items:
                        _typeFilters
                            .map(
                              (t) => DropdownMenuItem(value: t, child: Text(t)),
                            )
                            .toList(),
                    onChanged: (v) => type = v ?? type,
                    decoration: const InputDecoration(labelText: 'Type'),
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
                  if (name.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please enter equipment name'),
                      ),
                    );
                    return;
                  }

                  final newEq = Equipment(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    ownerId: 'current_user_id', // TODO: Get from auth
                    name: name,
                    type: type,
                    model: model.isEmpty ? null : model,
                    yearManufactured: year.isEmpty ? null : int.tryParse(year),
                    description: description.isEmpty ? null : description,
                    ratePerDay: daily,
                    ratePerHour:
                        hourly.isEmpty ? null : double.tryParse(hourly),
                    availabilityStatus: 'available',
                    location: location.isEmpty ? null : {'address': location},
                    images: [],
                    specifications: {},
                    fuelType: fuelType.isEmpty ? null : fuelType,
                    conditionRating:
                        condition.isEmpty ? null : double.tryParse(condition),
                    maintenanceDue: null,
                    isVerified: false,
                    createdAt: DateTime.now(),
                    updatedAt: DateTime.now(),
                  );

                  // Optimistic UI update
                  setState(() {
                    _equipment.insert(0, newEq);
                  });

                  Navigator.pop(context);

                  // Persist to Supabase
                  final supabase = SupabaseService();
                  final equipmentMap = {
                    'id': newEq.id,
                    'owner_id': newEq.ownerId,
                    'name': newEq.name,
                    'type': newEq.type,
                    'model': newEq.model,
                    'year_manufactured': newEq.yearManufactured,
                    'description': newEq.description,
                    'rate_per_day': newEq.ratePerDay,
                    'rate_per_hour': newEq.ratePerHour,
                    'availability_status': newEq.availabilityStatus,
                    'location': newEq.location,
                    'images': newEq.images,
                    'specifications': newEq.specifications,
                    'fuel_type': newEq.fuelType,
                    'condition_rating': newEq.conditionRating,
                    'maintenance_due': newEq.maintenanceDue?.toIso8601String(),
                    'is_verified': newEq.isVerified,
                    'created_at': newEq.createdAt.toIso8601String(),
                    'updated_at': newEq.updatedAt.toIso8601String(),
                  };

                  final success = await supabase.createEquipment(equipmentMap);
                  if (mounted) {
                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Equipment added')),
                      );
                    } else {
                      // Rollback optimistic update
                      setState(() {
                        _equipment.removeWhere((e) => e.id == newEq.id);
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Failed to add equipment'),
                        ),
                      );
                    }
                  }
                },
                child: const Text('Add'),
              ),
            ],
          ),
    );
  }

  IconData _getEquipmentIcon(String type) {
    switch (type) {
      case 'Tractor':
        return Icons.agriculture;
      case 'Harvester':
        return Icons.grass;
      case 'Irrigation':
        return Icons.water_drop;
      case 'Planter':
        return Icons.eco;
      case 'Cultivator':
        return Icons.build;
      default:
        return Icons.precision_manufacturing;
    }
  }

  void _contactOwner(Equipment equipment) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Contact Equipment Owner'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Equipment: ${equipment.name}'),
                const SizedBox(height: 8),
                Text('Model: ${equipment.model}'),
                const SizedBox(height: 12),
                const Text('Your message:'),
                const SizedBox(height: 8),
                const TextField(
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Ask about availability, specifications, etc.',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Message sent to equipment owner'),
                    ),
                  );
                },
                child: const Text('Send Message'),
              ),
            ],
          ),
    );
  }

  void _rentEquipment(Equipment equipment) {
    String selectedPeriod = 'daily';
    DateTime? startDate;
    DateTime? endDate;
    double totalCost = 0;

    // Calculate initial cost based on daily rate
    if (equipment.ratePerDay != null) {
      totalCost = equipment.ratePerDay!;
    }

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setState) => AlertDialog(
                  title: Text('Rent ${equipment.name}'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Select rental period:'),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedPeriod,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'daily',
                            child: Text(
                              'Daily - ₹${equipment.ratePerDay ?? 0}',
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'weekly',
                            child: Text(
                              'Weekly - ₹${(equipment.ratePerDay ?? 0) * 7}',
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'monthly',
                            child: Text(
                              'Monthly - ₹${(equipment.ratePerDay ?? 0) * 30}',
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              selectedPeriod = value;
                              // Calculate cost based on selection
                              final dailyRate = equipment.ratePerDay ?? 0;
                              switch (value) {
                                case 'daily':
                                  totalCost = dailyRate;
                                  break;
                                case 'weekly':
                                  totalCost = dailyRate * 7;
                                  break;
                                case 'monthly':
                                  totalCost = dailyRate * 30;
                                  break;
                              }
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Start Date',
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.calendar_today),
                        ),
                        readOnly: true,
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          if (picked != null) {
                            setState(() => startDate = picked);
                          }
                        },
                        controller: TextEditingController(
                          text:
                              startDate != null
                                  ? '${startDate!.day}/${startDate!.month}/${startDate!.year}'
                                  : '',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'End Date',
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.calendar_today),
                        ),
                        readOnly: true,
                        onTap: () async {
                          if (startDate == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please select start date first'),
                              ),
                            );
                            return;
                          }
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: startDate!.add(
                              const Duration(days: 1),
                            ),
                            firstDate: startDate!.add(const Duration(days: 1)),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          if (picked != null) {
                            setState(() => endDate = picked);
                          }
                        },
                        controller: TextEditingController(
                          text:
                              endDate != null
                                  ? '${endDate!.day}/${endDate!.month}/${endDate!.year}'
                                  : '',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Total Cost: ₹${totalCost.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        if (startDate == null || endDate == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please select both start and end dates',
                              ),
                            ),
                          );
                          return;
                        }

                        // Get current user
                        final authProvider = Provider.of<AuthProvider>(
                          context,
                          listen: false,
                        );
                        final currentUser = authProvider.currentUser;

                        if (currentUser == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please log in to book equipment'),
                            ),
                          );
                          return;
                        }

                        // Store scaffold messenger before popping dialog
                        final scaffoldMessenger = ScaffoldMessenger.of(context);
                        Navigator.pop(context); // Close dialog

                        try {
                          final success = await _supabaseService
                              .createEquipmentBooking(
                                equipmentId: equipment.id,
                                renterId: currentUser.id,
                                ownerId: equipment.ownerId,
                                startDate: startDate!,
                                endDate: endDate!,
                                totalCost: totalCost,
                              );

                          if (mounted) {
                            if (success) {
                              scaffoldMessenger.showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Booking request sent successfully! Check "My Rentals" to view your bookings.',
                                  ),
                                ),
                              );
                            } else {
                              scaffoldMessenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Failed to create booking'),
                                ),
                              );
                            }
                          }
                        } catch (error) {
                          debugPrint('Error creating booking: $error');
                          if (mounted) {
                            scaffoldMessenger.showSnackBar(
                              const SnackBar(
                                content: Text('Error creating booking'),
                              ),
                            );
                          }
                        }
                      },
                      child: const Text('Book Equipment'),
                    ),
                  ],
                ),
          ),
    );
  }
}
