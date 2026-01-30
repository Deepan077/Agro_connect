import 'package:flutter/material.dart';
import 'package:agro_connect/core/utils/role_access.dart';
import 'package:agro_connect/core/enums/user_role.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';
import 'package:agro_connect/core/routes/app_routes.dart';
import 'package:agro_connect/core/utils/database_health_check.dart';

class MyStoreScreen extends StatefulWidget {
  const MyStoreScreen({super.key});

  @override
  State<MyStoreScreen> createState() => _MyStoreScreenState();
}

class _MyStoreScreenState extends State<MyStoreScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final List<StoreProduct> _products = [];
  List<Map<String, dynamic>> _orders = [];
  final SupabaseService _supabaseService = SupabaseService();
  bool _isLoading = true;
  String? _error;
  final bool _showDatabaseWarning = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      final userRole = authProvider.currentUser?.role;

      debugPrint(
        'MyStoreScreen: Loading products for user: $userId, role: $userRole',
      );

      if (userId == null) {
        if (!mounted) return;
        setState(() {
          _error = 'User not authenticated';
          _isLoading = false;
        });
        return;
      }

      // Load products
      final products = await _supabaseService.getStoreProducts(userId);
      debugPrint(
        'MyStoreScreen: Retrieved ${products.length} products from service',
      );

      // Load orders
      final orders = await _supabaseService.getSellerOrders(userId);
      debugPrint(
        'MyStoreScreen: Retrieved ${orders.length} orders from service',
      );

      final storeProducts =
          products
              .map(
                (product) => StoreProduct(
                  id: product['id']?.toString() ?? '',
                  name: product['name']?.toString() ?? 'Unknown Product',
                  category: product['category']?.toString() ?? 'Other',
                  price: (product['price'] ?? 0).toDouble(),
                  stock: product['stock_quantity'] ?? 0,
                  sold: 0, // This would need to be calculated from orders
                  rating: 0.0, // This would need to be calculated from reviews
                  description: product['description']?.toString() ?? '',
                  status: product['status']?.toString() ?? 'available',
                ),
              )
              .toList();

      debugPrint(
        'MyStoreScreen: Converted to ${storeProducts.length} StoreProduct objects',
      );

      if (!mounted) return;
      setState(() {
        _products.clear();
        _products.addAll(storeProducts);
        _orders = orders;
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('MyStoreScreen: Error loading products: $error');
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load products: $error';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Check if user is a shop owner
    if (!RoleAccess.hasSpecificRole(context, UserRole.shopOwner)) {
      return RoleAccess.accessDeniedWidget(context, 'Shop Owners');
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Store'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Database Setup',
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.databaseSetup);
            },
          ),
          IconButton(
            icon: const Icon(Icons.bug_report),
            tooltip: 'Debug Products',
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.productDebug);
            },
          ),
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: _showStoreAnalytics,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Products'),
            Tab(text: 'Orders'),
            Tab(text: 'Reviews'),
            Tab(text: 'My Status'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildProductsTab(),
          _buildOrdersTab(),
          _buildReviewsTab(),
          const Center(child: Text('Status tab would be implemented here')),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addNewProduct,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildProductsTab() {
    return Column(
      children: [
        if (_showDatabaseWarning)
          DatabaseHealthCheck.buildWarningBanner(context),
        Expanded(child: _buildProductsContent()),
      ],
    );
  }

  Widget _buildProductsContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadProducts,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_products.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No products found', style: TextStyle(color: Colors.grey)),
            SizedBox(height: 8),
            Text(
              'Add your first product using the + button',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _products.length,
        itemBuilder: (context, index) {
          final product = _products[index];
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
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          _getCategoryIcon(product.category),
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
                              product.name,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              product.category,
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
                          color: _getStatusColor(product.status),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          product.status,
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
                    product.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                Text(
                                  'Price',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                Text(
                                  '₹${product.price}',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                Text(
                                  'Stock',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                Text(
                                  '${product.stock}',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium?.copyWith(
                                    color:
                                        product.stock > 10
                                            ? Colors.green
                                            : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                Text(
                                  'Sold',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                Text(
                                  '${product.sold}',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                Text(
                                  'Rating',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star,
                                      color: Colors.amber,
                                      size: 16,
                                    ),
                                    Text(
                                      '${product.rating}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Revenue: ₹${(product.price * product.sold).toStringAsFixed(2)}',
                          style: Theme.of(
                            context,
                          ).textTheme.titleSmall?.copyWith(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _editProduct(product),
                          icon: const Icon(Icons.edit),
                          label: const Text('Edit'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed:
                              product.stock == 0
                                  ? () => _restockProduct(product)
                                  : () => _updateStock(product),
                          icon: Icon(
                            product.stock == 0
                                ? Icons.add_shopping_cart
                                : Icons.inventory,
                          ),
                          label: Text(
                            product.stock == 0 ? 'Restock' : 'Update Stock',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _toggleProductStatus(product),
                          icon: Icon(
                            product.status == 'Active'
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          label: Text(
                            product.status == 'Active' ? 'Hide' : 'Show',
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
    );
  }

  Widget _buildOrdersTab() {
    if (_orders.isEmpty) {
      return const Center(child: Text('No orders yet'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _orders.length,
      itemBuilder: (context, index) {
        final order = _orders[index];
        final buyerName = order['buyer']?['name'] ?? 'Unknown Customer';
        final orderId = order['id']?.toString() ?? 'N/A';
        final totalAmount = order['total_amount']?.toString() ?? '0';
        final status = order['status']?.toString() ?? 'pending';
        final createdAt =
            order['created_at'] != null
                ? DateTime.tryParse(order['created_at'])
                : null;
        final dateStr =
            createdAt != null
                ? '${createdAt.day}/${createdAt.month}/${createdAt.year}'
                : 'N/A';

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Text(
                orderId.length > 3 ? orderId.substring(0, 3) : orderId,
              ),
            ),
            title: Text('Order #$orderId'),
            subtitle: Text('$buyerName • $dateStr'),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹$totalAmount',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _getOrderStatusColor(status),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status,
                    style: const TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ),
              ],
            ),
            onTap: () => _viewOrderDetails(orderId),
          ),
        );
      },
    );
  }

  Widget _buildReviewsTab() {
    final reviews = [
      {
        'product': 'Organic Fertilizer',
        'customer': 'John Farmer',
        'rating': 5,
        'comment': 'Excellent quality!',
      },
      {
        'product': 'Pest Control Spray',
        'customer': 'Mary Green',
        'rating': 4,
        'comment': 'Works well, fast delivery',
      },
      {
        'product': 'Garden Tools Set',
        'customer': 'David Wilson',
        'rating': 5,
        'comment': 'Great value for money',
      },
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: reviews.length,
      itemBuilder: (context, index) {
        final review = reviews[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        review['product'] as String,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Row(
                      children: List.generate(5, (i) {
                        return Icon(
                          Icons.star,
                          size: 16,
                          color:
                              i < (review['rating'] as int)
                                  ? Colors.amber
                                  : Colors.grey[300],
                        );
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'By ${review['customer']}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  review['comment'] as String,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Fertilizers':
        return Icons.eco;
      case 'Pesticides':
        return Icons.bug_report;
      case 'Tools':
        return Icons.build;
      case 'Seeds':
        return Icons.spa;
      default:
        return Icons.inventory_2;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Active':
        return Colors.green;
      case 'Out of Stock':
        return Colors.red;
      case 'Hidden':
        return Colors.grey;
      default:
        return Colors.blue;
    }
  }

  Color _getOrderStatusColor(String status) {
    switch (status) {
      case 'Processing':
        return Colors.orange;
      case 'Shipped':
        return Colors.blue;
      case 'Delivered':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  void _addNewProduct() {
    showDialog(
      context: context,
      builder:
          (context) => _AddProductDialog(
            onProductAdded: () {
              _loadProducts(); // Refresh the products list
            },
          ),
    );
  }

  void _editProduct(StoreProduct product) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Edit ${product.name}')));
  }

  void _restockProduct(StoreProduct product) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Restock ${product.name}')));
  }

  void _updateStock(StoreProduct product) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Update stock for ${product.name}')));
  }

  void _toggleProductStatus(StoreProduct product) {
    setState(() {
      product.status = product.status == 'Active' ? 'Hidden' : 'Active';
    });
  }

  void _viewOrderDetails(String orderId) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('View details for $orderId')));
  }

  void _showStoreAnalytics() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Store Analytics'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildAnalyticItem('Total Products', '3'),
                _buildAnalyticItem('Total Orders', '25'),
                _buildAnalyticItem('Revenue This Month', '₹1,85,000'),
                _buildAnalyticItem('Average Rating', '4.7'),
                _buildAnalyticItem('Items Sold', '105'),
                _buildAnalyticItem('Low Stock Items', '1'),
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

class _AddProductDialog extends StatefulWidget {
  final VoidCallback onProductAdded;

  const _AddProductDialog({required this.onProductAdded});

  @override
  State<_AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<_AddProductDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedCategory = 'Fertilizers';
  bool _isLoading = false;
  String? _userId;

  final List<String> _categories = [
    'Fertilizers',
    'Pesticides',
    'Tools',
    'Seeds',
    'Equipment',
    'Other',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Safely get userId once during initialization
    if (_userId == null) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      _userId = authProvider.currentUser?.id;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (_userId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User not authenticated')),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final productData = {
        'seller_id': _userId,
        'name': _nameController.text.trim(),
        'category': _selectedCategory,
        'description': _descriptionController.text.trim(),
        'price': double.parse(_priceController.text),
        'stock_quantity': int.parse(_stockController.text),
        'unit': 'piece',
        'status': 'available',
      };

      debugPrint('Attempting to create product: $productData');

      final supabaseService = SupabaseService();
      final result = await supabaseService.createStoreProductWithMessage(
        productData,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        widget.onProductAdded();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Product added successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        final message =
            result['message']?.toString() ?? 'Failed to add product';

        // Check if it's a table missing error
        if (message.contains('Could not find the table') ||
            message.contains('PGRST205') ||
            message.contains("relation") &&
                message.contains("does not exist")) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  '❌ Products table is missing!\n\n'
                  '📋 Please run the SQL script:\n'
                  '1. Open Supabase Dashboard\n'
                  '2. Go to SQL Editor\n'
                  '3. Run: database/ULTRA_SIMPLE_products.sql\n\n'
                  'See SETUP_PRODUCTS_TABLE.md for details',
                ),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 10),
                action: SnackBarAction(
                  label: 'COPY SQL',
                  textColor: Colors.white,
                  onPressed: () {
                    // Could implement clipboard copy here
                  },
                ),
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(message),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 6),
              ),
            );
          }
        }
      }
    } catch (error) {
      debugPrint('Error adding product: $error');
      debugPrint('Error stack trace: ${StackTrace.current}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${error.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Product'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Product Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value?.isEmpty ?? true) {
                    return 'Please enter product name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items:
                    _categories
                        .map(
                          (category) => DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          ),
                        )
                        .toList(),
                onChanged: (value) {
                  setState(() => _selectedCategory = value!);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(
                        labelText: 'Price (₹)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value?.isEmpty ?? true) {
                          return 'Required';
                        }
                        final price = double.tryParse(value!);
                        if (price == null || price <= 0) {
                          return 'Invalid price';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _stockController,
                      decoration: const InputDecoration(
                        labelText: 'Stock Quantity',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value?.isEmpty ?? true) {
                          return 'Required';
                        }
                        final stock = int.tryParse(value!);
                        if (stock == null || stock < 0) {
                          return 'Invalid quantity';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _saveProduct,
          child:
              _isLoading
                  ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Text('Add Product'),
        ),
      ],
    );
  }
}

class StoreProduct {
  final String id;
  final String name;
  final String category;
  final double price;
  final int stock;
  final int sold;
  final double rating;
  final String description;
  String status;

  StoreProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    required this.sold,
    required this.rating,
    required this.description,
    required this.status,
  });
}
