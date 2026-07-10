import 'package:flutter/material.dart';
import '../theme.dart';
import '../services/contractor_service.dart';
import '../widgets/custom_widgets.dart';

class AvailabilitySettings extends StatefulWidget {
  const AvailabilitySettings({super.key});

  @override
  State<AvailabilitySettings> createState() => _AvailabilitySettingsState();
}

class _ScheduleDaySettings {
  bool enabled;
  String start;
  String end;

  _ScheduleDaySettings({required this.enabled, required this.start, required this.end});

  Map<String, dynamic> toJson() => {'enabled': enabled, 'start': start, 'end': end};
}

class _AvailabilitySettingsState extends State<AvailabilitySettings> {
  bool _isLoading = false;
  final _formKey = GlobalKey<FormState>();

  // Form Fields
  final _bufferController = TextEditingController();
  final _noticeController = TextEditingController();
  final _capacityController = TextEditingController();
  final _emergencySurchargeController = TextEditingController();
  bool _emergencyEnabled = false;
  int _granularity = 30;

  final Map<String, _ScheduleDaySettings> _workingHours = {};

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _bufferController.dispose();
    _noticeController.dispose();
    _capacityController.dispose();
    _emergencySurchargeController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final res = await ContractorService.instance.fetchAvailability();
      final data = res['availability'] ?? {};

      setState(() {
        _bufferController.text = (data['bufferMinutes'] ?? 30).toString();
        _noticeController.text = (data['minimumNoticeHours'] ?? 2).toString();
        _capacityController.text = (data['concurrentCapacity'] ?? 1).toString();
        _emergencySurchargeController.text = (data['emergencySurcharge'] ?? 50.0).toString();
        _emergencyEnabled = data['emergencyEnabled'] ?? true;
        _granularity = data['slotGranularity'] ?? 30;

        final whMap = data['workingHours'] as Map<String, dynamic>? ?? {};
        whMap.forEach((day, settings) {
          _workingHours[day] = _ScheduleDaySettings(
            enabled: settings['enabled'] == true,
            start: settings['start'] ?? '08:00',
            end: settings['end'] ?? '17:00',
          );
        });
      });
    } catch (e) {
      debugPrint('Error loading availability settings: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final Map<String, dynamic> whJson = {};
    _workingHours.forEach((day, value) {
      whJson[day] = value.toJson();
    });

    final updates = {
      'bufferMinutes': int.tryParse(_bufferController.text.trim()) ?? 30,
      'minimumNoticeHours': int.tryParse(_noticeController.text.trim()) ?? 2,
      'concurrentCapacity': int.tryParse(_capacityController.text.trim()) ?? 1,
      'slotGranularity': _granularity,
      'emergencyEnabled': _emergencyEnabled,
      'emergencySurcharge': double.tryParse(_emergencySurchargeController.text.trim()) ?? 50.0,
      'workingHours': whJson,
    };

    try {
      await ContractorService.instance.performCalendarAction(
        action: 'update_settings',
        extra: updates,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings saved successfully'),
            backgroundColor: AppTheme.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint('Error saving settings: $e');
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
    if (_workingHours.isEmpty && _isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Availability Settings')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text('Availability Settings'),
        backgroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Booking settings block
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFEEF2F7)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('BOOKING PARAMETERS', style: AppTheme.captionStrongStyle.copyWith(color: AppTheme.mute, fontSize: 11)),
                          const SizedBox(height: 12),
                          
                          // Buffer
                          _buildTextField(
                            label: 'Buffer Between Jobs (Minutes)',
                            controller: _bufferController,
                            hint: 'e.g. 30',
                          ),
                          const SizedBox(height: 12),

                          // Notice
                          _buildTextField(
                            label: 'Minimum Notice Required (Hours)',
                            controller: _noticeController,
                            hint: 'e.g. 2',
                          ),
                          const SizedBox(height: 12),

                          // Concurrent
                          _buildTextField(
                            label: 'Concurrent Job Capacity',
                            controller: _capacityController,
                            hint: 'e.g. 1',
                          ),
                          const SizedBox(height: 12),

                          // Slot Granularity Selector
                          Text(
                            'Slot Granularity',
                            style: AppTheme.bodyStrongStyle.copyWith(fontSize: 13.5, color: AppTheme.navy),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<int>(
                            value: _granularity,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppTheme.pageAlt,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            items: const [
                              DropdownMenuItem(value: 15, child: Text('15 Minutes')),
                              DropdownMenuItem(value: 30, child: Text('30 Minutes')),
                              DropdownMenuItem(value: 60, child: Text('60 Minutes')),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _granularity = val;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Emergency Service Block
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFEEF2F7)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('EMERGENCY SERVICES', style: AppTheme.captionStrongStyle.copyWith(color: AppTheme.mute, fontSize: 11)),
                              Switch.adaptive(
                                value: _emergencyEnabled,
                                activeColor: AppTheme.teal,
                                onChanged: (val) {
                                  setState(() {
                                    _emergencyEnabled = val;
                                  });
                                },
                              ),
                            ],
                          ),
                          if (_emergencyEnabled) ...[
                            const SizedBox(height: 12),
                            _buildTextField(
                              label: 'Emergency Dispatch Surcharge (\$)',
                              controller: _emergencySurchargeController,
                              hint: 'e.g. 50.00',
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Daily Schedule Working Hours
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFEEF2F7)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('WEEKLY WORKING HOURS', style: AppTheme.captionStrongStyle.copyWith(color: AppTheme.mute, fontSize: 11)),
                          const SizedBox(height: 12),
                          ..._workingHours.keys.map((day) {
                            final daySettings = _workingHours[day]!;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 100,
                                    child: Text(
                                      day,
                                      style: AppTheme.bodyStrongStyle.copyWith(fontSize: 14),
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: daySettings.enabled,
                                    activeColor: AppTheme.teal,
                                    onChanged: (val) {
                                      setState(() {
                                        daySettings.enabled = val;
                                      });
                                    },
                                  ),
                                  if (daySettings.enabled) ...[
                                    const Spacer(),
                                    Text(
                                      '${daySettings.start} - ${daySettings.end}',
                                      style: AppTheme.captionStrongStyle.copyWith(color: AppTheme.teal),
                                    ),
                                  ] else ...[
                                    const Spacer(),
                                    Text(
                                      'Closed',
                                      style: AppTheme.captionStyle.copyWith(color: AppTheme.mute),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Save footer
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppTheme.rule, width: 1)),
              ),
              child: CustomButton(
                label: 'Save Configuration',
                isLoading: _isLoading,
                onPressed: _isLoading ? null : _saveSettings,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.bodyStrongStyle.copyWith(fontSize: 13.5, color: AppTheme.navy),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: AppTheme.bodyStyle.copyWith(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: AppTheme.pageAlt,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Required field';
            }
            if (double.tryParse(value) == null) {
              return 'Must be a valid number';
            }
            return null;
          },
        ),
      ],
    );
  }
}
