import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';
import 'mock_data.dart';

typedef ContractorPostOverride = Future<http.Response> Function(
  Uri url, {
  Map<String, String>? headers,
  Object? body,
});

class ContractorApiException implements Exception {
  final int httpStatus;
  final bool success;
  final String? code;
  final String error;
  final Map<String, dynamic> raw;

  ContractorApiException({
    required this.httpStatus,
    required this.success,
    required this.error,
    required this.raw,
    this.code,
  });

  @override
  String toString() => error;
}

class ContractorService extends ChangeNotifier {
  static final ContractorService instance = ContractorService._internal();
  ContractorService._internal();

  static const String baseUrl =
      'https://us-central1-tradeworksai-senthil-dev-env.cloudfunctions.net/';
  static const String _notificationPrefsKey =
      'contractor_notification_preferences';
  final Map<String, Map<String, dynamic>> _threadCache = {};
  final Map<dynamic, Map<String, dynamic>> _workOrderCache = {};
  Map<String, dynamic>? _profileCache;
  List<Map<String, dynamic>>? _workOrdersListCache;
  Map<String, int>? _workOrderCountsCache;
  Map<String, dynamic>? _availabilityCache;
  Map<String, dynamic>? _servicesBundleCache;
  Map<String, dynamic>? _reviewsBundleCache;
  Map<String, dynamic>? _photosBundleCache;
  Map<String, dynamic>? _googleConnectionCache;
  Map<String, dynamic>? _calendarCache;
  ContractorPostOverride? _postOverride;

  String? get _userEmail => AuthService.instance.userEmail;
  bool get _isDemo => AuthService.instance.isDemoMode;

  static String canonicalWorkOrderStatus(dynamic rawStatus) {
    final status = (rawStatus ?? '').toString().trim().toLowerCase();
    switch (status) {
      case 'quote requested':
      case 'quote_requested':
        return 'dispatched';
      case 'booked':
        return 'accepted';
      case 'en route':
        return 'en_route';
      case 'on site':
        return 'arrived';
      case 'in progress':
        return 'in_progress';
      case 'pending completion':
      case 'wrapping up':
        return 'pending_completion';
      case 'no show':
      case 'customer no show':
        return 'customer_no_show';
      default:
        return status;
    }
  }

  static String displayWorkOrderStatus(dynamic rawStatus) {
    switch (canonicalWorkOrderStatus(rawStatus)) {
      case 'dispatched':
        return 'Quote requested';
      case 'quote_sent':
        return 'Quote sent';
      case 'accepted':
      case 'quote_accepted':
        return 'Booked';
      case 'en_route':
        return 'En route';
      case 'arrived':
        return 'Arrived';
      case 'in_progress':
        return 'In progress';
      case 'pending_completion':
        return 'Wrapping up';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      case 'customer_no_show':
        return 'Customer no-show';
      case 'declined':
        return 'Declined';
      case 'quote_expired':
        return 'Quote expired';
      case 'reschedule_pending':
        return 'Reschedule pending';
      default:
        final status = (rawStatus ?? '').toString().trim();
        return status.isEmpty ? 'Open' : status;
    }
  }

  static bool isPendingWorkOrder(Map<String, dynamic> workOrder) {
    final status = canonicalWorkOrderStatus(workOrder['status']);
    final reschedulePending = workOrder['reschedulePending'] == true ||
        workOrder['reschedule_pending'] == true ||
        status == 'reschedule_pending';
    return status == 'dispatched' || reschedulePending;
  }

  static bool isUpcomingWorkOrder(Map<String, dynamic> workOrder) {
    final status = canonicalWorkOrderStatus(workOrder['status']);
    if (isPendingWorkOrder(workOrder)) return false;
    return status == 'accepted' ||
        status == 'quote_accepted' ||
        status == 'en_route' ||
        status == 'arrived' ||
        status == 'in_progress' ||
        status == 'pending_completion';
  }

  static bool isPreviousWorkOrder(Map<String, dynamic> workOrder) {
    final status = canonicalWorkOrderStatus(workOrder['status']);
    return status == 'completed' ||
        status == 'cancelled' ||
        status == 'declined' ||
        status == 'customer_no_show' ||
        status == 'quote_expired';
  }

  ContractorApiException _normalizedError({
    required int httpStatus,
    required Map<String, dynamic> data,
    String? fallback,
  }) {
    return ContractorApiException(
      httpStatus: httpStatus,
      success: false,
      code: data['code']?.toString(),
      error: (data['error'] ?? data['reason'] ?? data['message'] ?? fallback ?? 'Request failed')
          .toString(),
      raw: data,
    );
  }

  Future<Map<String, dynamic>> _post(
      String endpoint, Map<String, dynamic> body) async {
    final url = Uri.parse('$baseUrl$endpoint');
    try {
      final response = await (_postOverride ?? http.post)(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (response.body.trim().isEmpty) {
        throw ContractorApiException(
          httpStatus: response.statusCode,
          success: false,
          code: null,
          error: 'Received empty response from server.',
          raw: const <String, dynamic>{},
        );
      }

      dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        throw ContractorApiException(
          httpStatus: response.statusCode,
          success: false,
          code: null,
          error: 'Invalid response format.',
          raw: {'body': response.body},
        );
      }

      final data = decoded;
      if (data is! Map<String, dynamic>) {
        throw ContractorApiException(
          httpStatus: response.statusCode,
          success: false,
          code: null,
          error: 'Invalid response format.',
          raw: {'body': response.body},
        );
      }

      if (response.statusCode >= 400 ||
          data['success'] == false ||
          data['ok'] == false) {
        throw _normalizedError(
          httpStatus: response.statusCode,
          data: data,
          fallback: 'Action failed',
        );
      }

      final success = data['success'] == true ||
          data['ok'] == true ||
          (data['success'] != false && data['ok'] != false);

      if (!success) {
        throw _normalizedError(
          httpStatus: response.statusCode,
          data: data,
          fallback: 'Action failed',
        );
      }

      return data;
    } catch (e) {
      if (kDebugMode) {
        print('ContractorService POST Error on $endpoint: $e');
      }
      rethrow;
    }
  }

  String _profileEmail() {
    final email = _userEmail;
    if (email == null || email.trim().isEmpty) {
      throw Exception('User is not authenticated');
    }
    return email.trim();
  }

  Map<String, dynamic> _normalizeProfile(Map<String, dynamic> profile) {
    final normalized = Map<String, dynamic>.from(profile);
    normalized['businessName'] =
        normalized['businessName'] ?? normalized['business_name'];
    normalized['ownerName'] = normalized['ownerName'] ?? normalized['name'];
    normalized['rating'] =
        normalized['rating'] ??
            normalized['avg_rating'] ??
            normalized['average_rating'] ??
            0.0;
    normalized['reviewCount'] =
        normalized['reviewCount'] ??
            normalized['review_count'] ??
            normalized['reviews_count'] ??
            0;
    normalized['jobsCompleted'] =
        normalized['jobsCompleted'] ?? normalized['jobs_completed'] ?? 0;
    normalized['jobsScheduled'] =
        normalized['jobsScheduled'] ?? normalized['jobs_scheduled'] ?? 0;
    normalized['avgQuoteResponse'] = normalized['avgQuoteResponse'] ??
        normalized['avg_quote_response'];
    normalized['onTimeRate'] =
        normalized['onTimeRate'] ?? normalized['on_time_rate'];
    normalized['membership'] = normalized['membership'] ??
        {
          'tier': normalized['membership_tier'] ?? 'D',
          'status': normalized['membership_status'] ?? 'active',
          'nextBilling': normalized['next_billing'] ?? 'Jul 12, 2026',
        };
    normalized['serviceCities'] =
        normalized['serviceCities'] ?? normalized['service_cities'] ?? const [];
    normalized['serviceRadius'] =
        normalized['serviceRadius'] ?? normalized['service_radius'];
    normalized['paymentMethods'] = normalized['paymentMethods'] ??
        normalized['payment_methods'] ??
        const [];
    return normalized;
  }

