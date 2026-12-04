import { Component, computed, effect, inject, input, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { ApiService } from '../../core/api.service';
import { AuthService } from '../../core/auth.service';
import { CATEGORY_COLOR, CATEGORY_EMOJI, price } from '../../core/format';
import { I18nService } from '../../core/i18n.service';
import { PlaceDetail, Review } from '../../core/models';
import { ToastService } from '../../core/toast.service';
import { Avatar } from '../../shared/avatar';
import { Stars } from '../../shared/stars';
import { MapState } from './map-state.service';

@Component({
  selector: 'app-place-panel',
  imports: [FormsModule, RouterLink, Avatar, Stars],
  templateUrl: './place-panel.html',
  styleUrl: './place-panel.scss',
})
export class PlacePanel {
  protected i18n = inject(I18nService);
  private api = inject(ApiService);
  private auth = inject(AuthService);
  private toast = inject(ToastService);
  private state = inject(MapState);

  readonly id = input.required<string>();

  protected place = signal<PlaceDetail | null>(null);
  protected notFound = signal(false);
  protected reviews = signal<Review[]>([]);
  protected total = signal(0);
  protected page = signal(0);
  protected sort = signal('recent');
  protected loadingReviews = signal(false);
  protected showHours = signal(false);
  protected price = price;

  protected color = computed(() => (this.place() ? CATEGORY_COLOR[this.place()!.category] : '#e0533d'));
  protected emoji = computed(() => (this.place() ? CATEGORY_EMOJI[this.place()!.category] : ''));
  protected today = ((new Date().getDay() + 6) % 7) + 1;
  protected days = [1, 2, 3, 4, 5, 6, 7];
  protected stars = [5, 4, 3, 2, 1];
  protected directionsUrl = computed(() => {
    const p = this.place();
    return p ? `https://www.openstreetmap.org/directions?to=${p.latitude},${p.longitude}#map=17/${p.latitude}/${p.longitude}` : '';
  });

  constructor() {
    effect(() => this.load(Number(this.id())));
  }

  private load(id: number) {
    this.place.set(null);
    this.notFound.set(false);
    this.api.place(id).subscribe({
      next: (p) => {
        this.place.set(p);
        this.state.focused.set({ id: p.id, lat: p.latitude, lng: p.longitude });
        this.loadReviews(true);
      },
      error: () => this.notFound.set(true),
    });
  }

  protected loadReviews(reset: boolean) {
    const p = this.place();
    if (!p) return;
    const page = reset ? 0 : this.page() + 1;
    this.loadingReviews.set(true);
    this.api.reviews(p.id, this.sort(), page).subscribe({
      next: (r) => {
        this.reviews.set(reset ? r.items : [...this.reviews(), ...r.items]);
        this.total.set(r.total);
        this.page.set(page);
        this.loadingReviews.set(false);
      },
      error: () => this.loadingReviews.set(false),
    });
  }

  protected changeSort(sort: string) {
    this.sort.set(sort);
    this.loadReviews(true);
  }

  protected toggleSave() {
    const p = this.place();
    if (!p || !this.auth.requireLogin()) return;
    const next = !p.saved;
    this.place.set({ ...p, saved: next });
    this.api.setSaved(p.id, next).subscribe({
      next: () => this.state.patch(p.id, { saved: next }),
      error: () => {
        this.place.set({ ...p, saved: !next });
        this.toast.show(this.i18n.t('somethingWrong'));
      },
    });
  }

  protected toggleHelpful(r: Review) {
    if (!this.auth.requireLogin()) return;
    this.api.setHelpful(r.id, !r.helpfulByMe).subscribe({
      next: (res) =>
        this.reviews.update((list) =>
          list.map((x) => (x.id === r.id ? { ...x, helpfulByMe: !r.helpfulByMe, helpfulCount: res.helpfulCount } : x)),
        ),
      error: () => this.toast.show(this.i18n.t('somethingWrong')),
    });
  }

  protected hoursOf(day: number): string {
    const slots = this.place()!.hours.filter((h) => h.dayOfWeek === day).map((h) => `${h.opens}–${h.closes}`);
    return slots.length ? slots.join(', ') : this.i18n.t('closedAllDay');
  }

  protected share(n: number): number {
    const p = this.place()!;
    return p.reviewCount ? ((p.ratingDistribution[String(n)] ?? 0) * 100) / p.reviewCount : 0;
  }

  protected loggedIn = this.auth.loggedIn;
}
