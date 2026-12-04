import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../api/models.dart';

/// Casablanca city centre, where the demo data lives.
const casablanca = LatLng(33.5850, -7.6200);

/// Server address: --dart-define=API_URL=... wins; otherwise the Android emulator reaches the
/// host computer at 10.0.2.2 and every other target at localhost.
String defaultApiUrl() {
  const fromBuild = String.fromEnvironment('API_URL');
  if (fromBuild.isNotEmpty) return fromBuild;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8080';
  return 'http://localhost:8080';
}

/// Overridden in main() once SharedPreferences is loaded.
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError('prefsProvider'));

// ---------------------------------------------------------------- settings

class Settings {
  const Settings({required this.apiUrl, this.language});

  final String apiUrl;

  /// 'fr', 'en' or null to follow the phone.
  final String? language;
}

class SettingsNotifier extends Notifier<Settings> {
  @override
  Settings build() {
    final prefs = ref.watch(prefsProvider);
    return Settings(apiUrl: prefs.getString('apiUrl') ?? defaultApiUrl(), language: prefs.getString('language'));
  }

  Future<void> setApiUrl(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    await ref.read(prefsProvider).setString('apiUrl', clean);
    state = Settings(apiUrl: clean, language: state.language);
  }

  Future<void> setLanguage(String? language) async {
    final prefs = ref.read(prefsProvider);
    if (language == null) {
      await prefs.remove('language');
    } else {
      await prefs.setString('language', language);
    }
    state = Settings(apiUrl: state.apiUrl, language: language);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(SettingsNotifier.new);

// ---------------------------------------------------------------- session

class Session {
  const Session({this.token, this.user});

  final String? token;
  final UserSummary? user;

  bool get loggedIn => token != null && user != null;
}

class SessionNotifier extends Notifier<Session> {
  @override
  Session build() {
    final prefs = ref.watch(prefsProvider);
    final token = prefs.getString('token');
    final userJson = prefs.getString('user');
    if (token == null || userJson == null) return const Session();
    return Session(token: token, user: UserSummary.fromJson(jsonDecode(userJson) as Map<String, dynamic>));
  }

  Future<void> login(String login, String password) async {
    final (token, user) = await ref.read(apiProvider).login(login, password);
    await _store(token, user);
  }

  Future<void> register(String username, String email, String password, String displayName) async {
    final (token, user) = await ref.read(apiProvider).register(username, email, password, displayName);
    await _store(token, user);
  }

  Future<void> updateUser(Profile p) async {
    if (state.token == null) return;
    await _store(state.token!, UserSummary(id: p.id, username: p.username, displayName: p.displayName, avatarUrl: p.avatarUrl));
  }

  Future<void> logout() async {
    final prefs = ref.read(prefsProvider);
    await prefs.remove('token');
    await prefs.remove('user');
    state = const Session();
  }

  Future<void> _store(String token, UserSummary user) async {
    final prefs = ref.read(prefsProvider);
    await prefs.setString('token', token);
    await prefs.setString('user', jsonEncode(user.toJson()));
    state = Session(token: token, user: user);
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, Session>(SessionNotifier.new);

// ---------------------------------------------------------------- api

final apiProvider = Provider<FoodbookApi>((ref) {
  final url = ref.watch(settingsProvider.select((s) => s.apiUrl));
  return FoodbookApi(baseUrl: url, token: () => ref.read(sessionProvider).token);
});

// ---------------------------------------------------------------- location

/// The phone's position, or null when location is off or refused (the map then shows Casablanca).
final locationProvider = FutureProvider<LatLng?>((ref) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return null;
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 10)),
    );
    return LatLng(pos.latitude, pos.longitude);
  } catch (_) {
    return null;
  }
}, retry: (_, _) => null);

// ---------------------------------------------------------------- data

final placeProvider = FutureProvider.autoDispose.family<PlaceDetail, int>(
  (ref, id) => ref.watch(apiProvider).place(id),
  retry: (_, _) => null,
);

final cuisinesProvider = FutureProvider<List<CuisineCount>>(
  (ref) => ref.watch(apiProvider).cuisines(),
  retry: (_, _) => null,
);

final savedProvider = FutureProvider.autoDispose<List<PlaceSummary>>((ref) {
  if (!ref.watch(sessionProvider).loggedIn) return Future.value(const []);
  return ref.watch(apiProvider).saved();
}, retry: (_, _) => null);

final profileProvider = FutureProvider.autoDispose.family<Profile, String>(
  (ref, username) {
    ref.watch(sessionProvider);
    return ref.watch(apiProvider).profile(username);
  },
  retry: (_, _) => null,
);

final userReviewsProvider = FutureProvider.autoDispose.family<ReviewPage, String>(
  (ref, username) => ref.watch(apiProvider).userReviews(username),
  retry: (_, _) => null,
);

/// The map centre, shared so "Ask" and "Add a place" use where the user is looking.
class MapCenterNotifier extends Notifier<LatLng> {
  @override
  LatLng build() => casablanca;

  void set(LatLng value) => state = value;
}

final mapCenterProvider = NotifierProvider<MapCenterNotifier, LatLng>(MapCenterNotifier.new);