  Map<String, dynamic> _normalizeWorkOrder(Map<String, dynamic> order) {
    final scheduledStart = order['scheduled_start'] ??
        order['scheduledDate'] ??
        order['scheduled_date'];
    final serviceName = (order['service_category'] ??
            order['serviceDescription'] ??
            order['service_description'] ??
            order['service_name'] ??
            order['service'] ??
            'Work Order')
        .toString();
    final requester = (order['requester_name'] ??
            order['customerName'] ??
            order['customer_name'] ??
            'Customer')
        .toString();
    final street = (order['address_street'] ?? '').toString();
    final city = (order['address_city'] ?? '').toString();
    final state = (order['address_state'] ?? '').toString();
    final zip = (order['address_zip'] ?? '').toString();
    final addressParts =
        [street, city, state, zip].where((p) => p.trim().isNotEmpty).toList();
    final address = addressParts.join(', ');
    final label = scheduledStart != null
        ? scheduledStart.toString()
        : (order['dispatched_at'] ?? order['completed_at'] ?? '').toString();

    final normalized = Map<String, dynamic>.from(order);
    final photos = order['photos'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(order['photos'])
        : const <String, dynamic>{};
    final canonicalStatus = canonicalWorkOrderStatus(order['status']);
    final reschedulePending = order['reschedulePending'] == true ||
        order['reschedule_pending'] == true ||
        canonicalStatus == 'reschedule_pending';
    normalized['id'] = order['id'];
    normalized['workOrderId'] = order['id'];
    normalized['status'] = canonicalStatus;
    normalized['statusLabel'] = displayWorkOrderStatus(canonicalStatus);
    normalized['number'] =
        order['wo_number'] ?? order['number'] ?? 'TW-${order['id']}';
    normalized['workOrderNumber'] = normalized['number'];
    normalized['service'] = order['service'] ?? serviceName;
    normalized['serviceName'] = order['serviceName'] ?? serviceName;
    normalized['customerName'] = order['customerName'] ?? requester;
    normalized['address'] = order['address'] ?? address;
    normalized['schedule'] = order['schedule'] ?? label;
    normalized['scheduledDateLabel'] = order['scheduledDateLabel'] ?? label;
    normalized['scheduledStart'] = order['scheduledStart'] ??
        order['scheduled_start'] ??
        order['scheduled_date'];
    normalized['reschedulePending'] = reschedulePending;
    normalized['rate'] = order['rate'] ??
        (order['quote_amount'] != null ? '\$${order['quote_amount']}' : null);
    normalized['rateType'] =
        order['rateType'] ?? order['work_order_type'] ?? 'Quote request';
    normalized['description'] =
        order['description'] ?? order['service_description'] ?? '';
    normalized['photosBefore'] =
        List<String>.from(order['photosBefore'] ?? photos['before'] ?? const []);
    normalized['photosDuring'] =
        List<String>.from(order['photosDuring'] ?? photos['during'] ?? const []);
    normalized['photosAfter'] =
        List<String>.from(order['photosAfter'] ?? photos['after'] ?? const []);
    normalized['invoiceAmount'] =
        order['invoiceAmount'] ?? order['invoice_amount'];
    normalized['invoiceUrl'] = order['invoiceUrl'] ?? order['invoice_url'];
    normalized['quoteAmount'] = order['quoteAmount'] ?? order['quote_amount'];
    normalized['quoteScope'] = order['quoteScope'] ?? order['quote_scope'];
    normalized['quoteExpiresAt'] =
        order['quoteExpiresAt'] ?? order['quote_expires_at'];
    normalized['proposedRescheduleDate'] = order['proposedRescheduleDate'] ??
        order['proposed_reschedule_date'];
    normalized['rescheduleProposedBy'] = order['rescheduleProposedBy'] ??
        order['reschedule_proposed_by'];
    normalized['rescheduleReason'] =
        order['rescheduleReason'] ?? order['reschedule_reason'];
    normalized['photo_counts'] =
        order['photo_counts'] ?? const {'before': 0, 'during': 0, 'after': 0};
    normalized['isQuoteRequest'] = canonicalStatus == 'dispatched';
    normalized['isUrgent'] = normalized['isUrgent'] == true ||
        (order['priority'] ?? '').toString().toLowerCase() == 'urgent';
    normalized['isEmergency'] = normalized['isEmergency'] == true ||
        (order['priority'] ?? '').toString().toLowerCase() == 'emergency';
    return normalized;
  }

  Map<String, dynamic> _normalizePhoto(Map<String, dynamic> photo) {
    final normalized = Map<String, dynamic>.from(photo);
    normalized['id'] = photo['id'];
    normalized['caption'] = normalized['caption'] ?? '';
    normalized['url'] = normalized['signed_url'] ??
        normalized['url'] ??
        normalized['photo_url'];
    return normalized;
  }

  Map<String, dynamic> _normalizeReview(Map<String, dynamic> review) {
    final normalized = Map<String, dynamic>.from(review);
    normalized['id'] = review['id'];
    normalized['name'] = normalized['reviewer_name'] ?? normalized['name'];
    normalized['service'] =
        normalized['service_performed'] ?? normalized['service'];
    normalized['date'] = normalized['review_date'] ?? normalized['date'];
    normalized['stars'] = normalized['rating'] ?? normalized['stars'] ?? 0;
    normalized['text'] = normalized['review_text'] ?? normalized['text'] ?? '';
    normalized['verified'] =
        (normalized['source'] ?? '').toString().toLowerCase() == 'verified';
    return normalized;
  }

  Map<String, dynamic> _applyWorkOrderActionOverlay(
      Map<String, dynamic> wo, String action, Map<String, dynamic>? extra) {
    final updated = Map<String, dynamic>.from(wo);
    switch (action) {
      case 'mark_en_route':
        updated['status'] = 'en_route';
        updated['scheduledDateLabel'] = 'Today · En Route';
        break;
      case 'mark_arrived':
        updated['status'] = 'arrived';
        updated['scheduledDateLabel'] = 'Today · On Site';
        break;
      case 'mark_in_progress':
        updated['status'] = 'in_progress';
        updated['scheduledDateLabel'] = 'Today · In Progress';
        break;
      case 'upload_photo':
        final kind =
            (extra?['kind'] ?? extra?['photoType'] ?? 'during').toString();
        final photoUrl = (extra?['photoUrl'] ??
                'https://images.unsplash.com/photo-1581092160607-ee22621dd758?w=150')
            .toString();
        if (kind == 'before') {
          updated['photosBefore'] =
              List<String>.from(updated['photosBefore'] ?? const [])
                ..add(photoUrl);
        } else if (kind == 'after') {
          updated['photosAfter'] =
              List<String>.from(updated['photosAfter'] ?? const [])
                ..add(photoUrl);
        } else {
          updated['photosDuring'] =
              List<String>.from(updated['photosDuring'] ?? const [])
                ..add(photoUrl);
        }
        break;
      case 'upload_invoice':
        updated['invoiceAmount'] = extra?['amount'] ?? 0.0;
        updated['invoiceUrl'] = extra?['invoiceUrl'] ??
            extra?['invoice_url'] ??
            extra?['invoiceFileUrl'] ??
            updated['invoiceUrl'];
        break;
      case 'mark_complete':
        updated['status'] = 'completed';
        break;
      case 'send_quote':
        updated['status'] = 'quote_sent';
        updated['quoteAmount'] =
            extra?['quoteAmount'] ?? extra?['amount'] ?? 0.0;
        updated['quoteScope'] = extra?['quoteScope'] ?? extra?['note'] ?? '';
        updated['quoteExpiresAt'] =
            extra?['quoteExpiresAt'] ?? extra?['validUntil'];
        break;
      case 'propose_reschedule':
        updated['status'] = 'reschedule_pending';
        updated['reschedule_proposed_by'] = 'contractor';
        updated['reschedulePending'] = true;
        updated['proposed_reschedule_date'] = extra?['proposedDate'];
        updated['reschedule_reason'] = extra?['reason'];
        updated['proposedTime'] =
            extra?['slotStart'] ?? extra?['proposedStart'] ?? 'Proposed slot';
        break;
      case 'respond_reschedule':
        final decision = (extra?['decision'] ??
                ((extra?['accept'] == true) ? 'accept' : 'decline'))
            .toString();
        updated['status'] = decision == 'accept'
            ? 'accepted'
            : (updated['status'] ?? 'accepted');
        updated['reschedulePending'] = false;
        updated['reschedule_proposed_by'] = null;
        updated['proposedTime'] = null;
        updated['reschedule_accepted'] = decision == 'accept';
        break;
      case 'mark_customer_no_show':
        updated['status'] = 'customer_no_show';
        break;
      case 'cancel_booking':
        updated['status'] = 'cancelled';
        break;
    }
    return updated;
  }

  Map<String, dynamic>? get currentProfile =>
      _profileCache == null ? null : Map<String, dynamic>.from(_profileCache!);

  List<Map<String, dynamic>>? get currentWorkOrders {
    final cached = _workOrdersListCache;
    if (cached == null) return null;
    return cached
        .map((order) {
          final overlay = _workOrderCache[order['id']];
          return overlay == null
              ? Map<String, dynamic>.from(order)
              : _normalizeWorkOrder({...order, ...overlay});
        })
        .toList();
  }

  Map<String, int>? get currentWorkOrderCounts {
    if (_workOrderCountsCache != null) {
      return Map<String, int>.from(_workOrderCountsCache!);
    }
    final workOrders = currentWorkOrders;
    if (workOrders == null) return null;
    return {
      'pending': workOrders.where(isPendingWorkOrder).length,
      'upcoming': workOrders.where(isUpcomingWorkOrder).length,
      'previous': workOrders.where(isPreviousWorkOrder).length,
    };
  }

  Map<String, dynamic>? get currentAvailability => _availabilityCache == null
      ? null
      : Map<String, dynamic>.from(_availabilityCache!);

  Map<String, dynamic>? get currentCalendar =>
      _calendarCache == null ? null : Map<String, dynamic>.from(_calendarCache!);

  Map<String, dynamic>? get currentReviewsBundle => _reviewsBundleCache == null
      ? null
      : Map<String, dynamic>.from(_reviewsBundleCache!);

  Map<String, dynamic>? get currentGoogleConnection =>
      _googleConnectionCache == null
          ? null
          : Map<String, dynamic>.from(_googleConnectionCache!);

  Map<String, dynamic> _normalizeCalendarBlock(Map<String, dynamic> block) {
    final normalized = Map<String, dynamic>.from(block);
    normalized['id'] = normalized['id'] ?? normalized['blockId'];
    normalized['title'] = normalized['title'] ??
        normalized['reason'] ??
        normalized['label'] ??
        'Blocked time';
    normalized['start'] = normalized['start'] ??
        normalized['startsAt'] ??
        normalized['starts_at'] ??
        '';
    normalized['end'] =
        normalized['end'] ?? normalized['endsAt'] ?? normalized['ends_at'] ?? '';
    return normalized;
  }

  List<Map<String, dynamic>>? get currentThreads {
    final workOrders = currentWorkOrders;
    if (workOrders == null) return null;

    final generated = workOrders
        .where((order) => (order['status'] ?? '').toString() != 'quote_expired')
        .map((order) {
      final threadId = 'thread-${order['id']}';
      final cached = _threadCache[threadId];
      final status = (order['status'] ?? '').toString();
      final customerName = (order['customerName'] ?? 'Customer').toString();
      final serviceName =
          (order['serviceName'] ?? order['service'] ?? 'Work Order').toString();
      final List<Map<String, dynamic>> baseMessages =
          cached?['messages'] is List
              ? List<Map<String, dynamic>>.from(cached!['messages'])
              : [
                  {
                    'sender': 'system',
                    'text': 'Booked',
                    'time': order['scheduledDateLabel'] ?? 'Recently',
                  },
                ];

      final thread = <String, dynamic>{
        'id': threadId,
        'workOrderId': order['id'],
        'customerName': customerName,
        'serviceName': serviceName,
        'status': status,
        'unread': cached?['unread'] ?? false,
        'messages': baseMessages,
      };

      final lastMessage = baseMessages.isNotEmpty ? baseMessages.last : null;
      thread['lastMessage'] =
          (lastMessage?['text'] ?? 'Open thread').toString();
      thread['lastMessageTime'] =
          (lastMessage?['time'] ?? order['scheduledDateLabel'] ?? '')
              .toString();

      _threadCache[threadId] = Map<String, dynamic>.from(thread);
      return thread;
    }).toList();

    generated.sort((a, b) {
      final aUnread = a['unread'] == true ? 1 : 0;
      final bUnread = b['unread'] == true ? 1 : 0;
      return bUnread.compareTo(aUnread);
    });

    return generated;
  }

  void _cacheProfile(Map<String, dynamic> profile) {
    _profileCache = Map<String, dynamic>.from(profile);
  }

  void _cacheWorkOrders(List<Map<String, dynamic>> workOrders) {
    _workOrdersListCache =
        workOrders.map((order) => Map<String, dynamic>.from(order)).toList();
    _workOrderCountsCache = {
      'pending': workOrders.where(isPendingWorkOrder).length,
      'upcoming': workOrders.where(isUpcomingWorkOrder).length,
      'previous': workOrders.where(isPreviousWorkOrder).length,
    };
  }

  Future<Map<String, dynamic>> _fetchWorkOrdersResponse({String? tab}) async {
    return _post('contractor-work-orders-list-v2-supabase', {
      'contractorEmail': _profileEmail(),
      if (tab != null) 'tab': tab,
    });
  }

  List<Map<String, dynamic>> _extractWorkOrdersFromResponse(
    Map<String, dynamic> response, {
    String? tab,
  }) {
    if (response['tabs'] is Map) {
      final tabs = Map<String, dynamic>.from(response['tabs']);
      if (tab != null) {
        return List<Map<String, dynamic>>.from(
          (tabs[tab] as List? ?? const [])
              .map((order) => _normalizeWorkOrder(Map<String, dynamic>.from(order))),
        );
      }

      final byId = <dynamic, Map<String, dynamic>>{};
      for (final value in tabs.values) {
        if (value is! List) continue;
        for (final order in value) {
          final normalized = _normalizeWorkOrder(Map<String, dynamic>.from(order));
          byId[normalized['id']] = normalized;
        }
      }
      return byId.values.toList();
    }

    return List<Map<String, dynamic>>.from(
      ((response['workOrders'] ?? response['work_orders'] ?? const []) as List)
          .map((order) => _normalizeWorkOrder(Map<String, dynamic>.from(order))),
    );
  }

  Map<String, dynamic> _prepareWorkOrderActionPayload(
    String action,
    Map<String, dynamic>? extra,
  ) {
    final input = Map<String, dynamic>.from(extra ?? const <String, dynamic>{});
    switch (action) {
      case 'send_quote':
        return {
          'quoteAmount': input['quoteAmount'] ?? input['amount'],
          'quoteScope': input['quoteScope'] ?? input['note'],
          'quoteExpiresAt': input['quoteExpiresAt'] ?? input['validUntil'],
        }..removeWhere((key, value) => value == null);
      case 'propose_reschedule':
        final proposedDate = input['proposedDate'] ??
            input['proposed_date'] ??
            (() {
              final raw = input['proposedStart'] ?? input['slotStart'];
              if (raw == null) return null;
              final text = raw.toString();
              return text.length >= 10 ? text.substring(0, 10) : text;
            })();
        return {
          'proposedDate': proposedDate,
          'reason': input['reason'],
        }..removeWhere((key, value) => value == null || value.toString().trim().isEmpty);
      case 'respond_reschedule':
        final decision = input['decision'] ??
            ((input['accept'] == true) ? 'accept' : 'decline');
        return {'decision': decision};
      case 'mark_customer_no_show':
        return {
          'note': input['note'] ?? input['reason'],
        }..removeWhere((key, value) => value == null || value.toString().trim().isEmpty);
      default:
        return input;
    }
  }

  Future<Map<String, dynamic>> _fetchWorkOrdersTab(String tab) async {
    final response = await _fetchWorkOrdersResponse(tab: tab);
    final list = _extractWorkOrdersFromResponse(response, tab: tab);
    return {
      'counts': Map<String, dynamic>.from(response['counts'] ?? const {}),
      'workOrders': list,
    };
  }

  Future<Map<String, int>> fetchWorkOrderCounts() async {
    final cachedCounts = currentWorkOrderCounts;
    if (cachedCounts != null) return cachedCounts;
    if (_isDemo) {
      final workOrders =
          List<Map<String, dynamic>>.from(MockData.instance.workOrders);
      int countFor(bool Function(Map<String, dynamic>) test) =>
          workOrders.where(test).length;
      return {
        'pending': countFor((w) =>
            (w['status'] ?? '').toString() == 'dispatched' ||
            w['reschedulePending'] == true),
        'upcoming': countFor((w) {
          final status = (w['status'] ?? '').toString();
          return status == 'accepted' ||
              status == 'quote_accepted' ||
              status == 'en_route' ||
              status == 'arrived' ||
              status == 'in_progress' ||
              status == 'pending_completion';
        }),
        'previous': countFor((w) {
          final status = (w['status'] ?? '').toString();
          return status == 'completed' ||
              status == 'cancelled' ||
              status == 'declined' ||
              status == 'customer_no_show' ||
              status == 'quote_expired';
        }),
      };
    }

    final response = await _fetchWorkOrdersResponse();
    if (response['tabs'] is Map) {
      return {
        'pending': _extractWorkOrdersFromResponse(response, tab: 'pending').length,
        'upcoming': _extractWorkOrdersFromResponse(response, tab: 'upcoming').length,
        'previous': _extractWorkOrdersFromResponse(response, tab: 'previous').length,
      };
    }

    final pending = await _fetchWorkOrdersTab('pending');
    final upcoming = await _fetchWorkOrdersTab('upcoming');
    final previous = await _fetchWorkOrdersTab('previous');
    return {
      'pending': (pending['workOrders'] as List).length,
      'upcoming': (upcoming['workOrders'] as List).length,
      'previous': (previous['workOrders'] as List).length,
    };
  }

  // C1: Fetch Profile (contractor-profile-get-v2-supabase)
  Future<Map<String, dynamic>> fetchProfile() async {
    if (_profileCache != null) {
      return {
        'success': true,
        'profile': Map<String, dynamic>.from(_profileCache!),
      };
    }
    if (_isDemo) {
      await Future.delayed(const Duration(milliseconds: 300));
      return {'success': true, 'profile': MockData.instance.profile};
    }

    final res = await _post('contractor-profile-get-v2-supabase', {
      'contractorEmail': _profileEmail(),
    });
    if (res['profile'] is Map) {
      res['profile'] =
          _normalizeProfile(Map<String, dynamic>.from(res['profile']));
      _cacheProfile(Map<String, dynamic>.from(res['profile']));
    }
    return res;
  }

  // C2: Update Profile (contractor-profile-update-v2-supabase)
  Future<Map<String, dynamic>> updateProfile({
    required String section,
    required Map<String, dynamic> payload,
  }) async {
    if (_isDemo) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (section == 'about') {
        MockData.instance.profile.addAll(payload);
      } else if (section == 'faqs') {
        MockData.instance.profile['faqs'] = payload['faqs'];
      } else {
        MockData.instance.profile[section] = payload;
      }
      notifyListeners();
      return {'success': true};
    }

    final email = _userEmail;
    if (email == null) throw Exception('User is not authenticated');
    final body = {
      'contractorEmail': email,
      'section': section,
      'payload': payload,
    };
    final res = await _post('contractor-profile-update-v2-supabase', body);
    if (res['profile'] is Map<String, dynamic>) {
      res['profile'] =
          _normalizeProfile(Map<String, dynamic>.from(res['profile']));
      _cacheProfile(Map<String, dynamic>.from(res['profile']));
    } else if (_profileCache != null) {
      final updated = Map<String, dynamic>.from(_profileCache!);
      switch (section) {
        case 'about':
          updated.addAll(payload);
          break;
        case 'payment_methods':
          updated['payment_methods'] = payload['payment_methods'];
          updated['paymentMethods'] = payload['payment_methods'];
          break;
        case 'hours':
          updated['business_hours'] = payload['business_hours'];
          break;
        case 'faqs':
          updated['faqs'] = payload['faqs'] ?? const [];
          break;
        default:
          updated.addAll(payload);
      }
      _cacheProfile(_normalizeProfile(updated));
    }
    notifyListeners();
    return res;
  }

