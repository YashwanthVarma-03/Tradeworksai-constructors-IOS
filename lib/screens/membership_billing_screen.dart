import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "../services/contractor_service.dart";

const Color _navy = Color(0xFF1B3C6E);
const Color _orange = Color(0xFFE8751A);
const Color _mute = Color(0xFF5B6573);
const Color _navyTint = Color(0xFFEAF1F8);
const Color _orangeTint = Color(0xFFFDF0E3);
const Color _pageAlt = Color(0xFFF4F7FB);
const Color _rule = Color(0xFFD6DEE8);

const _paymentMethods = [
  ('cash', 'Cash'),
  ('check', 'Check'),
  ('credit_card', 'Credit card'),
  ('ach', 'ACH transfer'),
  ('zelle', 'Zelle'),
  ('venmo', 'Venmo'),
  ('paypal', 'PayPal'),
  ('apple_pay', 'Apple Pay'),
  ('google_pay', 'Google Pay'),
];

class MembershipBillingScreen extends StatefulWidget {
  const MembershipBillingScreen({super.key});

  @override
  State<MembershipBillingScreen> createState() => _MembershipBillingScreenState();
}

class _MembershipBillingScreenState extends State<MembershipBillingScreen> {
  bool _isLoading = false;
  bool _isSaving = false;
  Map<String, dynamic> _profile = {};
  final Set<String> _selectedMethods = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final res = await ContractorService.instance.fetchProfile();
      final profile = Map<String, dynamic>.from(res['profile'] ?? const {});
      final methods = List<String>.from(profile['payment_methods'] ?? profile['paymentMethods'] ?? const []);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _selectedMethods
          ..clear()
          ..addAll(methods);
      });
    } catch (e) {
      debugPrint('Error loading membership billing: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _savePaymentMethods() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await ContractorService.instance.updateProfile(
        section: 'payment_methods',
        payload: {'payment_methods': _selectedMethods.toList()},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment methods saved'))
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _profile.isEmpty) {
      return const Scaffold(
        backgroundColor: _pageAlt,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final membership = _profile['membership'] is Map
        ? Map<String, dynamic>.from(_profile['membership'])
        : <String, dynamic>{'tier': 'D', 'status': 'active', 'nextBilling': 'Jul 12, 2026'};
    final tier = (membership['tier'] ?? 'D').toString();
    final status = (membership['status'] ?? 'active').toString();
    final nextBilling = (membership['nextBilling'] ?? membership['next_billing'] ?? 'Jul 12, 2026').toString();
    final isPastDue = status.toLowerCase() == 'past_due';
    final methodSummary = _selectedMethods.isEmpty ? 'No payment method selected' : _selectedMethods.map((m) => m.replaceAll('_', ' ')).join(', ');

    return Scaffold(
      backgroundColor: _pageAlt,
      body: Column(
        children: [
          _StackHeader(title: 'Membership & billing'),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionLabel('Your plan'),
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF1B3C6E), Color(0xFF244E88)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1B3C6E).withOpacity(0.22),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(17),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  tier,
                                  style: GoogleFonts.poppins(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'Tier $tier',
                                          style: GoogleFonts.poppins(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: isPastDue ? const Color(0x35F2A06B) : const Color(0x38C3E8A0),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            status.toUpperCase(),
                                            style: GoogleFonts.inter(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: isPastDue ? const Color(0xFFFFD9C3) : const Color(0xFFBFF0CD),
                                              letterSpacing: 0.3,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      'Renews $nextBilling',
                                      style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFFC5D6EC)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 13),
                          Container(height: 1, color: Colors.white.withOpacity(0.14)),
                          const SizedBox(height: 13),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _PlanMeta(label: 'Coverage', value: (_profile['serviceCities'] is List ? (_profile['serviceCities'] as List).length : 0).toString()),
                              _PlanMeta(label: 'Next charge', value: nextBilling.split(',').first),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 11),
                    GestureDetector(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Billing portal is managed on the web dashboard.')),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: _navy, width: 1.5),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.open_in_new, size: 15, color: _navy),
                            const SizedBox(width: 8),
                            Text(
                              'Manage plan & payment',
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
                    const SizedBox(height: 7),
                    Center(
                      child: Text(
                        'Opens TradeWorks secure billing on the web',
                        style: GoogleFonts.inter(fontSize: 11, color: _mute),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SectionLabel('Accepted payment methods'),
                    _TWCard(
                      child: Column(
                        children: [
                          for (int i = 0; i < _paymentMethods.length; i++) ...[
                            if (i > 0) const Divider(height: 1, color: Color(0xFFEEF2F7)),
                            _MethodRow(
                              label: _paymentMethods[i].$2,
                              value: _selectedMethods.contains(_paymentMethods[i].$1),
                              onChanged: (v) {
                                setState(() {
                                  if (v) {
                                    _selectedMethods.add(_paymentMethods[i].$1);
                                  } else {
                                    _selectedMethods.remove(_paymentMethods[i].$1);
                                  }
                                });
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _orangeTint,
                        borderRadius: BorderRadius.circular(10),
                        border: const Border(left: BorderSide(color: _orange, width: 3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Membership is your only cost',
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFB4540F),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'You keep 100% of every invoice and bill customers directly. TradeWorks never takes a percentage and never processes your earnings.',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              color: const Color(0xFF5A4A38),
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFEEF2F7)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selected methods',
                            style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: _navy),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            methodSummary,
                            style: GoogleFonts.inter(fontSize: 11.5, color: _mute, height: 1.4),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: _isSaving ? null : _savePaymentMethods,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: _isSaving ? _navy.withOpacity(0.6) : _navy,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: _isSaving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : Text(
                                        'Save payment methods',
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
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _MethodRow({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 15),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1A1A1A),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => onChanged(!value),
            child: Container(
              width: 44,
              height: 26,
              decoration: BoxDecoration(
                color: value ? _navy : const Color(0xFFCBD4DE),
                borderRadius: BorderRadius.circular(999),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.all(3),
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanMeta extends StatelessWidget {
  final String label;
  final String value;
  const _PlanMeta({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFFC5D6EC))),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white),
        ),
      ],
    );
  }
}

class _StackHeader extends StatelessWidget {
  final String title;
  const _StackHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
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
                    child: Text(title, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: _navy)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: _rule),
          ],
        ),
      ),
    );
  }
}

class _TWCard extends StatelessWidget {
  final Widget child;
  const _TWCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF2F7)),
        boxShadow: [BoxShadow(color: _navy.withOpacity(0.07), blurRadius: 8, offset: const Offset(0, 2))],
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
      padding: const EdgeInsets.only(bottom: 8, top: 4, left: 2),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: _mute, letterSpacing: 0.7),
      ),
    );
  }
}
