/** Types of the foodBook REST API (see foodbook-backend). */

export interface UserSummary {
  id: number;
  username: string;
  displayName: string;
  avatarUrl: string | null;
}

export interface AuthResponse {
  token: string;
  user: UserSummary;
}

export interface Profile {
  id: number;
  username: string;
  displayName: string;
  bio: string | null;
  city: string | null;
  avatarUrl: string | null;
  reviews: number;
  questions: number;
  helpfulVotes: number;
  me: boolean;
}

export const CATEGORIES = [
  'RESTAURANT', 'CAFE', 'BAKERY', 'PASTRY', 'STREET_FOOD', 'FAST_FOOD', 'SEAFOOD_STALL', 'ICE_CREAM', 'MARKET',
] as const;
export type Category = (typeof CATEGORIES)[number];

export interface PlaceSummary {
  id: number;
  name: string;
  category: Category;
  cuisines: string[];
  address: string;
  neighborhood: string | null;
  city: string;
  latitude: number;
  longitude: number;
  priceLevel: number | null;
  photoUrl: string | null;
  rating: number | null;
  reviewCount: number;
  openNow: boolean | null;
  distanceKm: number | null;
  verified: boolean;
  saved: boolean;
}

export interface SearchResult {
  items: PlaceSummary[];
  total: number;
  page: number;
  size: number;
}

export interface PlaceDetail {
  id: number;
  name: string;
  description: string | null;
  category: Category;
  cuisines: string[];
  address: string;
  neighborhood: string | null;
  city: string;
  latitude: number;
  longitude: number;
  phone: string | null;
  website: string | null;
  priceLevel: number | null;
  photoUrl: string | null;
  verified: boolean;
  rating: number | null;
  reviewCount: number;
  ratingDistribution: Partial<Record<string, number>>;
  openNow: boolean | null;
  hours: { dayOfWeek: number; opens: string; closes: string }[];
  dishes: { name: string; priceMad: number | null }[];
  popularDishes: { name: string; rating: number; mentions: number }[];
  createdBy: UserSummary | null;
  createdAt: string;
  saved: boolean;
  myReviewId: number | null;
  mine: boolean;
}

export interface DishRating {
  name: string;
  rating: number;
}

export interface Review {
  id: number;
  place: { id: number; name: string };
  author: UserSummary;
  rating: number;
  text: string | null;
  photos: string[];
  dishes: DishRating[];
  helpfulCount: number;
  helpfulByMe: boolean;
  mine: boolean;
  createdAt: string;
  updatedAt: string;
}

export interface ReviewPage {
  items: Review[];
  total: number;
  page: number;
  size: number;
}

export interface ReviewRequest {
  rating: number;
  text: string;
  dishes: DishRating[];
  keepPhotos?: string[];
}

export interface CuisineCount {
  key: string;
  places: number;
}

export interface PlaceCard {
  id: number;
  name: string;
  category: Category;
  neighborhood: string | null;
  latitude: number;
  longitude: number;
  photoUrl: string | null;
  rating: number | null;
  reviewCount: number;
}

export interface Question {
  id: number;
  author: UserSummary;
  text: string;
  areaName: string | null;
  latitude: number;
  longitude: number;
  resolved: boolean;
  messageCount: number;
  lastMessageAt: string;
  createdAt: string;
  distanceKm: number | null;
  mine: boolean;
}

export interface ChatMessage {
  id: number;
  questionId: number;
  author: UserSummary;
  text: string;
  place: PlaceCard | null;
  createdAt: string;
}

/** Pushed on /topic/questions and /topic/questions/{id}. */
export interface ChatEvent {
  type: 'MESSAGE' | 'QUESTION_CREATED' | 'QUESTION_UPDATED';
  question: Question | null;
  message: ChatMessage | null;
}

export interface SearchFilters {
  q: string;
  category: Category | null;
  cuisine: string | null;
  minRating: number | null;
  maxPrice: number | null;
  openNow: boolean;
  sort: 'distance' | 'rating' | 'reviews' | 'relevance' | null;
}

export const EMPTY_FILTERS: SearchFilters = {
  q: '', category: null, cuisine: null, minRating: null, maxPrice: null, openNow: false, sort: null,
};

export interface PlaceRequest {
  name: string;
  description: string;
  category: Category;
  cuisines: string[];
  address: string;
  neighborhood: string;
  city: string;
  latitude: number;
  longitude: number;
  phone: string;
  website: string;
  priceLevel: number | null;
}

/** RFC 7807 error body. */
export interface Problem {
  title?: string;
  status?: number;
  detail?: string;
  errors?: Record<string, string>;
}
