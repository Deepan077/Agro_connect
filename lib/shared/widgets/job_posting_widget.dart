import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/models/job_post.dart';
import 'package:agro_connect/core/services/supabase_service.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';

class JobPostingWidget extends StatefulWidget {
  final JobPost? existingJobPost; // For editing existing posts
  final VoidCallback? onJobPosted;

  const JobPostingWidget({super.key, this.existingJobPost, this.onJobPosted});

  @override
  State<JobPostingWidget> createState() => _JobPostingWidgetState();
}

class _JobPostingWidgetState extends State<JobPostingWidget> {
  final _formKey = GlobalKey<FormState>();
  final SupabaseService _supabaseService = SupabaseService();

  // Form controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _payRateController = TextEditingController();
  final TextEditingController _estimatedHoursController =
      TextEditingController();
  final TextEditingController _estimatedDaysController =
      TextEditingController();
  final TextEditingController _maxWorkersController = TextEditingController();
  final TextEditingController _contactInfoController = TextEditingController();

  // Form fields
  JobCategory _selectedCategory = JobCategory.generalLabor;
  PayFrequency _selectedPayFrequency = PayFrequency.hourly;
  JobUrgency _selectedUrgency = JobUrgency.medium;
  DateTime _selectedStartDate = DateTime.now().add(const Duration(days: 1));
  DateTime? _selectedEndDate;
  DateTime _selectedDeadline = DateTime.now().add(const Duration(days: 7));

  List<String> _requirements = [];
  List<String> _skills = [];
  final TextEditingController _requirementController = TextEditingController();
  final TextEditingController _skillController = TextEditingController();

  bool _providesTransport = false;
  bool _providesFood = false;
  bool _providesAccommodation = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _maxWorkersController.text = '1';

