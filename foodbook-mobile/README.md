# foodBook mobile (Flutter)

The foodBook app for Android and iOS (it also runs in a browser). It talks to the same
Spring Boot backend as the web app, through the REST API and the live chat WebSocket.

- **Map**: OpenStreetMap with food places as pins, search by dish, cuisine or name, quick filters
  (open now, 4+ stars, cheap, category) and more filters (sort, price, rating, cuisine).
- **Place page**: rating breakdown, recommended dishes, menu with prices in MAD, opening hours,
  reviews (sort, "helpful" votes), save to favourites.
- **Reviews**: stars, text, dish ratings and up to 5 photos.
- **Ask**: questions near you, answered in a live chat where people can attach a place.
- **Profile**: your reviews and stats, avatar, saved places; settings for language (FR/EN) and server address.

## Run

Start the backend first (see the main README), then:

```bash
flutter pub get
flutter run                                   # phone, emulator or Chrome
flutter run --dart-define=API_URL=http://192.168.1.10:8080   # a real phone on your Wi-Fi
```

Default server address: `http://10.0.2.2:8080` on the Android emulator (that is your computer),
`http://localhost:8080` elsewhere. You can change it in the app under Profile → Settings.
Demo login: `salma` / `foodbook123`.

## Check

```bash
flutter analyze
flutter test
flutter build web --no-web-resources-cdn --dart-define=API_URL=http://localhost:8080
flutter build apk          # needs the Android SDK
```

Map tiles come from tile.openstreetmap.org; for heavy production traffic use your own tile
server or a tile provider, as the OpenStreetMap tile usage policy asks.
