import { Component, DestroyRef, ElementRef, effect, inject, input, signal, untracked, viewChild } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { Subject, Subscription, debounceTime, switchMap } from 'rxjs';
import { ApiService, problemOf } from '../../core/api.service';
import { AuthService } from '../../core/auth.service';
import { CATEGORY_EMOJI } from '../../core/format';
import { I18nService } from '../../core/i18n.service';
import { LiveService } from '../../core/live.service';
import { ChatEvent, ChatMessage, PlaceSummary, Question, EMPTY_FILTERS } from '../../core/models';
import { Avatar } from '../../shared/avatar';
import { MapState } from '../map/map-state.service';

/** One question's chat. Messages arrive live; after a reconnect it fetches what it missed. */
@Component({
  selector: 'app-chat-panel',
  imports: [FormsModule, RouterLink, Avatar],
  templateUrl: './chat-panel.html',
  styleUrl: './chat-panel.scss',
})
export class ChatPanel {
  protected i18n = inject(I18nService);
  protected live = inject(LiveService);
  protected auth = inject(AuthService);
  private api = inject(ApiService);
  private map = inject(MapState);
  private scroller = viewChild<ElementRef<HTMLElement>>('scroller');

  readonly id = input.required<string>();
  protected question = signal<Question | null>(null);
  protected messages = signal<ChatMessage[]>([]);
  protected text = '';
  protected attached = signal<PlaceSummary | null>(null);
  protected sending = signal(false);
  protected error = signal<string | null>(null);
  protected picking = signal(false);
  protected pickResults = signal<PlaceSummary[]>([]);
  protected emoji = CATEGORY_EMOJI;
  private pickQuery = new Subject<string>();
  private sub: Subscription | null = null;

  constructor() {
    const destroyRef = inject(DestroyRef);
    destroyRef.onDestroy(() => this.sub?.unsubscribe());

    effect(() => {
      const id = Number(this.id());
      untracked(() => this.open(id));
    });
    // after a reconnect, fetch messages we may have missed
    effect(() => {
      if (this.live.connections() > 1) untracked(() => this.catchUp());
    });

    const [lat, lng] = this.map.me() ?? this.map.center();
    const pickSub = this.pickQuery
      .pipe(
        debounceTime(250),
        switchMap((q) => this.api.search({ ...EMPTY_FILTERS, q }, { lat, lng }, 15)),
      )
      .subscribe((r) => this.pickResults.set(r.items));
    destroyRef.onDestroy(() => pickSub.unsubscribe());
  }

  private open(id: number) {
    this.sub?.unsubscribe();
    this.question.set(null);
    this.messages.set([]);
    this.attached.set(null);
    this.api.question(id).subscribe((q) => this.question.set(q));
    this.api.messages(id).subscribe((list) => {
      this.messages.set(list);
      this.scrollDown();
    });
    this.sub = this.live.topic(`/topic/questions/${id}`).subscribe((e) => this.onEvent(e));
  }

  private onEvent(e: ChatEvent) {
    if (e.type === 'MESSAGE' && e.message) this.add(e.message);
    const q = e.question;
    if (q && this.question()) this.question.set({ ...q, mine: this.question()!.mine, distanceKm: this.question()!.distanceKm });
  }

  private catchUp() {
    const list = this.messages();
    const id = Number(this.id());
    if (!list.length) return;
    this.api.messages(id, list[list.length - 1].id).subscribe((newer) => newer.forEach((m) => this.add(m)));
  }

  /** Adds a message once: it comes back both from our POST and from the broadcast. */
  private add(m: ChatMessage) {
    if (this.messages().some((x) => x.id === m.id)) return;
    this.messages.update((list) => [...list, m].sort((a, b) => a.id - b.id));
    this.scrollDown();
  }

  private scrollDown() {
    setTimeout(() => {
      const el = this.scroller()?.nativeElement;
      if (el) el.scrollTop = el.scrollHeight;
    });
  }

  protected send() {
    const text = this.text.trim();
    if (!text || !this.auth.requireLogin()) return;
    this.sending.set(true);
    this.error.set(null);
    this.api.sendMessage(Number(this.id()), text, this.attached()?.id ?? null).subscribe({
      next: (m) => {
        this.sending.set(false);
        this.text = '';
        this.attached.set(null);
        this.add(m);
      },
      error: (e) => {
        this.sending.set(false);
        this.error.set(problemOf(e)?.detail ?? this.i18n.t('networkError'));
      },
    });
  }

  protected searchPlaces(q: string) {
    if (q.trim().length >= 2) this.pickQuery.next(q.trim());
  }

  protected choose(p: PlaceSummary) {
    this.attached.set(p);
    this.picking.set(false);
    this.pickResults.set([]);
  }

  protected toggleResolved() {
    const q = this.question();
    if (!q) return;
    this.api.setResolved(q.id, !q.resolved).subscribe((updated) => this.question.set(updated));
  }

  protected isMine(m: ChatMessage): boolean {
    return m.author.id === this.auth.user()?.id;
  }
}