  Future<Map<String, dynamic>> updateServiceArea({
    required List<String> serviceCities,
    required int serviceRadius,
  }) async {
    return updateProfile(
      section: 'about',
      payload: {
        'service_cities': serviceCities,
        'service_radius': serviceRadius,
      },
    );
  }

  Future<Map<String, dynamic>> uploadProfileImage({
    required String fileBase64,
    required String fileName,
    required String mimeType,
  }) async {
    return updateProfile(
      section: 'profile_image',
      payload: {
        'fileBase64': fileBase64,
        'fileName': fileName,
        'mimeType': mimeType,
      },
    );
  }

  // C3: Fetch Work Orders (contractor-work-orders-list-v2-supabase)
  Future<List<Map<String, dynamic>>> fetchWorkOrders() async {
    final cached = currentWorkOrders;
    if (cached != null) return cached;
    if (_isDemo) {
      await Future.delayed(const Duration(milliseconds: 200));
      return List<Map<String, dynamic>>.from(MockData.instance.workOrders);
    }

    final byId = <dynamic, Map<String, dynamic>>{};
    final response = await _fetchWorkOrdersResponse();
    final allOrders = _extractWorkOrdersFromResponse(response);
    if (allOrders.isNotEmpty) {
      for (final order in allOrders) {
        final cached = _workOrderCache[order['id']];
        byId[order['id']] = cached != null
            ? _normalizeWorkOrder({...order, ...cached})
            : order;
      }
    } else {
      const tabs = <String>['pending', 'upcoming', 'previous'];
      for (final tab in tabs) {
        final tabResponse = await _fetchWorkOrdersTab(tab);
        for (final order in (tabResponse['workOrders'] as List)
            .cast<Map<String, dynamic>>()) {
          final cached = _workOrderCache[order['id']];
          byId[order['id']] = cached != null
              ? _normalizeWorkOrder({...order, ...cached})
              : order;
        }
      }
    }
    final combined = byId.values.toList();
    combined.sort((a, b) {
      final aLabel = (a['scheduledDateLabel'] ?? '').toString();
      final bLabel = (b['scheduledDateLabel'] ?? '').toString();
      return bLabel.compareTo(aLabel);
    });
    _cacheWorkOrders(combined);
    return combined;
  }

