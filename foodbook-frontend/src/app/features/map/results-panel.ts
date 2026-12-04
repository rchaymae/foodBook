import { Component, computed, inject, signal } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { catchError, of } from 'rxjs';
import { ApiService } from '../../core/api.service';
import { AuthService } from '../../core/auth.service';
import { CATEGORY_EMOJI, price } from '../../core/format';
import { I18nService } from '../../core/i18n.service';
import { CATEGORIES, EMPTY_FILTERS, SearchFilters } from '../../core/models';
import { PlaceRow } from '../../shared/place-row';
import { MapState } from './map-state.service';

@Component({
  selector: 'app-results-panel',
  imports: [FormsModule, PlaceRow],
  template: `
    <form class="search" (ngSubmit)="submit()" role="search">
      <input type="search" name="q" [(ngModel)]="query" [placeholder]="i18n.t('searchHint')" [attr.aria-label]="i18n.t('search')" autocomplete="off" />
      @if (query) {
        <button type="button" class="clear" (click)="clear()" aria-label="clear">✕</button>
      }
      <button type="submit" class="go">{{ i18n.t('search') }}</button>
    </form>

    <div class="chips">
      <button [class.on]="f().openNow" (click)="toggle({ openNow: !f().openNow })">🕒 {{ i18n.t('openNow') }}</button>
      <button [class.on]="f().minRating === 4" (click)="toggle({ minRating: f().minRating === 4 ? null : 4 })">★ {{ i18n.t('rating4') }}</button>
      <button [class.on]="f().maxPrice === 1" (click)="toggle({ maxPrice: f().maxPrice === 1 ? null : 1 })">{{ i18n.t('cheap') }}</button>
      <button [class.on]="moreOpen()" (click)="moreOpen.set(!moreOpen())">⚙ {{ i18n.t('filters') }}</button>
    </div>
    <div class="chips categories">
      @for (c of categories; track c) {
        <button [class.on]="f().category === c" (click)="toggle({ category: f().category === c ? null : c })" [attr.data-category]="c">
          {{ emoji[c] }} {{ i18n.category(c) }}
        </button>
      }
    </div>

    @if (moreOpen()) {
      <div class="more">
        <label>{{ i18n.t('sortBy') }}
          <select [ngModel]="f().sort" (ngModelChange)="toggle({ sort: $event })" name="sort">
            <option [ngValue]="null">{{ i18n.t('sortDistance') }}</option>
            <option ngValue="rating">{{ i18n.t('sortRating') }}</option>
            <option ngValue="reviews">{{ i18n.t('sortReviews') }}</option>
            <option ngValue="relevance">{{ i18n.t('sortRelevance') }}</option>
          </select>
        </label>
        <label>{{ i18n.t('cuisine') }}
          <select [ngModel]="f().cuisine" (ngModelChange)="toggle({ cuisine: $event })" name="cuisine" data-testid="cuisine">
            <option [ngValue]="null">{{ i18n.t('anyCuisine') }}</option>
            @for (c of cuisines(); track c.key) {
              <option [ngValue]="c.key">{{ i18n.cuisine(c.key) }} ({{ c.places }})</option>
            }
          </select>
        </label>
        <label>{{ i18n.t('maxPrice') }}
          <select [ngModel]="f().maxPrice" (ngModelChange)="toggle({ maxPrice: $event })" name="maxPrice">
            <option [ngValue]="null">{{ i18n.t('any') }}</option>
            @for (p of [1, 2, 3, 4]; track p) {<option [ngValue]="p">{{ price(p) }}</option>}
          </select>
        </label>
        <label>{{ i18n.t('minRating') }}
          <select [ngModel]="f().minRating" (ngModelChange)="toggle({ minRating: $event })" name="minRating">
            <option [ngValue]="null">{{ i18n.t('any') }}</option>
            @for (r of [3, 3.5, 4, 4.5]; track r) {<option [ngValue]="r">{{ r }} ★</option>}
          </select>
        </label>
        <button class="link" (click)="reset()">{{ i18n.t('reset') }}</button>
      </div>
    }

    <div class="head">
      <span data-testid="count">{{ state.result() ? i18n.placesCount(state.result()!.total) : '' }}</span>
      @if (state.loading()) {<span class="spinner" aria-hidden="true"></span>}
      <button class="add" (click)="addPlace()">＋ {{ i18n.t('addPlace') }}</button>
    </div>

    @if (state.error()) {
      <p class="empty">{{ i18n.t('networkError') }} <button class="link" (click)="state.searchArea()">↻</button></p>
    } @else if (state.result() && items().length === 0) {
      <p class="empty">{{ i18n.t('noResults') }}</p>
    }
    <div class="list">
      @for (p of items(); track p.id) {
        <app-place-row [place]="p" (mouseenter)="state.hoveredId.set(p.id)" (mouseleave)="state.hoveredId.set(null)" />
      }
    </div>
  `,
  styleUrl: './results-panel.scss',
})
export class ResultsPanel {
  protected state = inject(MapState);
  protected i18n = inject(I18nService);
  private api = inject(ApiService);
  private auth = inject(AuthService);
  private router = inject(Router);

  protected categories = CATEGORIES;
  protected emoji = CATEGORY_EMOJI;
  protected price = price;
  protected query = this.state.filters().q;
  protected moreOpen = signal(false);
  protected f = this.state.filters;
  protected items = computed(() => this.state.result()?.items ?? []);
  protected cuisines = toSignal(this.api.cuisines().pipe(catchError(() => of([]))), { initialValue: [] });

  constructor() {
    this.state.focused.set(null);
    this.state.picking.set(false);
  }

  protected submit() {
    this.state.submit({ ...this.f(), q: this.query.trim() });
  }

  protected clear() {
    this.query = '';
    this.submit();
  }

  protected toggle(change: Partial<SearchFilters>) {
    this.state.setFilters({ ...this.f(), ...change });
  }

  protected reset() {
    this.query = '';
    this.state.setFilters(EMPTY_FILTERS);
  }

  protected addPlace() {
    if (this.auth.requireLogin()) this.router.navigate(['/add-place']);
  }
}
