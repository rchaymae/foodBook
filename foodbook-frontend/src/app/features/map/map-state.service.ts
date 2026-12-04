import { Injectable, inject, signal } from '@angular/core';
import { Subscription } from 'rxjs';
import { ApiService, Area } from '../../core/api.service';
import { CASABLANCA } from '../../core/format';
import { EMPTY_FILTERS, PlaceSummary, SearchFilters, SearchResult } from '../../core/models';

export interface Bounds {
  north: number;
  south: number;
  east: number;
  west: number;
}

/**
 * State shared by the map and the side panel: filters, results, the user's position and what the
 * map should show. It lives as long as the app, so going to a place and back keeps the results.
 */
@Injectable({ providedIn: 'root' })
export class MapState {
  private api = inject(ApiService);

  readonly filters = signal<SearchFilters>(EMPTY_FILTERS);
  readonly result = signal<SearchResult | null>(null);
  readonly loading = signal(false);
  readonly error = signal(false);
  readonly me = signal<[number, number] | null>(null);
  readonly center = signal<[number, number]>(CASABLANCA);
  /** The visible map area; set by the map on every move. */
  readonly bounds = signal<Bounds | null>(null);
  /** True when the map moved since the last search ("Search this area"). */
  readonly moved = signal(false);
  readonly hoveredId = signal<number | null>(null);
  /** A place the map should fly to and highlight (the open place page). */
  readonly focused = signal<{ id: number; lat: number; lng: number } | null>(null);
  /** Increments when the map should zoom to fit the current results (after a text search). */
  readonly fitRequest = signal(0);
  /** "Add a place" mode: clicks on the map set the pin. */
  readonly picking = signal(false);
  readonly picked = signal<[number, number] | null>(null);

  private pending: Subscription | null = null;

  /** Searches the visible map area. */
  searchArea() {
    const b = this.bounds();
    if (!b) return;
    this.run({ ...this.origin(), ...b }, false);
  }

  /** Text searches look everywhere, then the map zooms to what was found. */
  submit(filters: SearchFilters) {
    this.filters.set(filters);
    if (filters.q.trim()) {
      this.run(this.origin(), true);
    } else {
      this.searchArea();
    }
  }

  setFilters(filters: SearchFilters) {
    this.filters.set(filters);
    if (filters.q.trim()) {
      this.run(this.origin(), false);
    } else {
      this.searchArea();
    }
  }

  /** Updates a place in the list after it was saved or reviewed. */
  patch(id: number, change: Partial<PlaceSummary>) {
    const r = this.result();
    if (!r) return;
    this.result.set({ ...r, items: r.items.map((p) => (p.id === id ? { ...p, ...change } : p)) });
  }

  private origin(): Area {
    const [lat, lng] = this.me() ?? this.center();
    return { lat, lng };
  }

  private run(area: Area, fit: boolean) {
    this.pending?.unsubscribe();
    this.loading.set(true);
    this.error.set(false);
    this.moved.set(false);
    this.pending = this.api.search(this.filters(), area).subscribe({
      next: (r) => {
        this.result.set(r);
        this.loading.set(false);
        if (fit && r.items.length) this.fitRequest.update((n) => n + 1);
      },
      error: () => {
        this.loading.set(false);
        this.error.set(true);
      },
    });
  }
}
