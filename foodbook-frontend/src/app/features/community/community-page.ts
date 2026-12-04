import { Component, DestroyRef, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { FormsModule } from '@angular/forms';
import { Router, RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';
import { ApiService, problemOf } from '../../core/api.service';
import { AuthService } from '../../core/auth.service';
import { I18nService } from '../../core/i18n.service';
import { LiveService } from '../../core/live.service';
import { Question } from '../../core/models';
import { Avatar } from '../../shared/avatar';
import { MapState } from '../map/map-state.service';

/** Questions near the map centre (updated live) next to the open chat thread. */
@Component({
  selector: 'app-community-page',
  imports: [FormsModule, RouterLink, RouterLinkActive, RouterOutlet, Avatar],
  template: `
    <div class="layout">
      <aside>
        <div class="intro">
          <h1>{{ i18n.t('askTitle') }}</h1>
          <p class="muted">{{ i18n.t('askIntro') }}</p>
          <form (ngSubmit)="ask()" class="ask">
            <textarea [(ngModel)]="text" name="text" rows="2" maxlength="500" [placeholder]="i18n.t('askHint')" data-testid="question-text"></textarea>
            <div class="row">
              <input [(ngModel)]="area" name="area" maxlength="120" [placeholder]="i18n.t('area')" />
              <button type="submit" [disabled]="sending()" data-testid="ask">{{ i18n.t('askButton') }}</button>
            </div>
            @if (error()) {<small class="error">{{ error() }}</small>}
          </form>
        </div>
        @if (questions() === null) {
          <p class="muted pad">…</p>
        } @else if (questions()!.length === 0) {
          <p class="muted pad">{{ i18n.t('noQuestions') }}</p>
        }
        @for (q of questions() ?? []; track q.id) {
          <a class="q" [routerLink]="['/community', q.id]" routerLinkActive="active" [attr.data-question]="q.id">
            <app-avatar [user]="q.author" [size]="36" />
            <span class="body">
              <span class="text">{{ q.text }}</span>
              <span class="muted small">
                {{ q.author.displayName }}@if (q.areaName) { · {{ q.areaName }}}@if (q.distanceKm !== null) { · {{ i18n.distance(q.distanceKm) }}} · {{ i18n.timeAgo(q.lastMessageAt) }}
              </span>
            </span>
            <span class="count" [class.resolved]="q.resolved">{{ q.resolved ? '✓' : '💬' }} {{ q.messageCount }}</span>
          </a>
        }
      </aside>
      <section><router-outlet /></section>
    </div>
  `,
  styles: `
    :host { display: block; height: 100%; }
    .layout { display: grid; grid-template-columns: 420px 1fr; height: 100%; }
    aside { overflow-y: auto; border-right: 1px solid #eee; background: #fff; }
    section { overflow: hidden; background: #fbf8f7; }
    .intro { padding: 16px 18px 10px; border-bottom: 1px solid #f0ebe9; }
    h1 { font-size: 20px; margin: 0 0 4px; }
    .ask textarea { width: 100%; box-sizing: border-box; border: 1px solid #ddd; border-radius: 10px; padding: 8px; font: inherit; }
    .ask .row { display: flex; gap: 6px; margin-top: 6px; }
    .ask input { flex: 1; border: 1px solid #ddd; border-radius: 8px; padding: 8px; }
    .ask button { border: 0; background: #e0533d; color: #fff; border-radius: 20px; padding: 0 18px; font-weight: 600; cursor: pointer; }
    .q { display: flex; gap: 10px; padding: 12px 18px; border-bottom: 1px solid #f4efed; color: inherit; text-decoration: none; align-items: center; }
    .q:hover, .q.active { background: #fff3f0; }
    .body { flex: 1; display: flex; flex-direction: column; gap: 3px; min-width: 0; }
    .text { font-weight: 600; }
    .count { font-size: 13px; color: #666; white-space: nowrap; }
    .count.resolved { color: #2e7d32; font-weight: 600; }
    .small { font-size: 12px; }
    .pad { padding: 16px 18px; }
    .error { color: #c62828; }
    @media (max-width: 800px) { .layout { grid-template-columns: 1fr; grid-template-rows: auto 1fr; } aside { max-height: 45vh; } }
  `,
})
export class CommunityPage {
  protected i18n = inject(I18nService);
  private api = inject(ApiService);
  private auth = inject(AuthService);
  private router = inject(Router);
  private map = inject(MapState);

  protected questions = signal<Question[] | null>(null);
  protected text = '';
  protected area = '';
  protected sending = signal(false);
  protected error = signal<string | null>(null);

  constructor() {
    this.load();
    inject(LiveService)
      .topic('/topic/questions')
      .pipe(takeUntilDestroyed(inject(DestroyRef)))
      .subscribe((e) => {
        const q = e.question;
        if (!q) return;
        this.questions.update((list) => {
          if (!list) return list;
          const old = list.find((x) => x.id === q.id);
          if (!old && e.type !== 'QUESTION_CREATED') return list;
          // broadcasts are the same for everyone: keep our own distance and "mine"
          const merged = old ? { ...q, distanceKm: old.distanceKm, mine: old.mine } : q;
          return [merged, ...list.filter((x) => x.id !== q.id)];
        });
      });
  }

  private where(): [number, number] {
    return this.map.me() ?? this.map.center();
  }

  private load() {
    const [lat, lng] = this.where();
    this.api.questions(lat, lng).subscribe({
      next: (list) => this.questions.set(list),
      error: () => this.questions.set([]),
    });
  }

  protected ask() {
    if (!this.auth.requireLogin()) return;
    if (this.text.trim().length < 5) {
      this.error.set(this.i18n.t('required'));
      return;
    }
    const [lat, lng] = this.where();
    this.sending.set(true);
    this.error.set(null);
    this.api.ask(this.text.trim(), this.area.trim(), lat, lng).subscribe({
      next: (q) => {
        this.sending.set(false);
        this.text = '';
        this.area = '';
        this.questions.update((list) => [{ ...q, distanceKm: 0 }, ...(list ?? []).filter((x) => x.id !== q.id)]);
        this.router.navigate(['/community', q.id]);
      },
      error: (e) => {
        this.sending.set(false);
        this.error.set(problemOf(e)?.detail ?? this.i18n.t('networkError'));
      },
    });
  }
}

@Component({
  selector: 'app-community-empty',
  template: `<p class="hint">💬 {{ i18n.t('pickQuestion') }}</p>`,
  styles: `.hint { padding: 48px; text-align: center; color: #888; }`,
})
export class CommunityEmpty {
  protected i18n = inject(I18nService);
}
