import 'package:material_ui/material_ui.dart';

/// French and English texts. The language follows the app setting (or the phone's language).
class S {
  const S(this.fr);

  final bool fr;

  static S of(BuildContext context) => S(Localizations.localeOf(context).languageCode == 'fr');

  String t(String en, String frText) => fr ? frText : en;

  // navigation
  String get map => t('Map', 'Carte');
  String get community => t('Ask', 'Demander');
  String get saved => t('Saved', 'Favoris');
  String get profile => t('Profile', 'Profil');

  // map & search
  String get searchHint => t('Tagine, sushi, msemen, a place…', 'Tajine, sushi, msemen, un lieu…');
  String get searchThisArea => t('Search this area', 'Rechercher ici');
  String get openNow => t('Open now', 'Ouvert');
  String get rating4 => t('4+ stars', '4+ étoiles');
  String get cheap => t('Cheap', 'Pas cher');
  String get allCategories => t('All', 'Tout');
  String get noResults => t('No place matches. Try another dish or zoom out.', 'Aucun lieu trouvé. Essayez un autre plat ou dézoomez.');
  String resultsCount(int n) => fr ? '$n lieu${n > 1 ? 'x' : ''}' : '$n place${n == 1 ? '' : 's'}';
  String get myLocation => t('My location', 'Ma position');
  String get locationDenied => t('Location is off; showing Casablanca.', 'Localisation désactivée ; affichage de Casablanca.');
  String get filters => t('Filters', 'Filtres');
  String get cuisine => t('Cuisine', 'Cuisine');
  String get anyCuisine => t('Any cuisine', 'Toutes cuisines');
  String get sortBy => t('Sort by', 'Trier par');
  String get sortDistance => t('Distance', 'Distance');
  String get sortRating => t('Rating', 'Note');
  String get sortReviews => t('Most reviewed', 'Plus d\'avis');
  String get sortRelevance => t('Best match', 'Pertinence');
  String get maxPrice => t('Max price', 'Prix max');
  String get minRating => t('Min rating', 'Note min');
  String get apply => t('Apply', 'Appliquer');
  String get reset => t('Reset', 'Réinitialiser');
  String get list => t('List', 'Liste');
  String get addPlace => t('Add a place', 'Ajouter un lieu');

  // place
  String get open => t('Open', 'Ouvert');
  String get closed => t('Closed', 'Fermé');
  String get hoursUnknown => t('Hours unknown', 'Horaires inconnus');
  String get hours => t('Opening hours', 'Horaires');
  String get menu => t('Menu', 'Menu');
  String get popularDishes => t('Recommended dishes', 'Plats recommandés');
  String get reviews => t('Reviews', 'Avis');
  String reviewsCount(int n) => fr ? '$n avis' : '$n review${n == 1 ? '' : 's'}';
  String get noReviews => t('No reviews yet. Be the first!', 'Pas encore d\'avis. Soyez le premier !');
  String get writeReview => t('Write a review', 'Écrire un avis');
  String get editReview => t('Edit my review', 'Modifier mon avis');
  String get save => t('Save', 'Enregistrer');
  String get savedLabel => t('Saved', 'Enregistré');
  String get directions => t('Directions', 'Itinéraire');
  String get call => t('Call', 'Appeler');
  String get website => t('Website', 'Site web');
  String get notVerified => t('Suggested by a user, not verified yet', 'Proposé par un utilisateur, pas encore vérifié');
  String get helpful => t('Helpful', 'Utile');
  String get sortRecent => t('Most recent', 'Plus récents');
  String get sortHelpful => t('Most helpful', 'Plus utiles');
  String get sortHigh => t('Highest', 'Meilleures notes');
  String get sortLow => t('Lowest', 'Moins bonnes notes');
  String get loadMore => t('Load more', 'Voir plus');
  String get mad => t('MAD', 'DH');
  String kmAway(double km) => km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';
  List<String> get days => fr
      ? ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche']
      : ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  String get closedAllDay => t('Closed', 'Fermé');

