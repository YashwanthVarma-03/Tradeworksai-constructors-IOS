import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../services/contractor_service.dart';
import 'availability_settings.dart';
import 'business_identity_screen.dart';
import 'credentials_screen.dart';
import 'faqs_screen.dart';
import 'membership_billing_screen.dart';
import 'notification_settings_screen.dart';
import 'photos_gallery_screen.dart';
import 'reviews_screen.dart';
import 'service_area_screen.dart';
import 'services_rates_screen.dart';

const Color _navy = Color(0xFF1B3C6E);
const Color _teal = Color(0xFF2E86AB);
const Color _orange = Color(0xFFE8751A);
const Color _mute = Color(0xFF5B6573);
const Color _navyTint = Color(0xFFEAF1F8);
const Color _orangeTint = Color(0xFFFDF0E3);
const Color _pageAlt = Color(0xFFF4F7FB);

class AccountTab extends StatefulWidget {
  const AccountTab({super.key});

  @override
  State<AccountTab> createState() => _AccountTabState();
}

class _AccountTabState extends State<AccountTab> {
  bool _isLoading = false;
  Map<String, dynamic> _profile = {};

  @override
  void initState() {
    super.initState();
    _fetchProfile();
    ContractorService.instance.addListener(_onDataChanged);
    AuthService.instance.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    ContractorService.instance.removeListener(_onDataChanged);
    AuthService.instance.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (!mounted) return;
    final profile = ContractorService.instance.currentProfile;
    final workOrders = ContractorService.instance.currentWorkOrders;
    final reviewsRes = ContractorService.instance.currentReviewsBundle;
    if (profile == null || workOrders == null) return;

    final nextProfile = Map<String, dynamic>.from(profile);
    nextProfile['jobsCompleted'] = workOrders
        .where(ContractorService.isPreviousWorkOrder)
        .where((w) =>
            ContractorService.canonicalWorkOrderStatus(w['status']) ==
            'completed')
        .length;
    nextProfile['jobsScheduled'] =
        workOrders.where(ContractorService.isUpcomingWorkOrder).length;
    final averageRating =
        reviewsRes?['average_rating'] ?? nextProfile['rating'] ?? 0.0;
    if (averageRating is num) {
      nextProfile['rating'] = averageRating.toDouble();
    }
    nextProfile['reviewCount'] =
        reviewsRes?['count'] ?? nextProfile['reviewCount'] ?? 0;

    setState(() {
      _profile = nextProfile;
      _isLoading = false;
    });
  }