  // C4: Work Order Actions (contractor-work-orders-action-v2-supabase)
  // Verbs: mark_en_route, mark_arrived, mark_in_progress, upload_photo, upload_invoice, mark_complete,
  //        send_quote, propose_reschedule, respond_reschedule, mark_customer_no_show, cancel_booking
  Future<Map<String, dynamic>> performWorkOrderAction({
    required int workOrderId,
    required String action,
    Map<String, dynamic>? extra,
  }) async {
    if (_isDemo) {
      await Future.delayed(const Duration(milliseconds: 400));

      // Update local state for work orders
      final woIndex = MockData.instance.workOrders
          .indexWhere((w) => w['id'] == workOrderId);
      if (woIndex != -1) {
        final wo =
            Map<String, dynamic>.from(MockData.instance.workOrders[woIndex]);

        switch (action) {
          case 'mark_en_route':
            wo['status'] = 'en_route';
            wo['scheduledDateLabel'] = 'Today · En Route';
            break;
          case 'mark_arrived':
            wo['status'] = 'arrived';
            wo['scheduledDateLabel'] = 'Today · On Site';
            break;
          case 'mark_in_progress':
            wo['status'] = 'in_progress';
            wo['scheduledDateLabel'] = 'Today · In Progress';
            break;
          case 'upload_photo':
            final kind = extra?['kind'] ?? extra?['photoType'] ?? 'during';
            final photoUrl = extra?['photoUrl'] ??
                'https://images.unsplash.com/photo-1581092160607-ee22621dd758?w=150';
            if (kind == 'before') {
              wo['photosBefore'] = List<String>.from(wo['photosBefore'])
                ..add(photoUrl);
            } else if (kind == 'after') {
              wo['photosAfter'] = List<String>.from(wo['photosAfter'])
                ..add(photoUrl);
            } else {
              wo['photosDuring'] = List<String>.from(wo['photosDuring'])
                ..add(photoUrl);
            }
            break;
          case 'upload_invoice':
            wo['invoiceAmount'] = extra?['amount'] ?? 0.0;
            wo['invoiceUrl'] = extra?['invoiceUrl'] ??
                extra?['invoiceFileUrl'] ??
                'https://tradeworksai.com/invoices/inv-$workOrderId.pdf';
            break;
          case 'mark_complete':
            // Verify photos & invoice before completion
            final hasBefore = (wo['photosBefore'] as List).isNotEmpty;
            final hasAfter = (wo['photosAfter'] as List).isNotEmpty;
            if (!hasBefore || !hasAfter) {
              throw Exception(
                  'Gated check failed: Before and After photos are required to complete.');
            }
            wo['status'] = 'completed';
            break;
          case 'send_quote':
            wo['status'] = 'quote_sent';
            wo['quoteAmount'] = extra?['amount'] ?? 0.0;
            wo['quoteNotes'] = extra?['note'] ?? '';
            break;
          case 'propose_reschedule':
            wo['status'] = 'reschedule_pending';
            wo['reschedule_proposed_by'] = 'contractor';
            wo['reschedulePending'] = true;
            wo['proposedTime'] = extra?['slotStart'] ?? 'Pro proposed slot';
            break;
          case 'respond_reschedule':
            final accept = extra?['accept'] == true;
            wo['reschedulePending'] = false;
            wo['status'] = 'accepted';
            wo['reschedule_proposed_by'] = null;
            if (accept) {
              wo['scheduledDateLabel'] =
                  'Scheduled: ${wo['proposedTime'] ?? 'New time slot'}';
            }
            break;
          case 'mark_customer_no_show':
            wo['status'] = 'customer_no_show';
            break;
          case 'cancel_booking':
            wo['status'] = 'cancelled';
            break;
        }

        MockData.instance.workOrders[woIndex] = wo;

        // Also update message threads status
        final threadIndex = MockData.instance.threads
            .indexWhere((t) => t['workOrderId'] == workOrderId);
        if (threadIndex != -1) {
          MockData.instance.threads[threadIndex]['status'] = wo['status'];
          if (action == 'mark_en_route') {
            MockData.instance.threads[threadIndex]['messages'].add({
              'sender': 'pro',
              'text': 'I am en route now and should be there shortly.',
              'time': 'Just now'
            });
            MockData.instance.threads[threadIndex]['lastMessage'] =
                'I am en route now and should be there shortly.';
            MockData.instance.threads[threadIndex]['lastMessageTime'] =
                'Just now';
          }
        }
      }
      notifyListeners();
      return {'success': true};
    }

    final email = _profileEmail();
    final payload = _prepareWorkOrderActionPayload(action, extra);
    final body = {
      'contractorEmail': email,
      'workOrderId': workOrderId,
      'action': action,
      'payload': payload,
    };
    final res = await _post(
      'contractor-work-orders-action-v2-supabase',
      body,
    );
    final current =
        _workOrderCache[workOrderId] ?? <String, dynamic>{'id': workOrderId};
    final overlayPayload = <String, dynamic>{
      ...?extra,
      ...payload,
      if (res['photoUrl'] != null) 'photoUrl': res['photoUrl'],
      if (res['invoiceUrl'] != null) 'invoiceUrl': res['invoiceUrl'],
      if (res['invoice_url'] != null) 'invoice_url': res['invoice_url'],
      if (res['invoiceAmount'] != null) 'amount': res['invoiceAmount'],
      if (res['invoice_amount'] != null) 'amount': res['invoice_amount'],
      if (res['newStatus'] != null) 'newStatus': res['newStatus'],
    };
    _workOrderCache[workOrderId] =
        _applyWorkOrderActionOverlay(current, action, overlayPayload);
    final cachedOrders = currentWorkOrders;
    if (cachedOrders != null) {
      _cacheWorkOrders(cachedOrders);
    }
    notifyListeners();
    return res;
  }

