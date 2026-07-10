import 'package:constructor_app/services/auth_service.dart';
import 'package:constructor_app/services/contractor_service.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:constructor_app/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthService.instance.debugReset();
    ContractorService.instance.debugReset();
  });

  testWidgets('App renders login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('App renders dashboard when authenticated', (WidgetTester tester) async {
    AuthService.instance.debugSetSession(
      userId: 'contractor-1',
      email: 'pro@example.com',
      name: 'Pro User',
    );
    ContractorService.instance.debugSetPostOverride((
      url, {
      headers,
      body,
    }) async {
      final endpoint = url.pathSegments.last;
      switch (endpoint) {
        case 'contractor-profile-get-v2-supabase':
          return http.Response('{"success":true,"profile":{"business_name":"Bay HVAC"}}', 200);
        case 'contractor-work-orders-list-v2-supabase':
          return http.Response('{"success":true,"tabs":{"pending":[],"upcoming":[],"previous":[]}}', 200);
        case 'contractor-reviews-list-v2-supabase':
          return http.Response('{"success":true,"reviews":[],"count":0,"average_rating":0}', 200);
        case 'contractor-calendar-list-v2-supabase':
          return http.Response('{"timezone":"America/New_York","business_hours":{},"jobs":[],"blocks":[],"settings":{}}', 200);
        case 'contractor-google-connection-status-v2-supabase':
          return http.Response('{"success":true,"connected":false}', 200);
        default:
          return http.Response('{"success":true}', 200);
      }
    });

    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text('Today'), findsWidgets);
    expect(find.text('Work Orders'), findsOneWidget);
    expect(find.text('Inbox'), findsOneWidget);
  });
}
