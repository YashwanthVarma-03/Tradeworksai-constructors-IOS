import 'package:flutter/material.dart';
import '../theme.dart';
import '../services/contractor_service.dart';
import '../services/external_navigation_service.dart';
import '../widgets/custom_widgets.dart';
import 'availability_settings.dart';
import 'work_order_detail.dart';
import 'block_time_off_sheet.dart';

class ScheduleTab extends StatefulWidget {
  const ScheduleTab({super.key});

  @override
  State<ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<ScheduleTab> {
  bool _isLoading = false;
  Map<String, dynamic> _availability = {};
  Map<String, dynamic> _googleConnection = const {};
  List<Map<String, dynamic>> _blocks = [];
  List<Map<String, dynamic>> _rangeJobs = [];
  int _selectedDayOffset = 0; // Day offset from today

  @override
  void initState() {
    super.initState();
    _fetchSchedule();
    ContractorService.instance.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    ContractorService.instance.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) {
      final availability = ContractorService.instance.currentAvailability;
      final calendar = ContractorService.instance.currentCalendar;
      final google = ContractorService.instance.currentGoogleConnection;
      if (availability == null && calendar == null && google == null) return;
      setState(() {
        if (availability != null) {
          _availability = availability;
        }
        if (calendar != null) {
          _blocks = List<Map<String, dynamic>>.from(calendar['blocks'] ?? []);
          _rangeJobs = List<Map<String, dynamic>>.from(calendar['jobs'] ?? []);
        }
        if (google != null) {
          _googleConnection = google;
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchSchedule() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
    });

    try {
      final today = DateTime.now();
      final fromDate = _formatDate(today);
      final toDate = _formatDate(today.add(const Duration(days: 4)));
      final aRes = await ContractorService.instance.fetchAvailability();
      final calRes = await ContractorService.instance.fetchCalendar(fromDate, toDate);
      final googleRes =
          await ContractorService.instance.fetchGoogleConnectionStatus();
      if (mounted) {
        setState(() {
          _availability = aRes['availability'] ?? {};
          _googleConnection = googleRes;
          _blocks = List<Map<String, dynamic>>.from(calRes['blocks'] ?? []);
          _rangeJobs = List<Map<String, dynamic>>.from(calRes['jobs'] ?? []);
        });
      }
    } catch (e) {
      debugPrint('Error fetching calendar data: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleAcceptBookings(bool active) async {
    try {
      await ContractorService.instance.performCalendarAction(
        action: active ? 'resume_bookings' : 'pause_bookings',
      );
      if (!mounted) return;
      setState(() {
        _availability = {
          ..._availability,
          'isAcceptingBookings': active,
        };
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(active ? 'Bookings resumed.' : 'Bookings paused.'),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      debugPrint('Error toggling availability: $e');
    }
  }

  Future<void> _handleGoogleConnection() async {
    try {
      final connected = _googleConnection['connected'] == true;
      if (connected) {
        await ContractorService.instance.disconnectGoogleConnection();
        await _fetchSchedule();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google Calendar disconnected.')),
        );
        return;
      }

      final res = await ContractorService.instance.startGoogleConnection();
      final authUrl = (res['authUrl'] ?? '').toString();
      if (authUrl.isEmpty) {
        throw Exception('Missing Google Calendar auth URL.');
      }
      await ExternalNavigationService.openUri(Uri.parse(authUrl));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Finish Google sign-in in your browser, then return and refresh.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAccepting = _availability['isAcceptingBookings'] ?? true;
    final selectedDate = DateTime.now().add(Duration(days: _selectedDayOffset));

    final displayedJobs = _jobsForDate(selectedDate);
    final displayedBlocks = _blocksForDate(selectedDate);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Page title header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Schedule',
                    style: AppTheme.h1Style.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AvailabilitySettings()),
                    );
                  },
                  icon: const Icon(Icons.tune_outlined, size: 16, color: AppTheme.navy),
                  label: Text(
                    'Availability',
                    style: AppTheme.captionStrongStyle.copyWith(color: AppTheme.navy, fontSize: 12.5),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: AppTheme.navyTint,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                  ),
                ),
              ],
            ),
          ),
          // Pause toggle banner
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isAccepting ? AppTheme.tealTint : AppTheme.orangeTint,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isAccepting ? AppTheme.teal.withOpacity(0.3) : AppTheme.orange.withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAccepting ? 'Accepting Bookings' : 'Bookings Paused',
                          style: AppTheme.bodyStrongStyle.copyWith(
                            fontSize: 14.5,
                            color: isAccepting ? AppTheme.navy : const Color(0xFFB4540F),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isAccepting 
                              ? 'Customers can book slots on your calendar.'
                              : 'Your profile is hidden in search. Active jobs unaffected.',
                          style: AppTheme.captionStyle.copyWith(
                            fontSize: 11.5,
                            color: isAccepting ? AppTheme.mute : const Color(0xFFB4540F).withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _isLoading
                        ? null
                        : () {
                            _toggleAcceptBookings(!isAccepting);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isAccepting ? AppTheme.orange : AppTheme.teal,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                    child: Text(
                      isAccepting ? 'Pause bookings' : 'Resume bookings',
                      style: AppTheme.captionStrongStyle.copyWith(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _GoogleConnectionCard(
              data: _googleConnection,
              isLoading: _isLoading,
              onAction: _handleGoogleConnection,
              onRefresh: _fetchSchedule,
            ),
          ),

          // Date strip
          Container(
            color: Colors.white,
            height: 80,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(5, (index) {
                final date = DateTime.now().add(Duration(days: index));
                final isSelected = index == _selectedDayOffset;
                
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedDayOffset = index;
                    });
                  },
                  child: Container(
                    width: 54,
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.navy : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? AppTheme.navy : const Color(0xFFEEF2F7),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _getAbbrevDay(date.weekday),
                          style: AppTheme.captionStyle.copyWith(
                            fontSize: 11,
                            color: isSelected ? Colors.white70 : AppTheme.mute,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${date.day}',
                          style: AppTheme.bodyStrongStyle.copyWith(
                            fontSize: 16,
                            color: isSelected ? Colors.white : AppTheme.navy,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const Divider(height: 1),

          // Agenda list
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchSchedule,
              child: (displayedJobs.isEmpty && displayedBlocks.isEmpty)
                  ? _buildEmptyState()
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      children: [
                        // Jobs Agenda Header
                        if (displayedJobs.isNotEmpty) ...[
                          Text(
                            'CONFIRMED WORK ORDERS',
                            style: AppTheme.captionStrongStyle.copyWith(color: AppTheme.mute, fontSize: 11, letterSpacing: 0.8),
                          ),
                          const SizedBox(height: 8),
                          ...displayedJobs.map((wo) => WorkOrderCard(
                                workOrder: wo,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => WorkOrderDetail(order: wo),
                                    ),
                                  );
                                },
                              )),
                          const SizedBox(height: 20),
                        ],
                        if (displayedJobs.isEmpty && displayedBlocks.isNotEmpty) ...[
                          Text(
                            'CONFIRMED WORK ORDERS',
                            style: AppTheme.captionStrongStyle.copyWith(color: AppTheme.mute, fontSize: 11, letterSpacing: 0.8),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            margin: const EdgeInsets.only(bottom: 20),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: const Color(0xFFEEF2F7)),
                            ),
                            child: Text(
                              'No confirmed work orders on this day.',
                              style: AppTheme.bodyStyle.copyWith(
                                  color: AppTheme.mute, fontSize: 13),
                            ),
                          ),
                        ],

                        // Time Blocks Agenda Header
                        if (displayedBlocks.isNotEmpty) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'MANUAL CALENDAR BLOCKS',
                                style: AppTheme.captionStrongStyle.copyWith(color: AppTheme.mute, fontSize: 11, letterSpacing: 0.8),
                              ),
                              IconButton(
                                constraints: const BoxConstraints(),
                                padding: EdgeInsets.zero,
                                icon: const Icon(Icons.add, color: AppTheme.teal, size: 20),
                                onPressed: () {
                                  _showAddBlockDialog(context);
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...displayedBlocks.map((block) => Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFFEEF2F7)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.block_outlined, color: AppTheme.error, size: 20),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            block['title'] ?? 'Blocked Time',
                                            style: AppTheme.bodyStrongStyle.copyWith(fontSize: 14),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Busy Block',
                                            style: AppTheme.captionStyle.copyWith(fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: AppTheme.mute),
                                      onPressed: () async {
                                        await ContractorService.instance
                                            .performCalendarAction(
                                          action: 'remove_block',
                                          extra: {'blockId': block['id']},
                                        );
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Blocked time removed.'),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                )),
                          ),
                        ],
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _showAddBlockDialog(context),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Block time off'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.navy,
                              side: const BorderSide(color: AppTheme.navy, width: 1.5),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: MediaQuery.of(context).size.height - 300,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.calendar_month_outlined, size: 64, color: Color(0xFFD6DEE8)),
            const SizedBox(height: 16),
            Text(
              'No jobs or manual blocks on this day.',
              style: AppTheme.bodyStyle.copyWith(color: AppTheme.mute, fontSize: 14.5),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.teal),
              onPressed: () => _showAddBlockDialog(context),
              child: Text('Block Off Time', style: AppTheme.buttonStyle.copyWith(fontSize: 13.5)),
            ),
          ],
        ),
      ),
    );
  }

  String _getAbbrevDay(int weekday) {
    switch (weekday) {
      case 1: return 'MON';
      case 2: return 'TUE';
      case 3: return 'WED';
      case 4: return 'THU';
      case 5: return 'FRI';
      case 6: return 'SAT';
      case 7: return 'SUN';
      default: return '';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  DateTime? _parseDateTime(dynamic raw) {
    final text = (raw ?? '').toString().trim();
    if (text.isEmpty) return null;
    try {
      return DateTime.parse(text).toLocal();
    } catch (_) {
      return null;
    }
  }

  List<Map<String, dynamic>> _jobsForDate(DateTime date) {
    return _rangeJobs.where((job) {
      final scheduled = _parseDateTime(
            job['scheduledStart'] ??
                job['scheduled_start'] ??
                job['scheduledDateLabel'] ??
                job['schedule'],
          ) ??
          _parseDateTime(job['dispatched_at']) ??
          _parseDateTime(job['completed_at']);
      if (scheduled == null) return false;
      return scheduled.year == date.year &&
          scheduled.month == date.month &&
          scheduled.day == date.day;
    }).toList();
  }

  List<Map<String, dynamic>> _blocksForDate(DateTime date) {
    return _blocks.where((block) {
      final start = _parseDateTime(
        block['start'] ?? block['startsAt'] ?? block['starts_at'],
      );
      if (start == null) return false;
      return start.year == date.year &&
          start.month == date.month &&
          start.day == date.day;
    }).toList();
  }

  void _showAddBlockDialog(BuildContext context) {
    final preselectedDate = DateTime.now().add(Duration(days: _selectedDayOffset));
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => BlockTimeOffSheet(preselectedDate: preselectedDate),
    ).then((added) {
      if (added == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Blocked time saved.')),
        );
      }
    });
  }
}

