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

  test('saveService uses add_service and update_service correctly', () async {
    final backend = FakeBackend()
      ..enqueueJson({'success': true})
      ..enqueueJson({'success': true});
    service.debugSetPostOverride(backend.call);

    await service.saveService(
      serviceId: 1,
      rateAmount: 125,
      rateUnit: 'per_visit',
    );
    await service.saveService(
      contractorServiceId: 9,
      serviceId: 1,
      rateAmount: 140,
      rateUnit: 'per_hour',
    );

    expect(backend.requests.first.jsonBody['action'], 'add_service');
    expect(
      backend.requests.last.jsonBody['payload']['contractor_service_id'],
      9,
    );
  });

  test('reviews API normalizes list and supports save/remove', () async {
    final backend = FakeBackend()
      ..enqueueJson({
        'success': true,
        'reviews': [
          {
            'id': 7,
            'reviewer_name': 'Jamie',
            'service_performed': 'AC Repair',
            'review_date': '2026-07-01',
            'rating': 5,
            'review_text': 'Great job',
            'source': 'verified',
          },
        ],
        'count': 1,
        'average_rating': 5,
      })
      ..enqueueJson({'success': true})
      ..enqueueJson({'success': true});
    service.debugSetPostOverride(backend.call);

    final list = await service.fetchReviewsBundle();
    expect((list['reviews'] as List).single['verified'], isTrue);

    await service.saveReview(
      reviewerName: 'Sam',
      reviewText: 'Fast service',
      rating: 4,
    );
    await service.removeReview(7);

    expect(backend.requests[1].jsonBody['action'], 'add_review');
    expect(backend.requests[2].jsonBody['action'], 'remove_review');
  });

  test('photos API normalizes signed urls and supports edits', () async {
    final backend = FakeBackend()
      ..enqueueJson({
        'success': true,
        'photos': [
          {'id': 2, 'caption': 'Before install', 'signed_url': 'https://img/2'}
        ],
      })
      ..enqueueJson({'success': true})
      ..enqueueJson({'success': true})
      ..enqueueJson({'success': true});
    service.debugSetPostOverride(backend.call);

    final bundle = await service.fetchPhotosBundle();
    expect((bundle['photos'] as List).single['url'], 'https://img/2');

    await service.addGalleryPhoto(
      fileBase64: 'abc',
      fileName: 'photo.jpg',
      mimeType: 'image/jpeg',
    );
    await service.updateGalleryPhotoCaption(photoId: 2, caption: 'Updated');
    await service.removeGalleryPhoto(2);

    expect(backend.requests[1].jsonBody['action'], 'add_photo');
    expect(backend.requests[2].jsonBody['action'], 'update_caption');
    expect(backend.requests[3].jsonBody['action'], 'remove_photo');
  });

  test('notification preferences persist and notification feed is generated', () async {
    final backend = FakeBackend()
      ..enqueueJson({
        'success': true,
        'profile': {
          'membership_status': 'past_due',
          'license_expires': '2026-08-01',
          'gl_expires': '2026-08-15',
        },
      })
      ..enqueueJson({
        'success': true,
        'tabs': {
          'pending': [
            {
              'id': 44,
              'status': 'quote requested',
              'requester_name': 'Casey',
              'service_category': 'Drain Cleaning',
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            },
          ],
          'upcoming': [],
          'previous': [],
        },
      })
      ..enqueueJson({
        'success': true,
        'tabs': {
          'pending': [
            {
              'id': 44,
              'status': 'quote requested',
              'requester_name': 'Casey',
              'service_category': 'Drain Cleaning',
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            },
          ],
          'upcoming': [],
          'previous': [],
        },
      });
    service.debugSetPostOverride(backend.call);

    await service.saveNotificationPreferences({
      'newWorkOrder': true,
      'rescheduleResponses': true,
      'jobReminders': true,
      'newMessage': true,
      'membershipBilling': true,
      'performanceUpdates': false,
      'credentialReminders': true,
      'quietHours': true,
    });
    final feed = await service.fetchNotificationsFeed();

    expect(feed.any((item) => item['type'] == 'order'), isTrue);
    expect(feed.any((item) => item['type'] == 'billing'), isTrue);
    expect(feed.any((item) => item['type'] == 'credential'), isTrue);
  });
}
