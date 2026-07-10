import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:google_fonts/google_fonts.dart';
import '../theme.dart';
import '../services/contractor_service.dart';

class SunriseBackground extends StatelessWidget {
  final Widget child;
  const SunriseBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: child,
    );
  }
}

class CustomButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isFullWidth;
  final bool isSecondary;
  final bool isGhost;
  final bool isDestructive;

  const CustomButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.isFullWidth = true,
    this.isSecondary = false,
    this.isGhost = false,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final ButtonStyle style;
    final TextStyle textStyle = AppTheme.buttonStyle;

    if (isGhost) {
      style = TextButton.styleFrom(
        foregroundColor: isDestructive ? AppTheme.error : AppTheme.teal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        minimumSize: const Size(88, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      );
    } else if (isSecondary) {
      style = OutlinedButton.styleFrom(
        foregroundColor: AppTheme.navy,
        side: const BorderSide(color: AppTheme.navy, width: 2),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        minimumSize: const Size(88, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      );
    } else {
      style = ElevatedButton.styleFrom(
        backgroundColor: isDestructive ? AppTheme.error : AppTheme.orange,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        minimumSize: const Size(88, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        disabledBackgroundColor: (isDestructive ? AppTheme.error : AppTheme.orange).withOpacity(0.5),
        disabledForegroundColor: Colors.white.withOpacity(0.7),
      );
    }

    Widget child = isLoading
        ? const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          )
        : Text(
            label,
            style: isGhost
                ? textStyle.copyWith(color: isDestructive ? AppTheme.error : AppTheme.teal)
                : isSecondary
                    ? textStyle.copyWith(color: AppTheme.navy)
                    : textStyle,
          );

    if (isFullWidth) {
      child = SizedBox(
        width: double.infinity,
        child: Center(child: child),
      );
    }

    if (isGhost) {
      return TextButton(
        style: style,
        onPressed: isLoading ? null : onPressed,
        child: child,
      );
    } else if (isSecondary) {
      return OutlinedButton(
        style: style,
        onPressed: isLoading ? null : onPressed,
        child: child,
      );
    } else {
      return ElevatedButton(
        style: style,
        onPressed: isLoading ? null : onPressed,
        child: child,
      );
    }
  }
}

class StatusPill extends StatelessWidget {
  final String status;
  final bool isDisputed;
  final bool isReschedulePending;

  const StatusPill({
    super.key,
    required this.status,
    this.isDisputed = false,
    this.isReschedulePending = false,
  });

