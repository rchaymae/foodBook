import { Component, DestroyRef, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { ApiService, problemOf } from '../../core/api.service';
import { AuthService } from '../../core/auth.service';
import { price } from '../../core/format';
import { I18nService } from '../../core/i18n.service';
import { CATEGORIES, Category } from '../../core/models';
import { ToastService } from '../../core/toast.service';
import { MapState } from './map-state.service';

/** Suggest a missing place: fill the form and click the map where it is. */
@Component({
  selector: 'app-add-place-panel',
  imports: [FormsModule, RouterLink],
  template: `
    <form class="pad" (ngSubmit)="submit()">
      <a routerLink="/" class="back">← {{ i18n.t('back') }}</a>
      <h1>{{ i18n.t('addPlace') }}</h1>
      <p class="hint">📍 {{ state.picked() ? state.picked()![0].toFixed(5) + ', ' + state.picked()![1].toFixed(5) : i18n.t('placeOnMap') }}</p>
      <label>{{ i18n.t('name') }} *<input [(ngModel)]="name" name="name" required maxlength="120" /></label>
      @if (errors()['name']) {<small class="error">{{ errors()['name'] }}</small>}
      <label>{{ i18n.t('category') }}
        <select [(ngModel)]="category" name="category">
          @for (c of categories; track c) {<option [ngValue]="c">{{ i18n.category(c) }}</option>}
        </select>
      </label>
      <label>{{ i18n.t('address') }} *<input [(ngModel)]="address" name="address" required maxlength="255" /></label>
      <div class="two">
        <label>{{ i18n.t('neighborhood') }}<input [(ngModel)]="neighborhood" name="neighborhood" maxlength="80" /></label>
        <label>{{ i18n.t('city') }} *<input [(ngModel)]="city" name="city" required maxlength="80" /></label>
      </div>
      <label>{{ i18n.t('cuisinesComma') }}<input [(ngModel)]="cuisines" name="cuisines" placeholder="moroccan, seafood" /></label>
      <label>{{ i18n.t('description') }}<textarea [(ngModel)]="description" name="description" rows="3" maxlength="1000"></textarea></label>
      <div class="two">
        <label>{{ i18n.t('phone') }}<input [(ngModel)]="phone" name="phone" maxlength="40" /></label>
        <label>{{ i18n.t('website') }}<input [(ngModel)]="website" name="website" placeholder="https://" maxlength="255" /></label>
      </div>
      @if (errors()['website']) {<small class="error">{{ errors()['website'] }}</small>}
      <label>{{ i18n.t('priceLevel') }}</label>
      <div class="prices">
        @for (p of [1, 2, 3, 4]; track p) {
          <button type="button" [class.on]="priceLevel === p" (click)="priceLevel = priceLevel === p ? null : p">{{ price(p) }}</button>
        }
      </div>
      @if (error()) {<p class="error">{{ error() }}</p>}
      <button type="submit" class="primary" [disabled]="saving() || !state.picked()">{{ i18n.t('publish') }}</button>
    </form>
  `,
  styles: `
    .pad { padding: 16px 18px 32px; display: flex; flex-direction: column; gap: 8px; }
    .back { color: #e0533d; text-decoration: none; font-weight: 600; }
    h1 { font-size: 22px; margin: 6px 0; }
    .hint { background: #263238; color: #fff; padding: 8px 12px; border-radius: 8px; font-size: 13px; margin: 0; }
    label { display: flex; flex-direction: column; gap: 3px; font-size: 13px; color: #555; }
    input, select, textarea { border: 1px solid #ddd; border-radius: 8px; padding: 8px; font: inherit; color: #222; }
    .two { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
    .prices { display: flex; gap: 6px; }
    .prices button { border: 1px solid #ddd; border-radius: 16px; background: #fff; padding: 5px 14px; cursor: pointer; }
    .prices button.on { background: #fde3de; border-color: #e0533d; }
    .primary { margin-top: 12px; border: 0; background: #e0533d; color: #fff; border-radius: 22px; padding: 11px; font-weight: 600; cursor: pointer; }
    .primary:disabled { opacity: .5; cursor: default; }
    .error { color: #c62828; }
  `,
})
export class AddPlacePanel {
  protected i18n = inject(I18nService);
  protected state = inject(MapState);
  private api = inject(ApiService);
  private router = inject(Router);
  private toast = inject(ToastService);

  protected categories = CATEGORIES;
  protected price = price;
  protected name = '';
  protected category: Category = 'RESTAURANT';
  protected address = '';
  protected neighborhood = '';
  protected city = 'Casablanca';
  protected cuisines = '';
  protected description = '';
  protected phone = '';
  protected website = '';
  protected priceLevel: number | null = null;
  protected saving = signal(false);
  protected error = signal<string | null>(null);
  protected errors = signal<Record<string, string>>({});

  constructor() {
    inject(AuthService).requireLogin();
    this.state.focused.set(null);
    this.state.picking.set(true);
    this.state.picked.set(this.state.center());
    inject(DestroyRef).onDestroy(() => {
      this.state.picking.set(false);
      this.state.picked.set(null);
    });
  }

  protected submit() {
    const at = this.state.picked();
    if (!at || !this.name.trim() || !this.address.trim() || !this.city.trim()) {
      this.error.set(this.i18n.t('required'));
      return;
    }
    this.saving.set(true);
    this.error.set(null);
    this.api
      .suggestPlace({
        name: this.name,
        category: this.category,
        cuisines: this.cuisines.split(',').map((c) => c.trim()).filter(Boolean),
        address: this.address,
        neighborhood: this.neighborhood,
        city: this.city,
        description: this.description,
        phone: this.phone,
        website: this.website,
        priceLevel: this.priceLevel,
        latitude: at[0],
        longitude: at[1],
      })
      .subscribe({
        next: (p) => {
          this.toast.show(this.i18n.t('suggestedThanks'));
          this.router.navigate(['/places', p.id]);
        },
        error: (e) => {
          this.saving.set(false);
          const problem = problemOf(e);
          this.errors.set(problem?.errors ?? {});
          this.error.set(problem?.detail ?? this.i18n.t('networkError'));
        },
      });
  }
}
