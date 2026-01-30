import 'package:flutter/material.dart';
import '../../core/models/activity.dart';
import '../../core/services/supabase_service.dart';

class ActivityFeedWidget extends StatefulWidget {
  final ActivityType? filterType;
  final String? userId;
  final int maxItems;
  final bool showHeader;
  final bool embedded;

  const ActivityFeedWidget({
    super.key,
    this.filterType,
    this.userId,
    this.maxItems = 50,
    this.showHeader = true,
    this.embedded = false,
  });

  @override
  State<ActivityFeedWidget> createState() => _ActivityFeedWidgetState();
}

class _ActivityFeedWidgetState extends State<ActivityFeedWidget> {
  final SupabaseService _supabaseService = SupabaseService();
  ActivityType? _selectedType;
  bool _showStats = false;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.filterType;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) {
      return _buildActivityStream();
    }

    return Scaffold(
      appBar:
          widget.showHeader
              ? AppBar(
                title: const Text('Activity Feed'),
                backgroundColor: Colors.green.shade50,
                foregroundColor: Colors.green.shade800,
                elevation: 0,
                actions: [
                  PopupMenuButton<String>(
                    icon: Icon(Icons.filter_list, color: Colors.green.shade700),
                    onSelected: _handleMenuAction,
                    itemBuilder:
                        (context) => [
                          PopupMenuItem(
                            value: 'filter',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.filter_alt,
                                  color: Colors.green.shade600,
                                ),
                                const SizedBox(width: 8),
                                const Text('Filter Activities'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'stats',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.analytics,
                                  color: Colors.green.shade600,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _showStats
                                      ? 'Hide Statistics'
                                      : 'Show Statistics',
                                ),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'refresh',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.refresh,
                                  color: Colors.green.shade600,
                                ),
                                const SizedBox(width: 8),
                                const Text('Refresh'),
                              ],
                            ),
                          ),
                        ],
                  ),
                ],
              )
              : null,
      backgroundColor: Colors.green.shade50,
      body: Column(
        children: [
          if (_showStats) _buildStatsSection(),
          if (_selectedType != null) _buildFilterChip(),
          Expanded(child: _buildActivityStream()),
        ],
      ),
    );
  }

  Widget _buildStatsSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: FutureBuilder<ActivityStats>(
        future: _supabaseService.getActivityStats(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final stats = snapshot.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Activity Statistics',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade800,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _buildStatChip(
                    'Total',
                    stats.totalActivities,
                    Icons.all_inclusive,
                  ),
                  _buildStatChip(
                    'Jobs',
                    stats.typeCount[ActivityType.jobPosted] ?? 0,
                    Icons.work,
                  ),
                  _buildStatChip(
                    'Applications',
                    stats.typeCount[ActivityType.applicationSubmitted] ?? 0,
                    Icons.assignment_turned_in,
                  ),
                  _buildStatChip(
                    'Status Updates',
                    stats.typeCount[ActivityType.statusUpdated] ?? 0,
                    Icons.update,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatChip(String label, int count, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.green.shade700),
          const SizedBox(width: 4),
          Text(
            '$label: $count',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.green.shade800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Chip(
            label: Text(_selectedType!.displayText),
            onDeleted: () {
              setState(() {
                _selectedType = null;
              });
            },
            backgroundColor: Colors.green.shade100,
            deleteIconColor: Colors.green.shade700,
            labelStyle: TextStyle(
              color: Colors.green.shade800,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Text(
            'Filtered',
            style: TextStyle(color: Colors.green.shade600, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityStream() {
    return StreamBuilder<List<ActivityItem>>(
      stream: _supabaseService.watchActivityFeed(limit: widget.maxItems),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
                const SizedBox(height: 16),
                Text(
                  'Error loading activities',
                  style: TextStyle(
                    color: Colors.red.shade600,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  snapshot.error.toString(),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        List<ActivityItem> activities = snapshot.data ?? [];

        // Apply filters
        if (_selectedType != null) {
          activities =
              activities.where((a) => a.type == _selectedType).toList();
        }

        if (widget.userId != null) {
          activities =
              activities.where((a) => a.userId == widget.userId).toList();
        }

        if (activities.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.timeline, size: 64, color: Colors.grey.shade300),
                const SizedBox(height: 16),
                Text(
                  'No activities yet',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Activities will appear here as they happen',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: activities.length,
            itemBuilder: (context, index) {
              return ActivityCard(
                activity: activities[index],
                isFirst: index == 0,
                isLast: index == activities.length - 1,
              );
            },
          ),
        );
      },
    );
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'filter':
        _showFilterDialog();
        break;
      case 'stats':
        setState(() {
          _showStats = !_showStats;
        });
        break;
      case 'refresh':
        setState(() {});
        break;
    }
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Filter Activities'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: const Text('All Activities'),
                  leading: Radio<ActivityType?>(
                    value: null,
                    groupValue: _selectedType,
                    onChanged: (value) {
                      setState(() {
                        _selectedType = value;
                      });
                      Navigator.pop(context);
                    },
                  ),
                ),
                ...ActivityType.values.map(
                  (type) => ListTile(
                    title: Text(type.displayText),
                    leading: Radio<ActivityType?>(
                      value: type,
                      groupValue: _selectedType,
                      onChanged: (value) {
                        setState(() {
                          _selectedType = value;
                        });
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }
}

class ActivityCard extends StatelessWidget {
  final ActivityItem activity;
  final bool isFirst;
  final bool isLast;

  const ActivityCard({
    super.key,
    required this.activity,
    this.isFirst = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline indicator
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: _getActivityColor(),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: _getActivityColor().withOpacity(0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 60,
                  color: Colors.grey.shade200,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                ),
            ],
          ),
          const SizedBox(width: 16),
          // Activity content
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _getActivityIcon(),
                        size: 20,
                        color: _getActivityColor(),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        activity.type.displayText,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _getActivityColor(),
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _formatTimeAgo(activity.createdAt),
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    activity.description,
                    style: const TextStyle(fontSize: 14, height: 1.4),
                  ),
                  if (activity.metadata != null &&
                      activity.metadata!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children:
                          activity.metadata!.entries
                              .take(3)
                              .map(
                                (entry) =>
                                    _buildMetadataChip(entry.key, entry.value),
                              )
                              .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetadataChip(String key, dynamic value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$key: $value',
        style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
      ),
    );
  }

  Color _getActivityColor() {
    switch (activity.type) {
      case ActivityType.jobPosted:
        return Colors.blue;
      case ActivityType.applicationSubmitted:
        return Colors.orange;
      case ActivityType.applicationAccepted:
        return Colors.green;
      case ActivityType.applicationRejected:
        return Colors.red;
      case ActivityType.statusUpdated:
        return Colors.purple;
      case ActivityType.workerAvailable:
        return Colors.teal;
      case ActivityType.equipmentAvailable:
        return Colors.brown;
      case ActivityType.marketplacePosting:
        return Colors.indigo;
      case ActivityType.userJoined:
        return Colors.grey;
    }
  }

  IconData _getActivityIcon() {
    switch (activity.type) {
      case ActivityType.jobPosted:
        return Icons.work_outline;
      case ActivityType.applicationSubmitted:
        return Icons.assignment_turned_in_outlined;
      case ActivityType.applicationAccepted:
        return Icons.check_circle_outline;
      case ActivityType.applicationRejected:
        return Icons.cancel_outlined;
      case ActivityType.statusUpdated:
        return Icons.update;
      case ActivityType.workerAvailable:
        return Icons.person_outline;
      case ActivityType.equipmentAvailable:
        return Icons.agriculture_outlined;
      case ActivityType.marketplacePosting:
        return Icons.shopping_cart_outlined;
      case ActivityType.userJoined:
        return Icons.edit_outlined;
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

class ActivityFeedModal extends StatelessWidget {
  final ActivityType? filterType;
  final String? userId;
  final int maxItems;

  const ActivityFeedModal({
    super.key,
    this.filterType,
    this.userId,
    this.maxItems = 30,
  });

  static void show(
    BuildContext context, {
    ActivityType? filterType,
    String? userId,
    int maxItems = 30,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => ActivityFeedModal(
            filterType: filterType,
            userId: userId,
            maxItems: maxItems,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Text(
                  'Activity Feed',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade800,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close, color: Colors.green.shade700),
                ),
              ],
            ),
          ),
          Expanded(
            child: ActivityFeedWidget(
              filterType: filterType,
              userId: userId,
              maxItems: maxItems,
              showHeader: false,
              embedded: true,
            ),
          ),
        ],
      ),
    );
  }
}
