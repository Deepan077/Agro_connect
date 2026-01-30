import 'package:flutter/material.dart';
import 'package:agro_connect/core/models/daily_status.dart';
import 'package:agro_connect/core/services/supabase_service.dart';

class DailyStatusDisplayWidget extends StatefulWidget {
  final AvailabilityStatus? filterStatus;

  const DailyStatusDisplayWidget({super.key, this.filterStatus});

  @override
  State<DailyStatusDisplayWidget> createState() =>
      _DailyStatusDisplayWidgetState();
}

class _DailyStatusDisplayWidgetState extends State<DailyStatusDisplayWidget> {
  final SupabaseService _supabaseService = SupabaseService();
  final TextEditingController _searchController = TextEditingController();

  List<DailyStatus> _statuses = [];
  Map<String, int> _availabilityCounts = {};
  bool _isLoading = true;
  String _searchQuery = '';
  AvailabilityStatus? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.filterStatus;
    _loadStatusesAndCounts();
    _setupRealTimeListener();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStatusesAndCounts() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Load today's statuses
      final statuses = await _supabaseService.getTodayStatuses();

      // Load availability counts
      final counts = await _supabaseService.getAvailabilityCount();

      if (mounted) {
        setState(() {
          _statuses = statuses;
          _availabilityCounts = counts;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading statuses: $error')),
        );
      }
    }
  }

  void _setupRealTimeListener() {
    _supabaseService.watchTodayStatuses().listen(
      (statuses) {
        if (mounted) {
          setState(() {
            _statuses = statuses;
          });
          // Reload counts when statuses change
          _loadAvailabilityCounts();
        }
      },
      onError: (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Real-time update error: $error')),
          );
        }
      },
    );
  }

  Future<void> _loadAvailabilityCounts() async {
    try {
      final counts = await _supabaseService.getAvailabilityCount();
      if (mounted) {
        setState(() {
          _availabilityCounts = counts;
        });
      }
    } catch (error) {
      // Silently handle count loading errors
    }
  }

  List<DailyStatus> get _filteredStatuses {
    var filtered =
        _statuses.where((status) {
          // Search filter (search in notes and userId)
          if (_searchQuery.isNotEmpty) {
            final searchLower = _searchQuery.toLowerCase();
            final notes = status.notes?.toLowerCase() ?? '';
            final userId = status.userId.toLowerCase();

            if (!notes.contains(searchLower) && !userId.contains(searchLower)) {
              return false;
            }
          }

          // Status filter
          if (_selectedStatus != null && status.status != _selectedStatus) {
            return false;
          }

          return true;
        }).toList();

    // Sort by status priority (available first, then partial, busy, absent)
    filtered.sort((a, b) {
      const statusPriority = {
        AvailabilityStatus.available: 0,
        AvailabilityStatus.partial: 1,
        AvailabilityStatus.busy: 2,
        AvailabilityStatus.absent: 3,
      };

      final aPriority = statusPriority[a.status] ?? 4;
      final bPriority = statusPriority[b.status] ?? 4;

      return aPriority.compareTo(bPriority);
    });

    return filtered;
  }

  Widget _buildCountSummary() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Today\'s Availability Summary',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _buildCountChip(
                  'Available',
                  _availabilityCounts['available'] ?? 0,
                  Colors.green,
                  Icons.check_circle,
                ),
                _buildCountChip(
                  'Partial',
                  _availabilityCounts['partial'] ?? 0,
                  Colors.orange,
                  Icons.schedule,
                ),
                _buildCountChip(
                  'Busy',
                  _availabilityCounts['busy'] ?? 0,
                  Colors.red,
                  Icons.cancel,
                ),
                _buildCountChip(
                  'Absent',
                  _availabilityCounts['absent'] ?? 0,
                  Colors.grey,
                  Icons.not_interested,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountChip(String label, int count, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            '$count $label',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Search Bar
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by user ID or notes...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon:
                    _searchQuery.isNotEmpty
                        ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                        )
                        : null,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
            const SizedBox(height: 12),

            // Status Filter
            DropdownButtonFormField<AvailabilityStatus?>(
              initialValue: _selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Status Filter',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<AvailabilityStatus?>(
                  value: null,
                  child: Text('All Statuses'),
                ),
                ...AvailabilityStatus.values.map(
                  (status) => DropdownMenuItem<AvailabilityStatus>(
                    value: status,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(status.icon, color: status.color, size: 20),
                        const SizedBox(width: 8),
                        Text(status.displayText),
                      ],
                    ),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedStatus = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(DailyStatus status) {
    final statusColor = status.status.color;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor,
          child: Icon(status.status.icon, color: Colors.white, size: 20),
        ),
        title: Text(
          'User ${status.userId.substring(0, 8)}...', // Show partial user ID
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              status.status.displayText,
              style: TextStyle(color: statusColor, fontWeight: FontWeight.w500),
            ),
            if (status.availableFrom != null &&
                status.availableUntil != null) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    '${status.availableFrom} - ${status.availableUntil}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ],
            if (status.notes != null && status.notes!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                status.notes!,
                style: const TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.circle, color: statusColor, size: 12),
            const SizedBox(height: 4),
            Text(
              status.updatedAt?.toString().split(' ')[1].substring(0, 5) ??
                  status.createdAt.toString().split(' ')[1].substring(0, 5),
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
        onTap: () {
          _showStatusDetails(status);
        },
      ),
    );
  }

  void _showStatusDetails(DailyStatus status) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => DraggableScrollableSheet(
            initialChildSize: 0.5,
            maxChildSize: 0.8,
            minChildSize: 0.3,
            builder:
                (context, scrollController) => Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Handle
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Status Info
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: status.status.color,
                            child: Icon(
                              status.status.icon,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'User ${status.userId.substring(0, 12)}...',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  status.status.displayText,
                                  style: TextStyle(
                                    color: status.status.color,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Status Details
                      _buildDetailRow(
                        'Status',
                        status.status.displayText,
                        status.status.color,
                      ),
                      if (status.availableFrom != null &&
                          status.availableUntil != null)
                        _buildDetailRow(
                          'Available Time',
                          '${status.availableFrom} - ${status.availableUntil}',
                          null,
                        ),
                      if (status.notes != null && status.notes!.isNotEmpty)
                        _buildDetailRow('Notes', status.notes!, null),
                      _buildDetailRow(
                        'Last Updated',
                        status.updatedAt?.toString().split('.')[0] ??
                            status.createdAt.toString().split('.')[0],
                        null,
                      ),

                      const SizedBox(height: 20),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Contact user for more details',
                                    ),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.message),
                              label: const Text('Contact'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                // Navigate to hire workers or marketplace based on user role
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Check marketplace or jobs section to hire',
                                    ),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.work),
                              label: const Text('Hire/Order'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
          ),
    );
  }

  Widget _buildDetailRow(String label, String value, Color? valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontWeight: valueColor != null ? FontWeight.bold : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildCountSummary(),
        const SizedBox(height: 8),
        _buildFilters(),
        const SizedBox(height: 8),

        if (_isLoading)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (_filteredStatuses.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                children: [
                  Icon(Icons.search_off, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No status updates found',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Try adjusting your search or filters',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
          )
        else
          Column(children: _filteredStatuses.map(_buildStatusCard).toList()),
      ],
    );
  }
}
