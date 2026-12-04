import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:foodbook/api/models.dart';

/// The fixtures are real responses captured from the foodBook backend's demo data.
dynamic fixture(String name) => jsonDecode(File('test/fixtures/$name').readAsStringSync());

void main() {
  test('parses a search result', () {
    final r = SearchResult.fromJson(fixture('search.json') as Map<String, dynamic>);
    expect(r.items, hasLength(3));
    expect(r.total, greaterThan(3));
    final first = r.items.first;
    expect(first.name, isNotEmpty);
    expect(first.distanceKm, isNotNull);
    expect(first.latitude, closeTo(33.58, 0.2));
  });

  test('parses a place with hours, menu and rating breakdown', () {
    final p = PlaceDetail.fromJson(fixture('place.json') as Map<String, dynamic>);
    expect(p.name, 'Dar Zellige Tables');
    expect(p.hours, isNotEmpty);
    expect(p.dishes.first.priceMad, greaterThan(0));
    expect(p.ratingDistribution.keys, containsAll([1, 2, 3, 4, 5]));
    expect(p.verified, isTrue);
  });

  test('parses reviews, questions, messages and profiles', () {
    final reviews = ReviewPage.fromJson(fixture('reviews.json') as Map<String, dynamic>);
    expect(reviews.items, isNotEmpty);
    expect(reviews.items.first.rating, inInclusiveRange(1, 5));

    final questions = (fixture('questions.json') as List).map((e) => Question.fromJson(e as Map<String, dynamic>)).toList();
    expect(questions, isNotEmpty);
    expect(questions.first.distanceKm, isNotNull);

    final messages = (fixture('messages.json') as List).map((e) => ChatMessage.fromJson(e as Map<String, dynamic>)).toList();
    expect(messages.first.place?.name, 'Green Zaalouk');

    final profile = Profile.fromJson(fixture('profile.json') as Map<String, dynamic>);
    expect(profile.username, 'salma');
  });

  test('search filters can be set and cleared', () {
    const f = SearchFilters(query: 'tagine', category: 'CAFE', minRating: 4);
    final cleared = f.copyWith(category: () => null, openNow: true);
    expect(cleared.category, isNull);
    expect(cleared.minRating, 4);
    expect(cleared.openNow, isTrue);
    expect(const SearchFilters().isEmpty, isTrue);
  });
}