  @override
  Widget build(BuildContext context) {
    final canonicalStatus = ContractorService.canonicalWorkOrderStatus(status);
    String label = ContractorService.displayWorkOrderStatus(status);
    Color dotColor = AppTheme.mute;
    Color bgColor = AppTheme.pageAlt;
    Color textColor = AppTheme.mute;

    if (isDisputed) {
      label = 'Completed — under review';
      dotColor = AppTheme.orange;
      bgColor = AppTheme.orangeTint;
      textColor = const Color(0xFFB4540F);
    } else if (isReschedulePending) {
      label = 'Reschedule requested';
      dotColor = AppTheme.orange;
      bgColor = AppTheme.orangeTint;
      textColor = const Color(0xFFB4540F);
    } else {
      switch (canonicalStatus) {
        case 'accepted':
        case 'quote_accepted':
          label = 'Booked';
          dotColor = AppTheme.teal;
          bgColor = AppTheme.tealTint;
          textColor = const Color(0xFF1F6C8E);
          break;
        case 'dispatched':
          label = 'Quote requested';
          dotColor = AppTheme.orange;
          bgColor = AppTheme.orangeTint;
          textColor = const Color(0xFFB4540F);
          break;
        case 'quote_sent':
          label = 'Quote sent';
          dotColor = AppTheme.teal;
          bgColor = AppTheme.tealTint;
          textColor = const Color(0xFF1F6C8E);
          break;
        case 'en_route':
          label = 'En route';
          dotColor = AppTheme.teal;
          bgColor = AppTheme.tealTint;
          textColor = const Color(0xFF1F6C8E);
          break;
        case 'arrived':
          label = 'Arrived';
          dotColor = AppTheme.teal;
          bgColor = AppTheme.tealTint;
          textColor = const Color(0xFF1F6C8E);
          break;
        case 'in_progress':
          label = 'In progress';
          dotColor = AppTheme.navy;
          bgColor = AppTheme.navyTint;
          textColor = AppTheme.navy;
          break;
        case 'pending_completion':
          label = 'Wrapping up';
          dotColor = AppTheme.navy;
          bgColor = AppTheme.navyTint;
          textColor = AppTheme.navy;
          break;
        case 'completed':
          label = 'Completed';
          dotColor = AppTheme.success;
          bgColor = const Color(0xFFE6F3EA);
          textColor = const Color(0xFF1F6E36);
          break;
        case 'cancelled':
        case 'declined':
          label = 'Cancelled';
          dotColor = AppTheme.mute;
          bgColor = AppTheme.pageAlt;
          textColor = AppTheme.mute;
          break;
        case 'customer_no_show':
          label = 'Customer no-show';
          dotColor = AppTheme.mute;
          bgColor = AppTheme.pageAlt;
          textColor = AppTheme.mute;
          break;
        case 'quote_expired':
          label = 'Quote expired';
          dotColor = AppTheme.mute;
          bgColor = AppTheme.pageAlt;
          textColor = AppTheme.mute;
          break;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTheme.captionStrongStyle.copyWith(
              color: textColor,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class WorkOrderCard extends StatelessWidget {
  final Map<String, dynamic> workOrder;
  final VoidCallback onTap;
  final Widget? actionWidget;

  const WorkOrderCard({
    super.key,
    required this.workOrder,
    required this.onTap,
    this.actionWidget,
  });

  @override
  Widget build(BuildContext context) {
    final status =
        ContractorService.canonicalWorkOrderStatus(workOrder['status']);
    final service = workOrder['serviceName'] ?? 'General Service';
    final customer = workOrder['customerName'] ?? 'Customer';
    final isPm = workOrder['isPropertyManager'] == true;
    final idStr = workOrder['workOrderNumber'] ?? workOrder['number'] ?? 'TW-0000';
    final scheduledDate = workOrder['scheduledDateLabel'] ?? '';
    final isUrgent = workOrder['isUrgent'] == true;
    final isEmergency = workOrder['isEmergency'] == true;
    final isQuoteRequest = workOrder['isQuoteRequest'] == true ||
        status == 'dispatched';

    final isReschedule = workOrder['reschedulePending'] == true;
    final isAttentionRequired =
        ContractorService.isPendingWorkOrder(workOrder);

    // Accent line is orange for attention items, teal for booked, navy for in-progress/wrapping-up, green for completed, muted for cancelled
    Color accentColor = AppTheme.teal;
    if (isAttentionRequired) {
      accentColor = AppTheme.orange;
    } else if (status == 'in_progress' || status == 'pending_completion') {
      accentColor = AppTheme.navy;
    } else if (status == 'completed') {
      accentColor = AppTheme.success;
    } else if (status == 'cancelled' || status == 'customer_no_show') {
      accentColor = AppTheme.mute;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF2F7)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F1B3C6E),
            blurRadius: 8,
            offset: Offset(0, 2),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            // Side accent line
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: Container(color: accentColor),
            ),
            // Card Content
            InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            service,
                            style: AppTheme.h2Style.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.navy,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        StatusPill(
                          status: status,
                          isReschedulePending: isReschedule,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '$customer · ',
                            style: AppTheme.bodyStrongStyle.copyWith(
                              fontSize: 12.5,
                              color: const Color(0xFF33414F),
                            ),
                          ),
                          TextSpan(
                            text: isPm ? 'Property Manager' : 'Homeowner',
                            style: AppTheme.captionStyle.copyWith(
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (scheduledDate.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        scheduledDate,
                        style: AppTheme.captionStyle.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      idStr,
                      style: AppTheme.monoStyle.copyWith(
                        fontSize: 11.5,
                      ),
                    ),
                    // Chips row
                    if (isQuoteRequest || isUrgent || isEmergency) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (isQuoteRequest)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.pageAlt,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: const Color(0xFFE7EDF3)),
                              ),
                              child: Text(
                                'Quote request',
                                style: AppTheme.captionStrongStyle.copyWith(
                                  fontSize: 11,
                                  color: const Color(0xFF45525F),
                                ),
                              ),
                            ),
                          if (isEmergency)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.orangeTint,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: const Color(0xFFF6DCC2)),
                              ),
                              child: Text(
                                'Emergency · on-site within 4h',
                                style: AppTheme.captionStrongStyle.copyWith(
                                  fontSize: 11,
                                  color: const Color(0xFFB4540F),
                                ),
                              ),
                            )
                          else if (isUrgent)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.tealTint,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: const Color(0xFFCDE6F0)),
                              ),
                              child: Text(
                                'Urgent · within 24h',
                                style: AppTheme.captionStrongStyle.copyWith(
                                  fontSize: 11,
                                  color: const Color(0xFF1F6C8E),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (actionWidget != null) ...[
                      const SizedBox(height: 11),
                      Container(
                        padding: const EdgeInsets.only(top: 11),
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: Color(0xFFE7EDF3),
                              style: BorderStyle.solid,
                              width: 1,
                            ),
                          ),
                        ),
                        child: actionWidget!,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MembershipBanner extends StatelessWidget {
  final String tier;
  final String status;
  final String nextBillingDate;
  final VoidCallback onTap;

  const MembershipBanner({
    super.key,
    required this.tier,
    required this.status,
    required this.nextBillingDate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isPastDue = status.toLowerCase() == 'past_due';

    if (isPastDue) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.orangeTint,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppTheme.orange.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppTheme.orange, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Membership Past Due',
                    style: AppTheme.bodyStrongStyle.copyWith(
                      fontSize: 14,
                      color: const Color(0xFFB4540F),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Resolve payment to resume new bookings.',
                    style: AppTheme.captionStyle.copyWith(
                      fontSize: 12,
                      color: const Color(0xFFB4540F).withOpacity(0.85),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.orange,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: const Size(60, 36),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: onTap,
              child: Text(
                'Resolve',
                style: AppTheme.buttonStyle.copyWith(fontSize: 12.5),
              ),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.navy, Color(0xFF244E88)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.13),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  tier,
                  style: AppTheme.displayStyle.copyWith(
                    color: Colors.white,
                    fontSize: 16,
                  ),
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
                        'Tier $tier Membership',
                        style: AppTheme.displayStyle.copyWith(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF78DC96).withOpacity(0.22),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: AppTheme.captionStrongStyle.copyWith(
                            fontSize: 9.5,
                            color: const Color(0xFFBFF0CD),
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Renews: $nextBillingDate',
                    style: AppTheme.captionStyle.copyWith(
                      color: const Color(0xFFC5D6EC),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Colors.white,
            ),
          ],
        ),
      ),
    );
  }
}

