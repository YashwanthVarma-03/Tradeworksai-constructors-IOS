import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/contractor_service.dart';

const Color _navy = Color(0xFF1B3C6E);
const Color _teal = Color(0xFF2E86AB);
const Color _orange = Color(0xFFE8751A);
const Color _green = Color(0xFF2F8F46);
const Color _mute = Color(0xFF5B6573);
const Color _navyTint = Color(0xFFEAF1F8);
const Color _orangeTint = Color(0xFFFDF0E3);
const Color _pageAlt = Color(0xFFF4F7FB);
const Color _rule = Color(0xFFD6DEE8);

class CredentialsScreen extends StatefulWidget {
  const CredentialsScreen({super.key});

  @override
  State<CredentialsScreen> createState() => _CredentialsScreenState();
}

class _CredentialsScreenState extends State<CredentialsScreen> {
  bool _isLoading = false;
  bool _isSavingLicense = false;
  bool _isSavingInsurance = false;
  Map<String, dynamic> _profile = {};

  final _licenseBodyController = TextEditingController();
  final _licenseTypeController = TextEditingController();
  final _licenseNumberController = TextEditingController();
  final _licenseExpiryController = TextEditingController();

  final _carrierController = TextEditingController();
  final _policyController = TextEditingController();
  final _occurrenceController = TextEditingController();
  final _aggregateController = TextEditingController();
  final _insuranceExpiryController = TextEditingController();

