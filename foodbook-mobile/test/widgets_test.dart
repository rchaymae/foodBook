import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:foodbook/api/api_client.dart';
import 'package:foodbook/api/models.dart';
import 'package:foodbook/l10n/strings.dart';
import 'package:foodbook/screens/login_screen.dart';
import 'package:foodbook/screens/place_screen.dart';
import 'package:foodbook/state/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync()) as Map<String, dynamic>;

/// Answers from the fixtures instead of the network.
class FakeApi extends FoodbookApi {
  FakeApi() : super(baseUrl: 'http://test', token: () => null);

  String? lastLogin;

  @override
  Future<PlaceDetail> place(int id) async => PlaceDetail.fromJson(fixture('place.json'));

  @override
  Future<ReviewPage> reviews(int placeId, {String sort = 'recent', int page = 0, int size = 10}) async =>
      ReviewPage.fromJson(fixture('reviews.json'));

  @override
  Future<(String, UserSummary)> login(String login, String password) async {
    lastLogin = login;
    if (password != 'foodbook123') throw ApiException('Wrong username or password', status: 401);
    return ('token', UserSummary(id: 1, username: login, displayName: 'Salma'));
  }
}

Future<ProviderContainer> pump(WidgetTester tester, Widget child, FakeApi api, {String language = 'en'}) async {
  SharedPreferences.setMockInitialValues({'language': language});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [
    prefsProvider.overrideWithValue(prefs),
    apiProvider.overrideWithValue(api),
  ]);
  final router = GoRouter(initialLocation: '/screen', routes: [
    GoRoute(path: '/', builder: (_, _) => const Text('home')),
    GoRoute(path: '/screen', builder: (_, _) => child),
  ]);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(
      routerConfig: router,
      locale: Locale(language),
      supportedLocales: const [Locale('fr'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    ),
  ));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('place page shows details, menu and reviews', (tester) async {
    await pump(tester, const PlaceScreen(id: 1), FakeApi());
    expect(find.text('Dar Zellige Tables'), findsWidgets);
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('85 MAD'), 200, scrollable: list);
    expect(find.text('Menu'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Write a review'), 200, scrollable: list);
    await tester.scrollUntilVisible(find.byType(ReviewCard).first, 200, scrollable: list);
  });

  testWidgets('place page speaks French', (tester) async {
    await pump(tester, const PlaceScreen(id: 1), FakeApi(), language: 'fr');
    await tester.scrollUntilVisible(find.text('Écrire un avis'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Horaires'), findsOneWidget);
  });

  testWidgets('login shows server errors and stores the session', (tester) async {
    final api = FakeApi();
    final container = await pump(tester, const LoginScreen(), api);
    await tester.enterText(find.byKey(const Key('login-field')), 'salma');
    await tester.enterText(find.byKey(const Key('password-field')), 'nope');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Wrong username or password'), findsOneWidget);
    expect(container.read(sessionProvider).loggedIn, isFalse);

    await tester.enterText(find.byKey(const Key('password-field')), 'foodbook123');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(container.read(sessionProvider).loggedIn, isTrue);
    expect(find.text('home'), findsOneWidget);
    expect(container.read(prefsProvider).getString('token'), 'token');
  });

  test('French and English labels', () {
    expect(const S(true).category('BAKERY'), 'Boulangerie');
    expect(const S(false).category('BAKERY'), 'Bakery');
    expect(const S(true).cuisineLabel('seafood'), 'Fruits de mer');
    expect(const S(false).cuisineLabel('unknown_thing'), 'Unknown thing');
    expect(const S(false).kmAway(0.25), '250 m');
    expect(const S(true).reviewsCount(2), '2 avis');
  });
}
