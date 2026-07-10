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

class ServicesRatesScreen extends StatefulWidget {
  const ServicesRatesScreen({super.key});

  @override
  State<ServicesRatesScreen> createState() => _ServicesRatesScreenState();
}

class _ServicesRatesScreenState extends State<ServicesRatesScreen> {
  bool _isLoading = false;
  bool _isSavingIntro = false;
  final _introController = TextEditingController();
  List<Map<String, dynamic>> _catalog = [];
  List<Map<String, dynamic>> _services = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final res = await ContractorService.instance.fetchServicesBundle();
      if (!mounted) return;
      setState(() {
        _introController.text = (res['service_intro'] ?? '').toString();
        _catalog = List<Map<String, dynamic>>.from(res['catalog'] ?? const []);
        _services = List<Map<String, dynamic>>.from(
          res['enabledServices'] ?? const [],
        );
      });
    } catch (e) {
      debugPrint('Error loading services: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Map<String, List<Map<String, dynamic>>> get _grouped {
    final map = <String, List<Map<String, dynamic>>>{};
    for (final svc in _services) {
      final group = (svc['category_name'] ?? svc['group_name'] ?? 'Service')
          .toString();
      map.putIfAbsent(group, () => []).add(svc);
    }
    return map;
  }

  Future<void> _saveIntro() async {
    if (_isSavingIntro) return;
    setState(() => _isSavingIntro = true);
    try {
      await ContractorService.instance.updateServiceIntro(
        _introController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Service intro saved'),
          backgroundColor: Color(0xFF2F8F46),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally {
      if (mounted) setState(() => _isSavingIntro = false);
    }
  }

  Future<void> _showServiceEditor({
    Map<String, dynamic>? enabledService,
    Map<String, dynamic>? catalogService,
  }) async {
    final base = enabledService ?? catalogService ?? const <String, dynamic>{};
    final rateController = TextEditingController(
      text: (base['rate_amount'] ?? '').toString(),
    );
    final minChargeController = TextEditingController(
      text: (base['min_charge'] ?? '').toString(),
    );
    final durationController = TextEditingController(
      text: (base['duration_minutes'] ?? base['default_duration_minutes'] ?? '')
          .toString(),
    );
    final descController = TextEditingController(
      text: (base['rate_description'] ?? '').toString(),
    );
    final notesController = TextEditingController(
      text: (base['notes'] ?? '').toString(),
    );
    String rateUnit = (base['rate_unit'] ?? 'per_visit').toString();
    bool bookNow = base['is_book_now_enabled'] == true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (context, setSheetState) => SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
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
                  (base['subcategory_name'] ?? base['service_name'] ?? 'Service')
                      .toString(),
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                  ),
                ),
                const SizedBox(height: 16),
                _EditorField(
                  label: 'Rate amount',
                  controller: rateController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 12),
                _EditorField(
                  label: 'Rate unit',
                  child: DropdownButtonFormField<String>(
                    value: rateUnit,
                    items: const [
                      DropdownMenuItem(value: 'per_visit', child: Text('Per visit')),
                      DropdownMenuItem(value: 'per_hour', child: Text('Per hour')),
                      DropdownMenuItem(value: 'fixed', child: Text('Fixed')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setSheetState(() => rateUnit = value);
                    },
                    decoration: _inputDecoration(),
                  ),
                ),
                const SizedBox(height: 12),
                _EditorField(
                  label: 'Rate description',
                  controller: descController,
                ),
                const SizedBox(height: 12),
                _EditorField(
                  label: 'Minimum charge',
                  controller: minChargeController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 12),
                _EditorField(
                  label: 'Duration minutes',
                  controller: durationController,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                _EditorField(
                  label: 'Notes',
                  controller: notesController,
                  maxLines: 3,
                ),
                SwitchListTile.adaptive(
                  value: bookNow,
                  activeColor: _teal,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Enable Book Now',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: _navy,
                    ),
                  ),
                  onChanged: (value) => setSheetState(() => bookNow = value),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () async {
                    final serviceId =
                        (base['service_id'] ?? base['id']) as num?;
                    final rateAmount = double.tryParse(rateController.text.trim());
                    if (serviceId == null || rateAmount == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Enter a valid rate amount')),
                      );
                      return;
                    }
                    try {
                      await ContractorService.instance.saveService(
                        contractorServiceId: (enabledService?['id'] as num?)?.toInt(),
                        serviceId: serviceId.toInt(),
                        rateAmount: rateAmount,
                        rateUnit: rateUnit,
                        rateDescription: descController.text.trim(),
                        minCharge: double.tryParse(minChargeController.text.trim()),
                        isBookNowEnabled: bookNow,
                        notes: notesController.text.trim(),
                        sortOrder: (enabledService?['sort_order'] as num?)?.toInt(),
                      );
                      if (!mounted) return;
                      Navigator.pop(context);
                      await _load();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Service saved'),
                          backgroundColor: Color(0xFF2F8F46),
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Save failed: $e')),
                      );
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _orange,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      enabledService == null ? 'Add service' : 'Save changes',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 14,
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
      ),
    );
  }

  Future<void> _removeService(Map<String, dynamic> service) async {
    final id = (service['id'] as num?)?.toInt();
    if (id == null) return;
    try {
      await ContractorService.instance.removeService(id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Service removed'),
          backgroundColor: Color(0xFF2F8F46),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Remove failed: $e')),
      );
    }
  }

  Future<void> _showAddServicePicker() async {
    final enabledServiceIds = _services
        .map((svc) => svc['service_id'])
        .whereType<num>()
        .map((id) => id.toInt())
        .toSet();
    final candidates = <Map<String, dynamic>>[];
    for (final group in _catalog) {
      final subs = List<Map<String, dynamic>>.from(
        group['subcategories'] ?? const [],
      );
      for (final sub in subs) {
        final id = (sub['id'] as num?)?.toInt();
        if (id == null || enabledServiceIds.contains(id)) continue;
        candidates.add({
          ...sub,
          'category_name': group['category_name'],
        });
      }
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Text(
              'Add approved service',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _navy,
              ),
            ),
            const SizedBox(height: 12),
            if (candidates.isEmpty)
              Text(
                'All approved services are already enabled.',
                style: GoogleFonts.inter(fontSize: 13, color: _mute),
              ),
            ...candidates.map(
              (service) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  (service['subcategory_name'] ?? 'Service').toString(),
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _navy,
                  ),
                ),
                subtitle: Text(
                  (service['category_name'] ?? 'Service').toString(),
                  style: GoogleFonts.inter(fontSize: 12, color: _mute),
                ),
                trailing: const Icon(Icons.chevron_right, color: _mute),
                onTap: () {
                  Navigator.pop(context);
                  _showServiceEditor(catalogService: service);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _services.isEmpty && _catalog.isEmpty) {
      return const Scaffold(
        backgroundColor: _pageAlt,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final groups = _grouped;
    return Scaffold(
      backgroundColor: _pageAlt,
      body: Column(
        children: [
          _StackHeader(
            title: 'Services & rates',
            trailing: GestureDetector(
              onTap: _showAddServicePicker,
              child: Text(
                '+ Add',
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _teal,
                ),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TWCard(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Service intro',
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: _navy,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _introController,
                              maxLines: 3,
                              style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF33414F)),
                              decoration: _inputDecoration(
                                hintText: 'Optional intro text shown on your profile',
                              ),
                            ),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _isSavingIntro ? null : _saveIntro,
                                child: _isSavingIntro
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : Text(
                                        'Save intro',
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w700,
                                          color: _teal,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final entry in groups.entries) ...[
                      _SectionLabel(entry.key),
                      _TWCard(
                        child: Column(
                          children: [
                            for (int i = 0; i < entry.value.length; i++) ...[
                              if (i > 0)
                                const Divider(height: 1, color: Color(0xFFEEF2F7)),
                              _ServiceRow(
                                service: entry.value[i],
                                onEdit: () =>
                                    _showServiceEditor(enabledService: entry.value[i]),
                                onRemove: () => _removeService(entry.value[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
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

InputDecoration _inputDecoration({String? hintText}) {
  return InputDecoration(
    hintText: hintText,
    filled: true,
    fillColor: _pageAlt,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
  );
}

class _EditorField extends StatelessWidget {
  final String label;
  final Widget? child;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final int maxLines;

  const _EditorField({
    required this.label,
    this.child,
    this.controller,
    this.keyboardType,
    this.maxLines = 1,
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
        child ??
            TextField(
              controller: controller,
              keyboardType: keyboardType,
              maxLines: maxLines,
              decoration: _inputDecoration(),
            ),
      ],
    );
  }
}

class _ServiceRow extends StatelessWidget {
  final Map<String, dynamic> service;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  const _ServiceRow({
    required this.service,
    required this.onEdit,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isBookNow = service['is_book_now_enabled'] == true;
    final name =
        (service['subcategory_name'] ?? service['service_name'] ?? 'Service')
            .toString();
    final rateAmount = service['rate_amount'];
    final rateUnit = (service['rate_unit'] ?? 'per_visit').toString();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 15),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${rateAmount == null ? 'Custom' : '\$$rateAmount'} · $rateUnit',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: _teal,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isBookNow ? const Color(0xFFE6F2F7) : _navyTint,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              isBookNow ? 'Book Now' : 'Quote',
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: isBookNow ? _teal : _navy,
              ),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                onEdit();
              } else if (value == 'remove') {
                onRemove();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'remove', child: Text('Remove')),
            ],
          ),
        ],
      ),
    );
  }
}

class _StackHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const _StackHeader({required this.title, this.trailing});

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
                  if (trailing != null) trailing!,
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
