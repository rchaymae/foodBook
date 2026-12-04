import { Injectable, computed, signal } from '@angular/core';

export type Lang = 'fr' | 'en';

const LANG_KEY = 'foodbook.lang';

/** [English, French] */
const T = {
  map: ['Map', 'Carte'],
  community: ['Ask the community', 'Demander'],
  saved: ['Saved', 'Favoris'],
  login: ['Log in', 'Se connecter'],
  logout: ['Log out', 'Se déconnecter'],
  register: ['Create account', 'Créer un compte'],
  profile: ['Profile', 'Profil'],
  searchHint: ['Tagine, sushi, msemen, a place…', 'Tajine, sushi, msemen, un lieu…'],
  search: ['Search', 'Rechercher'],
  searchThisArea: ['Search this area', 'Rechercher dans cette zone'],
  openNow: ['Open now', 'Ouvert'],
  rating4: ['4+ stars', '4+ étoiles'],
  cheap: ['Cheap', 'Pas cher'],
  filters: ['More filters', 'Plus de filtres'],
  cuisine: ['Cuisine', 'Cuisine'],
  anyCuisine: ['Any cuisine', 'Toutes cuisines'],
  sortBy: ['Sort by', 'Trier par'],
  sortDistance: ['Distance', 'Distance'],
  sortRating: ['Rating', 'Note'],
  sortReviews: ['Most reviewed', "Plus d'avis"],
  sortRelevance: ['Best match', 'Pertinence'],
  maxPrice: ['Max price', 'Prix max'],
  minRating: ['Min rating', 'Note min'],
  any: ['Any', 'Peu importe'],
  reset: ['Reset', 'Réinitialiser'],
  noResults: ['No place matches. Try another dish or zoom out.', 'Aucun lieu trouvé. Essayez un autre plat ou dézoomez.'],
  addPlace: ['Add a missing place', 'Ajouter un lieu manquant'],
  myLocation: ['My location', 'Ma position'],
  locationDenied: ['Location is off; showing Casablanca.', 'Localisation désactivée ; affichage de Casablanca.'],
  open: ['Open', 'Ouvert'],
  closed: ['Closed', 'Fermé'],
  hoursUnknown: ['Hours unknown', 'Horaires inconnus'],
  hours: ['Opening hours', 'Horaires'],
  menu: ['Menu', 'Menu'],
  popularDishes: ['Recommended dishes', 'Plats recommandés'],
  reviews: ['Reviews', 'Avis'],
  noReviews: ['No reviews yet. Be the first!', "Pas encore d'avis. Soyez le premier !"],
  writeReview: ['Write a review', 'Écrire un avis'],
  editReview: ['Edit my review', 'Modifier mon avis'],
  save: ['Save', 'Enregistrer'],
  savedLabel: ['Saved', 'Enregistré'],
  directions: ['Directions', 'Itinéraire'],
  website: ['Website', 'Site web'],
  notVerified: ['Suggested by a user, not verified yet', 'Proposé par un utilisateur, pas encore vérifié'],
  helpful: ['Helpful', 'Utile'],
  sortRecent: ['Most recent', 'Plus récents'],
  sortHelpful: ['Most helpful', 'Plus utiles'],
  sortHigh: ['Highest rated', 'Meilleures notes'],
  sortLow: ['Lowest rated', 'Moins bonnes notes'],
  loadMore: ['Load more', 'Voir plus'],
  back: ['Back', 'Retour'],
  closedAllDay: ['Closed', 'Fermé'],
  yourRating: ['Your rating', 'Votre note'],
  yourReview: ['Tell others about the food, the service, the prices…', 'Parlez du goût, du service, des prix…'],
  dishesYouTried: ['Dishes you tried', 'Plats goûtés'],
  dishName: ['Dish name', 'Nom du plat'],
  add: ['Add', 'Ajouter'],
  photos: ['Photos (5 max)', 'Photos (5 max)'],
  addPhotos: ['Add photos', 'Ajouter des photos'],
  publish: ['Publish', 'Publier'],
  delete: ['Delete', 'Supprimer'],
  deleteReviewConfirm: ['Delete your review?', 'Supprimer votre avis ?'],
  cancel: ['Cancel', 'Annuler'],
  pickRating: ['Choose a rating', 'Choisissez une note'],
  askTitle: ['Ask the community', 'Demandez à la communauté'],
  askIntro: ['Looking for a dish? Ask people who live nearby.', 'Vous cherchez un plat ? Demandez aux gens du quartier.'],
  askHint: ['Where can I find good pastilla near Maarif?', 'Où trouver une bonne pastilla près du Maarif ?'],
  area: ['Area (optional)', 'Quartier (facultatif)'],
  askButton: ['Ask', 'Demander'],
  noQuestions: ['No questions nearby yet. Ask the first one!', 'Pas encore de questions ici. Posez la première !'],
  resolved: ['Solved', 'Résolu'],
  markResolved: ['Mark as solved', 'Marquer résolu'],
  reopen: ['Reopen', 'Rouvrir'],
  messageHint: ['Suggest a place or answer…', 'Proposez un lieu ou répondez…'],
  send: ['Send', 'Envoyer'],
  attachPlace: ['Attach a place', 'Joindre un lieu'],
  live: ['Live', 'En direct'],
  reconnecting: ['Reconnecting…', 'Reconnexion…'],
  noMessages: ['No answers yet.', 'Pas encore de réponses.'],
  pickQuestion: ['Pick a question to see the answers.', 'Choisissez une question pour voir les réponses.'],
  loginOrEmail: ['Username or email', "Nom d'utilisateur ou e-mail"],
  username: ['Username', "Nom d'utilisateur"],
  email: ['Email', 'E-mail'],
  password: ['Password', 'Mot de passe'],
  displayName: ['Display name', 'Nom affiché'],
  noAccount: ['No account yet? Create one', 'Pas de compte ? Créez-en un'],
  haveAccount: ['Already have an account? Log in', 'Déjà un compte ? Connectez-vous'],
  demoHint: ['Demo account: salma / foodbook123', 'Compte de démo : salma / foodbook123'],
  editProfile: ['Edit profile', 'Modifier le profil'],
  changeAvatar: ['Change picture', 'Changer la photo'],
  bio: ['Bio', 'Bio'],
  city: ['City', 'Ville'],
  helpfulVotes: ['helpful votes', 'votes utiles'],
  questions: ['questions', 'questions'],
  noSaved: ['Click the bookmark on a place to save it here.', "Cliquez sur le signet d'un lieu pour l'enregistrer ici."],
  name: ['Name', 'Nom'],
  category: ['Category', 'Catégorie'],
  address: ['Address', 'Adresse'],
  neighborhood: ['Neighbourhood', 'Quartier'],
  cuisinesComma: ['Cuisines (comma separated)', 'Cuisines (séparées par des virgules)'],
  description: ['Description', 'Description'],
  phone: ['Phone', 'Téléphone'],
  priceLevel: ['Price level', 'Niveau de prix'],
  placeOnMap: ['Click the map to put the pin where the place is.', 'Cliquez sur la carte pour placer le lieu.'],
  suggestedThanks: ['Thanks! The place was added and will be checked.', 'Merci ! Le lieu a été ajouté et sera vérifié.'],
  networkError: ['Cannot reach the server.', 'Serveur injoignable.'],
  somethingWrong: ['Something went wrong.', 'Une erreur est survenue.'],
  required: ['Required', 'Obligatoire'],
  loginNeeded: ['Log in to do that', 'Connectez-vous pour continuer'],
  notFound: ['Not found', 'Introuvable'],
  places: ['places', 'lieux'],
  place: ['place', 'lieu'],
} satisfies Record<string, [string, string]>;

