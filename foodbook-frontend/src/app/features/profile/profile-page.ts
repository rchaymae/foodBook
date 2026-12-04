import { Component, effect, inject, input, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';
import { ApiService } from '../../core/api.service';
import { AuthService } from '../../core/auth.service';
import { I18nService } from '../../core/i18n.service';
import { Profile, Review } from '../../core/models';
import { ToastService } from '../../core/toast.service';
import { Avatar } from '../../shared/avatar';
import { Stars } from '../../shared/stars';

@Component({
  selector: 'app-profile-page',
  imports: [FormsModule, RouterLink, Avatar, Stars],
  template: `
    <div class="page">
      @if (profile(); as p) {
        <section class="head">
          <app-avatar [user]="p" [size]="84" />
          <div class="who">
            <h1>{{ p.displayName }}</h1>
            <span class="muted">&#64;{{ p.username }}@if (p.city) { · {{ p.city }}}</span>
            @if (p.bio) {<p>{{ p.bio }}</p>}
          </div>
        </section>
        <div class="stats">
          <span><b>{{ p.reviews }}</b> {{ i18n.t('reviews').toLowerCase() }}</span>
          <span><b>{{ p.questions }}</b> {{ i18n.t('questions') }}</span>
          <span><b>{{ p.helpfulVotes }}</b> {{ i18n.t('helpfulVotes') }}</span>
        </div>
        @if (p.me) {
          <div class="mine">
            @if (editing()) {
              <form class="edit" (ngSubmit)="saveProfile()">
                <label>{{ i18n.t('displayName') }}<input [(ngModel)]="displayName" name="displayName" maxlength="60" required /></label>
                <label>{{ i18n.t('city') }}<input [(ngModel)]="city" name="city" maxlength="80" /></label>
                <label>{{ i18n.t('bio') }}<textarea [(ngModel)]="bio" name="bio" maxlength="300" rows="3"></textarea></label>
                <div class="row">
                  <button type="button" (click)="editing.set(false)">{{ i18n.t('cancel') }}</button>
                  <button type="submit" class="primary">{{ i18n.t('save') }}</button>
                </div>
              </form>
            } @else {
              <button (click)="startEdit(p)">✎ {{ i18n.t('editProfile') }}</button>
              <label class="file">📷 {{ i18n.t('changeAvatar') }}<input type="file" accept="image/*" hidden (change)="avatar($event)" /></label>
              <button (click)="logout()">{{ i18n.t('logout') }}</button>
            }
          </div>
        }
        <h2>{{ i18n.t('reviews') }}</h2>
        @for (r of reviews(); track r.id) {
          <a class="review" [routerLink]="['/places', r.place.id]">
            <div class="top"><b>{{ r.place.name }}</b><app-stars [value]="r.rating" /></div>
            @if (r.text) {<p>{{ r.text }}</p>}
            <span class="muted small">{{ i18n.timeAgo(r.createdAt) }} · 👍 {{ r.helpfulCount }}</span>
          </a>
        }
      } @else if (missing()) {
        <p>{{ i18n.t('notFound') }}</p>
      }
    </div>
  `,
  styles: `
    :host { display: block; height: 100%; overflow-y: auto; }
    .page { max-width: 720px; margin: 0 auto; padding: 24px 18px 48px; }
    .head { display: flex; gap: 18px; align-items: center; }
    h1 { margin: 0; font-size: 24px; }
    .who p { margin: 6px 0 0; }
    .stats { display: flex; gap: 24px; margin: 18px 0; }
    .mine { display: flex; gap: 8px; flex-wrap: wrap; }
    .mine button, .file { border: 1px solid #ddd; background: #fff; border-radius: 18px; padding: 6px 14px; cursor: pointer; font-size: 14px; }
    .edit { display: flex; flex-direction: column; gap: 8px; width: 100%; }
    .edit label { display: flex; flex-direction: column; font-size: 13px; color: #555; gap: 3px; }
    .edit input, .edit textarea { border: 1px solid #ddd; border-radius: 8px; padding: 8px; font: inherit; }
    .row { display: flex; gap: 8px; justify-content: flex-end; }
    .primary { background: #e0533d !important; color: #fff; border: 0 !important; }
    h2 { margin-top: 28px; font-size: 18px; }
    .review { display: block; background: #fff; border-radius: 12px; padding: 12px 14px; margin-bottom: 10px; color: inherit; text-decoration: none; box-shadow: 0 1px 3px rgba(0,0,0,.06); }
    .review:hover { box-shadow: 0 2px 8px rgba(0,0,0,.12); }
    .top { display: flex; justify-content: space-between; gap: 8px; }
    .review p { margin: 6px 0; }
    .small { font-size: 12px; }
  `,
})
export class ProfilePage {
  protected i18n = inject(I18nService);
  private api = inject(ApiService);
  private auth = inject(AuthService);
  private router = inject(Router);
  private toast = inject(ToastService);

  readonly username = input.required<string>();
  protected profile = signal<Profile | null>(null);
  protected reviews = signal<Review[]>([]);
  protected missing = signal(false);
  protected editing = signal(false);
  protected displayName = '';
  protected city = '';
  protected bio = '';

  constructor() {
    effect(() => {
      const username = this.username();
      this.auth.token(); // reload when logging in/out ("me" changes)
      this.missing.set(false);
      this.api.profile(username).subscribe({ next: (p) => this.profile.set(p), error: () => this.missing.set(true) });
      this.api.userReviews(username).subscribe((r) => this.reviews.set(r.items));
    });
  }

  protected startEdit(p: Profile) {
    this.displayName = p.displayName;
    this.city = p.city ?? '';
    this.bio = p.bio ?? '';
    this.editing.set(true);
  }

  protected saveProfile() {
    this.api.updateProfile(this.displayName.trim(), this.bio.trim(), this.city.trim()).subscribe({
      next: (p) => this.updated(p),
      error: () => this.toast.show(this.i18n.t('somethingWrong')),
    });
  }

  protected avatar(event: Event) {
    const file = (event.target as HTMLInputElement).files?.[0];
    if (!file) return;
    this.api.uploadAvatar(file).subscribe({
      next: (p) => this.updated(p),
      error: () => this.toast.show(this.i18n.t('somethingWrong')),
    });
  }

  private updated(p: Profile) {
    this.profile.set(p);
    this.editing.set(false);
    this.auth.updateUser({ id: p.id, username: p.username, displayName: p.displayName, avatarUrl: p.avatarUrl });
  }

  protected logout() {
    this.auth.logout();
    this.router.navigate(['/']);
  }
}
