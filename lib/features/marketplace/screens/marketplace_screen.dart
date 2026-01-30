import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';
import 'package:agro_connect/core/enums/user_role.dart';
import 'package:agro_connect/core/services/supabase_service.dart';

class MarketplaceItem {
  final String id;
  final String name;
  final String description;
  final double price;
  final String unit;
  final String category;
  final String sellerId;
  final String sellerName;
  final DateTime createdAt;
  final String? imageUrl;
  final String itemType; // 'crop' or 'product'
  final int stock; // Available stock/quantity

  MarketplaceItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.unit,
    required this.category,
    required this.sellerId,
    required this.sellerName,
    required this.createdAt,
    this.imageUrl,
    this.itemType = 'crop', // Default to crop for backward compatibility
    this.stock = 0,
  });
}

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  String _selectedCategory = 'All';
  final List<String> _categories = [
    'All',
    'Fruits',
    'Vegetables',
    'Grains',
    'Seeds',
    'Fertilizers',
    'Pesticides',
    'Tools',
    'Equipment',
    'Other',
  ];

  // Marketplace items loaded from real data
  final List<MarketplaceItem> _items = [];
  bool _isLoading = true;
  String? _error;
  final SupabaseService _supabaseService = SupabaseService();

  @override
  void initState() {
    super.initState();
    _loadMarketplaceItems();
  }

  Future<void> _loadMarketplaceItems() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Load both marketplace items (crops and products) and equipment
      final items = await _supabaseService.getMarketplaceItems(
        category: _selectedCategory != 'All' ? _selectedCategory : null,
      );

      // Load equipment as well
      final equipment = await _supabaseService.getEquipment(
        type: null, // Get all equipment types
      );

      if (!mounted) return;

      setState(() {
        _items.clear();

        // Add marketplace items (crops and products)
        _items.addAll(
          items.map(
            (item) => MarketplaceItem(
              id: item['id'].toString(),
              name: item['name'] ?? 'Unknown Item',
              description: item['description'] ?? '',
              price: (item['price'] ?? 0).toDouble(),
              unit: item['unit'] ?? 'unit',
              category: item['category'] ?? 'Other',
              sellerId: item['seller_id'] ?? '',
              sellerName:
                  item['seller_name'] ??
                  item['seller']?['name'] ??
                  'Unknown Seller',
              createdAt:
                  DateTime.tryParse(item['created_at'] ?? '') ?? DateTime.now(),
              imageUrl: item['image_url'],
              itemType: item['type'] ?? 'crop',
              stock: (item['quantity'] ?? 0).toInt(),
            ),
          ),
        );

        // Add equipment as marketplace items
        _items.addAll(
          equipment.map(
            (eq) => MarketplaceItem(
              id: 'equipment_${eq.id}',
              name: eq.name,
              description: eq.description ?? 'Equipment rental',
              price: eq.ratePerDay ?? 0.0,
              unit: 'day',
              category: 'Equipment',
              sellerId: eq.ownerId,
              sellerName: 'Equipment Owner',
              createdAt: DateTime.now(),
              imageUrl: null,
              itemType: 'equipment',
              stock: eq.isAvailable ? 1 : 0,
            ),
          ),
        );

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Failed to load marketplace items: $e';
        _isLoading = false;
      });
    }
  }

  List<MarketplaceItem> get _filteredItems {
    if (_selectedCategory == 'All') {
      return _items;
    }
    return _items.where((item) => item.category == _selectedCategory).toList();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Marketplace'),
        actions: [
          if (user?.role == UserRole.farmer || user?.role == UserRole.shopOwner)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _showAddItemDialog(context),
            ),
        ],
      ),
      body: Column(
        children: [
          // Category Filter
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = category == _selectedCategory;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = category;
                      });
                      _loadMarketplaceItems();
                    },
                  ),
                );
              },
            ),
          ),

          // Items List
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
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
                            'Error loading items',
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
                            onPressed: _loadMarketplaceItems,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                    : _filteredItems.isEmpty
                    ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.store_outlined,
                            size: 64,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No items found',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Try changing the category filter',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    )
                    : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filteredItems.length,
                      itemBuilder: (context, index) {
                        final item = _filteredItems[index];
                        return _buildMarketplaceItem(context, item);
                      },
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarketplaceItem(BuildContext context, MarketplaceItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Item Image Placeholder
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getCategoryIcon(item.category),
                    size: 40,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                const SizedBox(width: 16),

                // Item Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              item.category,
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.description,
                        style: Theme.of(context).textTheme.bodyMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            'Seller: ${item.sellerName}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  item.stock > 0
                                      ? Colors.green.withValues(alpha: 0.1)
                                      : Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.stock > 0
                                  ? 'In Stock (${item.stock})'
                                  : 'Out of Stock',
                              style: TextStyle(
                                color:
                                    item.stock > 0 ? Colors.green : Colors.red,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Price and Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '₹${item.price.toStringAsFixed(0)}/${item.unit}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _showContactDialog(context, item),
                      icon: const Icon(Icons.phone, size: 16),
                      label: const Text('Contact'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed:
                          item.stock > 0
                              ? () {
                                // Check if this is equipment
                                if (item.itemType == 'equipment') {
                                  _showRentEquipmentDialog(context, item);
                                } else {
                                  _showInterestDialog(context, item);
                                }
                              }
                              : null,
                      icon: Icon(
                        item.itemType == 'equipment'
                            ? Icons.calendar_month
                            : Icons.shopping_cart,
                        size: 16,
                      ),
                      label: Text(
                        item.stock > 0
                            ? (item.itemType == 'equipment' ? 'Rent' : 'Order')
                            : 'Out of Stock',
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        backgroundColor: item.stock > 0 ? null : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Fruits':
        return Icons.apple;
      case 'Vegetables':
        return Icons.eco;
      case 'Grains':
        return Icons.grain;
      case 'Seeds':
        return Icons.scatter_plot;
      case 'Equipment':
        return Icons.agriculture;
      case 'Fertilizers':
        return Icons.local_florist;
      default:
        return Icons.store;
    }
  }

  void _showAddItemDialog(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);

    showDialog(
      context: context,
      builder:
          (context) =>
              _AddItemDialog(auth: auth, onItemAdded: _loadMarketplaceItems),
    );
  }

  void _showContactDialog(BuildContext context, MarketplaceItem item) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('Contact ${item.sellerName}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Item: ${item.name}'),
                const SizedBox(height: 8),
                Text('Price: ₹${item.price.toStringAsFixed(0)}/${item.unit}'),
                const SizedBox(height: 16),
                const Text('Contact options:'),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.phone),
                  title: const Text('Call Seller'),
                  onTap: () {
                    Navigator.pop(context);
                    // Open phone dialer
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Contact seller at their registered phone number',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.message),
                  title: const Text('Send Message'),
                  onTap: () {
                    Navigator.pop(context);
                    // Navigate to messaging/chat if implemented
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Send message to ${item.sellerName}'),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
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

  void _showInterestDialog(BuildContext context, MarketplaceItem item) {
    double quantity =
        item.stock > 0 ? 1.0 : 0.0; // Initialize based on stock availability
    String? deliveryLocation;
    DateTime? deliveryDate;

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setState) => AlertDialog(
                  title: Text('Place Order for ${item.name}'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Price: ₹${item.price.toStringAsFixed(0)}/${item.unit}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText:
                                'Quantity (${item.unit}) - Max: ${item.stock}',
                            border: const OutlineInputBorder(),
                            helperText:
                                'Available stock: ${item.stock} ${item.unit}',
                          ),
                          onChanged: (value) {
                            final enteredQuantity =
                                double.tryParse(value) ?? 1.0;
                            quantity = enteredQuantity.clamp(
                              1.0,
                              item.stock.toDouble(),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          decoration: const InputDecoration(
                            labelText: 'Delivery Location (Optional)',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            deliveryLocation = value;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          decoration: const InputDecoration(
                            labelText: 'Delivery Date (Optional)',
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.calendar_today),
                          ),
                          readOnly: true,
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now().add(
                                const Duration(days: 1),
                              ),
                              firstDate: DateTime.now().add(
                                const Duration(days: 1),
                              ),
                              lastDate: DateTime.now().add(
                                const Duration(days: 30),
                              ),
                            );
                            if (picked != null) {
                              setState(() => deliveryDate = picked);
                            }
                          },
                          controller: TextEditingController(
                            text:
                                deliveryDate != null
                                    ? '${deliveryDate!.day}/${deliveryDate!.month}/${deliveryDate!.year}'
                                    : '',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Total: ₹${(item.price * quantity).toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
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
                        if (quantity <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please enter valid quantity'),
                            ),
                          );
                          return;
                        }

                        if (quantity > item.stock) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Only ${item.stock} items available in stock',
                              ),
                            ),
                          );
                          return;
                        }

                        if (item.stock <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'This item is currently out of stock',
                              ),
                            ),
                          );
                          return;
                        }

                        // Get auth info before async operations
                        final authProvider = Provider.of<AuthProvider>(
                          context,
                          listen: false,
                        );
                        final currentUser = authProvider.currentUser;
                        final scaffoldMessenger = ScaffoldMessenger.of(context);
                        final navigator = Navigator.of(context);

                        if (currentUser == null) {
                          scaffoldMessenger.showSnackBar(
                            const SnackBar(
                              content: Text('Please log in to place order'),
                            ),
                          );
                          return;
                        }

                        if (currentUser.id == item.sellerId) {
                          scaffoldMessenger.showSnackBar(
                            const SnackBar(
                              content: Text('You cannot order your own items'),
                            ),
                          );
                          return;
                        }

                        navigator.pop(); // Close dialog

                        try {
                          final supabaseService = SupabaseService();
                          // Use the item's type directly
                          String itemType = item.itemType;
                          String itemId = item.id;

                          // Handle equipment type - should not create orders for equipment
                          if (itemType == 'equipment') {
                            scaffoldMessenger.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Equipment cannot be ordered. Please use Rent option.',
                                ),
                              ),
                            );
                            return;
                          }

                          // Ensure itemType is valid
                          if (itemType != 'crop' && itemType != 'product') {
                            itemType = 'crop'; // Default to crop
                          }

                          final success = await supabaseService.createOrder(
                            buyerId: currentUser.id,
                            sellerId: item.sellerId,
                            itemId: itemId,
                            itemType: itemType,
                            quantity: quantity,
                            unitPrice: item.price,
                            totalAmount: item.price * quantity,
                            deliveryLocation: deliveryLocation,
                            deliveryDate: deliveryDate,
                          );

                          if (success) {
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text('✅ Order placed successfully!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                            // Refresh marketplace items
                            _loadMarketplaceItems();
                          } else {
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  '❌ Failed to place order.\n'
                                  'Please check:\n'
                                  '• Item is in stock\n'
                                  '• Database tables exist\n'
                                  '• Check console for details',
                                ),
                                backgroundColor: Colors.red,
                                duration: Duration(seconds: 5),
                              ),
                            );
                          }
                        } catch (error) {
                          debugPrint('❌ Error placing order: $error');
                          String errorMessage = error.toString();

                          // Clean up error message
                          if (errorMessage.contains('Exception: ')) {
                            errorMessage = errorMessage.replaceAll(
                              'Exception: ',
                              '',
                            );
                          }

                          if (error.toString().contains('Invalid item type')) {
                            errorMessage = 'Invalid item selected';
                          }

                          scaffoldMessenger.showSnackBar(
                            SnackBar(
                              content: Text('❌ $errorMessage'),
                              backgroundColor: Colors.red,
                              duration: Duration(seconds: 5),
                            ),
                          );
                        }
                      },
                      child: const Text('Place Order'),
                    ),
                  ],
                ),
          ),
    );
  }

  void _showRentEquipmentDialog(BuildContext context, MarketplaceItem item) {
    DateTime? startDate;
    DateTime? endDate;
    int rentalDays = 1;

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setState) => AlertDialog(
                  title: Text('Rent ${item.name}'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Rate: ₹${item.price.toStringAsFixed(0)}/day',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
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
                              initialDate: DateTime.now().add(
                                const Duration(days: 1),
                              ),
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 90),
                              ),
                            );
                            if (picked != null) {
                              setState(() {
                                startDate = picked;
                                // Calculate rental days if end date is set
                                if (endDate != null &&
                                    endDate!.isAfter(startDate!)) {
                                  rentalDays =
                                      endDate!.difference(startDate!).inDays +
                                      1;
                                } else {
                                  endDate = null;
                                  rentalDays = 1;
                                }
                              });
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
                                  content: Text(
                                    'Please select start date first',
                                  ),
                                ),
                              );
                              return;
                            }
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: startDate!.add(
                                const Duration(days: 1),
                              ),
                              firstDate: startDate!.add(
                                const Duration(days: 1),
                              ),
                              lastDate: startDate!.add(
                                const Duration(days: 90),
                              ),
                            );
                            if (picked != null) {
                              setState(() {
                                endDate = picked;
                                rentalDays =
                                    endDate!.difference(startDate!).inDays + 1;
                              });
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
                        if (startDate != null && endDate != null)
                          Text(
                            'Rental Duration: $rentalDays day(s)',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.blue,
                            ),
                          ),
                        const SizedBox(height: 12),
                        if (startDate != null && endDate != null)
                          Text(
                            'Total: ₹${(item.price * rentalDays).toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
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

                        // Get references before async operations
                        final authProvider = Provider.of<AuthProvider>(
                          context,
                          listen: false,
                        );
                        final currentUser = authProvider.currentUser;
                        final scaffoldMessenger = ScaffoldMessenger.of(context);
                        final navigator = Navigator.of(context);

                        if (currentUser == null) {
                          scaffoldMessenger.showSnackBar(
                            const SnackBar(
                              content: Text('Please log in to rent equipment'),
                            ),
                          );
                          return;
                        }

                        if (currentUser.id == item.sellerId) {
                          scaffoldMessenger.showSnackBar(
                            const SnackBar(
                              content: Text(
                                'You cannot rent your own equipment',
                              ),
                            ),
                          );
                          return;
                        }

                        navigator.pop(); // Close dialog

                        try {
                          final supabaseService = SupabaseService();
                          // Extract actual equipment ID (remove 'equipment_' prefix)
                          final equipmentId = item.id.replaceFirst(
                            'equipment_',
                            '',
                          );

                          final success = await supabaseService
                              .createEquipmentBooking(
                                equipmentId: equipmentId,
                                renterId: currentUser.id,
                                ownerId: item.sellerId,
                                startDate: startDate!,
                                endDate: endDate!,
                                totalCost: item.price * rentalDays,
                              );

                          if (success) {
                            scaffoldMessenger.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Equipment rental request submitted!',
                                ),
                              ),
                            );
                            // Refresh marketplace items
                            _loadMarketplaceItems();
                          } else {
                            scaffoldMessenger.showSnackBar(
                              const SnackBar(
                                content: Text('Failed to rent equipment'),
                              ),
                            );
                          }
                        } catch (error) {
                          debugPrint('Error renting equipment: $error');
                          scaffoldMessenger.showSnackBar(
                            SnackBar(
                              content: Text('Failed to rent equipment: $error'),
                            ),
                          );
                        }
                      },
                      child: const Text('Rent Equipment'),
                    ),
                  ],
                ),
          ),
    );
  }
}

