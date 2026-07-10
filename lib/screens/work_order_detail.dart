import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'send_quote_sheet.dart';
import '../services/auth_service.dart';
import '../services/contractor_service.dart';
import 'live_chat_screen.dart';

// Brand colors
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
const Color _ink = Color(0xFF1A1A1A);

// Status color map
Color _statusColor(String status) {
  switch (ContractorService.canonicalWorkOrderStatus(status)) {
    case 'accepted':
    case 'quote_accepted':
    case 'en_route':
    case 'arrived':
      return _teal;
    case 'in_progress':
    case 'pending_completion':
      return _navy;
    case 'completed':
      return _green;
    case 'dispatched':
    case 'reschedule_pending':
      return _orange;
    default:
      return _mute;
  }
}

class WorkOrderDetail extends StatefulWidget {
  final Map<String, dynamic>? order;
  final int? workOrderId;

  const WorkOrderDetail({super.key, this.order, this.workOrderId});

  @override
  State<WorkOrderDetail> createState() => _WorkOrderDetailState();
}

class _WorkOrderDetailState extends State<WorkOrderDetail> {
  Map<String, dynamic>? _resolvedOrder;
  bool _loadingOrder = false;
  bool _isUploadingPhoto = false;
  bool _isUploadingInvoice = false;
  bool _isSubmittingAction = false;
  List<String> _beforePhotos = [];
  List<String> _afterPhotos = [];
  Map<String, dynamic>? _invoice;

  @override
  void initState() {
    super.initState();
    _syncResolvedOrder(showLoader: true);
  }

  Future<Map<String, dynamic>?> _fetchLatestOrder() async {
    final id = widget.workOrderId ?? widget.order?['id'];
    if (id == null) return widget.order;
    final list = ContractorService.instance.currentWorkOrders ??
        await ContractorService.instance.fetchWorkOrders();
    for (final order in list) {
      if (order['id'] == id) return order;
    }
    return widget.order;
  }

  void _applyResolvedOrder(Map<String, dynamic> found) {
    _resolvedOrder = found;
    _beforePhotos = List<String>.from(found['photosBefore'] ?? []);
    _afterPhotos = List<String>.from(found['photosAfter'] ?? []);
    final invoiceAmount = found['invoiceAmount'];
    final invoiceUrl = found['invoiceUrl'];
    if (invoiceAmount is num && invoiceAmount > 0) {
      _invoice = {
        'amount': invoiceAmount.toDouble(),
        if (invoiceUrl != null) 'url': invoiceUrl.toString(),
      };
    } else if (invoiceUrl != null && invoiceUrl.toString().trim().isNotEmpty) {
      _invoice = {'amount': 0.0, 'url': invoiceUrl.toString()};
    } else {
      _invoice = null;
    }
  }

  Future<void> _syncResolvedOrder({bool showLoader = false}) async {
    if (showLoader) {
      setState(() => _loadingOrder = true);
    }
    try {
      final found = await _fetchLatestOrder();
      if (!mounted || found == null) return;
      setState(() {
        _applyResolvedOrder(found);
      });
    } catch (e) {
      debugPrint('Error loading work order detail: $e');
      if (widget.order != null && mounted) {
        setState(() {
          _applyResolvedOrder(widget.order!);
        });
      }
    } finally {
      if (showLoader && mounted) setState(() => _loadingOrder = false);
    }
  }

  bool get _canComplete => _beforePhotos.isNotEmpty && _afterPhotos.isNotEmpty;
  bool get _isQuoteOrder =>
      ContractorService.canonicalWorkOrderStatus(_resolvedOrder?['status']) ==
      'dispatched';

