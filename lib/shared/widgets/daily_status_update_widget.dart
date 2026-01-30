import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/models/daily_status.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';

class DailyStatusUpdateWidget extends StatefulWidget {
  const DailyStatusUpdateWidget({super.key});

  @override
  State<DailyStatusUpdateWidget> createState() =>
      _DailyStatusUpdateWidgetState();
}

class _DailyStatusUpdateWidgetState extends State<DailyStatusUpdateWidget> {
  final SupabaseService _supabaseService = SupabaseService();

  AvailabilityStatus _selectedStatus = AvailabilityStatus.available;
  TimeOfDay? _availableFrom;
  TimeOfDay? _availableUntil;
  final TextEditingController _notesController = TextEditingController();

  bool _isLoading = false;
  bool _isInitialized = false;
  DailyStatus? _currentStatus;

  @override
  void initState() {
    super.initState();
    _loadCurrentStatus();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentStatus() async {
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();
    final currentUser = authProvider.currentUser;

    if (currentUser == null) return;

    try {
      final status = await _supabaseService.getUserDailyStatus(currentUser.id);

      if (mounted && status != null) {
        setState(() {
          _currentStatus = status;
          _selectedStatus = status.status;
          _notesController.text = status.notes ?? '';

          if (status.availableFrom != null) {
            final fromParts = status.availableFrom!.split(':');
            _availableFrom = TimeOfDay(
              hour: int.parse(fromParts[0]),
              minute: int.parse(fromParts[1]),
            );
          }

          if (status.availableUntil != null) {
            final untilParts = status.availableUntil!.split(':');
            _availableUntil = TimeOfDay(
              hour: int.parse(untilParts[0]),
              minute: int.parse(untilParts[1]),
            );
          }

          _isInitialized = true;
        });
      } else if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading status: $error')));
      }
    }
  }

  Future<void> _selectTime({required bool isFromTime}) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime:
          isFromTime
              ? (_availableFrom ?? TimeOfDay.now())
              : (_availableUntil ?? TimeOfDay.now()),
    );

    if (picked != null) {
      setState(() {
        if (isFromTime) {
          _availableFrom = picked;
        } else {
          _availableUntil = picked;
        }
      });
    }
  }

  String _formatTimeOfDay(TimeOfDay? time) {
    if (time == null) return 'Select Time';
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _updateStatus() async {
    final authProvider = context.read<AuthProvider>();
    final currentUser = authProvider.currentUser;

    if (currentUser == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      String? fromTime;
      String? untilTime;

      if (_availableFrom != null) {
        fromTime =
            '${_availableFrom!.hour.toString().padLeft(2, '0')}:${_availableFrom!.minute.toString().padLeft(2, '0')}';
      }

      if (_availableUntil != null) {
        untilTime =
            '${_availableUntil!.hour.toString().padLeft(2, '0')}:${_availableUntil!.minute.toString().padLeft(2, '0')}';
      }

      final success = await _supabaseService.updateDailyStatus(
        userId: currentUser.id,
        status: _selectedStatus,
        availableFrom: fromTime,
        availableUntil: untilTime,
        notes:
            _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
      );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Status updated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          // Reload current status
          _loadCurrentStatus();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Failed to update status'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $error'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.today, color: Theme.of(context).primaryColor),
                const SizedBox(width: 8),
                Text(
                  'Today\'s Status',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Status Selection
            Text(
              'Availability Status',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children:
                  AvailabilityStatus.values.map((status) {
                    final isSelected = _selectedStatus == status;
                    return ChoiceChip(
                      label: Text(status.displayText),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedStatus = status;
                          });
                        }
                      },
                      selectedColor: Theme.of(
                        context,
                      ).primaryColor.withValues(alpha: 0.2),
                      labelStyle: TextStyle(
                        color:
                            isSelected ? Theme.of(context).primaryColor : null,
                        fontWeight: isSelected ? FontWeight.bold : null,
                      ),
                    );
                  }).toList(),
            ),

            // Time Selection (only for available/partial status)
            if (_selectedStatus == AvailabilityStatus.available ||
                _selectedStatus == AvailabilityStatus.partial) ...[
              const SizedBox(height: 16),
              Text(
                'Available Time',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _selectTime(isFromTime: true),
                      icon: const Icon(Icons.access_time),
                      label: Text('From: ${_formatTimeOfDay(_availableFrom)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _selectTime(isFromTime: false),
                      icon: const Icon(Icons.access_time),
                      label: Text(
                        'Until: ${_formatTimeOfDay(_availableUntil)}',
                      ),
                    ),
                  ),
                ],
              ),
            ],

            // Notes
            const SizedBox(height: 16),
            Text(
              'Additional Notes (Optional)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                hintText: 'e.g., "Can work overtime", "Have transportation"',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),

            const SizedBox(height: 16),

            // Update Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _updateStatus,
                icon:
                    _isLoading
                        ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Icon(Icons.update),
                label: Text(_isLoading ? 'Updating...' : 'Update Status'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),

            // Current Status Display
            if (_currentStatus != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).primaryColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Theme.of(context).primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Last updated: ${_currentStatus!.updatedAt?.toString().split(' ')[1].substring(0, 5) ?? _currentStatus!.createdAt.toString().split(' ')[1].substring(0, 5)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
