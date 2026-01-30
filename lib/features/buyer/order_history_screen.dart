import 'package:flutter/material.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  List<Map<String, dynamic>> _orders = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAllBookings();
  }

  Future<void> _loadAllBookings() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;

      if (userId == null) {
        if (!mounted) return;
        setState(() {
          _error = 'User not authenticated';
          _isLoading = false;
        });
        return;
      }

      // Fetch buyer orders
      final buyerOrders = await _supabaseService.getUserOrders(userId);

      // Fetch seller orders (farmer selling crops)
      final sellerOrders = await _supabaseService.getSellerOrders(userId);

      // Fetch equipment bookings as owner (farmer renting equipment)
      final equipmentBookingsAsOwner = await _supabaseService
          .getOwnerEquipmentBookings(userId);

      // Fetch equipment bookings as renter (farmer booking equipment)
      final equipmentBookingsAsRenter = await _supabaseService
          .getUserEquipmentBookings(userId);

      // Combine all bookings with type indicators
      final allBookings = [
        // Buyer orders
        ...buyerOrders.map(
          (order) => {
            ...order,
            'booking_type': 'buyer_order',
            'display_title': 'Order #${order['id']}',
            'party_info': 'Seller: ${order['seller']?['name'] ?? 'Unknown'}',
          },
        ),

        // Seller orders
        ...sellerOrders.map(
          (order) => {
            ...order,
            'booking_type': 'seller_order',
            'display_title': 'Sale #${order['id']}',
            'party_info': 'Buyer: ${order['buyer']?['name'] ?? 'Unknown'}',
          },
        ),

        // Equipment bookings as owner
        ...equipmentBookingsAsOwner.map(
          (booking) => {
            ...booking,
            'booking_type': 'equipment_owner',
            'display_title': 'Equipment Rental #${booking['id']}',
            'party_info': 'Renter: ${booking['renter']?['name'] ?? 'Unknown'}',
          },
        ),

        // Equipment bookings as renter
        ...equipmentBookingsAsRenter.map(
          (booking) => {
            ...booking,
            'booking_type': 'equipment_renter',
            'display_title': 'Equipment Booking #${booking['id']}',
            'party_info': 'Owner: ${booking['owner']?['name'] ?? 'Unknown'}',
          },
        ),
      ];

      // Sort by creation date (newest first)
      allBookings.sort((a, b) {
        final dateA = DateTime.parse(
          a['created_at'] ??
              a['order_date'] ??
              DateTime.now().toIso8601String(),
        );
        final dateB = DateTime.parse(
          b['created_at'] ??
              b['order_date'] ??
              DateTime.now().toIso8601String(),
        );
        return dateB.compareTo(dateA);
      });

      if (!mounted) return;
      setState(() {
        _orders = allBookings;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load bookings: $error';
        _isLoading = false;
      });
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'confirmed':
      case 'approved':
        return Colors.blue;
      case 'shipped':
      case 'active':
        return Colors.purple;
      case 'delivered':
      case 'completed':
        return Colors.green;
      case 'cancelled':
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Filter Orders & Bookings'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: const Text('All Bookings'),
                  onTap: () {
                    Navigator.of(context).pop();
                    _loadAllBookings();
                  },
                ),
                ListTile(
                  title: const Text('Pending'),
                  onTap: () {
                    Navigator.of(context).pop();
                    _filterOrders('pending');
                  },
                ),
                ListTile(
                  title: const Text('Active'),
                  onTap: () {
                    Navigator.of(context).pop();
                    _filterOrders('active');
                  },
                ),
                ListTile(
                  title: const Text('Completed'),
                  onTap: () {
                    Navigator.of(context).pop();
                    _filterOrders('completed');
                  },
                ),
              ],
            ),
          ),
    );
  }

  Future<void> _filterOrders(String status) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;

      if (userId == null) {
        setState(() {
          _error = 'User not authenticated';
          _isLoading = false;
        });
        return;
      }

      // Fetch all bookings again and filter
      final buyerOrders = await _supabaseService.getUserOrders(userId);
      final sellerOrders = await _supabaseService.getSellerOrders(userId);
      final equipmentBookingsAsOwner = await _supabaseService
          .getOwnerEquipmentBookings(userId);
      final equipmentBookingsAsRenter = await _supabaseService
          .getUserEquipmentBookings(userId);

      final allBookings = [
        ...buyerOrders.map(
          (order) => {
            ...order,
            'booking_type': 'buyer_order',
            'display_title': 'Order #${order['id']}',
            'party_info': 'Seller: ${order['seller']?['name'] ?? 'Unknown'}',
          },
        ),
        ...sellerOrders.map(
          (order) => {
            ...order,
            'booking_type': 'seller_order',
            'display_title': 'Sale #${order['id']}',
            'party_info': 'Buyer: ${order['buyer']?['name'] ?? 'Unknown'}',
          },
        ),
        ...equipmentBookingsAsOwner.map(
          (booking) => {
            ...booking,
            'booking_type': 'equipment_owner',
            'display_title': 'Equipment Rental #${booking['id']}',
            'party_info': 'Renter: ${booking['renter']?['name'] ?? 'Unknown'}',
          },
        ),
        ...equipmentBookingsAsRenter.map(
          (booking) => {
            ...booking,
            'booking_type': 'equipment_renter',
            'display_title': 'Equipment Booking #${booking['id']}',
            'party_info': 'Owner: ${booking['owner']?['name'] ?? 'Unknown'}',
          },
        ),
      ];

      final filteredBookings =
          allBookings
              .where(
                (booking) =>
                    booking['status'].toString().toLowerCase() ==
                    status.toLowerCase(),
              )
              .toList();

      // Sort by creation date (newest first)
      filteredBookings.sort((a, b) {
        final dateA = DateTime.parse(
          a['created_at'] ??
              a['order_date'] ??
              DateTime.now().toIso8601String(),
        );
        final dateB = DateTime.parse(
          b['created_at'] ??
              b['order_date'] ??
              DateTime.now().toIso8601String(),
        );
        return dateB.compareTo(dateA);
      });

      setState(() {
        _orders = filteredBookings;
        _isLoading = false;
      });
    } catch (error) {
      setState(() {
        _error = 'Failed to filter orders: $error';
        _isLoading = false;
      });
    }
  }

  void _trackOrder(Map<String, dynamic> order) {
    // TODO: Implement order tracking
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Order tracking coming soon!')),
    );
  }

  void _contactSeller(Map<String, dynamic> order) {
    // TODO: Implement contact seller
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Contact seller feature coming soon!')),
    );
  }

  void _rateOrder(Map<String, dynamic> order) {
    // TODO: Implement order rating
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Order rating coming soon!')));
  }

  void _trackEquipmentBooking(Map<String, dynamic> booking) {
    // TODO: Implement equipment booking tracking
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Equipment booking tracking coming soon!')),
    );
  }

  void _contactRenter(Map<String, dynamic> booking) {
    // TODO: Implement contact renter
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Contact renter feature coming soon!')),
    );
  }

  void _contactOwner(Map<String, dynamic> booking) {
    // TODO: Implement contact owner
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Contact owner feature coming soon!')),
    );
  }

  void _contactBuyer(Map<String, dynamic> order) {
    // TODO: Implement contact buyer
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Contact buyer feature coming soon!')),
    );
  }

  void _reorder(Map<String, dynamic> order) {
    // TODO: Implement reorder
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reorder feature coming soon!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order & Booking History'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAllBookings,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadAllBookings,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
              : _orders.isEmpty
              ? const Center(child: Text('No orders or bookings found'))
              : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _orders.length,
                itemBuilder: (context, index) {
                  final order = _orders[index];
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
                                      order['display_title'] ??
                                          'Order #${order['id']}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      order['party_info'] ?? 'Unknown',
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
                                  color: _getStatusColor(
                                    order['status'] ?? 'unknown',
                                  ).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  order['status'] ?? 'Unknown',
                                  style: TextStyle(
                                    color: _getStatusColor(
                                      order['status'] ?? 'unknown',
                                    ),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color:
                                  Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (order['booking_type'] ==
                                    'equipment_owner') ...[
                                  Text(
                                    'Equipment: ${order['equipment']?['name'] ?? 'Unknown Equipment'}',
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Duration: ${order['start_date']} to ${order['end_date']}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const Divider(),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Total: ₹${order['total_cost']?.toStringAsFixed(2) ?? '0.00'}',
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
                                ] else ...[
                                  Text(
                                    'Items (${(order['items'] as List?)?.length ?? 0}):',
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  ...(order['items'] as List<dynamic>? ?? []).map(
                                    (item) => Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${item['name']} × ${item['quantity']}',
                                            ),
                                          ),
                                          Text(
                                            '₹${(item['price'] * item['quantity']).toStringAsFixed(2)}',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const Divider(),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Total: ₹${order['total']?.toStringAsFixed(2) ?? '0.00'}',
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
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                'Date: ${_formatDate(DateTime.parse(order['created_at'] ?? order['order_date'] ?? DateTime.now().toIso8601String()))}',
                              ),
                              if ((order['booking_type'] == 'equipment_owner' ||
                                      order['booking_type'] ==
                                          'equipment_renter') &&
                                  order['start_date'] != null) ...[
                                const SizedBox(width: 16),
                                Text(
                                  'Rental: ${order['start_date']} to ${order['end_date']}',
                                ),
                              ],
                              if (order['booking_type'] != 'equipment_owner' &&
                                  order['delivery_date'] != null) ...[
                                const SizedBox(width: 16),
                                Text(
                                  'Delivered: ${_formatDate(DateTime.parse(order['delivery_date']))}',
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              if (order['booking_type'] ==
                                  'equipment_owner') ...[
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed:
                                        () => _trackEquipmentBooking(order),
                                    icon: const Icon(Icons.track_changes),
                                    label: const Text('Track Rental'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _contactRenter(order),
                                    icon: const Icon(Icons.contact_mail),
                                    label: const Text('Contact Renter'),
                                  ),
                                ),
                              ] else if (order['booking_type'] ==
                                  'equipment_renter') ...[
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed:
                                        () => _trackEquipmentBooking(order),
                                    icon: const Icon(Icons.track_changes),
                                    label: const Text('Track Booking'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _contactOwner(order),
                                    icon: const Icon(Icons.contact_mail),
                                    label: const Text('Contact Owner'),
                                  ),
                                ),
                              ] else if (order['booking_type'] ==
                                  'seller_order') ...[
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _trackOrder(order),
                                    icon: const Icon(Icons.track_changes),
                                    label: const Text('Track Sale'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _contactBuyer(order),
                                    icon: const Icon(Icons.contact_mail),
                                    label: const Text('Contact Buyer'),
                                  ),
                                ),
                              ] else ...[
                                // buyer_order
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _trackOrder(order),
                                    icon: const Icon(Icons.track_changes),
                                    label: const Text('Track Order'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _contactSeller(order),
                                    icon: const Icon(Icons.contact_mail),
                                    label: const Text('Contact Seller'),
                                  ),
                                ),
                              ],
                              if (order['booking_type'] != 'equipment_owner' &&
                                  order['status'] == 'Delivered') ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _rateOrder(order),
                                    icon: const Icon(Icons.star),
                                    label: const Text('Rate Order'),
                                  ),
                                ),
                              ],
                              if (order['booking_type'] == 'buyer_order' &&
                                  order['status'] != 'Delivered') ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _reorder(order),
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('Reorder'),
                                  ),
                                ),
                              ],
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
}