export type TKey = keyof typeof T;

const CATEGORY_LABELS: Record<string, [string, string]> = {
  RESTAURANT: ['Restaurant', 'Restaurant'],
  CAFE: ['Café', 'Café'],
  BAKERY: ['Bakery', 'Boulangerie'],
  PASTRY: ['Pastry shop', 'Pâtisserie'],
  STREET_FOOD: ['Street food', 'Street food'],
  FAST_FOOD: ['Fast food', 'Fast-food'],
  SEAFOOD_STALL: ['Seafood stall', 'Poisson grillé'],
  ICE_CREAM: ['Ice cream', 'Glacier'],
  MARKET: ['Market', 'Marché'],
};

const CUISINE_LABELS: Record<string, [string, string]> = {
  moroccan: ['Moroccan', 'Marocaine'], seafood: ['Seafood', 'Fruits de mer'], breakfast: ['Breakfast', 'Petit-déjeuner'],
  french: ['French', 'Française'], italian: ['Italian', 'Italienne'], japanese: ['Japanese', 'Japonaise'],
  chinese: ['Chinese', 'Chinoise'], vegetarian: ['Vegetarian', 'Végétarienne'], healthy: ['Healthy', 'Healthy'],
  dessert: ['Desserts', 'Desserts'], pastry: ['Pastries', 'Pâtisseries'], coffee: ['Coffee', 'Café'], tea: ['Tea', 'Thé'],
  sandwiches: ['Sandwiches', 'Sandwichs'], burgers: ['Burgers', 'Burgers'], pizza: ['Pizza', 'Pizza'],
  sushi: ['Sushi', 'Sushi'], grill: ['Grill', 'Grillades'], soup: ['Soup', 'Soupes'], ice_cream: ['Ice cream', 'Glaces'],
  middle_eastern: ['Middle Eastern', 'Orientale'], mexican: ['Mexican', 'Mexicaine'], tacos: ['Tacos', 'Tacos'],
  american: ['American', 'Américaine'], spanish: ['Spanish', 'Espagnole'], street_food: ['Street food', 'Street food'],
};

