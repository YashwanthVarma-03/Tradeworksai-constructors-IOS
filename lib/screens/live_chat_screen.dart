import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/external_navigation_service.dart';

const Color _navy = Color(0xFF1B3C6E);
const Color _pageAlt = Color(0xFFF4F7FB);
const Color _mute = Color(0xFF5B6573);

class LiveChatScreen extends StatefulWidget {
  final String email;
  final String userId;
  final String? customerName;

  const LiveChatScreen({
    super.key,
    required this.email,
    required this.userId,
    this.customerName,
  });

  @override
  State<LiveChatScreen> createState() => _LiveChatScreenState();
}

class _LiveChatScreenState extends State<LiveChatScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = true;
              _progress = 0;
            });
          },
          onProgress: (progress) {
            if (!mounted) return;
            setState(() => _progress = progress / 100);
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = false;
              _progress = 1;
            });
          },
        ),
      )
      ..loadRequest(
        ExternalNavigationService.buildWebsiteUri(
          '/chat/',
          {
            'email': widget.email,
            'userId': widget.userId,
          },
        ),
      );
  }

  Future<void> _handleBack() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
      return;
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.customerName?.trim().isNotEmpty == true
        ? widget.customerName!.trim()
        : 'Messages';
    return PopScope(
      canPop: false,
      onPopInvoked: (_) => _handleBack(),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.white,
          leading: IconButton(
            onPressed: _handleBack,
            icon: const Icon(Icons.arrow_back, color: _navy),
          ),
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _navy,
                ),
              ),
              Text(
                'In-app chat',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  color: _mute,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () => _controller.reload(),
              icon: const Icon(Icons.refresh, color: _navy),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 150),
              opacity: _isLoading ? 1 : 0,
              child: LinearProgressIndicator(
                value: _progress <= 0 || _progress >= 1 ? null : _progress,
                minHeight: 2,
                color: _navy,
                backgroundColor: _pageAlt,
              ),
            ),
          ),
        ),
        body: WebViewWidget(controller: _controller),
      ),
    );
  }
}
