import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme.dart';
import '../services/auth_service.dart';
import '../services/contractor_service.dart';
import '../widgets/custom_widgets.dart';
import 'notifications_center_screen.dart';
import 'membership_billing_screen.dart';
import 'work_order_detail.dart';

class TodayTab extends StatefulWidget {
  const TodayTab({super.key});

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  bool _isLoading = false;
  Map<String, dynamic> _profile = {};
  List<Map<String, dynamic>> _workOrders = [];

  bool _isScheduledForToday(Map<String, dynamic> workOrder) {
    final raw = (workOrder['scheduledStart'] ??
            workOrder['scheduled_start'] ??
            workOrder['scheduledDateLabel'] ??
            workOrder['schedule'] ??
            '')
        .toString();
    if (raw.isEmpty) return false;
    try {
      final parsed = DateTime.parse(raw).toLocal();
      final now = DateTime.now();
      return parsed.year == now.year &&
          parsed.month == now.month &&
          parsed.day == now.day;
    } catch (_) {
      final label = raw.toLowerCase();
      return label.contains('today');
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchData();
    ContractorService.instance.addListener(_onDataChanged);
    AuthService.instance.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    ContractorService.instance.removeListener(_onDataChanged);
    AuthService.instance.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) {
      _applySnapshot();
    }
  }

  void _applySnapshot() {
    final profile = ContractorService.instance.currentProfile;
    final workOrders = ContractorService.instance.currentWorkOrders;
    final reviewsRes = ContractorService.instance.currentReviewsBundle;
    if (profile == null || workOrders == null) return;

    final nextProfile = Map<String, dynamic>.from(profile);
    nextProfile['jobsCompleted'] = workOrders
        .where(ContractorService.isPreviousWorkOrder)
        .where((w) =>
            ContractorService.canonicalWorkOrderStatus(w['status']) ==
            'completed')
        .length;
    nextProfile['jobsScheduled'] =
        workOrders.where(ContractorService.isUpcomingWorkOrder).length;
    final averageRating =
        reviewsRes?['average_rating'] ?? nextProfile['rating'] ?? 0.0;
    if (averageRating is num) {
      nextProfile['rating'] = averageRating.toDouble();
    }
    nextProfile['reviewCount'] =
        reviewsRes?['count'] ?? nextProfile['reviewCount'] ?? 0;

    setState(() {
      _profile = nextProfile;
      _workOrders = workOrders;
      _isLoading = false;
    });
  }