const DAYS: Record<Lang, string[]> = {
  en: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
  fr: ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'],
};

/** French and English. Reading {@link lang} in a template keeps the view in sync when it changes. */
@Injectable({ providedIn: 'root' })
export class I18nService {
  readonly lang = signal<Lang>(initialLang());
  readonly isFr = computed(() => this.lang() === 'fr');

  constructor() {
    document.documentElement.lang = this.lang();
  }

  setLang(lang: Lang) {
    this.lang.set(lang);
    localStorage.setItem(LANG_KEY, lang);
    document.documentElement.lang = lang;
  }

  t(key: TKey): string {
    return T[key][this.isFr() ? 1 : 0];
  }

  category(key: string): string {
    return CATEGORY_LABELS[key]?.[this.isFr() ? 1 : 0] ?? key;
  }

  cuisine(key: string): string {
    const known = CUISINE_LABELS[key];
    if (known) return known[this.isFr() ? 1 : 0];
    const words = key.replace(/_/g, ' ');
    return words.charAt(0).toUpperCase() + words.slice(1);
  }

  day(dayOfWeek: number): string {
    return DAYS[this.lang()][dayOfWeek - 1];
  }

  reviewsCount(n: number): string {
    return this.isFr() ? `${n} avis` : `${n} review${n === 1 ? '' : 's'}`;
  }

  answers(n: number): string {
    return this.isFr() ? `${n} réponse${n > 1 ? 's' : ''}` : `${n} answer${n === 1 ? '' : 's'}`;
  }

  placesCount(n: number): string {
    return `${n} ${n === 1 ? this.t('place') : this.t('places')}`;
  }

  distance(km: number): string {
    return km < 1 ? `${Math.round(km * 1000)} m` : `${km.toFixed(1)} km`;
  }

  timeAgo(iso: string): string {
    const minutes = Math.floor((Date.now() - new Date(iso).getTime()) / 60000);
    const fr = this.isFr();
    if (minutes < 1) return fr ? "à l'instant" : 'now';
    if (minutes < 60) return fr ? `il y a ${minutes} min` : `${minutes} min ago`;
    const hours = Math.floor(minutes / 60);
    if (hours < 24) return fr ? `il y a ${hours} h` : `${hours} h ago`;
    const days = Math.floor(hours / 24);
    if (days < 30) return fr ? `il y a ${days} j` : `${days} d ago`;
    return new Date(iso).toLocaleDateString(fr ? 'fr-FR' : 'en-GB');
  }
}

function initialLang(): Lang {
  const stored = localStorage.getItem(LANG_KEY);
  if (stored === 'fr' || stored === 'en') return stored;
  return navigator.language?.toLowerCase().startsWith('fr') ? 'fr' : 'en';
}
