import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/contractor_service.dart';
import '../widgets/custom_widgets.dart';
import 'work_order_detail.dart';

const Color _navy = Color(0xFF1B3C6E);
const Color _teal = Color(0xFF2E86AB);
const Color _mute = Color(0xFF5B6573);
const Color _pageAlt = Color(0xFFF4F7FB);
const Color _rule = Color(0xFFD6DEE8);

class ChatThread extends StatefulWidget {
  final String threadId;

  const ChatThread({super.key, required this.threadId});

  @override
  State<ChatThread> createState() => _ChatThreadState();
}

class _ChatThreadState extends State<ChatThread> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isLoading = false;
  Map<String, dynamic>? _thread;

  @override
  void initState() {
    super.initState();
    _loadThread();
    ContractorService.instance.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    ContractorService.instance.removeListener(_onDataChanged);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) {
      _loadThread();
    }
  }

  Future<void> _loadThread() async {
    setState(() => _isLoading = true);
    try {
      final threads = await ContractorService.instance.fetchThreads();
      final thread = threads.firstWhere((item) => item['id'] == widget.threadId);
      if (!mounted) return;
      setState(() => _thread = thread);
      _scrollToBottom();
    } catch (e) {
      debugPrint('Error loading thread ${widget.threadId}: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    await ContractorService.instance.sendMessage(widget.threadId, text);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    if (_thread == null && _isLoading) {
      return const Scaffold(
        backgroundColor: _pageAlt,
        body: Center(child: CircularProgressIndicator(color: _teal)),
      );
    }

    final thread = _thread;
    if (thread == null) {
      return Scaffold(
        backgroundColor: _pageAlt,
        body: Center(
          child: Text(
            'Conversation not found',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: _navy,
            ),
          ),
        ),
      );
    }

    final customerName = (thread['customerName'] ?? 'Customer').toString();
    final serviceName = (thread['serviceName'] ?? 'Work Order').toString();
    final workOrderId = thread['workOrderId'];
    final status = (thread['status'] ?? 'accepted').toString();
    final messages = List<Map<String, dynamic>>.from(thread['messages'] ?? []);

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
                          Text(
                            'Homeowner',
                            style: GoogleFonts.inter(fontSize: 11.5, color: _mute),
                          ),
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
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WorkOrderDetail(workOrderId: workOrderId),
                ),
              );
            },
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
                        Text(
                          serviceName,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusPill(status: status),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right, color: Color(0xFF9DB8D8), size: 18),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index];
                final sender = (message['sender'] ?? '').toString();
                final text = (message['text'] ?? '').toString();
                final time = (message['time'] ?? '').toString();

                if (sender == 'system') {
                  return _SystemLine(text: '$text${time.isNotEmpty ? " · $time" : ""}');
                }

                return _MessageBubble(
                  text: text,
                  time: time,
                  isOwn: sender == 'pro',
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
                              controller: _messageController,
                              decoration: InputDecoration(
                                hintText: 'Message $customerName...',
                                hintStyle: GoogleFonts.inter(fontSize: 13, color: _mute),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 9,
                                ),
                                border: InputBorder.none,
                              ),
                              onSubmitted: (_) => _handleSendMessage(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        GestureDetector(
                          onTap: _handleSendMessage,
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
                  style: GoogleFonts.inter(fontSize: 10.5, color: _mute),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