  Future<void> _fetchData() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ContractorService.instance.fetchProfile(),
        ContractorService.instance.fetchWorkOrders(),
        ContractorService.instance.fetchReviewsBundle(),
      ]);
      final profileRes = results[0] as Map<String, dynamic>;
      final workOrders = results[1] as List<Map<String, dynamic>>;
      final reviewsRes = results[2] as Map<String, dynamic>;
      final profile = Map<String, dynamic>.from(profileRes['profile'] ?? {});
      profile['jobsCompleted'] = workOrders
          .where(ContractorService.isPreviousWorkOrder)
          .where((w) =>
              ContractorService.canonicalWorkOrderStatus(w['status']) ==
              'completed')
          .length;
      profile['jobsScheduled'] =
          workOrders.where(ContractorService.isUpcomingWorkOrder).length;
      profile['rating'] = (reviewsRes['average_rating'] ??
              profile['rating'] ??
              0.0) is num
          ? ((reviewsRes['average_rating'] ?? profile['rating'] ?? 0.0) as num)
              .toDouble()
          : profile['rating'];
      profile['reviewCount'] = reviewsRes['count'] ?? profile['reviewCount'] ?? 0;
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _workOrders = workOrders;
      });
    } catch (e) {
      debugPrint('Error loading today tab: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _todayLabel() {
    final now = DateTime.now();
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  @override
  Widget build(BuildContext context) {
    final rawName = _profile['name']?.toString() ?? '';
    final firstName = rawName.trim().isNotEmpty ? rawName.split(' ').first : 'Marcus';
    final attentionOrders =
        _workOrders.where(ContractorService.isPendingWorkOrder).toList();
    final todayOrders = _workOrders.where((w) {
      final status = ContractorService.canonicalWorkOrderStatus(w['status']);
      return (ContractorService.isUpcomingWorkOrder(w) &&
              (_isScheduledForToday(w) ||
                  status == 'en_route' ||
                  status == 'arrived' ||
                  status == 'in_progress' ||
                  status == 'pending_completion')) ||
          status == 'en_route' ||
          status == 'arrived' ||
          status == 'in_progress' ||
          status == 'pending_completion';
    }).toList();
    final membership = _profile['membership'] ?? {};
    final ratingValue = (_profile['rating'] is num)
        ? (_profile['rating'] as num).toDouble()
        : double.tryParse((_profile['rating'] ?? '0').toString()) ?? 0.0;
    final jobsScheduled = (_profile['jobsScheduled'] ?? 0).toString();
    final jobsCompleted = (_profile['jobsCompleted'] ?? 0).toString();
    final avgQuoteResponse =
        (_profile['avgQuoteResponse'] ?? '--').toString();

    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        onRefresh: _fetchData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TopBar(
                onNotifications: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NotificationsCenterScreen()),
                  );
                },
              ),
              const SizedBox(height: 10),
              Text(
                '${_greeting()}, $firstName.',
                style: GoogleFonts.poppins(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.navy,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _todayLabel(),
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.mute,
                ),
              ),
              const SizedBox(height: 18),
              if (attentionOrders.isNotEmpty) ...[
                _SectionHeader(
                  title: 'Needs your attention',
                  count: attentionOrders.length,
                ),
                const SizedBox(height: 9),
                ...attentionOrders.map((order) {
                  final isQuote = ContractorService.canonicalWorkOrderStatus(
                          order['status']) ==
                      'dispatched';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: WorkOrderCard(
                      workOrder: order,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => WorkOrderDetail(order: order)),
                        );
                      },
                      actionWidget: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              isQuote ? 'Customer is waiting on your quote' : 'New time proposed',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFB4540F),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.orange,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              minimumSize: const Size(64, 32),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => WorkOrderDetail(order: order)),
                              );
                            },
                            child: Text(
                              isQuote ? 'Send a quote' : 'Review',
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
              ],
              _SectionHeader(
                title: 'Today',
                trailing: Text(
                  'Full schedule',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.teal,
                  ),
                ),
              ),
              const SizedBox(height: 9),
              if (todayOrders.isEmpty)
                _EmptySurface(
                  icon: Icons.calendar_today_outlined,
                  text: 'No jobs scheduled for today.',
                )
              else
                ...todayOrders.map((order) {
                  final label = (order['scheduledDateLabel'] ?? '').toString();
                  final time = _timeLabel(label);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: WorkOrderCard(
                      workOrder: order,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => WorkOrderDetail(order: order)),
                        );
                      },
                      actionWidget: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                time.$1,
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.navy,
                                  height: 1,
                                ),
                              ),
                              Text(
                                time.$2,
                                style: GoogleFonts.inter(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.mute,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              order['address']?.toString() ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                color: AppTheme.mute,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 18),
              _SectionHeader(title: 'This week'),
              const SizedBox(height: 9),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 9,
                crossAxisSpacing: 9,
                childAspectRatio: 1.8,
                children: [
                  StatTile(value: jobsScheduled, label: 'Jobs scheduled'),
                  StatTile(value: jobsCompleted, label: 'Completed'),
                  StatTile(
                      value: '★ ${ratingValue.toStringAsFixed(1)}',
                      label: 'Verified rating'),
                  StatTile(value: avgQuoteResponse, label: 'Avg quote response'),
                ],
              ),
              const SizedBox(height: 18),
              _SectionHeader(title: 'Membership'),
              MembershipBanner(
                tier: membership['tier'] ?? 'D',
                status: membership['status'] ?? 'active',
                nextBillingDate: membership['nextBilling'] ?? 'Jul 12, 2026',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MembershipBillingScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  (String, String) _timeLabel(String label) {
    final match = RegExp(r'(\d{1,2}:\d{2}\s?[AP]M)').firstMatch(label);
    if (match == null) return ('8:00', 'AM');
    final full = match.group(1)!.trim();
    final parts = full.split(' ');
    return (parts.first, parts.length > 1 ? parts[1] : '');
  }
}

class _TopBar extends StatelessWidget {
  final VoidCallback onNotifications;

  const _TopBar({required this.onNotifications});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: AppTheme.navy,
                  borderRadius: BorderRadius.circular(7),
                ),
                alignment: Alignment.center,
                child: Text(
                  'T',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'TradeWorks ',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.navy,
                ),
              ),
              Text(
                'Select',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.teal,
                ),
              ),
            ],
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: onNotifications,
                icon: const Icon(Icons.notifications_none_outlined, color: AppTheme.navy, size: 24),
              ),
              Positioned(
                right: 11,
                top: 10,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: AppTheme.orange, shape: BoxShape.circle),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int? count;
  final Widget? trailing;

  const _SectionHeader({required this.title, this.count, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          count == null ? title : '$title ',
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppTheme.navy,
          ),
        ),
        if (count != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: AppTheme.orange,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$count',
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
            ),
          )
        else if (trailing != null)
          trailing!,
      ],
    );
  }
}

class _EmptySurface extends StatelessWidget {
  final IconData icon;
  final String text;

  const _EmptySurface({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF2F7)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 60, color: AppTheme.mute.withOpacity(0.35)),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppTheme.mute,
            ),
          ),
        ],
      ),
    );
  }
}
