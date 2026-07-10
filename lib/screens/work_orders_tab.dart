import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme.dart';
import '../services/contractor_service.dart';
import '../widgets/custom_widgets.dart';
import 'work_order_detail.dart';

class WorkOrdersTab extends StatefulWidget {
  const WorkOrdersTab({super.key});

  @override
  State<WorkOrdersTab> createState() => _WorkOrdersTabState();
}

class _WorkOrdersTabState extends State<WorkOrdersTab> {
  bool _isLoading = false;
  int _selectedSegment = 1;
  List<Map<String, dynamic>> _workOrders = [];
  Map<String, int> _counts = const {'pending': 0, 'upcoming': 0, 'previous': 0};

  @override
  void initState() {
    super.initState();
    _fetchWorkOrders();
    ContractorService.instance.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    ContractorService.instance.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) {
      final workOrders = ContractorService.instance.currentWorkOrders;
      final counts = ContractorService.instance.currentWorkOrderCounts;
      if (workOrders == null || counts == null) return;
      setState(() {
        _workOrders = workOrders;
        _counts = counts;
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchWorkOrders() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ContractorService.instance.fetchWorkOrders(),
        ContractorService.instance.fetchWorkOrderCounts(),
      ]);
      if (!mounted) return;
      setState(() {
        _workOrders = results[0] as List<Map<String, dynamic>>;
        _counts = results[1] as Map<String, int>;
      });
    } catch (e) {
      debugPrint('Error loading work orders: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending =
        _workOrders.where(ContractorService.isPendingWorkOrder).toList();
    final upcoming =
        _workOrders.where(ContractorService.isUpcomingWorkOrder).toList();
    final previous =
        _workOrders.where(ContractorService.isPreviousWorkOrder).toList();

    List<Map<String, dynamic>> current;
    if (_selectedSegment == 0) {
      current = pending;
    } else if (_selectedSegment == 2) {
      current = previous;
    } else {
      current = upcoming;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        onRefresh: _fetchWorkOrders,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Work Orders',
                        style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navy,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: Colors.white,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                          ),
                          builder: (_) => SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Filters',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _FilterRow(title: 'Urgent first'),
                                  _FilterRow(title: 'Property managers only'),
                                  _FilterRow(title: 'Quote requests'),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.filter_list_outlined, color: AppTheme.navy),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: SegmentedControl(
                  items: const ['Pending', 'Upcoming', 'Previous'],
                  counts: [_counts['pending'] ?? pending.length, _counts['upcoming'] ?? upcoming.length, _counts['previous'] ?? previous.length],
                  selectedIndex: _selectedSegment,
                  onSelected: (index) => setState(() => _selectedSegment = index),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: current.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: _EmptyState(
                        icon: _selectedSegment == 0
                            ? Icons.hourglass_empty
                            : _selectedSegment == 1
                                ? Icons.calendar_today_outlined
                                : Icons.assignment_turned_in_outlined,
                        text: _selectedSegment == 0
                            ? 'No pending quotes or reschedule requests.'
                            : _selectedSegment == 1
                                ? 'No upcoming jobs scheduled.'
                                : 'No closed work orders yet.',
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_selectedSegment != 2)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                _selectedSegment == 0 ? 'Pending' : 'Upcoming',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.mute,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ),
                          ...current.map((order) {
                            final isQuote = ContractorService.canonicalWorkOrderStatus(
                                    order['status']) ==
                                'dispatched';
                            final isPending =
                                ContractorService.isPendingWorkOrder(order);
                            final actionLabel = isQuote ? 'Send a quote' : 'Review';
                            final callout = isQuote
                                ? 'Customer is waiting on your quote'
                                : isPending
                                    ? 'New time proposed'
                                    : 'Open work order';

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
                                        callout,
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
                                        minimumSize: const Size(60, 32),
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
                                        actionLabel,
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
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  final String title;

  const _FilterRow({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.check_box_outline_blank, size: 18, color: AppTheme.mute),
          const SizedBox(width: 10),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: AppTheme.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;

  const _EmptyState({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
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
            style: GoogleFonts.inter(fontSize: 14, color: AppTheme.mute),
          ),
        ],
      ),
    );
  }
}
