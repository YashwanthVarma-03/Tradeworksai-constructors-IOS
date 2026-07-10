import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/contractor_service.dart';

const Color _navy = Color(0xFF1B3C6E);
const Color _teal = Color(0xFF2E86AB);
const Color _orange = Color(0xFFE8751A);
const Color _mute = Color(0xFF5B6573);
const Color _tealTint = Color(0xFFE6F2F7);
const Color _pageAlt = Color(0xFFF4F7FB);
const Color _rule = Color(0xFFD6DEE8);

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  int _tab = 0;
  bool _isLoading = false;
  double _average = 0.0;
  int _count = 0;
  List<Map<String, dynamic>> _reviews = [];
  List<Map<String, dynamic>> _testimonials = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final res = await ContractorService.instance.fetchReviewsBundle();
      final list = List<Map<String, dynamic>>.from(res['reviews'] ?? const []);
      final verified = <Map<String, dynamic>>[];
      final testimonials = <Map<String, dynamic>>[];
      for (final review in list) {
        final rawStars = review['rating'] ?? review['stars'] ?? 0;
        final normalized = {
          ...review,
          'id': review['id'],
          'name': (review['reviewer_name'] ?? review['name'] ?? 'Customer')
              .toString(),
          'service':
              (review['service_performed'] ?? review['service'] ?? '').toString(),
          'date': (review['review_date'] ?? review['date'] ?? '').toString(),
          'stars': rawStars is num
              ? rawStars.toInt()
              : int.tryParse(rawStars.toString()) ?? 0,
          'text': (review['review_text'] ?? review['text'] ?? '').toString(),
          'verified': review['verified'] == true,
        };
        if (normalized['verified'] == true) {
          verified.add(normalized);
        } else {
          testimonials.add(normalized);
        }
      }
      if (!mounted) return;
      setState(() {
        _average = (res['average_rating'] as num?)?.toDouble() ?? 0.0;
        _count = (res['count'] as num?)?.toInt() ?? list.length;
        _reviews = verified;
        _testimonials = testimonials;
      });
    } catch (e) {
      debugPrint('Error loading reviews: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showReviewEditor([Map<String, dynamic>? review]) async {
    final nameController =
        TextEditingController(text: (review?['name'] ?? '').toString());
    final serviceController =
        TextEditingController(text: (review?['service'] ?? '').toString());
    final dateController =
        TextEditingController(text: (review?['date'] ?? '').toString());
    final textController =
        TextEditingController(text: (review?['text'] ?? '').toString());
    final typeController = TextEditingController(
      text: (review?['reviewer_type'] ?? 'Homeowner').toString(),
    );
    int stars = (review?['stars'] as int?) ?? 5;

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
                  review == null ? 'Add review' : 'Edit review',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                  ),
                ),
                const SizedBox(height: 16),
                _Field(label: 'Reviewer name', controller: nameController),
                const SizedBox(height: 12),
                _Field(label: 'Reviewer type', controller: typeController),
                const SizedBox(height: 12),
                _Field(label: 'Service performed', controller: serviceController),
                const SizedBox(height: 12),
                _Field(
                  label: 'Review date',
                  controller: dateController,
                  hint: 'YYYY-MM-DD',
                ),
                const SizedBox(height: 12),
                Text(
                  'Rating',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _mute,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: List.generate(
                    5,
                    (index) => IconButton(
                      onPressed: () => setSheetState(() => stars = index + 1),
                      icon: Icon(
                        index < stars ? Icons.star : Icons.star_outline,
                        color: _orange,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _Field(
                  label: 'Review text',
                  controller: textController,
                  maxLines: 4,
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () async {
                    if (nameController.text.trim().isEmpty ||
                        textController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Name and review are required')),
                      );
                      return;
                    }
                    try {
                      await ContractorService.instance.saveReview(
                        reviewId: (review?['id'] as num?)?.toInt(),
                        reviewerName: nameController.text.trim(),
                        reviewText: textController.text.trim(),
                        rating: stars,
                        reviewerType: typeController.text.trim(),
                        servicePerformed: serviceController.text.trim(),
                        reviewDate: dateController.text.trim(),
                      );
                      if (!mounted) return;
                      Navigator.pop(context);
                      await _load();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            review == null ? 'Review added' : 'Review updated',
                          ),
                          backgroundColor: const Color(0xFF2F8F46),
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('Save failed: $e')));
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
                      review == null ? 'Add review' : 'Save changes',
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

  Future<void> _removeReview(Map<String, dynamic> review) async {
    final id = (review['id'] as num?)?.toInt();
    if (id == null) return;
    try {
      await ContractorService.instance.removeReview(id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Review removed'),
          backgroundColor: Color(0xFF2F8F46),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Remove failed: $e')));
    }
  }

  List<Map<String, dynamic>> get _currentList =>
      _tab == 0 ? _reviews : _testimonials;

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _reviews.isEmpty && _testimonials.isEmpty) {
      return const Scaffold(
        backgroundColor: _pageAlt,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: _pageAlt,
      body: Column(
        children: [
          _StackHeader(
            title: 'Reviews',
            trailing: GestureDetector(
              onTap: () => _showReviewEditor(),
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
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TWCard(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Column(
                              children: [
                                Text(
                                  _average == 0 ? '0.0' : _average.toStringAsFixed(1),
                                  style: GoogleFonts.poppins(
                                    fontSize: 44,
                                    fontWeight: FontWeight.w700,
                                    color: _navy,
                                    height: 1,
                                  ),
                                ),
                                Row(
                                  children: List.generate(
                                    5,
                                    (i) => Icon(
                                      i < _average.round()
                                          ? Icons.star
                                          : Icons.star_outline,
                                      size: 14,
                                      color: _orange,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$_count total',
                                  style: GoogleFonts.inter(fontSize: 11.5, color: _mute),
                                ),
                              ],
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                children: List.generate(5, (i) {
                                  final star = 5 - i;
                                  final count = _currentList
                                      .where((r) => r['stars'] == star)
                                      .length;
                                  final pct = _count == 0 ? 0.0 : count / _count;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 2),
                                    child: Row(
                                      children: [
                                        Text('$star', style: GoogleFonts.inter(fontSize: 11, color: _mute)),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(3),
                                            child: LinearProgressIndicator(
                                              value: pct,
                                              minHeight: 6,
                                              backgroundColor: const Color(0xFFE8EFF6),
                                              valueColor: const AlwaysStoppedAnimation<Color>(_teal),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        SizedBox(
                                          width: 24,
                                          child: Text('$count', style: GoogleFonts.inter(fontSize: 11, color: _mute), textAlign: TextAlign.right),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _rule),
                      ),
                      child: Row(
                        children: [
                          _Segment(
                            label: 'Verified (${_reviews.length})',
                            isActive: _tab == 0,
                            onTap: () => setState(() => _tab = 0),
                            isLeft: true,
                          ),
                          _Segment(
                            label: 'Testimonials (${_testimonials.length})',
                            isActive: _tab == 1,
                            onTap: () => setState(() => _tab = 1),
                            isLeft: false,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final review in _currentList) ...[
                      _ReviewCard(
                        review: review,
                        onEdit: () => _showReviewEditor(review),
                        onDelete: () => _removeReview(review),
                      ),
                      const SizedBox(height: 11),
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

class _ReviewCard extends StatelessWidget {
  final Map<String, dynamic> review;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ReviewCard({
    required this.review,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final rawStars = review['stars'] ?? 0;
    final stars =
        rawStars is num ? rawStars.toInt() : int.tryParse(rawStars.toString()) ?? 0;
    final verified = review['verified'] == true;
    return _TWCard(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Row(
                  children: List.generate(
                    5,
                    (i) => Icon(
                      i < stars ? Icons.star : Icons.star_outline,
                      size: 14,
                      color: _orange,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (verified)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: _tealTint,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check, size: 10, color: _teal),
                        const SizedBox(width: 3),
                        Text(
                          'Verified',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: _teal,
                          ),
                        ),
                      ],
                    ),
                  ),
                const Spacer(),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit();
                    } else if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '"${review['text']}"',
              style: GoogleFonts.inter(
                fontSize: 13.5,
                color: const Color(0xFF2A3744),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  review['name'],
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(width: 4),
                const Text('·', style: TextStyle(color: Color(0xFF9AA7B4))),
                const SizedBox(width: 4),
                Text(
                  review['service'],
                  style: GoogleFonts.inter(fontSize: 11.5, color: _mute),
                ),
                const SizedBox(width: 4),
                const Text('·', style: TextStyle(color: Color(0xFF9AA7B4))),
                const SizedBox(width: 4),
                Text(
                  review['date'],
                  style: GoogleFonts.inter(fontSize: 11.5, color: _mute),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final int maxLines;
  final String? hint;

  const _Field({
    required this.label,
    required this.controller,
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
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: _pageAlt,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final bool isLeft;
  const _Segment({required this.label, required this.isActive, required this.onTap, required this.isLeft});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isActive ? _navy : Colors.transparent,
            borderRadius: BorderRadius.only(
              topLeft: isLeft ? const Radius.circular(9) : Radius.zero,
              bottomLeft: isLeft ? const Radius.circular(9) : Radius.zero,
              topRight: isLeft ? Radius.zero : const Radius.circular(9),
              bottomRight: isLeft ? Radius.zero : const Radius.circular(9),
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: isActive ? Colors.white : _mute,
            ),
          ),
        ),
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
        boxShadow: [BoxShadow(color: _navy.withOpacity(0.07), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: child,
    );
  }
}
