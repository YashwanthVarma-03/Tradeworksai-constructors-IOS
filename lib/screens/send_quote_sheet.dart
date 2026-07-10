import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "../services/contractor_service.dart";

const Color _navy = Color(0xFF1B3C6E);
const Color _orange = Color(0xFFE8751A);
const Color _mute = Color(0xFF5B6573);
const Color _rule = Color(0xFFD6DEE8);
const Color _navyTint = Color(0xFFEAF1F8);
const Color _pageAlt = Color(0xFFF4F7FB);

class SendQuoteSheet extends StatefulWidget {
  final Map<String, dynamic> workOrder;

  const SendQuoteSheet({super.key, required this.workOrder});

  @override
  State<SendQuoteSheet> createState() => _SendQuoteSheetState();
}

class _SendQuoteSheetState extends State<SendQuoteSheet> {
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  DateTime? _validUntil;
  bool _isSending = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _validUntil = picked);
    }
  }

  String get _formattedDate {
    if (_validUntil == null) return 'Pick a date';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${months[_validUntil!.month - 1]} ${_validUntil!.day}, ${_validUntil!.year}';
  }

  Future<void> _sendQuote() async {
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid quote amount')),
      );
      return;
    }
    setState(() => _isSending = true);
    try {
      final workOrderId = widget.workOrder['id'];
      if (workOrderId == null) {
        throw Exception('Missing work order id');
      }
      await ContractorService.instance.performWorkOrderAction(
        workOrderId: workOrderId is int
            ? workOrderId
            : int.parse(workOrderId.toString()),
        action: 'send_quote',
        extra: {
          'amount': amount,
          'quoteAmount': amount,
          'note': _noteCtrl.text.trim(),
          'quoteScope': _noteCtrl.text.trim(),
          'validUntil': _validUntil?.toIso8601String(),
          'quoteExpiresAt': _validUntil?.toIso8601String(),
        },
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Quote sent - work order moved to Quote Sent'),
          backgroundColor: Color(0xFF2F8F46),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.workOrder;
    final service =
        (order['service'] ?? order['serviceName'] ?? 'AC Installation')
            .toString();
    final customerName = (order['customerName'] ?? 'Customer').toString();
    final woNumber = (order['number'] ?? 'TW-4902').toString();

    return SizedBox.expand(
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: const BoxDecoration(color: Color(0x8013294A)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '?  Work order',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withOpacity(0.5),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      height: 10,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 10,
                      width: MediaQuery.of(context).size.width * 0.6,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 8,
              bottom: MediaQuery.of(context).viewInsets.bottom + 12,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: _rule,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Text(
                      'Send a quote',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: _navy,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: _pageAlt,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.close,
                            size: 15, color: Color(0xFF5B6573)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _navyTint,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(Icons.receipt_long_outlined,
                            size: 17, color: _navy),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$service ? Quote request',
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: _navy,
                              ),
                            ),
                            Text(
                              '$customerName ? Homeowner ? $woNumber',
                              style: GoogleFonts.inter(
                                  fontSize: 11.5, color: _mute),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text('Quote amount', style: _labelStyle),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: _pageAlt,
                    border: Border.all(color: _navy, width: 1.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '\$',
                        style: GoogleFonts.poppins(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: _navy,
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _amountCtrl,
                          keyboardType: TextInputType.number,
                          style: GoogleFonts.poppins(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: _navy,
                          ),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: '0',
                            hintStyle: GoogleFonts.poppins(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF9AA7B4),
                            ),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 13),
                _OptionalLabel(label: 'Note'),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _pageAlt,
                    border: Border.all(color: const Color(0xFFE3E9F0)),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: TextField(
                    controller: _noteCtrl,
                    maxLines: 3,
                    maxLength: 1000,
                    style: GoogleFonts.inter(
                        fontSize: 13, color: const Color(0xFF33414F)),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: "Describe what's included in the quote...",
                      hintStyle: GoogleFonts.inter(fontSize: 13, color: _mute),
                      contentPadding: EdgeInsets.zero,
                      counterStyle:
                          GoogleFonts.inter(fontSize: 10, color: _mute),
                    ),
                  ),
                ),
                const SizedBox(height: 13),
                _OptionalLabel(label: 'Valid until'),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 13, vertical: 12),
                    decoration: BoxDecoration(
                      color: _pageAlt,
                      border: Border.all(color: const Color(0xFFE3E9F0)),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Row(
                      children: [
                        Text(
                          _formattedDate,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _validUntil != null ? _navy : _mute,
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.calendar_today_outlined,
                            size: 17, color: Color(0xFF9AA7B4)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _isSending
                    ? Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: _orange.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          ),
                        ),
                      )
                    : GestureDetector(
                        onTap: _sendQuote,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _orange,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Send quote',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle get _labelStyle => GoogleFonts.inter(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: const Color(0xFF5B6573),
    );

class _OptionalLabel extends StatelessWidget {
  final String label;
  const _OptionalLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: _labelStyle,
        children: [
          TextSpan(text: label),
          TextSpan(
            text: ' ? optional',
            style: _labelStyle.copyWith(
              fontWeight: FontWeight.w400,
              color: const Color(0xFF9AA7B4),
            ),
          ),
        ],
      ),
    );
  }
}
