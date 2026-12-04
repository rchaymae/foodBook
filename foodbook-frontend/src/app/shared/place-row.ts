import { Component, computed, inject, input } from '@angular/core';
import { RouterLink } from '@angular/router';
import { CATEGORY_COLOR, CATEGORY_EMOJI, price } from '../core/format';
import { I18nService } from '../core/i18n.service';
import { PlaceSummary } from '../core/models';
import { Stars } from './stars';

/** A place in a results list. */
@Component({
  selector: 'app-place-row',
  imports: [RouterLink, Stars],
  template: `
    <a class="row" [routerLink]="['/places', place().id]" [attr.data-place]="place().id">
      <span class="thumb" [style.background]="color() + '22'">
        @if (place().photoUrl) {
          <img [src]="place().photoUrl" alt="" />
        } @else {
          {{ emoji() }}
        }
      </span>
      <span class="body">
        <strong>{{ place().name }}</strong>
        <span class="rating">
          @if (place().rating !== null) {
            <b>{{ place().rating!.toFixed(1) }}</b> <app-stars [value]="place().rating!" />
          }
          <span class="muted">({{ place().reviewCount }})</span>
          @if (place().openNow !== null) {
            <span [class]="place().openNow ? 'open' : 'closed'">{{ place().openNow ? i18n.t('open') : i18n.t('closed') }}</span>
          }
        </span>
        <span class="muted meta">{{ meta() }}</span>
      </span>
    </a>
  `,
  styles: `
    .row { display: flex; gap: 12px; padding: 10px 16px; color: inherit; text-decoration: none; border-bottom: 1px solid #f0ebe9; }
    .row:hover { background: #fff6f4; }
    .thumb { width: 56px; height: 56px; border-radius: 10px; display: flex; align-items: center; justify-content: center; font-size: 26px; flex-shrink: 0; overflow: hidden; }
    .thumb img { width: 100%; height: 100%; object-fit: cover; }
    .body { display: flex; flex-direction: column; gap: 2px; min-width: 0; }
    strong { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
    .rating { display: flex; align-items: center; gap: 4px; font-size: 13px; }
    .meta { font-size: 13px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
    .open { color: #2e7d32; font-weight: 600; margin-left: 6px; }
    .closed { color: #c62828; font-weight: 600; margin-left: 6px; }
  `,
})
export class PlaceRow {
  protected i18n = inject(I18nService);
  readonly place = input.required<PlaceSummary>();
  protected emoji = computed(() => CATEGORY_EMOJI[this.place().category]);
  protected color = computed(() => CATEGORY_COLOR[this.place().category]);
  protected meta = computed(() => {
    const p = this.place();
    return [
      this.i18n.category(p.category),
      price(p.priceLevel),
      p.neighborhood,
      p.distanceKm !== null ? this.i18n.distance(p.distanceKm) : null,
    ].filter(Boolean).join(' · ');
  });
}
