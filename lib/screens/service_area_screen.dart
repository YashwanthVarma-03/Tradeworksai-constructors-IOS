import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/contractor_service.dart';

const Color _navy = Color(0xFF1B3C6E);
const Color _teal = Color(0xFF2E86AB);
const Color _orange = Color(0xFFE8751A);
const Color _mute = Color(0xFF5B6573);
const Color _navyTint = Color(0xFFEAF1F8);
const Color _pageAlt = Color(0xFFF4F7FB);
const Color _rule = Color(0xFFD6DEE8);

class ServiceAreaScreen extends StatefulWidget {
  const ServiceAreaScreen({super.key});

  @override
  State<ServiceAreaScreen> createState() => _ServiceAreaScreenState();
}

class _ServiceAreaScreenState extends State<ServiceAreaScreen> {
  final _radiusController = TextEditingController();
  final _citiesController = TextEditingController();
  bool _isLoading = false;
  bool _isSaving = false;
  Map<String, dynamic> _profile = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _radiusController.dispose();
    _citiesController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final res = await ContractorService.instance.fetchProfile();
      final profile = Map<String, dynamic>.from(res['profile'] ?? const {});
      final cities = List<String>.from(
        profile['serviceCities'] ?? profile['service_cities'] ?? const [],
      );
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _radiusController.text =
            (profile['serviceRadius'] ?? profile['service_radius'] ?? 0)
                .toString();
        _citiesController.text = cities.join(', ');
      });
    } catch (e) {
      debugPrint('Error loading service area: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final radius = int.tryParse(_radiusController.text.trim());
    if (radius == null || radius < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid service radius')),
      );
      return;
    }
    final cities = _citiesController.text
        .split(',')
        .map((city) => city.trim())
        .where((city) => city.isNotEmpty)
        .toList();

    setState(() => _isSaving = true);
    try {
      await ContractorService.instance.updateServiceArea(
        serviceCities: cities,
        serviceRadius: radius,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Service area saved'),
          backgroundColor: Color(0xFF2F8F46),
        ),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e')),
      );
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

    final baseCity =
        (_profile['address_city'] ?? _profile['city'] ?? '').toString();
    final baseState =
        (_profile['address_state'] ?? _profile['state'] ?? '').toString();
    final cities = _citiesController.text
        .split(',')
        .map((city) => city.trim())
        .where((city) => city.isNotEmpty)
        .toList();

    return Scaffold(
      backgroundColor: _pageAlt,
      body: Column(
        children: [
          const _StackHeader(title: 'Service area'),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionLabel('Coverage'),
                    Container(
                      height: 168,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE0E8F0)),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFEEF4F9), Color(0xFFE7EEF4)],
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(double.infinity, 168),
                            painter: _GridPainter(),
                          ),
                          Container(
                            width: 150,
                            height: 150,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _teal.withOpacity(0.13),
                              border: Border.all(color: _teal, width: 1.8),
                            ),
                          ),
                          const Icon(Icons.location_on, color: _orange, size: 32),
                          Positioned(
                            left: 10,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.12),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Text(
                                '${baseCity.isEmpty ? 'Service area' : baseCity}${baseState.isNotEmpty ? ', $baseState' : ''} · ${_radiusController.text.trim().isEmpty ? '0' : _radiusController.text.trim()} mi',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: _navy,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SectionLabel('Base & radius'),
                    _TWCard(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          children: [
                            _ReadOnlyRow(
                              label: 'Base location',
                              value: baseCity.isEmpty
                                  ? 'Not set'
                                  : '$baseCity${baseState.isNotEmpty ? ', $baseState' : ''}',
                              sub: 'Profile city used as the coverage center',
                            ),
                            const SizedBox(height: 12),
                            _LabeledField(
                              label: 'Radius (miles)',
                              controller: _radiusController,
                              keyboardType: TextInputType.number,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SectionLabel('Covered cities'),
                    _TWCard(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _LabeledField(
                              label: 'Cities',
                              controller: _citiesController,
                              maxLines: 3,
                              hint: 'Tampa, Riverview, Brandon',
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (cities.isEmpty)
                                  _ChipLabel(label: 'No covered cities set'),
                                ...cities.map((city) => _ChipLabel(label: city)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
                    padding: const EdgeInsets.fromLTRB(16, 11, 16, 13),
                    child: GestureDetector(
                      onTap: _isSaving ? null : _save,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: _isSaving
                              ? _orange.withOpacity(0.7)
                              : _orange,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Center(
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  'Save changes',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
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

class _LabeledField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final int maxLines;
  final String? hint;

  const _LabeledField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.maxLines = 1,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: _mute,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF33414F)),
          decoration: InputDecoration(
            hintText: hint,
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
      ],
    );
  }
}

class _ReadOnlyRow extends StatelessWidget {
  final String label;
  final String value;
  final String sub;

  const _ReadOnlyRow({
    required this.label,
    required this.value,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1A1A1A),
                ),
              ),
              Text(sub, style: GoogleFonts.inter(fontSize: 11.5, color: _mute)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: _navy,
            ),
          ),
        ),
      ],
    );
  }
}

class _ChipLabel extends StatelessWidget {
  final String label;
  const _ChipLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _navyTint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: _navy,
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE7EEF4)
      ..strokeWidth = 1;
    const step = 26.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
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
                    child: Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _navy,
                      ),
                    ),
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
      padding: const EdgeInsets.only(bottom: 8, top: 4, left: 2),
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
