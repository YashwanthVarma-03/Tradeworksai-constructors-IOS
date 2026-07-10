import 'package:constructor_app/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'test_helpers.dart';

void main() {
  final auth = AuthService.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth.debugReset();
  });

  tearDown(() {
    auth.debugReset();
  });

  test('login stores contractor session from auth response', () async {
    final backend = FakeBackend()
      ..enqueueJson({
        'success': true,
        'userId': 'contractor-1',
        'email': 'pro@example.com',
        'name': 'Taylor Pro',
        'role_assigned': ['contractor'],
      });
    auth.debugSetPostOverride(backend.call);

    await auth.login(email: 'pro@example.com', password: 'secret');

    expect(auth.isAuthenticated, isTrue);
    expect(auth.userId, 'contractor-1');
    expect(auth.userEmail, 'pro@example.com');
    expect(auth.userName, 'Taylor Pro');
    expect(
      backend.requests.single.url.pathSegments.last,
      'email-signin-v2-supabase',
    );
  });

  test('login rejects non-contractor accounts', () async {
    final backend = FakeBackend()
      ..enqueueJson({
        'success': true,
        'userId': 'homeowner-1',
        'email': 'home@example.com',
        'role_assigned': ['homeowner'],
      });
    auth.debugSetPostOverride(backend.call);

    expect(
      () => auth.login(email: 'home@example.com', password: 'secret'),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('not authorized as a TradeWorks Contractor'),
        ),
      ),
    );
  });

  test('loadSession restores prior session and logout clears it', () async {
    SharedPreferences.setMockInitialValues({
      'isAuthenticated': true,
      'userId': 'abc',
      'userEmail': 'saved@example.com',
      'userName': 'Saved User',
    });

    await auth.loadSession();
    expect(auth.isAuthenticated, isTrue);
    expect(auth.userEmail, 'saved@example.com');

    await auth.logout();
    expect(auth.isAuthenticated, isFalse);
    expect(auth.userEmail, isNull);
  });
}