class SegmentedControl extends StatelessWidget {
  final List<String> items;
  final List<int>? counts; // optional badged counts e.g. Pending (2)
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const SegmentedControl({
    super.key,
    required this.items,
    this.counts,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.pageAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.rule.withOpacity(0.5)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth / items.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOutCubic,
                left: selectedIndex * width,
                top: 0,
                bottom: 0,
                width: width,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.navy,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.navy.withOpacity(0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      )
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: Row(
                  children: List.generate(items.length, (index) {
                    final isSelected = index == selectedIndex;
                    final count = counts != null && counts!.length > index ? counts![index] : 0;

                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelected(index),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isSelected ? Colors.white : AppTheme.mute,
                              ),
                              child: Text(items[index]),
                            ),
                            if (count > 0) ...[
                              const SizedBox(width: 5),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.white.withOpacity(0.24) : AppTheme.orange,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '$count',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  final String value;
  final String label;

  const StatTile({
    super.key,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEEF2F7)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D1B3C6E),
            blurRadius: 5,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (value.startsWith('★') || value.startsWith('â˜…')) ...[
                const Icon(Icons.star, color: AppTheme.orange, size: 20),
                const SizedBox(width: 4),
                Text(
                  value.replaceAll('★', '').replaceAll('â˜…', '').trim(),
                  style: GoogleFonts.poppins(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navy,
                    height: 1,
                  ),
                ),
              ] else ...[
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navy,
                    height: 1,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: AppTheme.captionStyle.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class AnimatedGiftIcon extends StatefulWidget {
  final VoidCallback onTap;
  const AnimatedGiftIcon({super.key, required this.onTap});

  @override
  State<AnimatedGiftIcon> createState() => _AnimatedGiftIconState();
}

class _AnimatedGiftIconState extends State<AnimatedGiftIcon> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            double lidOpenProgress = 0.0;
            double wiggleProgress = 0.0;
            final t = _controller.value;

            if (t >= 0.0 && t < 0.15) {
              final wt = t / 0.15;
              wiggleProgress = math.sin(wt * math.pi * 6);
            } else if (t >= 0.15 && t < 0.30) {
              final ot = (t - 0.15) / 0.15;
              lidOpenProgress = Curves.easeOutBack.transform(ot);
            } else if (t >= 0.30 && t < 0.70) {
              lidOpenProgress = 1.0;
            } else if (t >= 0.70 && t < 0.85) {
              final ct = (t - 0.70) / 0.15;
              lidOpenProgress = 1.0 - Curves.easeIn.transform(ct);
            }

            return CustomPaint(
              size: const Size(26, 26),
              painter: GiftBoxPainter(
                lidOpenProgress: lidOpenProgress,
                wiggleProgress: wiggleProgress,
              ),
            );
          },
        ),
      ),
    );
  }
}

