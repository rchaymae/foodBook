import { Component, computed, input } from '@angular/core';
import { UserSummary } from '../core/models';

@Component({
  selector: 'app-avatar',
  template: `@if (user().avatarUrl) {
      <img [src]="user().avatarUrl" [alt]="user().displayName" [style.width.px]="size()" [style.height.px]="size()" />
    } @else {
      <span [style.width.px]="size()" [style.height.px]="size()" [style.font-size.px]="size() * 0.45">{{ initial() }}</span>
    }`,
  styles: `
    :host { display: inline-flex; flex-shrink: 0; }
    img, span { border-radius: 50%; object-fit: cover; }
    span { display: inline-flex; align-items: center; justify-content: center; background: #fde3de; color: #e0533d; font-weight: 700; }
  `,
})
export class Avatar {
  readonly user = input.required<UserSummary>();
  readonly size = input(32);
  protected initial = computed(() => (this.user().displayName || '?').charAt(0).toUpperCase());
}
