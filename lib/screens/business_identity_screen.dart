import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import '../services/contractor_service.dart';

const Color _navy = Color(0xFF1B3C6E);
const Color _orange = Color(0xFFE8751A);
const Color _mute = Color(0xFF5B6573);
const Color _pageAlt = Color(0xFFF4F7FB);
const Color _rule = Color(0xFFD6DEE8);

class BusinessIdentityScreen extends StatefulWidget {
  const BusinessIdentityScreen({super.key});

  @override
  State<BusinessIdentityScreen> createState() => _BusinessIdentityScreenState();
}

class _BusinessIdentityScreenState extends State<BusinessIdentityScreen> {
  final _businessNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  final Set<String> _paymentMethods = <String>{};
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingLogo = false;
  Map<String, dynamic> _profile = {};

  final List<Map<String, String>> _methods = const [
    {'label': 'Cash', 'slug': 'cash'},
    {'label': 'Check', 'slug': 'check'},
    {'label': 'Credit/debit', 'slug': 'credit_card'},
    {'label': 'ACH transfer', 'slug': 'ach'},
    {'label': 'Zelle', 'slug': 'zelle'},
    {'label': 'Venmo', 'slug': 'venmo'},
    {'label': 'PayPal', 'slug': 'paypal'},
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _businessNameCtrl.dispose();
    _phoneCtrl.dispose();
    _websiteCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final res = await ContractorService.instance.fetchProfile();
      final profile = Map<String, dynamic>.from(res['profile'] ?? const {});
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _businessNameCtrl.text = (profile['businessName'] ?? profile['business_name'] ?? '').toString();
        _phoneCtrl.text = (profile['business_phone'] ?? profile['phone'] ?? '').toString();
        _websiteCtrl.text = (profile['website'] ?? '').toString();
        _paymentMethods
          ..clear()
          ..addAll(List<String>.from(profile['paymentMethods'] ?? profile['payment_methods'] ?? const []));
      });
    } catch (e) {
      debugPrint('Error loading business identity: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await ContractorService.instance.updateProfile(
        section: 'about',
        payload: {
          'business_name': _businessNameCtrl.text.trim(),
          'business_phone': _phoneCtrl.text.trim(),
          'website': _websiteCtrl.text.trim(),
        },
      );
      await ContractorService.instance.updateProfile(
        section: 'payment_methods',
        payload: {
          'payment_methods': _paymentMethods.toList(),
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Business identity saved'),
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

  Future<void> _changeLogo() async {
    if (_isUploadingLogo) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null) return;
    final extension = (file.extension ?? '').toLowerCase();
    final mimeType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

    setState(() => _isUploadingLogo = true);
    try {
      await ContractorService.instance.uploadProfileImage(
        fileBase64: base64Encode(bytes),
        fileName: file.name,
        mimeType: mimeType,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Business logo updated'),
          backgroundColor: Color(0xFF2F8F46),
        ),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logo upload failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isUploadingLogo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: _pageAlt,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final ownerName = (_profile['ownerName'] ?? _profile['name'] ?? '').toString();
    final email = (_profile['email'] ?? _profile['business_email'] ?? '').toString();
    final profileImageUrl =
        (_profile['profile_image_url'] ?? _profile['logoUrl'] ?? '').toString();

    return Scaffold(
      backgroundColor: _pageAlt,
      body: Column(
        children: [
          _StackHeader(title: 'Business identity'),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionLabel('Logo & name'),
                    _TWCard(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Row(
                          children: [
                            profileImageUrl.isNotEmpty
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Image.network(
                                      profileImageUrl,
                                      width: 56,
                                      height: 56,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) =>
                                          _LogoFallback(label: _businessNameCtrl.text),
                                    ),
                                  )
                                : _LogoFallback(label: _businessNameCtrl.text),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Business logo',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF1A1A1A),
                                    ),
                                  ),
                                  Text(
                                    'Appears on your profile and quotes',
                                    style: GoogleFonts.inter(fontSize: 11.5, color: _mute),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: _isUploadingLogo ? null : _changeLogo,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  border: Border.all(color: _navy, width: 1.5),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: _isUploadingLogo
                                    ? SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(_navy),
                                        ),
                                      )
                                    : Text(
                                        'Change logo',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _navy,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _TextField(
                      label: 'Business name',
                      controller: _businessNameCtrl,
                    ),
                    const SizedBox(height: 14),
                    _SectionLabel('Contact'),
                    _TWCard(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          children: [
                            _InlineField(label: 'Owner name', value: ownerName),
                            const Divider(height: 1, color: Color(0xFFEEF2F7)),
                            _InlineField(label: 'Phone', controller: _phoneCtrl, type: TextInputType.phone),
                            const Divider(height: 1, color: Color(0xFFEEF2F7)),
                            _InlineField(label: 'Website', controller: _websiteCtrl, optional: true),
                            const Divider(height: 1, color: Color(0xFFEEF2F7)),
                            _InlineField(label: 'Email', value: email),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SectionLabel('Payment methods accepted'),
                    _TWCard(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 15),
                        child: Column(
                          children: _methods.map((method) {
                            final slug = method['slug']!;
                            final label = method['label']!;
                            final checked = _paymentMethods.contains(slug);
                            return Column(
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      if (checked) {
                                        _paymentMethods.remove(slug);
                                      } else {
                                        _paymentMethods.add(slug);
                                      }
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 11),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            label,
                                            style: GoogleFonts.poppins(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w500,
                                              color: const Color(0xFF1A1A1A),
                                            ),
                                          ),
                                        ),
                                        Container(
                                          width: 22,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            color: checked ? _navy : Colors.white,
                                            border: Border.all(
                                              color: checked ? _navy : const Color(0xFFCBD4DE),
                                              width: 1.5,
                                            ),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: checked
                                              ? const Icon(Icons.check, size: 14, color: Colors.white)
                                              : null,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (label != _methods.last['label']) const Divider(height: 1, color: Color(0xFFEEF2F7)),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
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
                    child: _isSaving
                        ? Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: _orange.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              ),
                            ),
                          )
                        : GestureDetector(
                            onTap: _save,
                            child: Container(
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: _orange,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Text(
                                'Save changes',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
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

class _LogoFallback extends StatelessWidget {
  final String label;
  const _LogoFallback({required this.label});

  @override
  Widget build(BuildContext context) {
    final letter = label.trim().isEmpty ? 'C' : label.trim()[0].toUpperCase();
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _TextField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  const _TextField({required this.label, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w600, color: _mute)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFE3E9F0)),
            borderRadius: BorderRadius.circular(11),
          ),
          child: TextField(
            controller: controller,
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: const Color(0xFF33414F)),
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }
}

class _InlineField extends StatelessWidget {
  final String label;
  final TextEditingController? controller;
  final String? value;
  final TextInputType type;
  final bool optional;
  const _InlineField({
    required this.label,
    this.controller,
    this.value,
    this.type = TextInputType.text,
    this.optional = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.inter(fontSize: 13, color: _mute),
                children: [
                  TextSpan(text: label),
                  if (optional)
                    TextSpan(
                      text: '\n· optional',
                      style: GoogleFonts.inter(fontSize: 10, color: const Color(0xFF9AA7B4)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: controller != null
                ? TextField(
                    controller: controller,
                    keyboardType: type,
                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF33414F)),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                  )
                : Text(
                    value ?? '',
                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF33414F)),
                  ),
          ),
        ],
      ),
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