  Map<String, String>? _licenseDoc;
  Map<String, String>? _coiDoc;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _licenseBodyController.dispose();
    _licenseTypeController.dispose();
    _licenseNumberController.dispose();
    _licenseExpiryController.dispose();
    _carrierController.dispose();
    _policyController.dispose();
    _occurrenceController.dispose();
    _aggregateController.dispose();
    _insuranceExpiryController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final res = await ContractorService.instance.fetchProfile();
      final profile = Map<String, dynamic>.from(res['profile'] ?? const {});
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _licenseBodyController.text =
            (profile['licensing_body'] ?? '').toString();
        _licenseTypeController.text =
            (profile['license_type'] ?? '').toString();
        _licenseNumberController.text =
            (profile['license_number'] ?? '').toString();
        _licenseExpiryController.text =
            (profile['license_expiration'] ?? profile['license_expires'] ?? '')
                .toString();
        _carrierController.text = (profile['gl_carrier'] ?? '').toString();
        _policyController.text =
            (profile['gl_policy_number'] ?? '').toString();
        _occurrenceController.text =
            (profile['gl_per_occurrence'] ?? '').toString();
        _aggregateController.text =
            (profile['gl_aggregate'] ?? '').toString();
        _insuranceExpiryController.text =
            (profile['gl_expiration'] ?? profile['gl_expires'] ?? '').toString();
      });
    } catch (e) {
      debugPrint('Error loading credentials: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<Map<String, String>?> _pickDocument() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg'],
      withData: true,
    );
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null) return null;
    final extension = (file.extension ?? '').toLowerCase();
    final mimeType = switch (extension) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => 'application/pdf',
    };
    return {
      'fileBase64': base64Encode(bytes),
      'fileName': file.name,
      'mimeType': mimeType,
    };
  }

  Future<void> _saveLicense() async {
    setState(() => _isSavingLicense = true);
    try {
      await ContractorService.instance.updateProfile(
        section: 'license',
        payload: {
          'has_trade_license': true,
          'licensing_body': _licenseBodyController.text.trim(),
          'license_type': _licenseTypeController.text.trim(),
          'license_number': _licenseNumberController.text.trim(),
          'license_expiration': _licenseExpiryController.text.trim(),
          if (_licenseDoc != null) 'doc': _licenseDoc,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Trade license saved'),
          backgroundColor: _green,
        ),
      );
      await _load();
      if (!mounted) return;
      setState(() => _licenseDoc = null);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally {
      if (mounted) setState(() => _isSavingLicense = false);
    }
  }

  Future<void> _saveInsurance() async {
    setState(() => _isSavingInsurance = true);
    try {
      await ContractorService.instance.updateProfile(
        section: 'gl_insurance',
        payload: {
          'has_gl_insurance': true,
          'gl_carrier': _carrierController.text.trim(),
          'gl_policy_number': _policyController.text.trim(),
          'gl_per_occurrence':
              double.tryParse(_occurrenceController.text.trim()),
          'gl_aggregate': double.tryParse(_aggregateController.text.trim()),
          'gl_expiration': _insuranceExpiryController.text.trim(),
          if (_coiDoc != null) 'doc': _coiDoc,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Insurance saved'),
          backgroundColor: _green,
        ),
      );
      await _load();
      if (!mounted) return;
      setState(() => _coiDoc = null);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally {
      if (mounted) setState(() => _isSavingInsurance = false);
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

    final background =
        (_profile['background_check_status'] ?? 'Not set').toString();
    final hasLicense = _profile['has_trade_license'] == true;
    final hasInsurance = _profile['has_gl_insurance'] == true;

    return Scaffold(
      backgroundColor: _pageAlt,
      body: Column(
        children: [
          const _StackHeader(title: 'Credentials & documents'),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionLabel('Vetting status'),
                    Row(
                      children: [
                        Expanded(
                          child: _VettingChip(
                            icon: Icons.check,
                            label: 'Background',
                            sub: background,
                            isOk: background.toLowerCase() == 'clear' ||
                                background.toLowerCase() == 'passed' ||
                                background.toLowerCase() == 'verified',
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: _VettingChip(
                            icon: Icons.warning_amber_outlined,
                            label: 'Insurance',
                            sub: hasInsurance ? 'Active' : 'Missing',
                            isOk: hasInsurance,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: _VettingChip(
                            icon: Icons.check,
                            label: 'License',
                            sub: hasLicense ? 'Valid' : 'Missing',
                            isOk: hasLicense,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _SectionLabel('Trade license'),
                    _EditorCard(
                      title: 'License details',
                      isSaving: _isSavingLicense,
                      actionLabel: 'Save license',
                      onSave: _saveLicense,
                      child: Column(
                        children: [
                          _Input(label: 'Licensing body', controller: _licenseBodyController),
                          const SizedBox(height: 12),
                          _Input(label: 'License type', controller: _licenseTypeController),
                          const SizedBox(height: 12),
                          _Input(label: 'License number', controller: _licenseNumberController),
                          const SizedBox(height: 12),
                          _Input(label: 'Expiration', controller: _licenseExpiryController, hint: 'YYYY-MM-DD'),
                          const SizedBox(height: 12),
                          _DocPickerRow(
                            label: _licenseDoc?['fileName'] ??
                                (_profile['license_doc_url']?.toString().isNotEmpty == true
                                    ? 'Existing document on file'
                                    : 'No file selected'),
                            onTap: () async {
                              final doc = await _pickDocument();
                              if (doc != null && mounted) {
                                setState(() => _licenseDoc = doc);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SectionLabel('General liability insurance'),
                    _EditorCard(
                      title: 'Insurance details',
                      isSaving: _isSavingInsurance,
                      actionLabel: 'Save insurance',
                      onSave: _saveInsurance,
                      child: Column(
                        children: [
                          _Input(label: 'Carrier', controller: _carrierController),
                          const SizedBox(height: 12),
                          _Input(label: 'Policy number', controller: _policyController),
                          const SizedBox(height: 12),
                          _Input(label: 'Per occurrence', controller: _occurrenceController, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                          const SizedBox(height: 12),
                          _Input(label: 'Aggregate', controller: _aggregateController, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                          const SizedBox(height: 12),
                          _Input(label: 'Expiration', controller: _insuranceExpiryController, hint: 'YYYY-MM-DD'),
                          const SizedBox(height: 12),
                          _DocPickerRow(
                            label: _coiDoc?['fileName'] ??
                                (_profile['coi_doc_url']?.toString().isNotEmpty == true
                                    ? 'Existing COI on file'
                                    : 'No file selected'),
                            onTap: () async {
                              final doc = await _pickDocument();
                              if (doc != null && mounted) {
                                setState(() => _coiDoc = doc);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SectionLabel('Background check'),
                    _TWCard(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    background,
                                    style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: _navy),
                                  ),
                                ),
                                _Badge(
                                  label: background.toLowerCase() == 'clear' || background.toLowerCase() == 'passed' || background.toLowerCase() == 'verified'
                                      ? 'Verified'
                                      : 'Pending',
                                  isOk: background.toLowerCase() == 'clear' || background.toLowerCase() == 'passed' || background.toLowerCase() == 'verified',
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            _KvRow(label: 'Status', value: background),
                            const SizedBox(height: 6),
                            _KvRow(
                              label: 'Provider',
                              value: (_profile['background_check_provider'] ?? 'Not set').toString(),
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
        ],
      ),
    );
  }
}

class _EditorCard extends StatelessWidget {
  final String title;
  final Widget child;
  final bool isSaving;
  final String actionLabel;
  final VoidCallback onSave;

  const _EditorCard({
    required this.title,
    required this.child,
    required this.isSaving,
    required this.actionLabel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return _TWCard(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _navy,
              ),
            ),
            const SizedBox(height: 12),
            child,
            const SizedBox(height: 12),
            GestureDetector(
              onTap: isSaving ? null : onSave,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: isSaving ? _navy.withOpacity(0.6) : _navy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          actionLabel,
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
    );
  }
}

class _Input extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;

  const _Input({
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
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

class _DocPickerRow extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _DocPickerRow({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _navyTint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(Icons.upload_file, color: _navy),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _navy,
                ),
              ),
            ),
            Text(
              'Choose file',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _teal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VettingChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final bool isOk;
  const _VettingChip({required this.icon, required this.label, required this.sub, required this.isOk});

  @override
  Widget build(BuildContext context) {
    final bg = isOk ? const Color(0xFFE6F3EA) : _orangeTint;
    final iconBg = isOk ? _green : _orange;
    final labelColor = isOk ? const Color(0xFF1F6E36) : const Color(0xFFB4540F);
    final subColor = isOk ? const Color(0xFF3D8A55) : const Color(0xFFC2701F);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 15, color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(label, style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: labelColor)),
          Text(sub, style: GoogleFonts.inter(fontSize: 10, color: subColor)),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final bool isOk;
  const _Badge({required this.label, required this.isOk});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isOk ? const Color(0xFFE6F3EA) : _orangeTint,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: isOk ? const Color(0xFF1F6E36) : const Color(0xFFB4540F),
        ),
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
          width: 92,
          child: Text(label, style: GoogleFonts.inter(fontSize: 13, color: _mute)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF33414F), height: 1.4),
          ),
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
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(color: _pageAlt, borderRadius: BorderRadius.circular(9)),
                      child: const Icon(Icons.chevron_left, color: _navy, size: 22),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: _navy),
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