  // review editor
  String get yourRating => t('Your rating', 'Votre note');
  String get yourReview => t('Tell others about the food, the service, the prices…', 'Parlez du goût, du service, des prix…');
  String get dishesYouTried => t('Dishes you tried', 'Plats goûtés');
  String get addDish => t('Add a dish', 'Ajouter un plat');
  String get dishName => t('Dish name', 'Nom du plat');
  String get photos => t('Photos', 'Photos');
  String get addPhoto => t('Add photos', 'Ajouter des photos');
  String get publish => t('Publish', 'Publier');
  String get delete => t('Delete', 'Supprimer');
  String get deleteReviewConfirm => t('Delete your review?', 'Supprimer votre avis ?');
  String get cancel => t('Cancel', 'Annuler');
  String get pickRating => t('Choose a rating', 'Choisissez une note');
  String get maxPhotos => t('5 photos at most', '5 photos maximum');

  // community
  String get askTitle => t('Ask the community', 'Demandez à la communauté');
  String get askHint => t('Where can I find good pastilla near Maarif?', 'Où trouver une bonne pastilla près du Maarif ?');
  String get area => t('Area (optional)', 'Quartier (facultatif)');
  String get askButton => t('Ask', 'Demander');
  String get noQuestions => t('No questions nearby yet. Ask the first one!', 'Pas encore de questions ici. Posez la première !');
  String answers(int n) => fr ? '$n réponse${n > 1 ? 's' : ''}' : '$n answer${n == 1 ? '' : 's'}';
  String get resolved => t('Solved', 'Résolu');
  String get markResolved => t('Mark as solved', 'Marquer résolu');
  String get reopen => t('Reopen', 'Rouvrir');
  String get messageHint => t('Suggest a place or answer…', 'Proposez un lieu ou répondez…');
  String get attachPlace => t('Attach a place', 'Joindre un lieu');
  String get live => t('Live', 'En direct');
  String get reconnecting => t('Reconnecting…', 'Reconnexion…');
  String get noMessages => t('No answers yet.', 'Pas encore de réponses.');

  // auth & profile
  String get login => t('Log in', 'Se connecter');
  String get register => t('Create account', 'Créer un compte');
  String get logout => t('Log out', 'Se déconnecter');
  String get loginOrEmail => t('Username or email', 'Nom d\'utilisateur ou e-mail');
  String get username => t('Username', 'Nom d\'utilisateur');
  String get email => t('Email', 'E-mail');
  String get password => t('Password', 'Mot de passe');
  String get displayName => t('Display name', 'Nom affiché');
  String get noAccount => t('No account yet? Create one', 'Pas de compte ? Créez-en un');
  String get haveAccount => t('Already have an account? Log in', 'Déjà un compte ? Connectez-vous');
  String get loginNeeded => t('Log in to do that', 'Connectez-vous pour continuer');
  String get demoHint => t('Demo: salma / foodbook123', 'Démo : salma / foodbook123');
  String get editProfile => t('Edit profile', 'Modifier le profil');
  String get bio => t('Bio', 'Bio');
  String get city => t('City', 'Ville');
  String get helpfulVotes => t('helpful votes', 'votes utiles');
  String get questionsLabel => t('questions', 'questions');
  String get noSaved => t('Tap the bookmark on a place to save it here.', 'Touchez le signet d\'un lieu pour l\'enregistrer ici.');
  String get settings => t('Settings', 'Paramètres');
  String get language => t('Language', 'Langue');
  String get serverUrl => t('Server address', 'Adresse du serveur');
  String get systemLanguage => t('Phone language', 'Langue du téléphone');

  // add place
  String get name => t('Name', 'Nom');
  String get categoryLabel => t('Category', 'Catégorie');
  String get address => t('Address', 'Adresse');
  String get neighborhood => t('Neighbourhood', 'Quartier');
  String get cuisinesComma => t('Cuisines (comma separated)', 'Cuisines (séparées par des virgules)');
  String get priceLevel => t('Price level', 'Niveau de prix');
  String get placeOnMap => t('The place is at the centre of the map. Move the map to adjust.', 'Le lieu est au centre de la carte. Déplacez la carte pour ajuster.');
  String get suggestedThanks => t('Thanks! The place was added and will be checked.', 'Merci ! Le lieu a été ajouté et sera vérifié.');

