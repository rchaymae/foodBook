# Spec: foodBook

**Repo:** rchaymae/foodBook

## Purpose
foodBook is a maps app for food. People search for food and restaurants on a map, read and write
reviews, and ask others in a chat where to find a type of food. There is a web app and a Flutter
mobile app, and both use the same Spring Boot API.

## Parts
- `foodbook-backend/foodbook`: Spring Boot 3.5.4, Java 21. It uses JWT (HS256) auth, Flyway, and
  PostgreSQL (H2 by default and in tests). REST is under `/api`, pictures are under `/media`, and
  STOMP runs at `/ws`.
- `foodbook-frontend`: Angular 21 (zoneless, signals), Leaflet with OpenStreetMap tiles, and
  `@stomp/stompjs`. It is in French and English.
- `foodbook-mobile`: Flutter, using Riverpod, go_router, dio, flutter_map, geolocator,
  image_picker and stomp_dart_client. It is in French and English.

## Domain
- **User**: username, email, BCrypt password, display name, bio, city and avatar.
- **Place**:
  - name, category (restaurant, café, bakery, pastry, street food, fast food, seafood stall, ice cream, market) and cuisines
  - address, neighbourhood, city and latitude/longitude
  - phone, website, price level 1–4 and photo
  - menu: dishes with a price in MAD
  - opening hours per day, with slots that can pass midnight
  - verified flag and creator
  - rating sum and review count, kept in sync with the reviews
- **Review**: one per user and place, with 1–5 stars, text, up to 5 photos, dish ratings and a helpful count.
- **SavedPlace** and **ReviewHelpful** are join tables.
- **Question**: text, area name and location, resolved flag, message count and last activity.
- **Message**: belongs to a question and has an author, text and an optional place.

## Behaviour
- **Search**:
  - Finds places within a circle (latitude, longitude and radius) or inside the map bounds.
  - Text matches the place name, neighbourhood, description, cuisines and dish names.
  - Filters: category, cuisine, minimum rating, maximum price and open now.
  - Sorts by distance, rating (an average weighted toward 3.5 when there are few reviews), review count or relevance.
- Only the creator can edit a place they suggested, and only until it is verified.
- Each user can review a place once; a second attempt returns 409.
  - Only the author can edit or delete a review. Photos dropped in an edit are deleted from storage.
  - Users cannot vote "helpful" on their own review.
- The community list shows questions near a point (10 km by default).
  - Chat messages are posted over REST and broadcast after the commit to `/topic/questions/{id}` and `/topic/questions`.
  - Clients can only subscribe; they cannot send.
- Demo data: 5 users, 26 fictional places in Casablanca neighbourhoods, reviews, and 4 questions with answers.

## Acceptance
- `./mvnw test` passes: integration tests for search, reviews, saves, chat and security, plus unit tests for hours and distances.
- `flutter analyze` is clean and `flutter test` passes.
- `npx ng build` succeeds with no warnings, and the Playwright e2e test (`node e2e/smoke.cjs`) passes against a running backend.
