/// Data classes for the foodBook REST API (see foodbook-backend).
library;

DateTime _date(dynamic v) => DateTime.parse(v as String).toLocal();
double? _double(dynamic v) => v == null ? null : (v as num).toDouble();

class UserSummary {
  UserSummary({required this.id, required this.username, required this.displayName, this.avatarUrl});

  final int id;
  final String username;
  final String displayName;
  final String? avatarUrl;

  factory UserSummary.fromJson(Map<String, dynamic> j) => UserSummary(
        id: j['id'] as int,
        username: j['username'] as String,
        displayName: j['displayName'] as String,
        avatarUrl: j['avatarUrl'] as String?,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'username': username, 'displayName': displayName, 'avatarUrl': avatarUrl};
}

class Profile {
  Profile({
    required this.id,
    required this.username,
    required this.displayName,
    this.bio,
    this.city,
    this.avatarUrl,
    required this.reviews,
    required this.questions,
    required this.helpfulVotes,
    required this.me,
  });

  final int id;
  final String username;
  final String displayName;
  final String? bio;
  final String? city;
  final String? avatarUrl;
  final int reviews;
  final int questions;
  final int helpfulVotes;
  final bool me;

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: j['id'] as int,
        username: j['username'] as String,
        displayName: j['displayName'] as String,
        bio: j['bio'] as String?,
        city: j['city'] as String?,
        avatarUrl: j['avatarUrl'] as String?,
        reviews: j['reviews'] as int,
        questions: j['questions'] as int,
        helpfulVotes: j['helpfulVotes'] as int,
        me: j['me'] as bool,
      );
}

class PlaceSummary {
  PlaceSummary({
    required this.id,
    required this.name,
    required this.category,
    required this.cuisines,
    required this.address,
    this.neighborhood,
    required this.city,
    required this.latitude,
    required this.longitude,
    this.priceLevel,
    this.photoUrl,
    this.rating,
    required this.reviewCount,
    this.openNow,
    this.distanceKm,
    required this.verified,
    required this.saved,
  });

  final int id;
  final String name;
  final String category;
  final List<String> cuisines;
  final String address;
  final String? neighborhood;
  final String city;
  final double latitude;
  final double longitude;
  final int? priceLevel;
  final String? photoUrl;
  final double? rating;
  final int reviewCount;
  final bool? openNow;
  final double? distanceKm;
  final bool verified;
  final bool saved;

  factory PlaceSummary.fromJson(Map<String, dynamic> j) => PlaceSummary(
        id: j['id'] as int,
        name: j['name'] as String,
        category: j['category'] as String,
        cuisines: (j['cuisines'] as List).cast<String>(),
        address: j['address'] as String,
        neighborhood: j['neighborhood'] as String?,
        city: j['city'] as String,
        latitude: _double(j['latitude'])!,
        longitude: _double(j['longitude'])!,
        priceLevel: j['priceLevel'] as int?,
        photoUrl: j['photoUrl'] as String?,
        rating: _double(j['rating']),
        reviewCount: j['reviewCount'] as int,
        openNow: j['openNow'] as bool?,
        distanceKm: _double(j['distanceKm']),
        verified: j['verified'] as bool,
        saved: j['saved'] as bool,
      );
}

class SearchResult {
  SearchResult({required this.items, required this.total});

  final List<PlaceSummary> items;
  final int total;

  factory SearchResult.fromJson(Map<String, dynamic> j) => SearchResult(
        items: (j['items'] as List).map((e) => PlaceSummary.fromJson(e as Map<String, dynamic>)).toList(),
        total: j['total'] as int,
      );
}

class Dish {
  Dish(this.name, this.priceMad);

  final String name;
  final double? priceMad;
}

class Hours {
  Hours(this.dayOfWeek, this.opens, this.closes);

  final int dayOfWeek;
  final String opens;
  final String closes;
}

class PopularDish {
  PopularDish(this.name, this.rating, this.mentions);

  final String name;
  final double rating;
  final int mentions;
}

class PlaceDetail {
  PlaceDetail({
    required this.id,
    required this.name,
    this.description,
    required this.category,
    required this.cuisines,
    required this.address,
    this.neighborhood,
    required this.city,
    required this.latitude,
    required this.longitude,
    this.phone,
    this.website,
    this.priceLevel,
    this.photoUrl,
    required this.verified,
    this.rating,
    required this.reviewCount,
    required this.ratingDistribution,
    this.openNow,
    required this.hours,
    required this.dishes,
    required this.popularDishes,
    this.createdBy,
    required this.saved,
    this.myReviewId,
    required this.mine,
  });

