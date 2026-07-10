import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "../services/contractor_service.dart";

const Color _navy = Color(0xFF1B3C6E);
const Color _teal = Color(0xFF2E86AB);
const Color _mute = Color(0xFF5B6573);
const Color _navyTint = Color(0xFFEAF1F8);
const Color _pageAlt = Color(0xFFF4F7FB);
const Color _rule = Color(0xFFD6DEE8);

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _isLoading = false;
  bool _isSaving = false;

  bool _newWorkOrder = true;
  bool _rescheduleResponses = true;
  bool _jobReminders = true;
  bool _newMessage = true;
  bool _membershipBilling = true;
  bool _performanceUpdates = false;
  bool _credentialReminders = true;
  bool _quietHours = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final prefs = await ContractorService.instance.fetchNotificationPreferences();
      if (!mounted) return;
      setState(() {
        _newWorkOrder = prefs['newWorkOrder'] != false;
        _rescheduleResponses = prefs['rescheduleResponses'] != false;
        _jobReminders = prefs['jobReminders'] != false;
        _newMessage = prefs['newMessage'] != false;
        _membershipBilling = prefs['membershipBilling'] != false;
        _performanceUpdates = prefs['performanceUpdates'] == true;
        _credentialReminders = prefs['credentialReminders'] != false;
        _quietHours = prefs['quietHours'] != false;
      });
    } catch (e) {
      debugPrint('Error loading notification settings: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await ContractorService.instance.saveNotificationPreferences({
        'newWorkOrder': _newWorkOrder,
        'rescheduleResponses': _rescheduleResponses,
        'jobReminders': _jobReminders,
        'newMessage': _newMessage,
        'membershipBilling': _membershipBilling,
        'performanceUpdates': _performanceUpdates,
        'credentialReminders': _credentialReminders,
        'quietHours': _quietHours,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification preferences saved'))
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: _pageAlt,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: _pageAlt,
      body: Column(
        children: [
          _StackHeader(title: 'Notifications'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel('Work orders'),
                  _TWCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 15),
                      child: Column(
                        children: [
                          _NRow(
                            title: 'New work order',
                            sub: 'A customer booked you',
                            value: _newWorkOrder,
                            onChanged: (v) => setState(() => _newWorkOrder = v),
                          ),
                          const Divider(height: 1, color: Color(0xFFEEF2F7)),
                          _NRow(
                            title: 'Reschedule responses',
                            sub: 'When a proposed time is accepted or declined',
                            value: _rescheduleResponses,
                            onChanged: (v) => setState(() => _rescheduleResponses = v),
                          ),
                          const Divider(height: 1, color: Color(0xFFEEF2F7)),
                          _NRow(
                            title: 'Job reminders',
                            sub: 'Upcoming arrival windows and completion nudges',
                            value: _jobReminders,
                            onChanged: (v) => setState(() => _jobReminders = v),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionLabel('Messages'),
                  _TWCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 15),
                      child: _NRow(
                        title: 'New message',
                        sub: 'From a customer on a booked job',
                        value: _newMessage,
                        onChanged: (v) => setState(() => _newMessage = v),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionLabel('Account'),
                  _TWCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 15),
                      child: Column(
                        children: [
                          _NRow(
                            title: 'Membership & billing',
                            sub: 'Renewals and past-due alerts',
                            value: _membershipBilling,
                            onChanged: (v) => setState(() => _membershipBilling = v),
                          ),
                          const Divider(height: 1, color: Color(0xFFEEF2F7)),
                          _NRow(
                            title: 'Performance updates',
                            sub: 'New reviews and score changes',
                            value: _performanceUpdates,
                            onChanged: (v) => setState(() => _performanceUpdates = v),
                          ),
                          const Divider(height: 1, color: Color(0xFFEEF2F7)),
                          _NRow(
                            title: 'Credential reminders',
                            sub: 'Before a license or insurance expires',
                            value: _credentialReminders,
                            onChanged: (v) => setState(() => _credentialReminders = v),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionLabel('Quiet hours'),
                  _TWCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 15),
                      child: _NRow(
                        title: 'Mute non-urgent at night',
                        sub: '9:00 PM - 7:00 AM. Emergencies still alert.',
                        value: _quietHours,
                        onChanged: (v) => setState(() => _quietHours = v),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _navyTint,
                      borderRadius: BorderRadius.circular(10),
                      border: const Border(left: BorderSide(color: _navy, width: 3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pushes only',
                          style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: _navy),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Turning a category off stops its push notifications. New orders, messages, and activity still appear in the inbox and notifications feed.',
                          style: GoogleFonts.inter(fontSize: 11.5, color: const Color(0xFF4A5562), height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: _isSaving ? null : _save,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: _isSaving ? _navy.withOpacity(0.6) : _navy,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Text(
                                'Save preferences',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NRow extends StatelessWidget {
  final String title;
  final String sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _NRow({required this.title, required this.sub, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1A1A1A),
                  ),
                ),
                Text(sub, style: GoogleFonts.inter(fontSize: 11.5, color: _mute, height: 1.4)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => onChanged(!value),
            child: Container(
              width: 44,
              height: 26,
              decoration: BoxDecoration(
                color: value ? _teal : const Color(0xFFCBD4DE),
                borderRadius: BorderRadius.circular(999),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.all(3),
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StackHeader extends StatelessWidget {
  final String title;
  const _StackHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 34, height: 34,
                      decoration: BoxDecoration(color: _pageAlt, borderRadius: BorderRadius.circular(9)),
                      child: const Icon(Icons.chevron_left, color: _navy, size: 22),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(title, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: _navy)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: _rule),
          ],
        ),
      ),
    );
  }
}

class _TWCard extends StatelessWidget {
  final Widget child;
  const _TWCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF2F7)),
        boxShadow: [BoxShadow(color: _navy.withOpacity(0.07), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: child,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4, left: 2),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: _mute, letterSpacing: 0.7),
      ),
    );
  }
}
