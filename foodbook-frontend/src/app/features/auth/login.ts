import { Component, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, Router } from '@angular/router';
import { Observable } from 'rxjs';
import { problemOf } from '../../core/api.service';
import { AuthService } from '../../core/auth.service';
import { I18nService } from '../../core/i18n.service';
import { AuthResponse } from '../../core/models';

@Component({
  selector: 'app-login',
  imports: [FormsModule],
  template: `
    <form class="card" (ngSubmit)="submit()">
      <div class="logo">🍽️</div>
      <h1>{{ register() ? i18n.t('register') : i18n.t('login') }}</h1>
      <label>{{ register() ? i18n.t('username') : i18n.t('loginOrEmail') }}
        <input [(ngModel)]="login" name="login" autocomplete="username" required />
      </label>
      @if (fieldErrors()['username']) {<small class="error">{{ fieldErrors()['username'] }}</small>}
      @if (register()) {
        <label>{{ i18n.t('email') }}<input [(ngModel)]="email" name="email" type="email" autocomplete="email" required /></label>
        @if (fieldErrors()['email']) {<small class="error">{{ fieldErrors()['email'] }}</small>}
        <label>{{ i18n.t('displayName') }}<input [(ngModel)]="displayName" name="displayName" maxlength="60" /></label>
      }
      <label>{{ i18n.t('password') }}
        <input [(ngModel)]="password" name="password" type="password" [autocomplete]="register() ? 'new-password' : 'current-password'" required />
      </label>
      @if (fieldErrors()['password']) {<small class="error">{{ fieldErrors()['password'] }}</small>}
      @if (error()) {<p class="error" role="alert">{{ error() }}</p>}
      <button type="submit" class="primary" [disabled]="busy()">{{ register() ? i18n.t('register') : i18n.t('login') }}</button>
      <button type="button" class="link" (click)="register.set(!register()); error.set(null)">
        {{ register() ? i18n.t('haveAccount') : i18n.t('noAccount') }}
      </button>
      @if (!register()) {<p class="muted hint">{{ i18n.t('demoHint') }}</p>}
    </form>
  `,
  styles: `
    :host { display: flex; justify-content: center; padding: 40px 16px; overflow-y: auto; height: 100%; box-sizing: border-box; }
    .card { width: 100%; max-width: 380px; background: #fff; border-radius: 16px; padding: 28px; box-shadow: 0 4px 20px rgba(0,0,0,.08); display: flex; flex-direction: column; gap: 10px; height: fit-content; }
    .logo { font-size: 44px; text-align: center; }
    h1 { text-align: center; margin: 0 0 8px; font-size: 22px; }
    label { display: flex; flex-direction: column; gap: 4px; font-size: 13px; color: #555; }
    input { border: 1px solid #ddd; border-radius: 8px; padding: 10px; font-size: 15px; }
    .primary { border: 0; background: #e0533d; color: #fff; border-radius: 22px; padding: 11px; font-weight: 600; cursor: pointer; margin-top: 6px; }
    .link { border: 0; background: none; color: #e0533d; cursor: pointer; }
    .error { color: #c62828; margin: 0; }
    .hint { text-align: center; font-size: 13px; }
  `,
})
export class Login {
  protected i18n = inject(I18nService);
  private auth = inject(AuthService);
  private router = inject(Router);
  private route = inject(ActivatedRoute);

  protected register = signal(false);
  protected login = '';
  protected email = '';
  protected displayName = '';
  protected password = '';
  protected busy = signal(false);
  protected error = signal<string | null>(null);
  protected fieldErrors = signal<Record<string, string>>({});

  protected submit() {
    if (!this.login.trim() || !this.password) {
      this.error.set(this.i18n.t('required'));
      return;
    }
    this.busy.set(true);
    this.error.set(null);
    this.fieldErrors.set({});
    const call: Observable<AuthResponse> = this.register()
      ? this.auth.register({ username: this.login.trim(), email: this.email.trim(), password: this.password, displayName: this.displayName.trim() })
      : this.auth.login(this.login.trim(), this.password);
    call.subscribe({
      next: () => this.router.navigateByUrl(this.route.snapshot.queryParamMap.get('returnUrl') ?? '/'),
      error: (e) => {
        this.busy.set(false);
        const p = problemOf(e);
        this.fieldErrors.set(p?.errors ?? {});
        this.error.set(p?.detail ?? this.i18n.t('networkError'));
      },
    });
  }
}