class _GoogleConnectionCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isLoading;
  final Future<void> Function() onAction;
  final Future<void> Function() onRefresh;

  const _GoogleConnectionCard({
    required this.data,
    required this.isLoading,
    required this.onAction,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final connected = data['connected'] == true;
    final status = (data['status'] ?? (connected ? 'connected' : 'disconnected'))
        .toString()
        .toLowerCase();
    final email = (data['email'] ?? '').toString();
    final lastSynced = (data['lastSyncedAt'] ?? '').toString();
    final needsAttention = status == 'needs_reauth' || status == 'error';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: needsAttention ? AppTheme.orangeTint : AppTheme.navyTint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: needsAttention
              ? AppTheme.orange.withOpacity(0.3)
              : AppTheme.navy.withOpacity(0.08),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.event_available, color: AppTheme.teal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  needsAttention
                      ? 'Google Calendar reconnect needed'
                      : connected
                          ? 'Google Calendar connected'
                          : 'Google Calendar not connected',
                  style: AppTheme.bodyStrongStyle.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  connected
                      ? '${email.isEmpty ? 'Connected account' : email}${lastSynced.isEmpty ? '' : ' · Last synced $lastSynced'}'
                      : 'Sync booked jobs with the same calendar connection used on the website.',
                  style: AppTheme.captionStyle.copyWith(fontSize: 11.5),
                ),
              ],
            ),
          ),
          Column(
            children: [
              TextButton(
                onPressed: isLoading ? null : onAction,
                child: Text(
                  connected ? 'Disconnect' : 'Connect',
                  style: AppTheme.captionStrongStyle.copyWith(
                    color: connected ? AppTheme.orange : AppTheme.teal,
                  ),
                ),
              ),
              TextButton(
                onPressed: isLoading ? null : onRefresh,
                child: Text(
                  'Refresh',
                  style: AppTheme.captionStyle.copyWith(color: AppTheme.mute),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
