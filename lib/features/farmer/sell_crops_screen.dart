import 'package:flutter/material.dart';
import 'package:agro_connect/core/utils/role_access.dart';
import 'package:agro_connect/core/enums/user_role.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';
import 'package:agro_connect/core/services/supabase_service.dart';

class SellCropsScreen extends StatefulWidget {
  const SellCropsScreen({super.key});

  @override
  State<SellCropsScreen> createState() => _SellCropsScreenState();
}

class _SellCropsScreenState extends State<SellCropsScreen> {
  List<CropListing> _myListings = [];
  bool _isLoading = true;
  String? _error;
  final SupabaseService _supabaseService = SupabaseService();

  @override
  void initState() {
    super.initState();
    _loadCropListings();
  }

  Future<void> _loadCropListings() async {
    if (!mounted) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUser = authProvider.currentUser;

    if (currentUser == null) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final listings = await _supabaseService.getCropListings(
        farmerId: currentUser.id,
      );

      if (!mounted) return;

      setState(() {
        _myListings =
            listings
                .map(
                  (listing) => CropListing(
                    id: listing['id'].toString(),
                    cropName: listing['name'] ?? 'Unknown Crop',
                    quantity: (listing['quantity'] ?? 0).toDouble(),
                    unit: listing['unit'] ?? 'kg',
                    pricePerUnit: (listing['price_per_unit'] ?? 0).toDouble(),
                    quality: listing['quality_grade'] ?? '',
                    harvestDate:
                        DateTime.tryParse(listing['harvest_date'] ?? '') ??
                        DateTime.now(),
                    location: listing['location'] ?? '',
                    status: listing['status'] ?? 'available',
                    description: listing['description'] ?? '',
                  ),
                )
                .toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Failed to load crop listings: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Check if user is a farmer
    if (!RoleAccess.hasSpecificRole(context, UserRole.farmer)) {
      return RoleAccess.accessDeniedWidget(context, 'Farmers');
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sell Crops'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: _showSalesAnalytics,
          ),
        ],
      ),
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const TabBar(
              tabs: [Tab(text: 'My Listings'), Tab(text: 'Market Prices')],
            ),
            Expanded(
              child: TabBarView(
                children: [_buildMyListingsTab(), _buildMarketPricesTab()],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addNewListing,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildMyListingsTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading listings',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadCropListings,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_myListings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'No crop listings yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Add your first crop listing to get started',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _myListings.length,
      itemBuilder: (context, index) {
        final listing = _myListings[index];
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
                            listing.cropName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${listing.quantity} ${listing.unit} • ${listing.quality}',
                            style: Theme.of(context).textTheme.bodySmall,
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
                            listing.status == 'Active'
                                ? Colors.green
                                : listing.status == 'Sold'
                                ? Colors.blue
                                : Colors.orange,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        listing.status,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  listing.description,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                    Text(' ${listing.location}'),
                    const Spacer(),
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: Colors.grey[600],
                    ),
                    Text(' Harvested: ${_formatDate(listing.harvestDate)}'),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      '₹${listing.pricePerUnit.toStringAsFixed(0)}/${listing.unit}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Total: ₹${(listing.quantity * listing.pricePerUnit).toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _editListing(listing),
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed:
                            listing.status == 'Active'
                                ? () => _viewInquiries(listing)
                                : null,
                        icon: const Icon(Icons.message),
                        label: const Text('Inquiries'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed:
                            listing.status == 'Active'
                                ? () => _shareListing(listing)
                                : null,
                        icon: const Icon(Icons.share),
                        label: const Text('Share'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMarketPricesTab() {
    final marketPrices = [
      {'crop': 'Wheat', 'price': '42', 'change': '+2', 'trend': true},
      {'crop': 'Corn', 'price': '35', 'change': '-3', 'trend': false},
      {'crop': 'Tomatoes', 'price': '85', 'change': '+8', 'trend': true},
      {'crop': 'Carrots', 'price': '55', 'change': '0', 'trend': null},
      {'crop': 'Potatoes', 'price': '32', 'change': '+5', 'trend': true},
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: marketPrices.length,
      itemBuilder: (context, index) {
        final price = marketPrices[index];
        final trend = price['trend'] as bool?;
        final cropName = price['crop'] as String;
        final priceValue = price['price'] as String;
        final changeValue = price['change'] as String;

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Text(cropName[0]),
            ),
            title: Text(cropName),
            subtitle: Text('Current market price'),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹$priceValue/kg',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (trend != null)
                      Icon(
                        trend ? Icons.trending_up : Icons.trending_down,
                        size: 16,
                        color: trend ? Colors.green : Colors.red,
                      ),
                    Text(
                      changeValue,
                      style: TextStyle(
                        color:
                            trend == true
                                ? Colors.green
                                : trend == false
                                ? Colors.red
                                : Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _addNewListing() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUser = authProvider.currentUser;

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to add listings')),
      );
      return;
    }

    showDialog(
      context: context,
      builder:
          (context) => _AddCropListingDialog(
            currentUser: currentUser,
            onListingAdded: _loadCropListings,
          ),
    );
  }

  void _editListing(CropListing listing) {
    // Implementation for editing listing
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Edit ${listing.cropName} listing')));
  }

  void _viewInquiries(CropListing listing) {
    // Implementation for viewing inquiries
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('View inquiries for ${listing.cropName}')),
    );
  }

  void _shareListing(CropListing listing) {
    // Implementation for sharing listing
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Share ${listing.cropName} listing')),
    );
  }

  void _showSalesAnalytics() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Sales Analytics'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildAnalyticItem('Total Sales', '₹85,000'),
                _buildAnalyticItem('Active Listings', '2'),
                _buildAnalyticItem('Sold Items', '8'),
                _buildAnalyticItem('Average Price', '₹65/kg'),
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

  Widget _buildAnalyticItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class CropListing {
  final String id;
  final String cropName;
  final int quantity;
  final String unit;
  final double pricePerUnit;
  final String quality;
  final DateTime harvestDate;
  final String location;
  final String status;
  final String description;

  CropListing({
    required this.id,
    required this.cropName,
    required this.quantity,
    required this.unit,
    required this.pricePerUnit,
    required this.quality,
    required this.harvestDate,
    required this.location,
    required this.status,
    required this.description,
  });
}

class _AddCropListingDialog extends StatefulWidget {
  final dynamic currentUser;
  final VoidCallback onListingAdded;

  const _AddCropListingDialog({
    required this.currentUser,
    required this.onListingAdded,
  });

  @override
  State<_AddCropListingDialog> createState() => _AddCropListingDialogState();
}

class _AddCropListingDialogState extends State<_AddCropListingDialog> {
  String cropName = '';
  double quantity = 0;
  String unit = 'kg';
  double pricePerUnit = 0;
  String quality = 'Grade A';
  String description = '';
  String location = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Crop Listing'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Crop Name',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => cropName = value,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Quantity',
                      border: OutlineInputBorder(),
                    ),
                    onChanged:
                        (value) => quantity = double.tryParse(value) ?? 0,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: unit,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      border: OutlineInputBorder(),
                    ),
                    items:
                        ['kg', 'tons', 'boxes', 'bags'].map((unit) {
                          return DropdownMenuItem(
                            value: unit,
                            child: Text(unit),
                          );
                        }).toList(),
                    onChanged: (value) => setState(() => unit = value ?? 'kg'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Price per Unit (₹)',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => pricePerUnit = double.tryParse(value) ?? 0,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: quality,
              decoration: const InputDecoration(
                labelText: 'Quality Grade',
                border: OutlineInputBorder(),
              ),
              items:
                  ['Grade A', 'Grade B', 'Premium', 'Organic'].map((quality) {
                    return DropdownMenuItem(
                      value: quality,
                      child: Text(quality),
                    );
                  }).toList(),
              onChanged:
                  (value) => setState(() => quality = value ?? 'Grade A'),
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Location',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => location = value,
            ),
            const SizedBox(height: 12),
            TextField(
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => description = value,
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
            if (cropName.trim().isEmpty || quantity <= 0 || pricePerUnit <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please fill in all required fields'),
                ),
              );
              return;
            }

            Navigator.pop(context);

            final cropData = {
              'farmer_id': widget.currentUser.id,
              'name': cropName,
              'variety': quality,
              'quantity': quantity,
              'unit': unit,
              'price_per_unit': pricePerUnit,
              'quality_grade': quality,
              'harvest_date': DateTime.now().toIso8601String(),
              'location': location.isEmpty ? 'Farm Location' : location,
              'description': description,
              'status': 'available',
              'created_at': DateTime.now().toIso8601String(),
            };

            final supabaseService = SupabaseService();
            final success = await supabaseService.createCropListing(cropData);

            if (success) {
              widget.onListingAdded(); // Refresh the list
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Crop listing added successfully!'),
                  ),
                );
              }
            } else {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Failed to add crop listing')),
                );
              }
            }
          },
          child: const Text('Add Listing'),
        ),
      ],
    );
  }
}