  // C5: Fetch Calendar (contractor-calendar-list-v2-supabase)
  Future<Map<String, dynamic>> fetchCalendar(
      String fromDate, String toDate) async {
    if (_calendarCache != null) {
      return Map<String, dynamic>.from(_calendarCache!);
    }
    if (_isDemo) {
      await Future.delayed(const Duration(milliseconds: 200));
      return {
        'success': true,
        'blocks': MockData.instance.calendarBlocks,
        'jobs': MockData.instance.workOrders
            .where((w) =>
                w['status'] == 'accepted' || w['status'] == 'in_progress')
            .toList(),
      };
    }

    final email = _userEmail;
    if (email == null) throw Exception('User is not authenticated');
    final res = await _post('contractor-calendar-list-v2-supabase', {
      'contractorEmail': email,
      'fromDate': fromDate,
      'toDate': toDate,
    });
    if (res['jobs'] is List) {
      res['jobs'] = List<Map<String, dynamic>>.from(
        (res['jobs'] as List)
            .map((job) => _normalizeWorkOrder(Map<String, dynamic>.from(job))),
      );
    }
    if (res['blocks'] is List) {
      res['blocks'] = List<Map<String, dynamic>>.from(
        (res['blocks'] as List).map(
          (block) => _normalizeCalendarBlock(Map<String, dynamic>.from(block)),
        ),
      );
    }
    _calendarCache = Map<String, dynamic>.from(res);
    return res;
  }