  final int id;
  final String name;
  final String? description;
  final String category;
  final List<String> cuisines;
  final String address;
  final String? neighborhood;
  final String city;
  final double latitude;
  final double longitude;
  final String? phone;
  final String? website;
  final int? priceLevel;
  final String? photoUrl;
  final bool verified;
  final double? rating;
  final int reviewCount;
  final Map<int, int> ratingDistribution;
  final bool? openNow;
  final List<Hours> hours;
  final List<Dish> dishes;
  final List<PopularDish> popularDishes;
  final UserSummary? createdBy;
  final bool saved;
  final int? myReviewId;
  final bool mine;

  factory PlaceDetail.fromJson(Map<String, dynamic> j) => PlaceDetail(
        id: j['id'] as int,
        name: j['name'] as String,
        description: j['description'] as String?,
        category: j['category'] as String,
        cuisines: (j['cuisines'] as List).cast<String>(),
        address: j['address'] as String,
        neighborhood: j['neighborhood'] as String?,
        city: j['city'] as String,
        latitude: _double(j['latitude'])!,
        longitude: _double(j['longitude'])!,
        phone: j['phone'] as String?,
        website: j['website'] as String?,
        priceLevel: j['priceLevel'] as int?,
        photoUrl: j['photoUrl'] as String?,
        verified: j['verified'] as bool,
        rating: _double(j['rating']),
        reviewCount: j['reviewCount'] as int,
        ratingDistribution: (j['ratingDistribution'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(int.parse(k), (v as num).toInt())),
        openNow: j['openNow'] as bool?,
        hours: (j['hours'] as List)
            .map((e) => Hours(e['dayOfWeek'] as int, e['opens'] as String, e['closes'] as String))
            .toList(),
        dishes: (j['dishes'] as List).map((e) => Dish(e['name'] as String, _double(e['priceMad']))).toList(),
        popularDishes: (j['popularDishes'] as List)
            .map((e) => PopularDish(e['name'] as String, _double(e['rating'])!, e['mentions'] as int))
            .toList(),
        createdBy: j['createdBy'] == null ? null : UserSummary.fromJson(j['createdBy'] as Map<String, dynamic>),
        saved: j['saved'] as bool,
        myReviewId: j['myReviewId'] as int?,
        mine: j['mine'] as bool,
      );
}

class DishRating {
  DishRating(this.name, this.rating);

  final String name;
  final int rating;

  Map<String, dynamic> toJson() => {'name': name, 'rating': rating};
}

class Review {
  Review({
    required this.id,
    required this.placeId,
    required this.placeName,
    required this.author,
    required this.rating,
    this.text,
    required this.photos,
    required this.dishes,
    required this.helpfulCount,
    required this.helpfulByMe,
    required this.mine,
    required this.createdAt,
  });

  final int id;
  final int placeId;
  final String placeName;
  final UserSummary author;
  final int rating;
  final String? text;
  final List<String> photos;
  final List<DishRating> dishes;
  final int helpfulCount;
  final bool helpfulByMe;
  final bool mine;
  final DateTime createdAt;

  factory Review.fromJson(Map<String, dynamic> j) => Review(
        id: j['id'] as int,
        placeId: j['place']['id'] as int,
        placeName: j['place']['name'] as String,
        author: UserSummary.fromJson(j['author'] as Map<String, dynamic>),
        rating: j['rating'] as int,
        text: j['text'] as String?,
        photos: (j['photos'] as List).cast<String>(),
        dishes: (j['dishes'] as List).map((e) => DishRating(e['name'] as String, e['rating'] as int)).toList(),
        helpfulCount: j['helpfulCount'] as int,
        helpfulByMe: j['helpfulByMe'] as bool,
        mine: j['mine'] as bool,
        createdAt: _date(j['createdAt']),
      );

  Review copyWith({int? helpfulCount, bool? helpfulByMe}) => Review(
        id: id,
        placeId: placeId,
        placeName: placeName,
        author: author,
        rating: rating,
        text: text,
        photos: photos,
        dishes: dishes,
        helpfulCount: helpfulCount ?? this.helpfulCount,
        helpfulByMe: helpfulByMe ?? this.helpfulByMe,
        mine: mine,
        createdAt: createdAt,
      );
}

class ReviewPage {
  ReviewPage(this.items, this.total);

