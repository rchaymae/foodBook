import { Component, inject, signal } from '@angular/core';
import { ApiService } from '../../core/api.service';
import { I18nService } from '../../core/i18n.service';
import { PlaceSummary } from '../../core/models';
import { PlaceRow } from '../../shared/place-row';

@Component({
  selector: 'app-saved-page',
  imports: [PlaceRow],
  template: `
    <div class="page">
      <h1>{{ i18n.t('saved') }}</h1>
      @if (places() === null) {
        <p class="muted">…</p>
      } @else if (places()!.length === 0) {
        <p class="muted">{{ i18n.t('noSaved') }}</p>
      }
      <div class="list">
        @for (p of places() ?? []; track p.id) {<app-place-row [place]="p" />}
      </div>
    </div>
  `,
  styles: `
    :host { display: block; height: 100%; overflow-y: auto; }
    .page { max-width: 720px; margin: 0 auto; padding: 24px 0 48px; }
    h1, p { padding: 0 18px; }
    .list { background: #fff; border-radius: 12px; overflow: hidden; }
  `,
})
export class SavedPage {
  protected i18n = inject(I18nService);
  protected places = signal<PlaceSummary[] | null>(null);

  constructor() {
    inject(ApiService).saved().subscribe({ next: (list) => this.places.set(list), error: () => this.places.set([]) });
  }
}
