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

  test('fetchWorkOrders normalizes tabbed backend response', () async {
    final backend = FakeBackend()
      ..enqueueJson({
        'success': true,
        'tabs': {
          'pending': [
            {
              'id': 10,
              'status': 'quote requested',
              'wo_number': 'TW-10',
              'requester_name': 'Dana',
              'service_category': 'AC Repair',
              'address_city': 'Tampa',
              'address_state': 'FL',
            },
          ],
          'upcoming': [
            {
              'id': 11,
              'status': 'booked',
              'wo_number': 'TW-11',
              'requester_name': 'Alex',
              'service_category': 'Drain Cleaning',
            },
          ],
          'previous': [],
        },
      });
    service.debugSetPostOverride(backend.call);

    final orders = await service.fetchWorkOrders();

    expect(orders, hasLength(2));
    expect(orders.firstWhere((o) => o['id'] == 10)['status'], 'dispatched');
    expect(
      orders.firstWhere((o) => o['id'] == 10)['statusLabel'],
      'Quote requested',
    );
    expect(orders.firstWhere((o) => o['id'] == 11)['status'], 'accepted');
  });

  test('performWorkOrderAction sends quote payload and updates cached order', () async {
    final backend = FakeBackend()
      ..enqueueJson({'success': true})
      ..enqueueJson({
        'success': true,
        'tabs': {
          'pending': [
            {
              'id': 22,
              'status': 'quote_sent',
              'quote_amount': 185,
              'quote_scope': 'Replace thermostat',
              'requester_name': 'Chris',
              'service_category': 'HVAC',
            },
          ],
          'upcoming': [],
          'previous': [],
        },
      });
    service.debugSetPostOverride(backend.call);

    await service.performWorkOrderAction(
      workOrderId: 22,
      action: 'send_quote',
      extra: {
        'amount': 185,
        'note': 'Replace thermostat',
        'validUntil': '2026-07-30',
      },
    );
    final sent = backend.requests.first.jsonBody;
    expect(sent['action'], 'send_quote');
    expect(sent['payload']['quoteAmount'], 185);
    expect(sent['payload']['quoteScope'], 'Replace thermostat');

    final orders = await service.fetchWorkOrders();
    final order = orders.single;
    expect(order['quoteAmount'], 185);
    expect(order['status'], 'quote_sent');
  });

  test('performWorkOrderAction uploads invoice with expected payload', () async {
    final backend = FakeBackend()
      ..enqueueJson({
        'success': true,
        'invoiceUrl': 'https://example.com/invoice.pdf',
        'invoiceAmount': 220.5,
      });
    service.debugSetPostOverride(backend.call);

    await service.performWorkOrderAction(
      workOrderId: 30,
      action: 'upload_invoice',
      extra: {
        'amount': 220.5,
        'fileBase64': 'abc123',
        'fileName': 'invoice.pdf',
        'mimeType': 'application/pdf',
      },
    );

    final body = backend.requests.single.jsonBody;
    expect(body['payload']['amount'], 220.5);
    expect(body['payload']['fileName'], 'invoice.pdf');
  });

  test('fetchWorkOrderCounts reads counts from tabs response', () async {
    final backend = FakeBackend()
      ..enqueueJson({
        'success': true,
        'tabs': {
          'pending': [
            {'id': 1, 'status': 'quote requested'},
            {'id': 2, 'status': 'quote requested'},
          ],
          'upcoming': [
            {'id': 3, 'status': 'booked'},
          ],
          'previous': [
            {'id': 4, 'status': 'completed'},
            {'id': 5, 'status': 'completed'},
            {'id': 6, 'status': 'completed'},
          ],
        },
      });
    service.debugSetPostOverride(backend.call);

    final counts = await service.fetchWorkOrderCounts();

    expect(counts, {'pending': 2, 'upcoming': 1, 'previous': 3});
  });
}