class GiftBoxPainter extends CustomPainter {
  final double lidOpenProgress; 
  final double wiggleProgress;  

  GiftBoxPainter({required this.lidOpenProgress, required this.wiggleProgress});

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    canvas.save();
    canvas.scale(w / 24.0, h / 24.0);

    if (wiggleProgress != 0) {
      canvas.translate(12, 22);
      canvas.rotate(wiggleProgress * 0.08); 
      canvas.translate(-12, -22);
    }

    final redPaint = Paint()
      ..color = const Color(0xFFD32F2F) 
      ..style = PaintingStyle.fill;

    final goldPaint = Paint()
      ..color = const Color(0xFFFFC107) 
      ..style = PaintingStyle.fill;

    final goldStrokePaint = Paint()
      ..color = const Color(0xFFFFC107)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final bodyRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(5, 11, 14, 10),
      const Radius.circular(1.2),
    );
    canvas.drawRRect(bodyRect, redPaint);

    final bodyRibbon = const Rect.fromLTWH(10.5, 11, 3, 10);
    canvas.drawRect(bodyRibbon, goldPaint);

    canvas.save();

    final double lift = lidOpenProgress * 4.0;
    final double rotate = lidOpenProgress * -0.22; 

    final double px = 17.5;
    final double py = 11.0;

    canvas.translate(px, py);
    canvas.rotate(rotate);
    canvas.translate(-px, -py - lift);

    final lidRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(3.5, 8.0, 17, 3),
      const Radius.circular(0.8),
    );
    canvas.drawRRect(lidRect, redPaint);

    final lidRibbon = const Rect.fromLTWH(10.5, 8.0, 3, 3);
    canvas.drawRect(lidRibbon, goldPaint);

    final leftLoopPath = Path()
      ..moveTo(12, 8.0)
      ..cubicTo(8, 4.0, 8, 8.0, 12, 8.0)
      ..close();
    canvas.drawPath(leftLoopPath, goldStrokePaint);

    final rightLoopPath = Path()
      ..moveTo(12, 8.0)
      ..cubicTo(16, 4.0, 16, 8.0, 12, 8.0)
      ..close();
    canvas.drawPath(rightLoopPath, goldStrokePaint);

    final knot = RRect.fromRectAndRadius(
      const Rect.fromLTWH(11.0, 7.0, 2, 1.5),
      const Radius.circular(0.5),
    );
    canvas.drawRRect(knot, goldPaint);

    canvas.restore(); 
    canvas.restore(); 
  }

  @override
  bool shouldRepaint(covariant GiftBoxPainter oldDelegate) {
    return oldDelegate.lidOpenProgress != lidOpenProgress ||
        oldDelegate.wiggleProgress != wiggleProgress;
  }
}
