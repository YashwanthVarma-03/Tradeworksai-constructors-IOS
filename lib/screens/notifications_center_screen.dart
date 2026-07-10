import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "package:shared_preferences/shared_preferences.dart";
import "../services/contractor_service.dart";

const Color _navy = Color(0xFF1B3C6E);
const Color _teal = Color(0xFF2E86AB);
const Color _orange = Color(0xFFE8751A);
const Color _green = Color(0xFF2F8F46);
const Color _mute = Color(0xFF5B6573);
const Color _navyTint = Color(0xFFEAF1F8);
const Color _tealTint = Color(0xFFE6F2F7);
const Color _orangeTint = Color(0xFFFDF0E3);
const Color _pageAlt = Color(0xFFF4F7FB);
const Color _rule = Color(0xFFD6DEE8);

class NotificationsCenterScreen extends StatefulWidget {
  const NotificationsCenterScreen({super.key});

  @override
  State<NotificationsCenterScreen> createState() => _NotificationsCenterScreenState();
}

class _NotificationsCenterScreenState extends State<NotificationsCenterScreen> {
  bool _isLoading = false;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final feed = await ContractorService.instance.fetchNotificationsFeed();
      if (!mounted) return;
      setState(() => _items = feed);
    } catch (e) {
      debugPrint('Error loading notifications: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _markAllRead() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('contractor_notifications_read_at', DateTime.now().toUtc().toIso8601String());
    if (!mounted) return;
    setState(() {
      for (final item in _items) {
        item['unread'] = false;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Marked all notifications as read')));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _items.isEmpty) {
      return const Scaffold(
        backgroundColor: _pageAlt,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final today = <Map<String, dynamic>>[];
    final earlier = <Map<String, dynamic>>[];
    for (final item in _items) {
      if (_isRecent(item['timeIso']?.toString() ?? '')) {
        today.add(item);
      } else {
        earlier.add(item);
      }
    }

    return Scaffold(
      backgroundColor: _pageAlt,
      body: Column(
        children: [
          Container(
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
                          child: Text(
                            'Notifications',
                            style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: _navy),
                          ),
                        ),
                        GestureDetector(
                          onTap: _markAllRead,
                          child: Text(
                            'Mark all read',
                            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: _teal),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: _rule),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _GroupLabel('Today'),
                    _NList(items: today.isEmpty ? _emptyItems() : today),
                    const SizedBox(height: 14),
                    _GroupLabel('Earlier'),
                    _NList(items: earlier.isEmpty ? _emptyItems(secondary: true) : earlier),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _emptyItems({bool secondary = false}) => [
        {
          'type': secondary ? 'billing' : 'order',
          'title': secondary ? 'Nothing older to show' : 'No recent activity',
          'sub': secondary ? 'Older alerts will appear here.' : 'New work orders and messages will appear here.',
          'time': secondary ? 'Earlier' : 'Today',
          'unread': false,
        },
      ];

  bool _isRecent(String iso) {
    if (iso.trim().isEmpty) return true;
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateTime.now().difference(dt).inHours < 24;
    } catch (_) {
      return true;
    }
  }
}

class _GroupLabel extends StatelessWidget {
  final String text;
  const _GroupLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 2, left: 4),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: _mute, letterSpacing: 0.7),
      ),
    );
  }
}

class _NList extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const _NList({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF2F7)),
        boxShadow: [
          BoxShadow(color: _navy.withOpacity(0.07), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Color(0xFFEEF2F7)),
            _NItem(item: items[i]),
          ],
        ],
      ),
    );
  }
}

class _NItem extends StatelessWidget {
  final Map<String, dynamic> item;
  const _NItem({required this.item});

  (Color bg, Color stroke, IconData icon) get _iconConfig {
    switch (item['type']) {
      case 'order':
        return (_tealTint, _teal, Icons.receipt_long_outlined);
      case 'message':
        return (_tealTint, _teal, Icons.chat_bubble_outline);
      case 'schedule':
        return (_navyTint, _navy, Icons.calendar_today_outlined);
      case 'credential':
        return (_orangeTint, _orange, Icons.warning_amber_outlined);
      case 'complete':
        return (const Color(0xFFE6F3EA), _green, Icons.check_circle_outline);
      case 'billing':
        return (_navyTint, _navy, Icons.credit_card_outlined);
      case 'quote':
        return (_orangeTint, _orange, Icons.request_quote_outlined);
      default:
        return (_navyTint, _navy, Icons.notifications_outlined);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unread = item['unread'] == true;
    final (bg, stroke, icon) = _iconConfig;

    return Container(
      color: unread ? const Color(0xFFF6FAFD) : Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 18, color: stroke),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (item['title'] ?? '').toString(),
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1A1A1A),
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text((item['sub'] ?? '').toString(), style: GoogleFonts.inter(fontSize: 12, color: _mute, height: 1.4)),
                  const SizedBox(height: 4),
                  Text((item['time'] ?? '').toString(), style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF9AA7B4))),
                ],
              ),
            ),
            if (unread)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: _teal, shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