  Future<void> _fetchProfile() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ContractorService.instance.fetchProfile(),
        ContractorService.instance.fetchWorkOrders(),
        ContractorService.instance.fetchReviewsBundle(),
      ]);
      final res = results[0] as Map<String, dynamic>;
      final workOrders = results[1] as List<Map<String, dynamic>>;
      final reviewsRes = results[2] as Map<String, dynamic>;
      final profile = Map<String, dynamic>.from(res['profile'] ?? {});
      profile['jobsCompleted'] = workOrders
          .where(ContractorService.isPreviousWorkOrder)
          .where((w) =>
              ContractorService.canonicalWorkOrderStatus(w['status']) ==
              'completed')
          .length;
      profile['jobsScheduled'] =
          workOrders.where(ContractorService.isUpcomingWorkOrder).length;
      final averageRating =
          (reviewsRes['average_rating'] ?? profile['rating'] ?? 0.0);
      if (averageRating is num) {
        profile['rating'] = averageRating.toDouble();
      }
      profile['reviewCount'] =
          reviewsRes['count'] ?? profile['reviewCount'] ?? 0;
      if (!mounted) return;
      setState(() => _profile = profile);
    } catch (e) {
      debugPrint('Error loading account profile: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSignOut() async {
    await AuthService.instance.logout();
  }

  @override
  Widget build(BuildContext context) {
    if (_profile.isEmpty && _isLoading) {
      return const Scaffold(
        backgroundColor: _pageAlt,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final businessName = (_profile['businessName'] ?? 'Bay Area Comfort HVAC').toString();
    final ownerName = (_profile['name'] ?? 'Marcus Bell').toString();
    final ratingValue = (_profile['rating'] is num)
        ? ((_profile['rating'] as num).toDouble())
        : double.tryParse((_profile['rating'] ?? '0').toString()) ?? 0.0;
    final rating = ratingValue.toStringAsFixed(1);
    final reviewCount = (_profile['reviewCount'] ?? 0).toString();
    final jobsCompleted = (_profile['jobsCompleted'] ?? 0).toString();
    final onTimeRate = (_profile['onTimeRate'] ?? '--').toString();
    final avgQuoteResponse = (_profile['avgQuoteResponse'] ?? '--').toString();
    final membership = _profile['membership'] ?? {'tier': 'D', 'status': 'active', 'nextBilling': 'Jul 12, 2026'};
    final isPastDue = membership['status']?.toString().toLowerCase() == 'past_due';

    return Scaffold(
      backgroundColor: _pageAlt,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: _navy,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          businessName.isNotEmpty ? businessName[0] : 'C',
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              businessName,
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: _navy,
                              ),
                            ),
                            Text(
                              '$ownerName · Owner',
                              style: GoogleFonts.inter(fontSize: 13, color: _mute),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.star, color: _orange, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  rating,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _navy,
                                  ),
                                ),
                                Text(
                                  ' ($reviewCount reviews)',
                                  style: GoogleFonts.inter(fontSize: 12, color: _mute),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (isPastDue) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: _orangeTint,
                        borderRadius: BorderRadius.circular(12),
                        border: const Border(left: BorderSide(color: _orange, width: 3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_outlined, color: _orange, size: 18),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Payment past due. New bookings are paused until billing is resolved.',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFB4540F),
                              ),
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: _orange, size: 18),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: _GroupLabel('Performance'),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _CardSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 9,
                      crossAxisSpacing: 9,
                      childAspectRatio: 1.8,
                      children: [
                        _MetricTile(value: '★ $rating', label: '$reviewCount verified reviews', accent: _orange),
                        _MetricTile(value: jobsCompleted, label: 'Jobs completed'),
                        _MetricTile(value: onTimeRate, label: 'On-time arrivals'),
                        _MetricTile(value: avgQuoteResponse, label: 'Avg quote response'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Your score is what keeps the network high-quality and visible.',
                      style: GoogleFonts.inter(fontSize: 11.5, color: _mute, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: _GroupLabel('Business'),
            ),
          ),
          SliverToBoxAdapter(
            child: _MenuCard(
              items: [
                _MenuItem(
                  icon: Icons.business_outlined,
                  label: 'Business identity',
                  sub: 'Name, logo, contact, payment methods',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BusinessIdentityScreen())),
                ),
                _MenuItem(
                  icon: Icons.tune_outlined,
                  label: 'Services & rates',
                  sub: 'Approved services and booking type',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServicesRatesScreen())),
                ),
                _MenuItem(
                  icon: Icons.access_time_outlined,
                  label: 'Availability',
                  sub: 'Working hours and booking settings',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AvailabilitySettings())),
                ),
                _MenuItem(
                  icon: Icons.map_outlined,
                  label: 'Service area',
                  sub: 'Cities and radius',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServiceAreaScreen())),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: _GroupLabel('Compliance'),
            ),
          ),
          SliverToBoxAdapter(
            child: _MenuCard(
              items: [
                _MenuItem(
                  icon: Icons.verified_user_outlined,
                  label: 'Credentials & documents',
                  sub: 'License, insurance, background check',
                  badge: 'Expiring',
                  badgeColor: _orange,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CredentialsScreen())),
                ),
                _MenuItem(
                  icon: Icons.star_outline,
                  label: 'Reviews',
                  sub: 'Verified feedback and testimonials',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReviewsScreen())),
                ),
                _MenuItem(
                  icon: Icons.photo_library_outlined,
                  label: 'Project photos',
                  sub: 'Gallery photos on your contractor profile',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PhotosGalleryScreen())),
                ),
                _MenuItem(
                  icon: Icons.quiz_outlined,
                  label: 'FAQs',
                  sub: 'Common homeowner questions and answers',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FaqsScreen())),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: _GroupLabel('Account & membership'),
            ),
          ),
          SliverToBoxAdapter(
            child: _MenuCard(
              items: [
                _MenuItem(
                  icon: Icons.credit_card_outlined,
                  label: 'Membership & billing',
                  sub: 'Band ${membership['tier'] ?? 'D'} · ${membership['nextBilling'] ?? 'Jul 12, 2026'}',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MembershipBillingScreen())),
                ),
                _MenuItem(
                  icon: Icons.notifications_outlined,
                  label: 'Notifications',
                  sub: 'Push notification preferences',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen())),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
              child: GestureDetector(
                onTap: _handleSignOut,
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF0D5D5)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.logout, size: 18, color: Color(0xFFC23B3B)),
                      const SizedBox(width: 8),
                      Text(
                        'Sign out',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFC23B3B),
                        ),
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

class _GroupLabel extends StatelessWidget {
  final String text;
  const _GroupLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.poppins(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: _mute,
        letterSpacing: 0.7,
      ),
    );
  }
}

class _CardSurface extends StatelessWidget {
  final Widget child;

  const _CardSurface({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF2F7)),
        boxShadow: [
          BoxShadow(color: _navy.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: child,
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String value;
  final String label;
  final Color accent;

  const _MetricTile({required this.value, required this.label, this.accent = _navy});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: _pageAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (value.startsWith('★')) ...[
                Icon(Icons.star, color: accent, size: 20),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    value.substring(1).trim(),
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _navy,
                      height: 1,
                    ),
                  ),
                ),
              ] else
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                    height: 1,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: GoogleFonts.inter(fontSize: 11.5, color: _mute),
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final List<_MenuItem> items;
  const _MenuCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEEF2F7)),
          boxShadow: [
            BoxShadow(color: _navy.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: Color(0xFFEEF2F7)),
              items[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final VoidCallback onTap;
  final String? badge;
  final Color? badgeColor;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.sub,
    required this.onTap,
    this.badge,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _navyTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 19, color: _navy),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1A1A1A),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: (badgeColor ?? _orange).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge!,
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: badgeColor ?? _orange,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    sub,
                    style: GoogleFonts.inter(fontSize: 12, color: _mute),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 18, color: Color(0xFFBDCAD9)),
          ],
        ),
      ),
    );
  }
}