    // Pre-fill form if editing existing job post
    if (widget.existingJobPost != null) {
      _populateFormFields(widget.existingJobPost!);
    }
  }

  void _populateFormFields(JobPost jobPost) {
    _titleController.text = jobPost.title;
    _descriptionController.text = jobPost.description;
    _locationController.text = jobPost.location;
    _payRateController.text = jobPost.payRate.toString();
    _estimatedHoursController.text = jobPost.estimatedHours.toString();
    _estimatedDaysController.text = jobPost.estimatedDays.toString();
    _maxWorkersController.text = jobPost.maxWorkers.toString();
    _contactInfoController.text = jobPost.contactInfo ?? '';

    _selectedCategory = jobPost.category;
    _selectedPayFrequency = jobPost.payFrequency;
    _selectedUrgency = jobPost.urgency;
    _selectedStartDate = jobPost.startDate;
    _selectedEndDate = jobPost.endDate;
    _selectedDeadline = jobPost.applicationDeadline;

    _requirements = List<String>.from(jobPost.requirements);
    _skills = List<String>.from(jobPost.skills);
    _providesTransport = jobPost.providesTransport;
    _providesFood = jobPost.providesFood;
    _providesAccommodation = jobPost.providesAccommodation;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _payRateController.dispose();
    _estimatedHoursController.dispose();
    _estimatedDaysController.dispose();
    _maxWorkersController.dispose();
    _contactInfoController.dispose();
    _requirementController.dispose();
    _skillController.dispose();
    super.dispose();
  }

  Future<void> _selectDate({
    required bool isStartDate,
    required bool isDeadline,
  }) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          isDeadline
              ? _selectedDeadline
              : (isStartDate
                  ? _selectedStartDate
                  : _selectedEndDate ?? DateTime.now()),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        if (isDeadline) {
          _selectedDeadline = picked;
        } else if (isStartDate) {
          _selectedStartDate = picked;
        } else {
          _selectedEndDate = picked;
        }
      });
    }
  }

  void _addRequirement() {
    if (_requirementController.text.trim().isNotEmpty) {
      setState(() {
        _requirements.add(_requirementController.text.trim());
        _requirementController.clear();
      });
    }
  }

  void _removeRequirement(int index) {
    setState(() {
      _requirements.removeAt(index);
    });
  }

  void _addSkill() {
    if (_skillController.text.trim().isNotEmpty) {
      setState(() {
        _skills.add(_skillController.text.trim());
        _skillController.clear();
      });
    }
  }

  void _removeSkill(int index) {
    setState(() {
      _skills.removeAt(index);
    });
  }

  Future<void> _submitJobPost() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final currentUser = authProvider.currentUser;

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to post a job')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final jobPost = JobPost(
        id:
            widget.existingJobPost?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        farmerId: currentUser.id,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory,
        requirements: _requirements,
        location: _locationController.text.trim(),
        payRate: double.parse(_payRateController.text),
        payFrequency: _selectedPayFrequency,
        estimatedHours: int.parse(_estimatedHoursController.text),
        estimatedDays: int.parse(_estimatedDaysController.text),
        startDate: _selectedStartDate,
        endDate: _selectedEndDate,
        applicationDeadline: _selectedDeadline,
        urgency: _selectedUrgency,
        maxWorkers: int.parse(_maxWorkersController.text),
        skills: _skills,
        contactInfo:
            _contactInfoController.text.trim().isEmpty
                ? null
                : _contactInfoController.text.trim(),
        providesTransport: _providesTransport,
        providesFood: _providesFood,
        providesAccommodation: _providesAccommodation,
        createdAt: widget.existingJobPost?.createdAt ?? DateTime.now(),
        farmerName: currentUser.name,
        farmerPhone: currentUser.phoneNumber,
      );

      bool success;
      if (widget.existingJobPost != null) {
        success = await _supabaseService.updateJobPost(
          jobPost.id,
          jobPost.toMap(),
        );
      } else {
        success = await _supabaseService.createJobPost(jobPost);
      }

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.existingJobPost != null
                    ? '✅ Job post updated successfully!'
                    : '✅ Job posted successfully!',
              ),
              backgroundColor: Colors.green,
            ),
          );
          widget.onJobPosted?.call();
          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Failed to post job. Please try again.'),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingJobPost != null ? 'Edit Job Post' : 'Post a Job',
        ),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(icon: const Icon(Icons.preview), onPressed: _showPreview),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Basic Information Section
              _buildSectionHeader('Basic Information'),
              _buildTextField(
                controller: _titleController,
                label: 'Job Title',
                hint: 'e.g., Harvest Assistant, Tractor Operator',
                validator:
                    (value) =>
                        value?.isEmpty == true
                            ? 'Please enter a job title'
                            : null,
              ),
              const SizedBox(height: 16),

              _buildTextField(
                controller: _descriptionController,
                label: 'Job Description',
                hint: 'Describe the work, responsibilities, and requirements',
                maxLines: 4,
                validator:
                    (value) =>
                        value?.isEmpty == true
                            ? 'Please enter a description'
                            : null,
              ),
              const SizedBox(height: 16),

              // Category and Urgency
              Row(
                children: [
                  Expanded(
                    child: _buildDropdown<JobCategory>(
                      label: 'Category',
                      value: _selectedCategory,
                      items:
                          JobCategory.values
                              .map(
                                (category) => DropdownMenuItem(
                                  value: category,
                                  child: Row(
                                    children: [
                                      Icon(
                                        category.icon,
                                        size: 20,
                                        color: category.color,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(category.displayText),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged:
                          (value) => setState(() => _selectedCategory = value!),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildDropdown<JobUrgency>(
                      label: 'Urgency',
                      value: _selectedUrgency,
                      items:
                          JobUrgency.values
                              .map(
                                (urgency) => DropdownMenuItem(
                                  value: urgency,
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 12,
                                        height: 12,
                                        decoration: BoxDecoration(
                                          color: urgency.color,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(urgency.displayText),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged:
                          (value) => setState(() => _selectedUrgency = value!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Location and Payment Section
              _buildSectionHeader('Location & Payment'),
              _buildTextField(
                controller: _locationController,
                label: 'Location',
                hint: 'Farm address or area',
                validator:
                    (value) =>
                        value?.isEmpty == true
                            ? 'Please enter a location'
                            : null,
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: _buildTextField(
                      controller: _payRateController,
                      label: 'Pay Rate',
                      hint: '500',
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value?.isEmpty == true) {
                          return 'Please enter pay rate';
                        }
                        if (double.tryParse(value!) == null) {
                          return 'Please enter a valid number';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 3,
                    child: _buildDropdown<PayFrequency>(
                      label: 'Pay Frequency',
                      value: _selectedPayFrequency,
                      items:
                          PayFrequency.values
                              .map(
                                (freq) => DropdownMenuItem(
                                  value: freq,
                                  child: Text(freq.displayText),
                                ),
                              )
                              .toList(),
                      onChanged:
                          (value) =>
                              setState(() => _selectedPayFrequency = value!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Duration Section
              _buildSectionHeader('Duration & Workers'),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _estimatedHoursController,
                      label: 'Est. Hours/Day',
                      hint: '8',
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value?.isEmpty == true) return 'Required';
                        if (int.tryParse(value!) == null) {
                          return 'Invalid number';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _estimatedDaysController,
                      label: 'Est. Days',
                      hint: '5',
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value?.isEmpty == true) return 'Required';
                        if (int.tryParse(value!) == null) {
                          return 'Invalid number';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _maxWorkersController,
                      label: 'Max Workers',
                      hint: '1',
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value?.isEmpty == true) return 'Required';
                        if (int.tryParse(value!) == null ||
                            int.parse(value) < 1) {
                          return 'Must be ≥ 1';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Dates Section
              _buildSectionHeader('Important Dates'),
              _buildDateSelector(
                'Start Date',
                _selectedStartDate,
                () => _selectDate(isStartDate: true, isDeadline: false),
              ),
              const SizedBox(height: 12),
              _buildDateSelector(
                'Application Deadline',
                _selectedDeadline,
                () => _selectDate(isStartDate: false, isDeadline: true),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Checkbox(
                    value: _selectedEndDate != null,
                    onChanged: (value) {
                      setState(() {
                        _selectedEndDate =
                            value == true
                                ? DateTime.now().add(const Duration(days: 30))
                                : null;
                      });
                    },
                  ),
                  const Text('Set End Date (Optional)'),
                ],
              ),
              if (_selectedEndDate != null) ...[
                const SizedBox(height: 8),
                _buildDateSelector(
                  'End Date',
                  _selectedEndDate!,
                  () => _selectDate(isStartDate: false, isDeadline: false),
                ),
              ],
              const SizedBox(height: 24),

              // Requirements Section
              _buildSectionHeader('Requirements'),
              _buildListInput(
                controller: _requirementController,
                label: 'Add Requirement',
                hint: 'e.g., Physical fitness, Valid ID',
                items: _requirements,
                onAdd: _addRequirement,
                onRemove: _removeRequirement,
              ),
              const SizedBox(height: 24),

              // Skills Section
              _buildSectionHeader('Required Skills'),
              _buildListInput(
                controller: _skillController,
                label: 'Add Skill',
                hint: 'e.g., Tractor operation, Irrigation',
                items: _skills,
                onAdd: _addSkill,
                onRemove: _removeSkill,
              ),
              const SizedBox(height: 24),

              // Benefits Section
              _buildSectionHeader('Benefits Provided'),
              CheckboxListTile(
                title: const Text('Transportation'),
                subtitle: const Text('Pick-up/drop-off service'),
                value: _providesTransport,
                onChanged:
                    (value) => setState(() => _providesTransport = value!),
              ),
              CheckboxListTile(
                title: const Text('Food'),
                subtitle: const Text('Meals during work'),
                value: _providesFood,
                onChanged: (value) => setState(() => _providesFood = value!),
              ),
              CheckboxListTile(
                title: const Text('Accommodation'),
                subtitle: const Text('Lodging for multi-day work'),
                value: _providesAccommodation,
                onChanged:
                    (value) => setState(() => _providesAccommodation = value!),
              ),
              const SizedBox(height: 24),

              // Contact Information
              _buildSectionHeader('Contact Information (Optional)'),
              _buildTextField(
                controller: _contactInfoController,
                label: 'Additional Contact Info',
                hint: 'WhatsApp, Telegram, etc.',
                maxLines: 2,
              ),
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _submitJobPost,
                  icon:
                      _isLoading
                          ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : Icon(
                            widget.existingJobPost != null
                                ? Icons.update
                                : Icons.post_add,
                          ),
                  label: Text(
                    _isLoading
                        ? 'Posting...'
                        : (widget.existingJobPost != null
                            ? 'Update Job Post'
                            : 'Post Job'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(Icons.circle, size: 8, color: Theme.of(context).primaryColor),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
    );
  }

  Widget _buildDropdown<T>({
    required String label,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: items,
      onChanged: onChanged,
    );
  }

  Widget _buildDateSelector(String label, DateTime date, VoidCallback onTap) {
    return ListTile(
      title: Text(label),
      subtitle: Text('${date.day}/${date.month}/${date.year}'),
      trailing: const Icon(Icons.calendar_today),
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey.shade300),
      ),
    );
  }

  Widget _buildListInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    required List<String> items,
    required VoidCallback onAdd,
    required Function(int) onRemove,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: label,
                  hintText: hint,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) => onAdd(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              style: IconButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children:
              items.asMap().entries.map((entry) {
                return Chip(
                  label: Text(entry.value),
                  onDeleted: () => onRemove(entry.key),
                  deleteIcon: const Icon(Icons.close, size: 18),
                );
              }).toList(),
        ),
      ],
    );
  }

  void _showPreview() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Job Post Preview'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _titleController.text.isEmpty
                        ? 'Job Title'
                        : _titleController.text,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Category: ${_selectedCategory.displayText}'),
                  Text(
                    'Location: ${_locationController.text.isEmpty ? 'Location' : _locationController.text}',
                  ),
                  Text(
                    'Pay: ₹${_payRateController.text.isEmpty ? '0' : _payRateController.text}/${_selectedPayFrequency.displayText}',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _descriptionController.text.isEmpty
                        ? 'Job description...'
                        : _descriptionController.text,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (_requirements.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Requirements:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    ...(_requirements.map((req) => Text('• $req'))),
                  ],
                  if (_skills.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Required Skills:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    ...(_skills.map((skill) => Text('• $skill'))),
                  ],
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