  // C6: Calendar Actions (contractor-calendar-action-v2-supabase)
  // Actions: add_block, remove_block, update_settings, pause_bookings, resume_bookings
  Future<Map<String, dynamic>> performCalendarAction({
    required String action,
    Map<String, dynamic>? extra,
  }) async {
    if (_isDemo) {
      await Future.delayed(const Duration(milliseconds: 300));
      switch (action) {
        case 'add_block':
          MockData.instance.calendarBlocks.add({
            'id': 'block-${DateTime.now().millisecondsSinceEpoch}',
            'title': extra?['title'] ?? 'Time Block',
            'start': extra?['start'] ?? extra?['startsAt'] ?? '',
            'end': extra?['end'] ?? extra?['endsAt'] ?? '',
          });
          break;
        case 'remove_block':
          final id = extra?['id'] ?? extra?['blockId'];
          MockData.instance.calendarBlocks.removeWhere((b) => b['id'] == id);
          break;
        case 'update_settings':
          if (extra != null) {
            MockData.instance.availability.addAll(extra);
          }
          break;
        case 'pause_bookings':
          MockData.instance.availability['isAcceptingBookings'] = false;
          break;
        case 'resume_bookings':
          MockData.instance.availability['isAcceptingBookings'] = true;
          break;
      }
      notifyListeners();
      return {'success': true};
    }

    final email = _userEmail;
    if (email == null) throw Exception('User is not authenticated');

    if (action == 'update_settings' && extra != null) {
      // Split setting updates and business hours updates
      final Map<String, dynamic> payload = {};
      if (extra.containsKey('bufferMinutes')) {
        payload['buffer_minutes'] = extra['bufferMinutes'];
      }
      if (extra.containsKey('minimumNoticeHours')) {
        payload['min_notice_standard_minutes'] =
            (extra['minimumNoticeHours'] as num).toInt() * 60;
      }
      if (extra.containsKey('concurrentCapacity')) {
        payload['concurrent_capacity'] = extra['concurrentCapacity'];
      }
      if (extra.containsKey('slotGranularity')) {
        payload['slot_granularity_minutes'] = extra['slotGranularity'];
      }
      if (extra.containsKey('emergencyEnabled')) {
        payload['offers_emergency_service'] = extra['emergencyEnabled'];
      }
      if (extra.containsKey('emergencySurcharge')) {
        payload['emergency_surcharge_amount'] = extra['emergencySurcharge'];
      }

      // Update calendar settings
      final res = await _post('contractor-calendar-action-v2-supabase', {
        'contractorEmail': email,
        'action': 'update_settings',
        'payload': payload,
      });

      // Update business hours if present
      final workingHours = extra['workingHours'] as Map<String, dynamic>?;
      if (workingHours != null) {
        final Map<String, dynamic> businessHours = {};
        workingHours.forEach((day, settings) {
          businessHours[day] = {
            'open': settings['start'] ?? '08:00',
            'close': settings['end'] ?? '17:00',
            'closed': settings['enabled'] != true,
          };
        });
        await _post('contractor-profile-update-v2-supabase', {
          'contractorEmail': email,
          'section': 'hours',
          'payload': {'business_hours': businessHours},
        });
      }
      _calendarCache = null;
      _availabilityCache = null;
      notifyListeners();
      return res;
    }

    // Default other actions (add_block, remove_block, pause_bookings, resume_bookings)
    final payload = Map<String, dynamic>.from(extra ?? {});
    if (action == 'remove_block') {
      final blockId = payload['blockId'] ?? payload['id'];
      payload
        ..remove('id')
        ..['blockId'] = blockId;
    }
    final body = {
      'contractorEmail': email,
      'action': action,
      'payload': payload,
    };
    final res = await _post('contractor-calendar-action-v2-supabase', body);
    switch (action) {
      case 'add_block':
        final blockSource = res['block'] is Map<String, dynamic>
            ? Map<String, dynamic>.from(res['block'])
            : <String, dynamic>{
                'id': res['blockId'] ??
                    'block-${DateTime.now().millisecondsSinceEpoch}',
                ...payload,
              };
        final normalizedBlock = _normalizeCalendarBlock(blockSource);
        if (_calendarCache != null) {
          final blocks = List<Map<String, dynamic>>.from(
            _calendarCache!['blocks'] ?? const [],
          )..add(normalizedBlock);
          _calendarCache = {
            ..._calendarCache!,
            'blocks': blocks,
          };
        }
        break;
      case 'remove_block':
        final blockId = payload['blockId'];
        if (_calendarCache != null && blockId != null) {
          final blocks = List<Map<String, dynamic>>.from(
            _calendarCache!['blocks'] ?? const [],
          )..removeWhere((block) => block['id'] == blockId);
          _calendarCache = {
            ..._calendarCache!,
            'blocks': blocks,
          };
        }
        break;
      case 'pause_bookings':
      case 'resume_bookings':
        _availabilityCache = {
          ...?_availabilityCache,
          'isAcceptingBookings': action == 'resume_bookings',
        };
        break;
      default:
        _calendarCache = null;
        _availabilityCache = null;
        break;
    }
    notifyListeners();
    return res;
  }

  // C7: Fetch Availability (contractor-availability-get-v2-supabase)
  Future<Map<String, dynamic>> fetchAvailability() async {
    if (_availabilityCache != null) {
      return {
        'success': true,
        'availability': Map<String, dynamic>.from(_availabilityCache!),
      };
    }
    if (_isDemo) {
      await Future.delayed(const Duration(milliseconds: 200));
      return {'success': true, 'availability': MockData.instance.availability};
    }

    final email = _userEmail;
    if (email == null) throw Exception('User is not authenticated');

    final now = DateTime.now();
    final todayStr =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    final response = await _post('contractor-calendar-list-v2-supabase', {
      'contractorEmail': email,
      'fromDate': todayStr,
      'toDate': todayStr,
    });

    final settings = response['settings'] ?? {};
    final businessHours = response['business_hours'] ?? {};

    final Map<String, dynamic> workingHours = {};
    final days = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    for (final day in days) {
      final dayBh = businessHours[day] ?? {};
      final isClosed = dayBh['closed'] == true;
      workingHours[day] = {
        'enabled': !isClosed,
        'start': dayBh['open'] ?? '08:00',
        'end': dayBh['close'] ?? '17:00',
      };
    }

    final availability = {
      'bufferMinutes': settings['buffer_minutes'] ?? 30,
      'minimumNoticeHours':
          ((settings['min_notice_standard_minutes'] ?? 120) / 60).round(),
      'concurrentCapacity': settings['concurrent_capacity'] ?? 1,
      'slotGranularity': settings['slot_granularity_minutes'] ?? 30,
      'emergencyEnabled': settings['offers_emergency_service'] == true,
      'emergencySurcharge':
          (settings['emergency_surcharge_amount'] ?? 50.0).toDouble(),
      'workingHours': workingHours,
      'isAcceptingBookings': settings['is_accepting_bookings'] ?? true,
    };

    final result = {
      'success': true,
      'availability': availability,
    };
    _availabilityCache = Map<String, dynamic>.from(availability);
    return result;
  }

  // C10: Services bundle (list_services)
  Future<Map<String, dynamic>> fetchServicesBundle() async {
    if (_servicesBundleCache != null) {
      return Map<String, dynamic>.from(_servicesBundleCache!);
    }
    if (_isDemo) {
      await Future.delayed(const Duration(milliseconds: 250));
      return {
        'success': true,
        'service_intro': MockData.instance.profile['service_intro'],
        'catalog': const [],
        'enabledServices': const [],
      };
    }

    final res = await _post('contractor-services-list-v2-supabase', {
      'contractorEmail': _profileEmail(),
    });
    _servicesBundleCache = Map<String, dynamic>.from(res);
    return res;
  }

  Future<Map<String, dynamic>> updateServiceIntro(String intro) async {
    if (_isDemo) {
      MockData.instance.profile['service_intro'] = intro;
      notifyListeners();
      return {'success': true, 'service_intro': intro};
    }
    final res = await _post('contractor-services-action-v2-supabase', {
      'contractorEmail': _profileEmail(),
      'action': 'update_intro',
      'payload': {'service_intro': intro},
    });
    _servicesBundleCache = null;
    notifyListeners();
    return res;
  }

  Future<Map<String, dynamic>> saveService({
    int? contractorServiceId,
    required int serviceId,
    required double rateAmount,
    String? rateUnit,
    String? rateDescription,
    double? minCharge,
    bool isBookNowEnabled = false,
    String? notes,
    int? sortOrder,
  }) async {
    final payload = {
      'service_id': serviceId,
      'rate_amount': rateAmount,
      'rate_unit': rateUnit,
      'rate_description': rateDescription,
      'min_charge': minCharge,
      'is_book_now_enabled': isBookNowEnabled,
      'notes': notes,
      'sort_order': sortOrder,
    };
    if (_isDemo) {
      return {'success': true, 'contractor_service': payload};
    }
    final action =
        contractorServiceId == null ? 'add_service' : 'update_service';
    final body = <String, dynamic>{
      'contractorEmail': _profileEmail(),
      'action': action,
      'payload': {
        ...payload,
        if (contractorServiceId != null)
          'contractor_service_id': contractorServiceId
      },
    };
    final res = await _post('contractor-services-action-v2-supabase', body);
    _servicesBundleCache = null;
    notifyListeners();
    return res;
  }

