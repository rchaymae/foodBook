import { HttpClient, HttpErrorResponse, HttpParams } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import {
  AuthResponse, ChatMessage, CuisineCount, PlaceDetail, PlaceRequest, PlaceSummary, Problem, Profile, Question,
  Review, ReviewPage, ReviewRequest, SearchFilters, SearchResult,
} from './models';

export interface Area {
  lat?: number;
  lng?: number;
  radiusKm?: number;
  north?: number;
  south?: number;
  east?: number;
  west?: number;
}

/** The server's message for a failed call ("detail"), or null for network errors. */
export function problemOf(err: unknown): Problem | null {
  if (err instanceof HttpErrorResponse && err.error && typeof err.error === 'object') {
    return err.error as Problem;
  }
  return null;
}

@Injectable({ providedIn: 'root' })
export class ApiService {
  private http = inject(HttpClient);

  // ---------------------------------------------------------------- auth
  register(body: { username: string; email: string; password: string; displayName?: string }) {
    return this.http.post<AuthResponse>('/api/auth/register', body);
  }
  login(login: string, password: string) {
    return this.http.post<AuthResponse>('/api/auth/login', { login, password });
  }

  // ---------------------------------------------------------------- places
  search(filters: SearchFilters, area: Area, size = 100) {
    let params = new HttpParams().set('size', size);
    for (const [key, value] of Object.entries(area)) {
      if (value !== undefined && value !== null) params = params.set(key, value);
    }
    if (filters.q.trim()) params = params.set('q', filters.q.trim());
    if (filters.category) params = params.set('category', filters.category);
    if (filters.cuisine) params = params.set('cuisine', filters.cuisine);
    if (filters.minRating) params = params.set('minRating', filters.minRating);
    if (filters.maxPrice) params = params.set('maxPrice', filters.maxPrice);
    if (filters.openNow) params = params.set('openNow', true);
    const sort = filters.sort ?? (filters.q.trim() ? 'relevance' : null);
    if (sort) params = params.set('sort', sort);
    return this.http.get<SearchResult>('/api/places/search', { params });
  }
  place(id: number) {
    return this.http.get<PlaceDetail>(`/api/places/${id}`);
  }
  cuisines() {
    return this.http.get<CuisineCount[]>('/api/cuisines');
  }
  suggestPlace(body: PlaceRequest) {
    return this.http.post<PlaceDetail>('/api/places', body);
  }
  uploadPlacePhoto(id: number, file: File) {
    const form = new FormData();
    form.append('file', file);
    return this.http.post<PlaceDetail>(`/api/places/${id}/photo`, form);
  }
  setSaved(id: number, saved: boolean) {
    const url = `/api/places/${id}/save`;
    return saved ? this.http.put<void>(url, null) : this.http.delete<void>(url);
  }
  saved() {
    return this.http.get<PlaceSummary[]>('/api/me/saved');
  }

  // ---------------------------------------------------------------- reviews
  reviews(placeId: number, sort: string, page = 0, size = 10) {
    return this.http.get<ReviewPage>(`/api/places/${placeId}/reviews`, { params: { sort, page, size } });
  }
  userReviews(username: string, page = 0) {
    return this.http.get<ReviewPage>(`/api/users/${encodeURIComponent(username)}/reviews`, { params: { page, size: 20 } });
  }
  review(id: number) {
    return this.http.get<Review>(`/api/reviews/${id}`);
  }
  /** Creates (no reviewId) or edits a review; new photos are sent in the same multipart request. */
  saveReview(placeId: number, reviewId: number | null, body: ReviewRequest, photos: File[]) {
    const form = new FormData();
    form.append('review', new Blob([JSON.stringify(body)], { type: 'application/json' }));
    photos.forEach((p) => form.append('photos', p));
    return reviewId === null
      ? this.http.post<Review>(`/api/places/${placeId}/reviews`, form)
      : this.http.put<Review>(`/api/reviews/${reviewId}`, form);
  }
  deleteReview(id: number) {
    return this.http.delete<void>(`/api/reviews/${id}`);
  }
  setHelpful(id: number, helpful: boolean) {
    const url = `/api/reviews/${id}/helpful`;
    return helpful ? this.http.put<{ helpfulCount: number }>(url, null) : this.http.delete<{ helpfulCount: number }>(url);
  }

  // ---------------------------------------------------------------- users
  me() {
    return this.http.get<Profile>('/api/me');
  }
  profile(username: string) {
    return this.http.get<Profile>(`/api/users/${encodeURIComponent(username)}`);
  }
  updateProfile(displayName: string, bio: string, city: string) {
    return this.http.put<Profile>('/api/me', { displayName, bio, city });
  }
  uploadAvatar(file: File) {
    const form = new FormData();
    form.append('file', file);
    return this.http.post<Profile>('/api/me/avatar', form);
  }

  // ---------------------------------------------------------------- community
  questions(lat: number | null, lng: number | null, radiusKm = 30) {
    let params = new HttpParams().set('limit', 50);
    if (lat !== null && lng !== null) params = params.set('lat', lat).set('lng', lng).set('radiusKm', radiusKm);
    return this.http.get<Question[]>('/api/questions', { params });
  }
  question(id: number) {
    return this.http.get<Question>(`/api/questions/${id}`);
  }
  ask(text: string, areaName: string, latitude: number, longitude: number) {
    return this.http.post<Question>('/api/questions', { text, areaName, latitude, longitude });
  }
  setResolved(id: number, resolved: boolean) {
    return this.http.put<Question>(`/api/questions/${id}/resolved`, { resolved });
  }
  messages(questionId: number, after?: number) {
    let params = new HttpParams().set('limit', 100);
    if (after !== undefined) params = params.set('after', after);
    return this.http.get<ChatMessage[]>(`/api/questions/${questionId}/messages`, { params });
  }
  sendMessage(questionId: number, text: string, placeId: number | null) {
    return this.http.post<ChatMessage>(`/api/questions/${questionId}/messages`, { text, placeId });
  }
}
