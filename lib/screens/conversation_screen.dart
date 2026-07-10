import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "../services/contractor_service.dart";

const Color _navy = Color(0xFF1B3C6E);
const Color _teal = Color(0xFF2E86AB);
const Color _mute = Color(0xFF5B6573);
const Color _rule = Color(0xFFD6DEE8);
const Color _pageAlt = Color(0xFFF4F7FB);

class ConversationScreen extends StatefulWidget {
  final Map<String, dynamic> workOrder;

  const ConversationScreen({super.key, required this.workOrder});

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final TextEditingController _messageCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  bool _isLoading = false;
  String? _threadId;
  Map<String, dynamic>? _thread;
  List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    _loadThread();
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadThread() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final threads = await ContractorService.instance.fetchThreads();
      final workOrderId = widget.workOrder['id'];
      final found = threads.firstWhere(
        (t) => t['workOrderId'] == workOrderId,
        orElse: () => <String, dynamic>{
          'id': 'thread-$workOrderId',
          'workOrderId': workOrderId,
          'customerName': widget.workOrder['customerName'] ?? 'Customer',
          'serviceName': widget.workOrder['service'] ?? 'Work order',
          'status': widget.workOrder['status'] ?? 'accepted',
          'messages': [
            {'sender': 'system', 'text': 'Booked', 'time': widget.workOrder['scheduledDateLabel'] ?? 'Recently'},
          ],
          'lastMessage': widget.workOrder['description'] ?? 'Open conversation',
          'lastMessageTime': widget.workOrder['scheduledDateLabel'] ?? 'Recently',
        },
      );
      final messages = List<Map<String, dynamic>>.from(found['messages'] ?? const []);
      if (!mounted) return;
      setState(() {
        _thread = found;
        _threadId = found['id']?.toString();
        _messages = messages;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    } catch (e) {
      debugPrint('Error loading conversation: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _scrollToBottom() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageCtrl.text.trim();
    if (text.isEmpty || _threadId == null) return;
    _messageCtrl.clear();
    await ContractorService.instance.sendMessage(_threadId!, text);
    await _loadThread();
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.workOrder;
    final customerName = (_thread?['customerName'] ?? order['customerName'] ?? 'Customer').toString();
    final service = (_thread?['serviceName'] ?? order['service'] ?? 'Work order').toString();
    final woNumber = (order['number'] ?? order['wo_number'] ?? 'TW-0000').toString();
    final status = (_thread?['status'] ?? order['status'] ?? 'In progress').toString();

    return Scaffold(
      backgroundColor: _pageAlt,
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          Container(
            color: Colors.white,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: _pageAlt,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(Icons.chevron_left, color: _navy, size: 22),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customerName,
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: _navy,
                            ),
                          ),
                          Text('Homeowner', style: GoogleFonts.inter(fontSize: 11.5, color: _mute)),
                        ],
                      ),
                    ),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F2F7),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(Icons.phone, size: 16, color: _teal),
                    ),
                  ],
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              color: _navy,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'WORK ORDER',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF9DB8D8),
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                service,
                                style: GoogleFonts.poppins(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              woNumber,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: const Color(0xFF9DB8D8),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Color(0xFF7FB2D6),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          status,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFDBE7F5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    '?',
                    style: TextStyle(
                      color: Color(0xFF9DB8D8),
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading && _messages.isEmpty)
            const Expanded(
              child: Center(child: CircularProgressIndicator(color: _teal)),
            )
          else
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  if (msg['sender']?.toString() == 'system') {
                    return _SystemLine(text: (msg['text'] ?? '').toString());
                  }
                  final isOwn = msg['sender']?.toString() == 'pro';
                  return _MessageBubble(
                    text: (msg['text'] ?? '').toString(),
                    time: (msg['time'] ?? '').toString(),
                    isOwn: isOwn,
                  );
                },
              ),
            ),
          Container(
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  const Divider(height: 1, color: _rule),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: _pageAlt,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt_outlined, size: 18, color: _mute),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: _pageAlt,
                              border: Border.all(color: const Color(0xFFE3E9F0)),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: TextField(
                              controller: _messageCtrl,
                              decoration: InputDecoration(
                                hintText: 'Message $customerName...',
                                hintStyle: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: _mute,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 9,
                                ),
                                border: InputBorder.none,
                              ),
                              onSubmitted: (_) => _sendMessage(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        GestureDetector(
                          onTap: _sendMessage,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: const BoxDecoration(
                              color: _navy,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.send, size: 18, color: Colors.white),
                          ),
                        ),
                      ],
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

class _SystemLine extends StatelessWidget {
  final String text;
  const _SystemLine({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFE7EDF3),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: _mute,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final String text;
  final String time;
  final bool isOwn;

  const _MessageBubble({
    required this.text,
    required this.time,
    required this.isOwn,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        mainAxisAlignment: isOwn ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78,
            ),
            child: Column(
              crossAxisAlignment: isOwn ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                  decoration: BoxDecoration(
                    color: isOwn ? _navy : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(15),
                      topRight: const Radius.circular(15),
                      bottomLeft: isOwn ? const Radius.circular(15) : const Radius.circular(5),
                      bottomRight: isOwn ? const Radius.circular(5) : const Radius.circular(15),
                    ),
                    border: isOwn ? null : Border.all(color: const Color(0xFFE7EDF3)),
                  ),
                  child: Text(
                    text,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      color: isOwn ? Colors.white : const Color(0xFF2A3744),
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  time,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    color: _mute,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