  Future<Map<String, dynamic>> removeService(int contractorServiceId) async {
    if (_isDemo) {
      return {'success': true, 'removed_id': contractorServiceId};
    }
    final res = await _post('contractor-services-action-v2-supabase', {
      'contractorEmail': _profileEmail(),
      'action': 'remove_service',
      'payload': {'contractor_service_id': contractorServiceId},
    });
    _servicesBundleCache = null;
    notifyListeners();
    return res;
  }

  Future<Map<String, dynamic>> reorderServices(List<int> orderedIds) async {
    if (_isDemo) {
      return {'success': true, 'count': orderedIds.length};
    }
    throw UnsupportedError(
      'The deployed contractor services API does not expose a reorder action.',
    );
  }

  // C11: Reviews
  Future<Map<String, dynamic>> fetchReviewsBundle() async {
    if (_reviewsBundleCache != null) {
      return Map<String, dynamic>.from(_reviewsBundleCache!);
    }
    if (_isDemo) {
      await Future.delayed(const Duration(milliseconds: 200));
      final demoReviews = List<Map<String, dynamic>>.from(
          MockData.instance.profile['reviews'] ?? []);
      return {
        'success': true,
        'reviews': demoReviews,
        'count': demoReviews.length,
        'average_rating': 4.9,
      };
    }
    final res = await _post('contractor-reviews-list-v2-supabase', {
      'contractorEmail': _profileEmail(),
    });
    if (res['reviews'] is List) {
      res['reviews'] = List<Map<String, dynamic>>.from(
        (res['reviews'] as List)
            .map((r) => _normalizeReview(Map<String, dynamic>.from(r))),
      );
    }
    _reviewsBundleCache = Map<String, dynamic>.from(res);
    return res;
  }

  Future<Map<String, dynamic>> saveReview({
    int? reviewId,
    required String reviewerName,
    required String reviewText,
    required int rating,
    String? reviewerType,
    String? servicePerformed,
    String? reviewDate,
  }) async {
    final action = reviewId == null ? 'add_review' : 'update_review';
    final payload = {
      if (reviewId != null) 'review_id': reviewId,
      'reviewer_name': reviewerName,
      'review_text': reviewText,
      'rating': rating,
      'reviewer_type': reviewerType,
      'service_performed': servicePerformed,
      'review_date': reviewDate,
    };
    if (_isDemo) {
      return {'success': true, 'action': action};
    }
    final res = await _post('contractor-reviews-action-v2-supabase', {
      'contractorEmail': _profileEmail(),
      'action': action,
      'payload': payload,
    });
    _reviewsBundleCache = null;
    notifyListeners();
    return res;
  }

  Future<Map<String, dynamic>> removeReview(int reviewId) async {
    if (_isDemo) {
      return {'success': true, 'removed_id': reviewId};
    }
    final res = await _post('contractor-reviews-action-v2-supabase', {
      'contractorEmail': _profileEmail(),
      'action': 'remove_review',
      'payload': {'review_id': reviewId},
    });
    _reviewsBundleCache = null;
    notifyListeners();
    return res;
  }

  // C12: Photos
  Future<Map<String, dynamic>> fetchPhotosBundle() async {
    if (_photosBundleCache != null) {
      return Map<String, dynamic>.from(_photosBundleCache!);
    }
    if (_isDemo) {
      await Future.delayed(const Duration(milliseconds: 200));
      return {
        'success': true,
        'photos': List<Map<String, dynamic>>.from(
            MockData.instance.profile['photos'] ?? const []),
      };
    }
    final res = await _post('contractor-photos-list-v2-supabase', {
      'contractorEmail': _profileEmail(),
    });
    if (res['photos'] is List) {
      res['photos'] = List<Map<String, dynamic>>.from(
        (res['photos'] as List)
            .map((p) => _normalizePhoto(Map<String, dynamic>.from(p))),
      );
    }
    _photosBundleCache = Map<String, dynamic>.from(res);
    return res;
  }

  Future<Map<String, dynamic>> addGalleryPhoto({
    required String fileBase64,
    required String fileName,
    required String mimeType,
  }) async {
    final res = await _post('contractor-photos-action-v2-supabase', {
      'contractorEmail': _profileEmail(),
      'action': 'add_photo',
      'payload': {
        'fileBase64': fileBase64,
        'fileName': fileName,
        'mimeType': mimeType,
      },
    });
    _photosBundleCache = null;
    notifyListeners();
    return res;
  }

  Future<Map<String, dynamic>> updateGalleryPhotoCaption({
    required int photoId,
    required String caption,
  }) async {
    final res = await _post('contractor-photos-action-v2-supabase', {
      'contractorEmail': _profileEmail(),
      'action': 'update_caption',
      'payload': {
        'photo_id': photoId,
        'caption': caption,
      },
    });
    _photosBundleCache = null;
    notifyListeners();
    return res;
  }

  Future<Map<String, dynamic>> removeGalleryPhoto(int photoId) async {
    final res = await _post('contractor-photos-action-v2-supabase', {
      'contractorEmail': _profileEmail(),
      'action': 'remove_photo',
      'payload': {'photo_id': photoId},
    });
    _photosBundleCache = null;
    notifyListeners();
    return res;
  }

  // C13: Google connection
  Future<Map<String, dynamic>> fetchGoogleConnectionStatus() async {
    if (_googleConnectionCache != null) {
      return Map<String, dynamic>.from(_googleConnectionCache!);
    }
    if (_isDemo) {
      return {'success': true, 'connected': false};
    }
    final res = await _post('contractor-google-connection-status-v2-supabase', {
      'action': 'status',
      'email': _profileEmail(),
    });
    _googleConnectionCache = Map<String, dynamic>.from(res);
    return res;
  }

  Future<Map<String, dynamic>> startGoogleConnection({String? returnTo}) async {
    final res = await _post('contractor-google-oauth-start-v2-supabase', {
      'email': _profileEmail(),
      if (returnTo != null) 'returnTo': returnTo,
    });
    _googleConnectionCache = null;
    return res;
  }

  Future<Map<String, dynamic>> disconnectGoogleConnection() async {
    final res = await _post('contractor-google-connection-status-v2-supabase', {
      'action': 'disconnect',
      'email': _profileEmail(),
    });
    _googleConnectionCache = {
      'success': true,
      'connected': false,
      'status': 'disconnected',
      'email': _profileEmail(),
    };
    notifyListeners();
    return res;
  }

  // C14: Public coverage lookup, used by service area
  Future<Map<String, dynamic>> fetchZipCoverage(String zip) async {
    if (_isDemo) {
      return {
        'success': true,
        'zip': zip,
        'covered': true,
        'totalPros': 3,
        'categories': const [],
      };
    }
    return await _post('public-zip-coverage-get-v2-supabase', {
      'zip': zip,
    });
  }

  // C8: Fetch message threads
  Future<List<Map<String, dynamic>>> fetchThreads() async {
    final cached = currentThreads;
    if (cached != null) return cached;
    if (_isDemo) {
      await Future.delayed(const Duration(milliseconds: 150));
      return List<Map<String, dynamic>>.from(MockData.instance.threads);
    }
    await fetchWorkOrders();
    return currentThreads ?? const <Map<String, dynamic>>[];
  }

