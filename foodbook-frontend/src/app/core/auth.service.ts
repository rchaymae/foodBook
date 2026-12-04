import { Injectable, computed, inject, signal } from '@angular/core';
import { Router } from '@angular/router';
import { tap } from 'rxjs';
import { ApiService } from './api.service';
import { AuthResponse, UserSummary } from './models';

const TOKEN_KEY = 'foodbook.token';
const USER_KEY = 'foodbook.user';

@Injectable({ providedIn: 'root' })
export class AuthService {
  private api = inject(ApiService);
  private router = inject(Router);

  readonly token = signal<string | null>(localStorage.getItem(TOKEN_KEY));
  readonly user = signal<UserSummary | null>(readUser());
  readonly loggedIn = computed(() => this.token() !== null);

  login(login: string, password: string) {
    return this.api.login(login, password).pipe(tap((res) => this.store(res)));
  }

  register(body: { username: string; email: string; password: string; displayName?: string }) {
    return this.api.register(body).pipe(tap((res) => this.store(res)));
  }

  updateUser(user: UserSummary) {
    this.user.set(user);
    localStorage.setItem(USER_KEY, JSON.stringify(user));
  }

  logout() {
    localStorage.removeItem(TOKEN_KEY);
    localStorage.removeItem(USER_KEY);
    this.token.set(null);
    this.user.set(null);
  }

  /** Sends visitors to the login page, coming back here afterwards. Returns false when not logged in. */
  requireLogin(): boolean {
    if (this.loggedIn()) return true;
    this.router.navigate(['/login'], { queryParams: { returnUrl: this.router.url } });
    return false;
  }

  private store(res: AuthResponse) {
    localStorage.setItem(TOKEN_KEY, res.token);
    this.token.set(res.token);
    this.updateUser(res.user);
  }
}

function readUser(): UserSummary | null {
  try {
    return JSON.parse(localStorage.getItem(USER_KEY) ?? 'null');
  } catch {
    return null;
  }
}
