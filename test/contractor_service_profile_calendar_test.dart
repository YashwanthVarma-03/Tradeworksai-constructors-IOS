import 'package:constructor_app/services/auth_service.dart';
import 'package:constructor_app/services/contractor_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'test_helpers.dart';

void main() {
  final auth = AuthService.instance;
  final service = ContractorService.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth.debugReset();
    service.debugReset();
    auth.debugSetSession(
      userId: 'contractor-1',
      email: 'pro@example.com',
      name: 'Pro User',
    );
  });

  tearDown(() {
    auth.debugReset();
    service.debugReset();
  });

  test('fetchProfile normalizes business and membership fields', () async {
    final backend = FakeBackend()
      ..enqueueJson({
        'success': true,
        'profile': {
          'business_name': 'Bay HVAC',
          'name': 'Jordan',
          'review_count': 12,
          'membership_tier': 'C',
          'membership_status': 'active',
          'next_billing': 'Aug 1, 2026',
          'service_cities': ['Tampa'],
          'payment_methods': ['cash'],
        },
      });
    service.debugSetPostOverride(backend.call);

    final result = await service.fetchProfile();
    final profile = result['profile'] as Map<String, dynamic>;

    expect(profile['businessName'], 'Bay HVAC');
    expect(profile['ownerName'], 'Jordan');
    expect(profile['reviewCount'], 12);
    expect(profile['membership']['tier'], 'C');
    expect(profile['serviceCities'], ['Tampa']);
    expect(profile['paymentMethods'], ['cash']);
  });

  test('updateServiceArea maps to about section payload', () async {
    final backend = FakeBackend()..enqueueJson({'success': true});
    service.debugSetPostOverride(backend.call);

    await service.updateServiceArea(
      serviceCities: ['Tampa', 'Brandon'],
      serviceRadius: 25,
    );

    final request = backend.requests.single.jsonBody;
    expect(request['section'], 'about');
    expect(request['payload']['service_cities'], ['Tampa', 'Brandon']);
    expect(request['payload']['service_radius'], 25);
  });

  test('performCalendarAction update_settings splits calendar and business hours', () async {
    final backend = FakeBackend()
      ..enqueueJson({'success': true})
      ..enqueueJson({'success': true});
    service.debugSetPostOverride(backend.call);

    await service.performCalendarAction(
      action: 'update_settings',
      extra: {
        'bufferMinutes': 15,
        'minimumNoticeHours': 4,
        'concurrentCapacity': 2,
        'slotGranularity': 30,
        'emergencyEnabled': true,
        'emergencySurcharge': 99.0,
        'workingHours': {
          'mon': {'enabled': true, 'start': '08:00', 'end': '17:00'},
          'sun': {'enabled': false, 'start': '09:00', 'end': '12:00'},
        },
      },
    );

    expect(backend.requests, hasLength(2));
    expect(backend.requests.first.url.pathSegments.last,
        'contractor-calendar-action-v2-supabase');
    expect(
      backend.requests.first.jsonBody['payload']['min_notice_standard_minutes'],
      240,
    );
    expect(backend.requests.last.jsonBody['section'], 'hours');
    expect(
      backend.requests.last.jsonBody['payload']['business_hours']['sun']['closed'],
      isTrue,
    );
  });

  test('fetchAvailability maps calendar settings into app format', () async {
    final backend = FakeBackend()
      ..enqueueJson({
        'timezone': 'America/New_York',
        'settings': {
          'buffer_minutes': 20,
          'min_notice_standard_minutes': 180,
          'concurrent_capacity': 3,
          'slot_granularity_minutes': 15,
          'offers_emergency_service': true,
          'emergency_surcharge_amount': 75.0,
          'is_accepting_bookings': false,
        },
        'business_hours': {
          'mon': {'open': '07:00', 'close': '16:00', 'closed': false},
          'sun': {'open': '09:00', 'close': '12:00', 'closed': true},
        },
      });
    service.debugSetPostOverride(backend.call);

    final result = await service.fetchAvailability();
    final availability = result['availability'] as Map<String, dynamic>;

    expect(availability['bufferMinutes'], 20);
    expect(availability['minimumNoticeHours'], 3);
    expect(availability['concurrentCapacity'], 3);
    expect(availability['slotGranularity'], 15);
    expect(availability['isAcceptingBookings'], isFalse);
    expect(availability['workingHours']['mon']['start'], '07:00');
    expect(availability['workingHours']['sun']['enabled'], isFalse);
  });

  test('google connection actions call expected endpoints', () async {
    final backend = FakeBackend()
      ..enqueueJson({'success': true, 'authUrl': 'https://example.com/oauth'})
      ..enqueueJson({'success': true});
    service.debugSetPostOverride(backend.call);

    final start = await service.startGoogleConnection(returnTo: '/calendar');
    await service.disconnectGoogleConnection();

    expect(start['authUrl'], 'https://example.com/oauth');
    expect(backend.requests.first.url.pathSegments.last,
        'contractor-google-oauth-start-v2-supabase');
    expect(backend.requests.last.jsonBody['action'], 'disconnect');
  });

  test('performCalendarAction add and remove block updates cached schedule', () async {
    final backend = FakeBackend()
      ..enqueueJson({
        'success': true,
        'blocks': [
          {
            'id': 'block-1',
            'reason': 'Lunch',
            'startsAt': '2026-07-09T12:00:00Z',
            'endsAt': '2026-07-09T13:00:00Z',
          },
        ],
        'jobs': [],
      })
      ..enqueueJson({'success': true, 'blockId': 'block-2'})
      ..enqueueJson({'success': true});
    service.debugSetPostOverride(backend.call);

    await service.fetchCalendar('2026-07-09', '2026-07-14');
    await service.performCalendarAction(
      action: 'add_block',
      extra: {
        'title': 'Vacation',
        'start': '2026-07-10T08:00:00Z',
        'end': '2026-07-10T17:00:00Z',
      },
    );

    expect(service.currentCalendar?['blocks'], hasLength(2));
    expect(service.currentCalendar?['blocks'][1]['title'], 'Vacation');

    await service.performCalendarAction(
      action: 'remove_block',
      extra: {'blockId': 'block-2'},
    );

    expect(service.currentCalendar?['blocks'], hasLength(1));
    expect(service.currentCalendar?['blocks'][0]['id'], 'block-1');
  });
}