  // C9: Send Message in Thread
  Future<Map<String, dynamic>> fetchNotificationPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_notificationPrefsKey);
    if (raw == null || raw.trim().isEmpty) {
      return {
        'newWorkOrder': true,
        'rescheduleResponses': true,
        'jobReminders': true,
        'newMessage': true,
        'membershipBilling': true,
        'performanceUpdates': false,
        'credentialReminders': true,
        'quietHours': true,
      };
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Fall through to defaults.
    }

    return {
      'newWorkOrder': true,
      'rescheduleResponses': true,
      'jobReminders': true,
      'newMessage': true,
      'membershipBilling': true,
      'performanceUpdates': false,
      'credentialReminders': true,
      'quietHours': true,
    };
  }

  Future<void> saveNotificationPreferences(
      Map<String, dynamic> preferences) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_notificationPrefsKey, jsonEncode(preferences));
    notifyListeners();
  }

  String _relativeTimeLabel(String timeIso, {required String fallback}) {
    if (timeIso.trim().isEmpty) return fallback;
    try {
      final dt = DateTime.parse(timeIso).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
      if (diff.inHours < 24) return '${diff.inHours} hr ago';
      return '${diff.inDays} d ago';
    } catch (_) {
      return fallback;
    }
  }

  Future<List<Map<String, dynamic>>> fetchNotificationsFeed() async {
    final profileRes = await fetchProfile();
    final profile =
        Map<String, dynamic>.from(profileRes['profile'] ?? const {});
    final workOrders = await fetchWorkOrders();
    final threads = await fetchThreads();
    final prefs = await fetchNotificationPreferences();
    final prefsStore = await SharedPreferences.getInstance();
    final readAt = prefsStore.getString('contractor_notifications_read_at');

    final items = <Map<String, dynamic>>[];
    final seen = <String>{};

    void addItem(Map<String, dynamic> item) {
      final id = item['id']?.toString();
      if (id == null || id.isEmpty || seen.contains(id)) return;
      seen.add(id);
      item['unread'] = readAt == null
          ? item['unread'] == true
          : (item['timeIso'] ?? '').toString().compareTo(readAt) > 0;
      items.add(item);
    }

    for (final order in workOrders) {
      final status = (order['status'] ?? '').toString().toLowerCase();
      final timeIso = (order['updated_at'] ??
              order['completed_at'] ??
              order['dispatched_at'] ??
              '')
          .toString();
      final service =
          (order['serviceName'] ?? order['service'] ?? 'Work order').toString();
      final customer = (order['customerName'] ?? 'Customer').toString();

      if (status == 'dispatched' && prefs['newWorkOrder'] != false) {
        addItem({
          'id': 'wo-${order['id']}-dispatched',
          'type': 'order',
          'title': 'New work order - $service',
          'sub': '$customer is waiting for your response.',
          'time': _relativeTimeLabel(timeIso, fallback: 'Just now'),
          'timeIso': timeIso,
          'unread': true,
        });
      }

      if (status == 'quote_sent') {
        addItem({
          'id': 'wo-${order['id']}-quote',
          'type': 'quote',
          'title': 'Quote sent - $service',
          'sub': '$customer can now review your quote.',
          'time': _relativeTimeLabel(timeIso, fallback: 'Recently'),
          'timeIso': timeIso,
          'unread': true,
        });
      }

      if (status == 'reschedule_pending' &&
          prefs['rescheduleResponses'] != false) {
        addItem({
          'id': 'wo-${order['id']}-reschedule',
          'type': 'schedule',
          'title': 'Reschedule pending - $service',
          'sub': 'The other side still needs to respond.',
          'time': _relativeTimeLabel(timeIso, fallback: 'Recently'),
          'timeIso': timeIso,
          'unread': true,
        });
      }

      if (status == 'completed') {
        addItem({
          'id': 'wo-${order['id']}-completed',
          'type': 'complete',
          'title': 'Job completed - $service',
          'sub': '$customer has been notified.',
          'time': _relativeTimeLabel(timeIso, fallback: 'Yesterday'),
          'timeIso': timeIso,
          'unread': false,
        });
      }
    }

    for (final thread in threads) {
      if (thread['unread'] == true && prefs['newMessage'] != false) {
        addItem({
          'id': 'thread-${thread['id']}-message',
          'type': 'message',
          'title': 'New message from ${thread['customerName'] ?? 'Customer'}',
          'sub': (thread['lastMessage'] ?? 'Open conversation').toString(),
          'time': (thread['lastMessageTime'] ?? 'Just now').toString(),
          'timeIso': DateTime.now().toUtc().toIso8601String(),
          'unread': true,
        });
      }
    }

    final membership = profile['membership'] is Map
        ? Map<String, dynamic>.from(profile['membership'])
        : const <String, dynamic>{};
    if ((membership['status'] ?? '').toString().toLowerCase() == 'past_due' &&
        prefs['membershipBilling'] != false) {
      addItem({
        'id': 'membership-past-due',
        'type': 'billing',
        'title': 'Membership payment is past due',
        'sub': 'New bookings may be paused until billing is resolved.',
        'time': 'Today',
        'timeIso': DateTime.now().toUtc().toIso8601String(),
        'unread': true,
      });
    }

    if (prefs['credentialReminders'] != false) {
      final licenseExpires = (profile['license_expires'] ?? '').toString();
      final insuranceExpires = (profile['gl_expires'] ?? '').toString();
      if (licenseExpires.isNotEmpty) {
        addItem({
          'id': 'credential-license',
          'type': 'credential',
          'title': 'License on profile',
          'sub': 'Expires $licenseExpires',
          'time': 'Soon',
          'timeIso': DateTime.now().toUtc().toIso8601String(),
          'unread': false,
        });
      }
      if (insuranceExpires.isNotEmpty) {
        addItem({
          'id': 'credential-insurance',
          'type': 'credential',
          'title': 'Insurance on profile',
          'sub': 'Expires $insuranceExpires',
          'time': 'Soon',
          'timeIso': DateTime.now().toUtc().toIso8601String(),
          'unread': false,
        });
      }
    }

    items.sort((a, b) => (b['timeIso'] ?? '')
        .toString()
        .compareTo((a['timeIso'] ?? '').toString()));
    return items;
  }

  Future<void> sendMessage(String threadId, String text) async {
    if (_isDemo) {
      await Future.delayed(const Duration(milliseconds: 100));
      final index =
          MockData.instance.threads.indexWhere((t) => t['id'] == threadId);
      if (index != -1) {
        final thread =
            Map<String, dynamic>.from(MockData.instance.threads[index]);
        thread['messages'] = List<Map<String, dynamic>>.from(thread['messages'])
          ..add({'sender': 'pro', 'text': text, 'time': 'Just now'});
        thread['lastMessage'] = text;
        thread['lastMessageTime'] = 'Just now';
        MockData.instance.threads[index] = thread;
        notifyListeners();
      }
      return;
    }

    final thread = _threadCache[threadId];
    if (thread == null) return;

    final messages = List<Map<String, dynamic>>.from(thread['messages'] ?? []);
    messages.add({'sender': 'pro', 'text': text, 'time': 'Just now'});
    thread['messages'] = messages;
    thread['lastMessage'] = text;
    thread['lastMessageTime'] = 'Just now';
    thread['unread'] = false;
    _threadCache[threadId] = thread;
    notifyListeners();
  }

  @visibleForTesting
  void debugSetPostOverride(ContractorPostOverride? override) {
    _postOverride = override;
  }

  @visibleForTesting
  void debugReset() {
    _postOverride = null;
    _profileCache = null;
    _workOrdersListCache = null;
    _workOrderCountsCache = null;
    _availabilityCache = null;
    _servicesBundleCache = null;
    _reviewsBundleCache = null;
    _photosBundleCache = null;
    _googleConnectionCache = null;
    _calendarCache = null;
    _threadCache.clear();
    _workOrderCache.clear();
  }
}