  // errors
  String get retry => t('Retry', 'Réessayer');
  String get networkError => t('Cannot reach the server. Check the address in Settings.', 'Serveur injoignable. Vérifiez l\'adresse dans Paramètres.');
  String get requiredField => t('Required', 'Obligatoire');
  String errorText(Object e) => '$e' == 'network' ? networkError : '$e';

  String category(String key) => (fr ? _categoriesFr : _categoriesEn)[key] ?? key;

  String cuisineLabel(String key) =>
      (fr ? _cuisinesFr : _cuisinesEn)[key] ?? (key.isEmpty ? key : key[0].toUpperCase() + key.substring(1).replaceAll('_', ' '));

  static const categoryKeys = [
    'RESTAURANT', 'CAFE', 'BAKERY', 'PASTRY', 'STREET_FOOD', 'FAST_FOOD', 'SEAFOOD_STALL', 'ICE_CREAM', 'MARKET',
  ];

  static const _categoriesEn = {
    'RESTAURANT': 'Restaurant', 'CAFE': 'Café', 'BAKERY': 'Bakery', 'PASTRY': 'Pastry shop',
    'STREET_FOOD': 'Street food', 'FAST_FOOD': 'Fast food', 'SEAFOOD_STALL': 'Seafood stall',
    'ICE_CREAM': 'Ice cream', 'MARKET': 'Market',
  };
  static const _categoriesFr = {
    'RESTAURANT': 'Restaurant', 'CAFE': 'Café', 'BAKERY': 'Boulangerie', 'PASTRY': 'Pâtisserie',
    'STREET_FOOD': 'Street food', 'FAST_FOOD': 'Fast-food', 'SEAFOOD_STALL': 'Poisson grillé',
    'ICE_CREAM': 'Glacier', 'MARKET': 'Marché',
  };
  static const _cuisinesEn = {
    'moroccan': 'Moroccan', 'seafood': 'Seafood', 'breakfast': 'Breakfast', 'french': 'French',
    'italian': 'Italian', 'japanese': 'Japanese', 'chinese': 'Chinese', 'vegetarian': 'Vegetarian',
    'healthy': 'Healthy', 'dessert': 'Desserts', 'pastry': 'Pastries', 'coffee': 'Coffee', 'tea': 'Tea',
    'sandwiches': 'Sandwiches', 'burgers': 'Burgers', 'pizza': 'Pizza', 'sushi': 'Sushi', 'grill': 'Grill',
    'soup': 'Soup', 'ice_cream': 'Ice cream', 'middle_eastern': 'Middle Eastern', 'mexican': 'Mexican',
    'tacos': 'Tacos', 'american': 'American', 'spanish': 'Spanish', 'street_food': 'Street food',
  };
  static const _cuisinesFr = {
    'moroccan': 'Marocaine', 'seafood': 'Fruits de mer', 'breakfast': 'Petit-déjeuner', 'french': 'Française',
    'italian': 'Italienne', 'japanese': 'Japonaise', 'chinese': 'Chinoise', 'vegetarian': 'Végétarienne',
    'healthy': 'Healthy', 'dessert': 'Desserts', 'pastry': 'Pâtisseries', 'coffee': 'Café', 'tea': 'Thé',
    'sandwiches': 'Sandwichs', 'burgers': 'Burgers', 'pizza': 'Pizza', 'sushi': 'Sushi', 'grill': 'Grillades',
    'soup': 'Soupes', 'ice_cream': 'Glaces', 'middle_eastern': 'Orientale', 'mexican': 'Mexicaine',
    'tacos': 'Tacos', 'american': 'Américaine', 'spanish': 'Espagnole', 'street_food': 'Street food',
  };

  String timeAgo(DateTime time) {
    final d = DateTime.now().difference(time);
    if (d.inMinutes < 1) return t('now', 'à l\'instant');
    if (d.inMinutes < 60) return fr ? 'il y a ${d.inMinutes} min' : '${d.inMinutes} min ago';
    if (d.inHours < 24) return fr ? 'il y a ${d.inHours} h' : '${d.inHours} h ago';
    if (d.inDays < 30) return fr ? 'il y a ${d.inDays} j' : '${d.inDays} d ago';
    return '${time.day.toString().padLeft(2, '0')}/${time.month.toString().padLeft(2, '0')}/${time.year}';
  }
}
