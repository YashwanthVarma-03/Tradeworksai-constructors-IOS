import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../services/contractor_service.dart';
import '../widgets/custom_widgets.dart';
import 'live_chat_screen.dart';

class InboxTab extends StatefulWidget {
  const InboxTab({super.key});

  @override
  State<InboxTab> createState() => _InboxTabState();
}

class _InboxTabState extends State<InboxTab> {
  int _selectedSegment = 0;
  bool _isLoading = false;
  List<Map<String, dynamic>> _threads = [];

  final List<Map<String, dynamic>> _activities = [
    {
      'title': 'New Booking Confirmed',
      'detail': 'Carlos M. booked "Ceiling Fan Install" for today at 2:00 PM.',
      'time': '1 hour ago',
      'icon': Icons.check_circle_outline,
      'color': AppTheme.success,
    },
    {
      'title': 'Reschedule Proposed',
      'detail': 'Westshore Property Group proposed a new time for TW-4790.',
      'time': '3 hours ago',
      'icon': Icons.schedule_outlined,
      'color': AppTheme.orange,
    },
    {
      'title': 'Quote Request Received',
      'detail': 'Diane R. requested a quote for TW-4821.',
      'time': 'Yesterday',
      'icon': Icons.description_outlined,
      'color': AppTheme.teal,
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchThreads();
    ContractorService.instance.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    ContractorService.instance.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) {
      final list = ContractorService.instance.currentThreads;
      if (list == null) return;
      setState(() {
        _threads = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchThreads() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final list = await ContractorService.instance.fetchThreads();
      if (!mounted) return;
      setState(() => _threads = list);
    } catch (e) {
      debugPrint('Error loading inbox threads: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openLiveChat() async {
    final email = AuthService.instance.userEmail?.trim() ?? '';
    final userId = AuthService.instance.userId?.trim() ?? '';
    if (email.isEmpty || userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Log in again to open messages.')),
      );
      return;
    }
    try {
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LiveChatScreen(
            email: email,
            userId: userId,
          ),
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
    final unreadCount = _threads.where((t) => t['unread'] == true).length;
    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        onRefresh: _fetchThreads,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Inbox',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: SegmentedControl(
                  items: const ['Messages', 'Activity'],
                  counts: [unreadCount, 0],
                  selectedIndex: _selectedSegment,
                  onSelected: (index) => setState(() => _selectedSegment = index),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: _selectedSegment == 0 ? _buildMessagesList() : _buildActivityList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessagesList() {
    if (_threads.isEmpty) {
      return const _EmptyInbox(
        icon: Icons.forum_outlined,
        text: 'No customer threads yet.',
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _openLiveChat,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFEEF2F7)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppTheme.navyTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.open_in_browser, color: AppTheme.navy),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Open live chat',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.navy,
                            ),
                          ),
                          Text(
                            'Open the same homeowner chat experience inside the app.',
                            style: GoogleFonts.inter(fontSize: 12, color: AppTheme.mute),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppTheme.mute),
                  ],
                ),
              ),
            ),
          ),
        ),
        for (final thread in _threads)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ThreadRow(
              thread: thread,
              onTap: _openLiveChat,
            ),
          ),
      ],
    );
  }

  Widget _buildActivityList() {
    return Column(
      children: [
        for (final act in _activities)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              margin: EdgeInsets.zero,
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: Color(0xFFEEF2F7)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(act['icon'], color: act['color'], size: 24),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  act['title'] ?? '',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1A1A1A),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                act['time'] ?? '',
                                style: GoogleFonts.inter(fontSize: 11, color: AppTheme.mute),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            act['detail'] ?? '',
                            style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF48535f)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ThreadRow extends StatelessWidget {
  final Map<String, dynamic> thread;
  final VoidCallback onTap;

  const _ThreadRow({required this.thread, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final unread = thread['unread'] == true;
    final customer = (thread['customerName'] ?? 'Customer').toString();
    final service = (thread['serviceName'] ?? 'Service').toString();
    final lastMessage = (thread['lastMessage'] ?? '').toString();
    final lastMessageTime = (thread['lastMessageTime'] ?? '').toString();
    final status = (thread['status'] ?? '').toString();
    final workOrderId = thread['workOrderId']?.toString() ?? '';
    final initials = customer.trim().isNotEmpty ? customer.trim()[0] : 'C';
    final isPm = customer.toLowerCase().contains('group') || customer.toLowerCase().contains('property');

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEEF2F7), width: unread ? 1.5 : 1),
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: isPm ? AppTheme.tealTint : AppTheme.navyTint,
                    child: Text(
                      initials.toUpperCase(),
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isPm ? const Color(0xFF1F6C8E) : AppTheme.navy,
                      ),
                    ),
                  ),
                  if (unread)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(color: AppTheme.teal, shape: BoxShape.circle),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            customer,
                            style: GoogleFonts.poppins(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.navy,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          lastMessageTime,
                          style: GoogleFonts.inter(fontSize: 11, color: AppTheme.mute),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      service,
                      style: GoogleFonts.inter(
                        color: AppTheme.teal,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            lastMessage,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: unread ? AppTheme.ink : AppTheme.mute,
                              fontWeight: unread ? FontWeight.w600 : FontWeight.normal,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (unread) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.teal,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '1',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (workOrderId.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            service,
                            style: GoogleFonts.inter(fontSize: 11.5, color: AppTheme.mute),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'TW-$workOrderId',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              color: AppTheme.mute,
                            ).copyWith(fontFamily: 'monospace'),
                          ),
                          const SizedBox(width: 8),
                          StatusPill(status: status),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyInbox extends StatelessWidget {
  final IconData icon;
  final String text;

  const _EmptyInbox({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 24),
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