  final List<Review> items;
  final int total;

  factory ReviewPage.fromJson(Map<String, dynamic> j) => ReviewPage(
        (j['items'] as List).map((e) => Review.fromJson(e as Map<String, dynamic>)).toList(),
        j['total'] as int,
      );
}

class CuisineCount {
  CuisineCount(this.key, this.places);

  final String key;
  final int places;
}

class PlaceCard {
  PlaceCard({
    required this.id,
    required this.name,
    required this.category,
    this.neighborhood,
    required this.latitude,
    required this.longitude,
    this.rating,
    required this.reviewCount,
  });

  final int id;
  final String name;
  final String category;
  final String? neighborhood;
  final double latitude;
  final double longitude;
  final double? rating;
  final int reviewCount;

  factory PlaceCard.fromJson(Map<String, dynamic> j) => PlaceCard(
        id: j['id'] as int,
        name: j['name'] as String,
        category: j['category'] as String,
        neighborhood: j['neighborhood'] as String?,
        latitude: _double(j['latitude'])!,
        longitude: _double(j['longitude'])!,
        rating: _double(j['rating']),
        reviewCount: j['reviewCount'] as int,
      );
}

class Question {
  Question({
    required this.id,
    required this.author,
    required this.text,
    this.areaName,
    required this.latitude,
    required this.longitude,
    required this.resolved,
    required this.messageCount,
    required this.lastMessageAt,
    required this.createdAt,
    this.distanceKm,
    required this.mine,
  });

  final int id;
  final UserSummary author;
  final String text;
  final String? areaName;
  final double latitude;
  final double longitude;
  final bool resolved;
  final int messageCount;
  final DateTime lastMessageAt;
  final DateTime createdAt;
  final double? distanceKm;
  final bool mine;

  factory Question.fromJson(Map<String, dynamic> j) => Question(
        id: j['id'] as int,
        author: UserSummary.fromJson(j['author'] as Map<String, dynamic>),
        text: j['text'] as String,
        areaName: j['areaName'] as String?,
        latitude: _double(j['latitude'])!,
        longitude: _double(j['longitude'])!,
        resolved: j['resolved'] as bool,
        messageCount: j['messageCount'] as int,
        lastMessageAt: _date(j['lastMessageAt']),
        createdAt: _date(j['createdAt']),
        distanceKm: _double(j['distanceKm']),
        mine: j['mine'] as bool,
      );
}

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.questionId,
    required this.author,
    required this.text,
    this.place,
    required this.createdAt,
  });

  final int id;
  final int questionId;
  final UserSummary author;
  final String text;
  final PlaceCard? place;
  final DateTime createdAt;

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as int,
        questionId: j['questionId'] as int,
        author: UserSummary.fromJson(j['author'] as Map<String, dynamic>),
        text: j['text'] as String,
        place: j['place'] == null ? null : PlaceCard.fromJson(j['place'] as Map<String, dynamic>),
        createdAt: _date(j['createdAt']),
      );
}

/// Filters of the map search.
class SearchFilters {
  const SearchFilters({
    this.query = '',
    this.category,
    this.cuisine,
    this.minRating,
    this.maxPrice,
    this.openNow = false,
    this.sort,
  });

  final String query;
  final String? category;
  final String? cuisine;
  final double? minRating;
  final int? maxPrice;
  final bool openNow;
  final String? sort;

  bool get isEmpty =>
      query.isEmpty && category == null && cuisine == null && minRating == null && maxPrice == null && !openNow;

  SearchFilters copyWith({
    String? query,
    String? Function()? category,
    String? Function()? cuisine,
    double? Function()? minRating,
    int? Function()? maxPrice,
    bool? openNow,
    String? Function()? sort,
  }) =>
      SearchFilters(
        query: query ?? this.query,
        category: category != null ? category() : this.category,
        cuisine: cuisine != null ? cuisine() : this.cuisine,
        minRating: minRating != null ? minRating() : this.minRating,
        maxPrice: maxPrice != null ? maxPrice() : this.maxPrice,
        openNow: openNow ?? this.openNow,
        sort: sort != null ? sort() : this.sort,
      );
}
