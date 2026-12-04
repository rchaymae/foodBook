import { Injectable, signal } from '@angular/core';
import { Client, StompSubscription } from '@stomp/stompjs';
import { Observable } from 'rxjs';
import { ChatEvent } from './models';

/**
 * One shared STOMP connection to /ws for the live community chat. Components subscribe to topics;
 * messages are posted through the REST API. It reconnects by itself and resubscribes.
 */
@Injectable({ providedIn: 'root' })
export class LiveService {
  readonly connected = signal(false);
  /** Increments on every (re)connect, so a chat can fetch what it missed. */
  readonly connections = signal(0);

  private client: Client | null = null;
  private topics = new Map<string, { listeners: Set<(e: ChatEvent) => void>; sub: StompSubscription | null }>();

  private ensureClient() {
    if (this.client) return;
    const scheme = location.protocol === 'https:' ? 'wss' : 'ws';
    this.client = new Client({
      brokerURL: `${scheme}://${location.host}/ws`,
      reconnectDelay: 3000,
      heartbeatIncoming: 20000,
      heartbeatOutgoing: 20000,
      onConnect: () => {
        this.connected.set(true);
        this.connections.update((n) => n + 1);
        for (const destination of this.topics.keys()) this.subscribe(destination);
      },
      onWebSocketClose: () => {
        this.connected.set(false);
        for (const t of this.topics.values()) t.sub = null;
      },
    });
    this.client.activate();
  }

  topic(destination: string): Observable<ChatEvent> {
    return new Observable<ChatEvent>((observer) => {
      this.ensureClient();
      let entry = this.topics.get(destination);
      if (!entry) {
        entry = { listeners: new Set(), sub: null };
        this.topics.set(destination, entry);
      }
      const listener = (e: ChatEvent) => observer.next(e);
      entry.listeners.add(listener);
      if (this.client?.connected) this.subscribe(destination);
      return () => {
        const t = this.topics.get(destination);
        if (!t) return;
        t.listeners.delete(listener);
        if (t.listeners.size === 0) {
          t.sub?.unsubscribe();
          this.topics.delete(destination);
        }
      };
    });
  }

  private subscribe(destination: string) {
    const entry = this.topics.get(destination);
    if (!entry || entry.sub || !this.client) return;
    entry.sub = this.client.subscribe(destination, (frame) => {
      const event = JSON.parse(frame.body) as ChatEvent;
      this.topics.get(destination)?.listeners.forEach((l) => l(event));
    });
  }
}
