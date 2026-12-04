import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import 'models.dart';

/// An API error with the server's message (RFC 7807 "detail").
class ApiException implements Exception {
  ApiException(this.message, {this.status, this.fieldErrors = const {}});

  final String message;
  final int? status;
  final Map<String, String> fieldErrors;

  bool get unauthorized => status == 401;

  @override
  String toString() => message;
}

/// Thin typed client over the foodBook REST API.
class FoodbookApi {
  FoodbookApi({required this.baseUrl, required String? Function() token})
      : _dio = Dio(BaseOptions(
          baseUrl: '$baseUrl/api',
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
        )) {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final t = token();
      if (t != null) {
        options.headers['Authorization'] = 'Bearer $t';
      }
      handler.next(options);
    }));
  }

  final String baseUrl;
  final Dio _dio;

  /// Server paths such as /media/x.jpg become full URLs.
  String mediaUrl(String path) => path.startsWith('http') ? path : '$baseUrl$path';

  /// STOMP endpoint (ws:// or wss://).
  String get webSocketUrl => '${baseUrl.replaceFirst(RegExp('^http'), 'ws')}/ws';

  Future<T> _call<T>(Future<Response<dynamic>> Function() request, T Function(dynamic data) parse) async {
    try {
      final res = await request();
      return parse(res.data);
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['detail'] != null) {
        final errors = <String, String>{};
        if (data['errors'] is Map) {
          (data['errors'] as Map).forEach((k, v) => errors['$k'] = '$v');
        }
        throw ApiException(data['detail'] as String, status: e.response?.statusCode, fieldErrors: errors);
      }
      if (e.type == DioExceptionType.connectionError || e.type == DioExceptionType.connectionTimeout) {
        throw ApiException('network', status: null);
      }
      throw ApiException(e.message ?? 'error', status: e.response?.statusCode);
    }
  }

  // ------------------------------------------------------------ auth

  Future<(String, UserSummary)> login(String login, String password) => _call(
        () => _dio.post('/auth/login', data: {'login': login, 'password': password}),
        (d) => (d['token'] as String, UserSummary.fromJson(d['user'] as Map<String, dynamic>)),
      );

  Future<(String, UserSummary)> register(String username, String email, String password, String displayName) =>
      _call(
        () => _dio.post('/auth/register', data: {
          'username': username,
          'email': email,
          'password': password,
          'displayName': displayName,
        }),
        (d) => (d['token'] as String, UserSummary.fromJson(d['user'] as Map<String, dynamic>)),
      );

  // ------------------------------------------------------------ places

  Future<SearchResult> search({
    required SearchFilters filters,
    double? lat,
    double? lng,
    double? north,
    double? south,
    double? east,
    double? west,
    int size = 100,
  }) =>
      _call(
        () => _dio.get('/places/search', queryParameters: {
          if (filters.query.isNotEmpty) 'q': filters.query,
          'lat': ?lat,
          'lng': ?lng,
          'north': ?north,
          'south': ?south,
          'east': ?east,
          'west': ?west,
          'category': ?filters.category,
          'cuisine': ?filters.cuisine,
          'minRating': ?filters.minRating,
          'maxPrice': ?filters.maxPrice,
          if (filters.openNow) 'openNow': true,
          if (filters.sort != null)
            'sort': filters.sort
          else if (filters.query.isNotEmpty)
            'sort': 'relevance',
          'size': size,
        }),
        (d) => SearchResult.fromJson(d as Map<String, dynamic>),
      );

  Future<PlaceDetail> place(int id) =>
      _call(() => _dio.get('/places/$id'), (d) => PlaceDetail.fromJson(d as Map<String, dynamic>));

  Future<List<CuisineCount>> cuisines() => _call(
        () => _dio.get('/cuisines'),
        (d) => (d as List).map((e) => CuisineCount(e['key'] as String, e['places'] as int)).toList(),
      );

  Future<void> setSaved(int placeId, bool saved) =>
      _call(() => saved ? _dio.put('/places/$placeId/save') : _dio.delete('/places/$placeId/save'), (_) {});

  Future<List<PlaceSummary>> saved() => _call(
        () => _dio.get('/me/saved'),
        (d) => (d as List).map((e) => PlaceSummary.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Future<PlaceDetail> suggestPlace(Map<String, dynamic> body) =>
      _call(() => _dio.post('/places', data: body), (d) => PlaceDetail.fromJson(d as Map<String, dynamic>));

  // ------------------------------------------------------------ reviews

  Future<ReviewPage> reviews(int placeId, {String sort = 'recent', int page = 0, int size = 10}) => _call(
        () => _dio.get('/places/$placeId/reviews', queryParameters: {'sort': sort, 'page': page, 'size': size}),
        (d) => ReviewPage.fromJson(d as Map<String, dynamic>),
      );

  Future<ReviewPage> userReviews(String username, {int page = 0}) => _call(
        () => _dio.get('/users/$username/reviews', queryParameters: {'page': page, 'size': 20}),
        (d) => ReviewPage.fromJson(d as Map<String, dynamic>),
      );

  Future<Review> review(int id) =>
      _call(() => _dio.get('/reviews/$id'), (d) => Review.fromJson(d as Map<String, dynamic>));

  /// Creates ({@code reviewId} null) or edits a review; new photos are uploaded in the same request.
  Future<Review> saveReview({
    required int placeId,
    int? reviewId,
    required int rating,
    required String text,
    required List<DishRating> dishes,
    List<String>? keepPhotos,
    List<XFile> newPhotos = const [],
  }) async {
    final body = {
      'rating': rating,
      'text': text,
      'dishes': dishes.map((d) => d.toJson()).toList(),
      'keepPhotos': ?keepPhotos,
    };
    final form = FormData();
    form.files.add(MapEntry(
      'review',
      MultipartFile.fromString(jsonEncode(body), contentType: DioMediaType('application', 'json')),
    ));
    for (final photo in newPhotos) {
      final bytes = await photo.readAsBytes();
      final name = photo.name.isEmpty ? 'photo.jpg' : photo.name;
      final ext = name.contains('.') ? name.split('.').last.toLowerCase() : 'jpg';
      form.files.add(MapEntry(
        'photos',
        MultipartFile.fromBytes(bytes, filename: name, contentType: DioMediaType('image', ext == 'jpg' ? 'jpeg' : ext)),
      ));
    }
    return _call(
      () => reviewId == null
          ? _dio.post('/places/$placeId/reviews', data: form)
          : _dio.put('/reviews/$reviewId', data: form),
      (d) => Review.fromJson(d as Map<String, dynamic>),
    );
  }

  Future<void> deleteReview(int id) => _call(() => _dio.delete('/reviews/$id'), (_) {});

  Future<int> setHelpful(int reviewId, bool helpful) => _call(
        () => helpful ? _dio.put('/reviews/$reviewId/helpful') : _dio.delete('/reviews/$reviewId/helpful'),
        (d) => d['helpfulCount'] as int,
      );

  // ------------------------------------------------------------ users

  Future<Profile> me() => _call(() => _dio.get('/me'), (d) => Profile.fromJson(d as Map<String, dynamic>));

  Future<Profile> profile(String username) =>
      _call(() => _dio.get('/users/$username'), (d) => Profile.fromJson(d as Map<String, dynamic>));

  Future<Profile> updateProfile(String displayName, String bio, String city) => _call(
        () => _dio.put('/me', data: {'displayName': displayName, 'bio': bio, 'city': city}),
        (d) => Profile.fromJson(d as Map<String, dynamic>),
      );

  Future<Profile> uploadAvatar(XFile file) async {
    final bytes = await file.readAsBytes();
    final name = file.name.isEmpty ? 'avatar.jpg' : file.name;
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : 'jpg';
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: name, contentType: DioMediaType('image', ext == 'jpg' ? 'jpeg' : ext)),
    });
    return _call(() => _dio.post('/me/avatar', data: form), (d) => Profile.fromJson(d as Map<String, dynamic>));
  }

  // ------------------------------------------------------------ community

  Future<List<Question>> questions({double? lat, double? lng, double radiusKm = 15}) => _call(
        () => _dio.get('/questions', queryParameters: {
          'lat': ?lat,
          'lng': ?lng,
          if (lat != null) 'radiusKm': radiusKm,
          'limit': 50,
        }),
        (d) => (d as List).map((e) => Question.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Future<Question> question(int id) =>
      _call(() => _dio.get('/questions/$id'), (d) => Question.fromJson(d as Map<String, dynamic>));

  Future<Question> ask(String text, String areaName, double lat, double lng) => _call(
        () => _dio.post('/questions', data: {'text': text, 'areaName': areaName, 'latitude': lat, 'longitude': lng}),
        (d) => Question.fromJson(d as Map<String, dynamic>),
      );

  Future<Question> setResolved(int id, bool resolved) => _call(
        () => _dio.put('/questions/$id/resolved', data: {'resolved': resolved}),
        (d) => Question.fromJson(d as Map<String, dynamic>),
      );

  Future<List<ChatMessage>> messages(int questionId, {int? after}) => _call(
        () => _dio.get('/questions/$questionId/messages', queryParameters: {'after': ?after, 'limit': 100}),
        (d) => (d as List).map((e) => ChatMessage.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Future<ChatMessage> sendMessage(int questionId, String text, {int? placeId}) => _call(
        () => _dio.post('/questions/$questionId/messages', data: {'text': text, 'placeId': ?placeId}),
        (d) => ChatMessage.fromJson(d as Map<String, dynamic>),
      );
}