class _AddItemDialog extends StatefulWidget {
  final AuthProvider auth;
  final VoidCallback onItemAdded;

  const _AddItemDialog({required this.auth, required this.onItemAdded});

  @override
  State<_AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<_AddItemDialog> {
  final List<String> _categories = [
    'Fruits',
    'Vegetables',
    'Grains',
    'Seeds',
    'Equipment',
    'Fertilizers',
  ];

  String name = '';
  String description = '';
  String unit = 'kg';
  String category = 'Fruits';
  double price = 0.0;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Item'),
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
              decoration: const InputDecoration(labelText: 'Description'),
              onChanged: (v) => description = v,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Price'),
                    onChanged: (v) => price = double.tryParse(v) ?? 0.0,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 120,
                  child: TextField(
                    decoration: const InputDecoration(labelText: 'Unit'),
                    controller: TextEditingController(text: unit),
                    onChanged: (v) => unit = v,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: category,
              items:
                  _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
              onChanged: (v) => setState(() => category = v ?? category),
              decoration: const InputDecoration(labelText: 'Category'),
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
                const SnackBar(content: Text('Please enter item name')),
              );
              return;
            }

            final user = widget.auth.currentUser;
            final scaffoldMessenger = ScaffoldMessenger.of(context);
            Navigator.pop(context);

            final itemMap = <String, dynamic>{
              'id': DateTime.now().millisecondsSinceEpoch.toString(),
              'name': name,
              'description': description,
              'price': price,
              'unit': unit.isEmpty ? 'kg' : unit,
              'category': category,
              'seller_id': user?.id ?? 'unknown',
              'seller_name': user?.name ?? 'Seller',
              'created_at': DateTime.now().toIso8601String(),
            };

            final supabaseService = SupabaseService();
            final success = await supabaseService.createMarketplaceItem(
              itemMap,
            );

            if (success) {
              widget.onItemAdded(); // Refresh the list
              scaffoldMessenger.showSnackBar(
                const SnackBar(content: Text('Item added to marketplace')),
              );
            } else {
              scaffoldMessenger.showSnackBar(
                const SnackBar(content: Text('Failed to add item')),
              );
            }
          },
          child: const Text('Add Item'),
        ),
      ],
    );
  }
}