  Future<Map<String, dynamic>?> _pickFile({
    required FileType type,
    List<String>? allowedExtensions,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      type: type,
      allowedExtensions: allowedExtensions,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.single;
    final bytes = file.bytes ??
        (file.path != null ? await File(file.path!).readAsBytes() : null);
    if (bytes == null) return null;
    return {
      'bytes': bytes,
      'name': file.name,
      'extension': (file.extension ?? '').toLowerCase(),
    };
  }

  String _mimeForImage(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      default:
        return 'image/jpeg';
    }
  }

  Future<void> _uploadPhoto(String type) async {
    if (_resolvedOrder == null || _isUploadingPhoto) return;
    final picked = await _pickFile(type: FileType.image);
    if (picked == null) return;
    final localToken =
        'local-upload-${DateTime.now().millisecondsSinceEpoch}-$type';

    setState(() => _isUploadingPhoto = true);
    try {
      await ContractorService.instance.performWorkOrderAction(
        workOrderId: (_resolvedOrder!['id'] as num).toInt(),
        action: 'upload_photo',
        extra: {
          'photoType': type,
          'kind': type,
          'fileBase64': base64Encode(picked['bytes'] as List<int>),
          'fileName': picked['name'],
          'mimeType': _mimeForImage((picked['extension'] ?? '').toString()),
        },
      );
      if (!mounted) return;
      setState(() {
        if (type == 'before') {
          _beforePhotos = List<String>.from(_beforePhotos)..add(localToken);
        } else if (type == 'after') {
          _afterPhotos = List<String>.from(_afterPhotos)..add(localToken);
        }
      });
      await _syncResolvedOrder();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${type[0].toUpperCase()}${type.substring(1)} photo uploaded'),
          backgroundColor: _green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  void _showAddInvoice() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final amountCtrl = TextEditingController();
        return StatefulBuilder(
          builder: (context, setSheetState) => Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: _rule,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Add invoice',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                  ),
                ),
                const SizedBox(height: 16),
                Text('Amount',
                    style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _mute)),
                const SizedBox(height: 6),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    prefixText: '\$ ',
                    hintText: '0',
                    filled: true,
                    fillColor: _pageAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(color: Color(0xFFE3E9F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: const BorderSide(color: Color(0xFFE3E9F0)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _isUploadingInvoice
                      ? null
                      : () async {
                          final amount =
                              double.tryParse(amountCtrl.text.trim());
                          if (amount == null || amount <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('Enter a valid invoice amount')),
                            );
                            return;
                          }

                          final picked = await _pickFile(
                            type: FileType.custom,
                            allowedExtensions: const ['pdf'],
                          );
                          if (picked == null || _resolvedOrder == null) return;

                          setState(() => _isUploadingInvoice = true);
                          setSheetState(() {});
                          try {
                            final res = await ContractorService.instance
                                .performWorkOrderAction(
                              workOrderId:
                                  (_resolvedOrder!['id'] as num).toInt(),
                              action: 'upload_invoice',
                              extra: {
                                'amount': amount,
                                'fileBase64':
                                    base64Encode(picked['bytes'] as List<int>),
                                'fileName': picked['name'],
                                'mimeType': 'application/pdf',
                              },
                            );
                            if (!mounted) return;
                            setState(() {
                              _invoice = {
                                'amount': amount,
                                'url': (res['invoiceUrl'] ??
                                        res['invoice_url'] ??
                                        '')
                                    .toString(),
                                'fileName': picked['name'].toString(),
                              };
                            });
                            await _syncResolvedOrder();
                            if (!mounted) return;
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Invoice uploaded'),
                                backgroundColor: _green,
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.toString())));
                          } finally {
                            if (mounted) {
                              setState(() => _isUploadingInvoice = false);
                              setSheetState(() {});
                            }
                          }
                        },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _isUploadingInvoice
                          ? _orange.withOpacity(0.7)
                          : _orange,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _isUploadingInvoice
                        ? const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            ),
                          )
                        : Text(
                            'Pick PDF & upload',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white),
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showCancelDialog() async {
    if (_resolvedOrder == null) return;
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Cancel work order?',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: _navy,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This will cancel the booking for ${_resolvedOrder?['customerName'] ?? 'the customer'}.',
              style: GoogleFonts.inter(fontSize: 14, color: _mute),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Reason (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ContractorService.instance.performWorkOrderAction(
        workOrderId: (_resolvedOrder!['id'] as num).toInt(),
        action: 'cancel_booking',
        extra: {'reason': reasonCtrl.text.trim()},
      );
      await _syncResolvedOrder();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Work order cancelled')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _showRescheduleSheet() async {
    if (_resolvedOrder == null) return;
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay endTime = const TimeOfDay(hour: 11, minute: 0);
    final reasonCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: _rule,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Propose reschedule',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                ),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 90)),
                  );
                  if (picked != null) {
                    setSheetState(() => selectedDate = picked);
                  }
                },
              ),
              Row(
                children: [
                  Expanded(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        startTime.format(ctx),
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                      ),
                      subtitle:
                          Text('Start', style: GoogleFonts.inter(color: _mute)),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: startTime,
                        );
                        if (picked != null) {
                          setSheetState(() => startTime = picked);
                        }
                      },
                    ),
                  ),
                  Expanded(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        endTime.format(ctx),
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                      ),
                      subtitle:
                          Text('End', style: GoogleFonts.inter(color: _mute)),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: endTime,
                        );
                        if (picked != null) {
                          setSheetState(() => endTime = picked);
                        }
                      },
                    ),
                  ),
                ],
              ),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Reason',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () async {
                  final start = DateTime(
                    selectedDate.year,
                    selectedDate.month,
                    selectedDate.day,
                    startTime.hour,
                    startTime.minute,
                  );
                  final end = DateTime(
                    selectedDate.year,
                    selectedDate.month,
                    selectedDate.day,
                    endTime.hour,
                    endTime.minute,
                  );
                  try {
                    await ContractorService.instance.performWorkOrderAction(
                      workOrderId: (_resolvedOrder!['id'] as num).toInt(),
                      action: 'propose_reschedule',
                      extra: {
                        'reason': reasonCtrl.text.trim(),
                        'slotStart': start.toUtc().toIso8601String(),
                        'slotEnd': end.toUtc().toIso8601String(),
                        'proposedStart': start.toUtc().toIso8601String(),
                        'proposedEnd': end.toUtc().toIso8601String(),
                        'proposedDate':
                            '${selectedDate.year.toString().padLeft(4, '0')}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                      },
                    );
                    if (!mounted) return;
                    Navigator.pop(ctx);
                    await _syncResolvedOrder();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Reschedule proposed')),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _navy,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Send proposal',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _respondToReschedule({required bool accept}) async {
    if (_resolvedOrder == null) return;
    try {
      await ContractorService.instance.performWorkOrderAction(
        workOrderId: (_resolvedOrder!['id'] as num).toInt(),
        action: 'respond_reschedule',
        extra: {'decision': accept ? 'accept' : 'decline'},
      );
      await _syncResolvedOrder();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(accept ? 'Reschedule accepted' : 'Reschedule declined'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _markCustomerNoShow() async {
    if (_resolvedOrder == null) return;
    final noteCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Mark customer no-show?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: _navy),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Use this only when the customer did not arrive or could not provide access.',
              style: GoogleFonts.inter(fontSize: 14, color: _mute),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Note (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Back'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Mark no-show'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ContractorService.instance.performWorkOrderAction(
        workOrderId: (_resolvedOrder!['id'] as num).toInt(),
        action: 'mark_customer_no_show',
        extra: {'note': noteCtrl.text.trim()},
      );
      await _syncResolvedOrder();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Customer marked as no-show')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _markComplete() {
    if (!_canComplete || _isSubmittingAction) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Mark complete?',
            style:
                GoogleFonts.poppins(fontWeight: FontWeight.w600, color: _navy)),
        content: Text(
          'This will mark the work order as completed and notify ${_resolvedOrder?['customerName'] ?? 'the customer'}.',
          style: GoogleFonts.inter(fontSize: 14, color: _mute),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _submitMarkComplete();
            },
            child: Text('Mark complete',
                style: TextStyle(color: _orange, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Future<void> _submitMarkComplete() async {
    if (_resolvedOrder == null || _isSubmittingAction) return;
    try {
      setState(() => _isSubmittingAction = true);
      await ContractorService.instance.performWorkOrderAction(
        workOrderId: (_resolvedOrder!['id'] as num).toInt(),
        action: 'mark_complete',
      );
      await _syncResolvedOrder();
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Work order marked complete'),
          backgroundColor: Color(0xFF2F8F46),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) {
        setState(() => _isSubmittingAction = false);
      }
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
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LiveChatScreen(
          email: email,
          userId: userId,
          customerName: (_resolvedOrder?['customerName'] ?? '').toString(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingOrder) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: _teal)),
      );
    }

    final order = _resolvedOrder;
    if (order == null) {
      return Scaffold(
        body: Center(
          child: Text(
            'Order not found',
            style:
                GoogleFonts.poppins(color: _navy, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    final canonicalStatus =
        ContractorService.canonicalWorkOrderStatus(order['status'] ?? 'in_progress');
    final status =
        ContractorService.displayWorkOrderStatus(order['status'] ?? 'in_progress');
    final service = order['service'] ?? 'AC Repair';
    final woNumber = order['number'] ?? 'TW-4818';
    final isUrgent = order['urgent'] == true;
    final customerName = order['customerName'] ?? 'Diane R.';
    final address = order['address'] ?? '4112 Bayshore Blvd, Tampa FL 33611';
    final access = order['access'] ??
        'Gate code 4421 · Park in driveway · Friendly dog in yard';
    final rate = order['rate'] ?? '\$129';
    final rateType = order['rateType'] ?? 'Fixed price';
    final description = order['description'] ??
        'AC isn\'t cooling and there\'s a rattling sound from the outdoor unit. Started yesterday afternoon.';
    final schedule = order['schedule'] ?? 'Today · 8:00 – 10:00 AM';
    final statusColor = _statusColor(status);

    return Scaffold(
      backgroundColor: _pageAlt,
      body: Column(
        children: [
          // ── Stack header ────────────────────────────────────────────
          Container(
            color: Colors.white,
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // Status bar placeholder
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
                            child: const Icon(Icons.chevron_left,
                                color: _navy, size: 22),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Work order',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: _navy,
                            ),
                          ),
                        ),
                        // Overflow menu
                        GestureDetector(
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              backgroundColor: Colors.white,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(20)),
                              ),
                              builder: (ctx) => SafeArea(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 5,
                                      margin: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      decoration: BoxDecoration(
                                        color: _rule,
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                    _OverflowItem(
                                      icon: Icons.cancel_outlined,
                                      label: 'Cancel work order',
                                      color: const Color(0xFFC23B3B),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        _showCancelDialog();
                                      },
                                    ),
                                    _OverflowItem(
                                      icon: Icons.flag_outlined,
                                      label: 'Report an issue',
                                      onTap: () => Navigator.pop(ctx),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            child: Text(
                              '···',
                              style: GoogleFonts.inter(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: _mute,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: _rule),
                ],
              ),
            ),
          ),

          // ── Scrollable body ─────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header card
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    service,
                                    style: GoogleFonts.poppins(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                      color: _navy,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    woNumber,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _mute,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _StatusPill(status: status, color: statusColor),
                          ],
                        ),
                        if (isUrgent) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _tealTint,
                              borderRadius: BorderRadius.circular(7),
                              border:
                                  Border.all(color: const Color(0xFFCDE6F0)),
                            ),
                            child: Text(
                              'Urgent · within 24h',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1F6C8E),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Schedule
                  _SectionLabel('Schedule'),
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          schedule,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Arrival window · Eastern Time',
                          style:
                              GoogleFonts.inter(fontSize: 12.5, color: _mute),
                        ),
                        const SizedBox(height: 11),
                        Row(
                          children: [
                            Expanded(
                              child: _LinkButton(
                                icon: Icons.navigation_outlined,
                                label: 'Get directions',
                                onTap: () {},
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _LinkButton(
                                icon: Icons.calendar_today_outlined,
                                label: 'Reschedule',
                                onTap: _showRescheduleSheet,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Customer & access
                  _SectionLabel('Customer & access'),
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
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
                                    style: GoogleFonts.inter(
                                        fontSize: 12.5, color: _mute),
                                  ),
                                ],
                              ),
                            ),
                            // Tap-to-call
                            GestureDetector(
                              onTap: () {},
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 11, vertical: 7),
                                decoration: BoxDecoration(
                                  color: _teal,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.phone,
                                        size: 13, color: Colors.white),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Call',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _KvRow(label: 'Address', value: address),
                        const SizedBox(height: 6),
                        _KvRow(label: 'Access', value: access),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Scope
                  _SectionLabel('Scope'),
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          service,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        RichText(
                          text: TextSpan(
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _navy,
                            ),
                            children: [
                              TextSpan(text: '$rate '),
                              TextSpan(
                                text: '· $rateType',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _mute,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '"$description"',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: const Color(0xFF3A4754),
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'CUSTOMER PHOTOS',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: _mute,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _PhotoThumb(),
                            const SizedBox(width: 7),
                            _PhotoThumb(),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Photos section
                  _SectionLabel('Photos'),
                  _Card(
                    child: Column(
                      children: [
                        _PhotoGroup(
                          label: 'Before',
                          badge: _beforePhotos.isEmpty
                              ? _PhotoBadge.required
                              : _PhotoBadge.ok,
                          badgeText: _beforePhotos.isEmpty
                              ? 'Required'
                              : '✓ ${_beforePhotos.length} added',
                          photos: _beforePhotos,
                          isRequired: true,
                          onAdd: () => _uploadPhoto('before'),
                        ),
                        const SizedBox(height: 11),
                        _PhotoGroup(
                          label: 'During',
                          badge: _PhotoBadge.optional,
                          badgeText: 'Optional',
                          photos: const [],
                          isRequired: false,
                          onAdd: () => _uploadPhoto('during'),
                        ),
                        const SizedBox(height: 11),
                        _PhotoGroup(
                          label: 'After',
                          badge: _afterPhotos.isEmpty
                              ? _PhotoBadge.required
                              : _PhotoBadge.ok,
                          badgeText: _afterPhotos.isEmpty
                              ? 'Required'
                              : '✓ ${_afterPhotos.length} added',
                          photos: _afterPhotos,
                          isRequired: true,
                          onAdd: () => _uploadPhoto('after'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Invoice section
                  _SectionLabel('Invoice'),
                  _Card(
                    child: _invoice == null
                        ? Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: _orangeTint,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.receipt_long_outlined,
                                    color: _orange, size: 19),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'No invoice yet',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: _navy,
                                      ),
                                    ),
                                    Text(
                                      canonicalStatus == 'completed'
                                          ? 'Completed jobs can attach invoice details here.'
                                          : 'Upload the After completion image',
                                      style: GoogleFonts.inter(
                                          fontSize: 12, color: _mute),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: canonicalStatus == 'completed'
                                    ? _showAddInvoice
                                    : () => _uploadPhoto('after'),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(
                                      color: canonicalStatus == 'completed'
                                          ? _navy
                                          : const Color(0xFFBDCAD9),
                                      width: 1.5,
                                    ),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Text(
                                    canonicalStatus == 'completed'
                                        ? 'Add invoice'
                                        : 'Upload after image',
                                    style: GoogleFonts.inter(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: canonicalStatus == 'completed'
                                          ? _navy
                                          : const Color(0xFF9AA7B4),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE6F3EA),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.check_circle_outline,
                                    color: _green, size: 19),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Invoice added',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: _navy,
                                      ),
                                    ),
                                    Text(
                                      '\$${_invoice!['amount'].toStringAsFixed(0)} · Fixed price',
                                      style: GoogleFonts.inter(
                                          fontSize: 12, color: _mute),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),

                  // Message button
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: _openLiveChat,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _navyTint,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFD0DEEC)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.chat_bubble_outline,
                              color: _navy, size: 16),
                          const SizedBox(width: 7),
                          Text(
                            'Message $customerName',
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: _navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ),

          // ── Sticky action bar ───────────────────────────────────────
          Container(
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  const Divider(height: 1, color: _rule),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 11, 16, 13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Help / Warning messages
                        if (canonicalStatus == 'in_progress' ||
                            canonicalStatus == 'pending_completion')
                          if (!_canComplete)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 9),
                              child: Row(
                                children: [
                                  const Icon(Icons.info_outline,
                                      size: 13, color: _orange),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      _beforePhotos.isEmpty &&
                                              _afterPhotos.isEmpty
                                          ? 'Add Before and After photos before marking the job complete'
                                          : _beforePhotos.isEmpty
                                              ? 'Add a Before photo before marking the job complete'
                                              : 'Add an After photo before marking the job complete',
                                      style: GoogleFonts.inter(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFFB4540F),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                        // Action buttons based on status machine contract (§9.6)
                        _buildStatusActions(context, status, order),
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

  Widget _buildStatusActions(
      BuildContext context, String status, Map<String, dynamic> order) {
    final statusLower = ContractorService.canonicalWorkOrderStatus(status);

    if (statusLower == 'quote requested' || statusLower == 'dispatched') {
      return Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (ctx) => SendQuoteSheet(workOrder: order),
                ).then((_) => _syncResolvedOrder());
              },
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _orange,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Send quote',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (statusLower == 'quote_sent') {
      return Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: _pageAlt,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _rule),
              ),
              child: Text(
                'Awaiting customer decision',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _mute,
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (statusLower == 'reschedule_pending') {
      final proposedBy = (order['reschedule_proposed_by'] ??
              order['rescheduleProposedBy'] ??
              '')
          .toString()
          .toLowerCase();
      if (proposedBy == 'homeowner') {
        return Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _respondToReschedule(accept: false),
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: _pageAlt,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _rule),
                  ),
                  child: Text(
                    'Decline',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: _mute,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () => _respondToReschedule(accept: true),
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: _navy,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Accept new time',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }

      return Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: _pageAlt,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _rule),
              ),
              child: Text(
                'Awaiting customer response',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _mute,
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (statusLower == 'accepted' ||
        statusLower == 'quote_accepted' ||
        statusLower == 'booked') {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: GestureDetector(
              onTap: () async {
                try {
                  await ContractorService.instance.performWorkOrderAction(
                    workOrderId: order['id'],
                    action: 'mark_en_route',
                  );
                  _syncResolvedOrder();
                } catch (e) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _teal,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Mark en route',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: _showRescheduleSheet,
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _navyTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Reschedule',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _navy,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (statusLower == 'en_route') {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: GestureDetector(
              onTap: () async {
                try {
                  await ContractorService.instance.performWorkOrderAction(
                    workOrderId: order['id'],
                    action: 'mark_arrived',
                  );
                  _syncResolvedOrder();
                } catch (e) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _teal,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Mark arrived',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () async {
                _markCustomerNoShow();
              },
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0F0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: const Color(0xFFC23B3B).withOpacity(0.3)),
                ),
                child: Text(
                  'No show',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFC23B3B),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (statusLower == 'arrived') {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: GestureDetector(
              onTap: () async {
                try {
                  await ContractorService.instance.performWorkOrderAction(
                    workOrderId: order['id'],
                    action: 'mark_in_progress',
                  );
                  _syncResolvedOrder();
                } catch (e) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _navy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Start work',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () async {
                _markCustomerNoShow();
              },
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0F0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: const Color(0xFFC23B3B).withOpacity(0.3)),
                ),
                child: Text(
                  'No show',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFC23B3B),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (statusLower == 'in_progress' ||
        statusLower == 'pending_completion' ||
        statusLower == 'wrapping up') {
      return Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _isUploadingPhoto
                  ? null
                  : () =>
                      _uploadPhoto(_beforePhotos.isEmpty ? 'before' : 'after'),
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _navyTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _isUploadingPhoto
                      ? 'Uploading...'
                      : (_beforePhotos.isEmpty
                          ? 'Add before photo'
                          : 'Add after photo'),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _navy,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: GestureDetector(
              onTap: _canComplete && !_isSubmittingAction
                  ? _markComplete
                  : null,
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _canComplete && !_isSubmittingAction
                      ? _navy
                      : const Color(0xFFC8CFD8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _isSubmittingAction ? 'Completing...' : 'Mark complete',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (statusLower == 'completed' && _invoice == null) {
      return Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _showAddInvoice,
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _navy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Add invoice',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Default read-only state for completed or cancelled orders
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: _pageAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _rule),
            ),
            child: Text(
              statusLower == 'completed' ? 'Order completed' : 'Order closed',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: _mute,
              ),
            ),
          ),
        ),
      ],
    );
  }

  bool get isQuoteOrder => _isQuoteOrder;
}

// ── Reusable sub-widgets ────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF2F7)),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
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
      padding: const EdgeInsets.only(bottom: 7, left: 2),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: _mute,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  final Color color;
  const _StatusPill({required this.status, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            status,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _KvRow extends StatelessWidget {
  final String label;
  final String value;
  const _KvRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 74,
          child: Text(
            label,
            style: GoogleFonts.inter(fontSize: 13, color: _mute),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF33414F),
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _LinkButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _LinkButton(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: _navyTint,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: _navy),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD6E0EA), Color(0xFFC2D2E2)],
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      child: const Icon(Icons.camera_alt_outlined,
          size: 18, color: Color(0xFF7C8DA6)),
    );
  }
}

enum _PhotoBadge { required, optional, ok }

class _PhotoGroup extends StatelessWidget {
  final String label;
  final _PhotoBadge badge;
  final String badgeText;
  final List<String> photos;
  final bool isRequired;
  final VoidCallback onAdd;

  const _PhotoGroup({
    required this.label,
    required this.badge,
    required this.badgeText,
    required this.photos,
    required this.isRequired,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    Color badgeColor;
    Color badgeBg;

    switch (badge) {
      case _PhotoBadge.required:
        badgeColor = const Color(0xFFB4540F);
        badgeBg = _orangeTint;
        break;
      case _PhotoBadge.optional:
        badgeColor = _mute;
        badgeBg = _pageAlt;
        break;
      case _PhotoBadge.ok:
        badgeColor = const Color(0xFF1F6E36);
        badgeBg = const Color(0xFFE6F3EA);
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF33414F),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                badgeText,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: badgeColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            ...photos.take(3).map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFCDD9E6), Color(0xFFB9CADB)],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.camera_alt,
                          size: 20, color: Color(0xFF7C8DA6)),
                    ),
                  ),
                ),
            GestureDetector(
              onTap: onAdd,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isRequired && photos.isEmpty
                        ? _orange
                        : const Color(0xFFB9C6D4),
                    width: 1.5,
                    style: BorderStyle.solid,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.add,
                  size: 20,
                  color: isRequired && photos.isEmpty ? _orange : _mute,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OverflowItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _OverflowItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = _navy,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color, size: 20),
      title: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
      onTap: onTap,
    );
  }
}
