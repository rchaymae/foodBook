# foodBook

A maps app for food. Search for a dish, a cuisine or a place, and find restaurants, cafés,
bakeries and street food on the map. You can read and write reviews, save places, and ask
people nearby where to find something in a live chat.

It has three parts, which all use the same API:

| Folder | What it is |
| --- | --- |
| `foodbook-backend/foodbook` | Spring Boot 3.5 API (Java 21): REST, plus STOMP over WebSocket for the chat; PostgreSQL or H2 |
| `foodbook-frontend` | Angular 21 web app with a Leaflet / OpenStreetMap map |
| `foodbook-mobile` | Flutter app for Android and iOS (it also runs in a browser) |

The demo data is a map of Casablanca. The places are fictional (made-up names in real
neighbourhoods), so no real business gets invented reviews. Demo login: `salma` / `foodbook123`
(also `youssef`, `nora`, `karim`, `ines`).

![Place page on the web](docs/web-place.png)

## Features

- **Map search**: free text matches place names, neighbourhoods, cuisines and dishes on the menu
  ("tagine", "msemen", "sushi"). Filters: open now, 4+ stars, price, category and cuisine. Results
  are sorted by distance, rating (an average weighted so one 5-star review does not win), number of
  reviews, or best match. You can search the visible map area or around you.
- **Place pages**: rating breakdown, "recommended dishes" taken from reviewers' dish ratings, menu
  with prices in MAD, opening hours (slots that run past midnight are handled), and directions on OpenStreetMap.
- **Reviews**: one per person and place, with 1–5 stars, text, dish ratings and up to 5 photos. Other
  people can vote a review "helpful". A place's rating is updated when a review is written, edited or deleted.
- **Ask the community**: post a question tied to where you are ("Where can I find good pastilla
  near Maarif?"). People answer in a live chat and can attach a place from the map. The person
  who asked can mark the question solved.
- **Accounts**: register or log in (JWT), a profile with an avatar, your reviews and stats, and saved places.
- **Add a missing place**: it appears on the map marked "not verified".
- **French and English** in both apps.

<p>
  <img src="docs/mobile-map.png" width="260" alt="Flutter app: map">
  <img src="docs/mobile-chat.png" width="260" alt="Flutter app: live chat">
</p>

## Run it

### Everything with Docker

```bash
docker compose up --build
```

Web app: http://localhost:8081 · API: http://localhost:8080 · PostgreSQL: localhost:5432

### For development

Backend (H2 in memory, demo data loaded; no database to install):

```bash
cd foodbook-backend/foodbook
./mvnw spring-boot:run
```

To use PostgreSQL, set `DB_URL=jdbc:postgresql://localhost:5432/foodbook`, `DB_USER` and `DB_PASSWORD`.

Web app (proxies `/api`, `/media` and `/ws` to port 8080):

```bash
cd foodbook-frontend
npm install
npx ng serve
```

Then open http://localhost:4200.

Mobile app: see [foodbook-mobile/README.md](foodbook-mobile/README.md).

```bash
cd foodbook-mobile
flutter run
```

### Settings (backend environment variables)

| Variable | Default | |
| --- | --- | --- |
| `DB_URL`, `DB_USER`, `DB_PASSWORD` | H2 in memory | database |
| `JWT_SECRET` | a development value | **set this in production** (32+ characters) |
| `JWT_EXPIRATION_MINUTES` | 43200 (30 days) | token lifetime |
| `CORS_ALLOWED_ORIGINS` | `http://localhost:*,http://127.0.0.1:*` | origins allowed for the API and WebSocket (patterns allowed) |
| `FOODBOOK_MEDIA_DIR` | `./media` | where uploaded pictures are stored |
| `FOODBOOK_TIMEZONE` | `Africa/Casablanca` | used for "open now" |
| `FOODBOOK_SEED` | `true` | load the demo data into an empty database |
| `MAX_UPLOAD_SIZE`, `MAX_REQUEST_SIZE` | 10MB, 40MB | upload limits |

## API

All errors are returned as RFC 7807 problem details (`detail`, plus `errors` per field for validation).
Browsing needs no login. Every write needs `Authorization: Bearer <token>`.

| | |
| --- | --- |
| `POST /api/auth/register`, `POST /api/auth/login`, `GET /api/auth/me` | accounts |
| `GET /api/places/search?q=&lat=&lng=&radiusKm=` or `&north=&south=&east=&west=` | search; also `category`, `cuisine`, `minRating`, `maxPrice`, `openNow`, `sort` (`distance`, `rating`, `reviews`, `relevance`), `page`, `size` |
| `GET /api/places/{id}` | place page data |
| `POST /api/places`, `PUT /api/places/{id}`, `POST /api/places/{id}/photo` | suggest a place, edit or add a photo (only its creator, until it is verified) |
| `PUT` / `DELETE /api/places/{id}/save`, `GET /api/me/saved` | saved places |
| `GET /api/cuisines`, `GET /api/categories` | filter values |
| `GET /api/places/{id}/reviews?sort=recent\|helpful\|rating_high\|rating_low` | reviews |
| `POST /api/places/{id}/reviews` | JSON, or multipart with a `review` JSON part and `photos` parts |
| `PUT` / `DELETE /api/reviews/{id}` | edit (`keepPhotos` lists the photos to keep) or delete your review |
| `PUT` / `DELETE /api/reviews/{id}/helpful` | helpful vote |
| `GET /api/users/{username}`, `GET /api/users/{username}/reviews`, `GET` / `PUT /api/me`, `POST /api/me/avatar` | profiles |
| `GET /api/questions?lat=&lng=&radiusKm=`, `POST /api/questions`, `GET` / `DELETE /api/questions/{id}`, `PUT /api/questions/{id}/resolved` | community questions |
| `GET /api/questions/{id}/messages?before=\|after=`, `POST /api/questions/{id}/messages` | chat (a message can carry a `placeId`) |
| `GET /api/health` | health check |

**Live chat**: connect with STOMP to `ws://<host>/ws` and subscribe to `/topic/questions/{id}` for a
thread (events `MESSAGE` and `QUESTION_UPDATED`), or to `/topic/questions` for the list (events
`QUESTION_CREATED` and `QUESTION_UPDATED`). You send messages through REST, which checks your login
and then broadcasts the message. SEND frames from clients are refused. After a reconnect, a client
fetches what it missed with `?after=<last id>`.

## Tests

```bash
cd foodbook-backend/foodbook && ./mvnw test        # API integration tests (H2)
cd foodbook-mobile && flutter analyze && flutter test
cd foodbook-frontend && npx ng build && node e2e/smoke.cjs   # needs the backend and ng serve running
```

The web end-to-end test uses Playwright. It searches, filters, opens a place, registers, writes a
review with a photo, saves a place, adds a place on the map, asks a question and receives an
answer live from a second browser, then switches to French and checks the phone layout.

## Notes

- Map tiles come from `tile.openstreetmap.org`. That is fine for development and small use. For real
  traffic, follow the OpenStreetMap tile usage policy and use a tile provider or your own server.
- Distances use latitude/longitude with a bounding-box query and a Haversine check, so no PostGIS is
  needed. For very large data sets, PostGIS and a spatial index would be the next step.
- "Open now" uses `FOODBOOK_TIMEZONE`.
