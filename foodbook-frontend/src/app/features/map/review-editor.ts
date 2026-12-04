import { Component, DestroyRef, effect, inject, input, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { ApiService, problemOf } from '../../core/api.service';
import { AuthService } from '../../core/auth.service';
import { I18nService } from '../../core/i18n.service';
import { DishRating, PlaceDetail } from '../../core/models';
import { ToastService } from '../../core/toast.service';
import { StarPicker } from '../../shared/stars';

const MAX_PHOTOS = 5;

/** Write or edit your review of a place. */
@Component({
  selector: 'app-review-editor',
  imports: [FormsModule, RouterLink, StarPicker],
  template: `
    <div class="pad">
      <a [routerLink]="['/places', id()]" class="back">← {{ place()?.name ?? i18n.t('back') }}</a>
      <h1>{{ reviewId() ? i18n.t('editReview') : i18n.t('writeReview') }}</h1>

      <h2>{{ i18n.t('yourRating') }}</h2>
      <app-star-picker [(value)]="rating" />

      <textarea [(ngModel)]="text" name="text" rows="5" maxlength="2000" [placeholder]="i18n.t('yourReview')" data-testid="review-text"></textarea>

      <h2>{{ i18n.t('dishesYouTried') }}</h2>
      <div class="tags">
        @for (d of dishes(); track $index) {
          <span>{{ d.name }} · {{ d.rating }}★ <button type="button" (click)="removeDish($index)" aria-label="remove">✕</button></span>
        }
      </div>
      <form class="dish" (ngSubmit)="addDish()">
        <input [(ngModel)]="dishName" name="dishName" [placeholder]="i18n.t('dishName')" list="menu-dishes" maxlength="100" />
        <datalist id="menu-dishes">
          @for (d of place()?.dishes ?? []; track $index) {<option [value]="d.name"></option>}
        </datalist>
        <select [(ngModel)]="dishRating" name="dishRating" aria-label="dish rating">
          @for (r of [5, 4, 3, 2, 1]; track r) {<option [ngValue]="r">{{ r }}★</option>}
        </select>
        <button type="submit">{{ i18n.t('add') }}</button>
      </form>

      <h2>{{ i18n.t('photos') }}</h2>
      <div class="photos">
        @for (url of keptPhotos(); track url) {
          <span class="ph"><img [src]="url" alt="" /><button type="button" (click)="removeKept(url)" aria-label="remove">✕</button></span>
        }
        @for (p of newPhotos(); track p.url) {
          <span class="ph"><img [src]="p.url" alt="" /><button type="button" (click)="removeNew(p.url)" aria-label="remove">✕</button></span>
        }
        @if (keptPhotos().length + newPhotos().length < max) {
          <label class="ph add">＋<input type="file" accept="image/*" multiple (change)="pick($event)" hidden data-testid="photo-input" /></label>
        }
      </div>

      @if (error()) {<p class="error">{{ error() }}</p>}
      <div class="row">
        @if (reviewId()) {
          <button type="button" class="danger" (click)="remove()">{{ i18n.t('delete') }}</button>
        }
        <button type="button" class="primary" [disabled]="saving()" (click)="publish()" data-testid="publish">{{ i18n.t('publish') }}</button>
      </div>
    </div>
  `,
  styles: `
    .pad { padding: 16px 18px 32px; }
    .back { color: #e0533d; text-decoration: none; font-weight: 600; }
    h1 { font-size: 22px; } h2 { font-size: 15px; margin: 18px 0 6px; }
    textarea { width: 100%; box-sizing: border-box; border: 1px solid #ddd; border-radius: 10px; padding: 10px; font: inherit; margin-top: 8px; }
    .tags { display: flex; flex-wrap: wrap; gap: 6px; margin-bottom: 6px; }
    .tags span { background: #f5f0ee; border-radius: 12px; padding: 4px 10px; font-size: 13px; }
    .tags button { border: 0; background: none; cursor: pointer; color: #888; }
    .dish { display: flex; gap: 6px; }
    .dish input { flex: 1; border: 1px solid #ddd; border-radius: 8px; padding: 8px; }
    .dish select, .dish button { border: 1px solid #ddd; border-radius: 8px; background: #fff; padding: 0 10px; cursor: pointer; }
    .photos { display: flex; flex-wrap: wrap; gap: 8px; }
    .ph { position: relative; width: 84px; height: 84px; border-radius: 8px; overflow: hidden; }
    .ph img { width: 100%; height: 100%; object-fit: cover; }
    .ph button { position: absolute; top: 3px; right: 3px; border: 0; border-radius: 50%; background: rgba(0,0,0,.6); color: #fff; width: 22px; height: 22px; cursor: pointer; }
    .ph.add { border: 2px dashed #ccc; display: flex; align-items: center; justify-content: center; font-size: 30px; color: #999; cursor: pointer; }
    .row { display: flex; gap: 10px; margin-top: 24px; }
    .primary { flex: 1; border: 0; background: #e0533d; color: #fff; border-radius: 22px; padding: 11px; font-weight: 600; cursor: pointer; }
    .primary:disabled { opacity: .6; }
    .danger { border: 1px solid #c62828; color: #c62828; background: #fff; border-radius: 22px; padding: 0 18px; cursor: pointer; }
    .error { color: #c62828; }
  `,
})
export class ReviewEditor {
  protected i18n = inject(I18nService);
  private api = inject(ApiService);
  private auth = inject(AuthService);
  private router = inject(Router);
  private toast = inject(ToastService);

  readonly id = input.required<string>();
  protected max = MAX_PHOTOS;
  protected place = signal<PlaceDetail | null>(null);
  protected reviewId = signal<number | null>(null);
  protected rating = signal(0);
  protected text = '';
  protected dishes = signal<DishRating[]>([]);
  protected dishName = '';
  protected dishRating = 5;
  protected keptPhotos = signal<string[]>([]);
  protected newPhotos = signal<{ file: File; url: string }[]>([]);
  protected saving = signal(false);
  protected error = signal<string | null>(null);

  constructor() {
    inject(DestroyRef).onDestroy(() => this.newPhotos().forEach((p) => URL.revokeObjectURL(p.url)));
    effect(() => {
      if (!this.auth.requireLogin()) return;
      this.api.place(Number(this.id())).subscribe((p) => {
        this.place.set(p);
        if (p.myReviewId) {
          this.api.review(p.myReviewId).subscribe((r) => {
            this.reviewId.set(r.id);
            this.rating.set(r.rating);
            this.text = r.text ?? '';
            this.dishes.set(r.dishes);
            this.keptPhotos.set(r.photos);
          });
        }
      });
    });
  }

  protected addDish() {
    const name = this.dishName.trim();
    if (!name || this.dishes().length >= 10) return;
    this.dishes.update((list) => [...list, { name, rating: this.dishRating }]);
    this.dishName = '';
    this.dishRating = 5;
  }

  protected removeDish(i: number) {
    this.dishes.update((list) => list.filter((_, j) => j !== i));
  }

  protected pick(event: Event) {
    const input = event.target as HTMLInputElement;
    const room = MAX_PHOTOS - this.keptPhotos().length - this.newPhotos().length;
    const files = Array.from(input.files ?? []).slice(0, room);
    this.newPhotos.update((list) => [...list, ...files.map((file) => ({ file, url: URL.createObjectURL(file) }))]);
    input.value = '';
  }

  protected removeKept(url: string) {
    this.keptPhotos.update((list) => list.filter((u) => u !== url));
  }

  protected removeNew(url: string) {
    URL.revokeObjectURL(url);
    this.newPhotos.update((list) => list.filter((p) => p.url !== url));
  }

  protected publish() {
    if (this.rating() === 0) {
      this.error.set(this.i18n.t('pickRating'));
      return;
    }
    this.saving.set(true);
    this.error.set(null);
    const body = {
      rating: this.rating(),
      text: this.text,
      dishes: this.dishes(),
      ...(this.reviewId() ? { keepPhotos: this.keptPhotos() } : {}),
    };
    this.api.saveReview(Number(this.id()), this.reviewId(), body, this.newPhotos().map((p) => p.file)).subscribe({
      next: () => this.router.navigate(['/places', this.id()]),
      error: (e) => {
        this.saving.set(false);
        this.error.set(problemOf(e)?.detail ?? this.i18n.t('networkError'));
      },
    });
  }

  protected remove() {
    if (!this.reviewId() || !confirm(this.i18n.t('deleteReviewConfirm'))) return;
    this.api.deleteReview(this.reviewId()!).subscribe({
      next: () => this.router.navigate(['/places', this.id()]),
      error: () => this.toast.show(this.i18n.t('somethingWrong')),
    });
  }
}
