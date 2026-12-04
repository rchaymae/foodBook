import { Component, computed, input, model } from '@angular/core';

/** Read-only star rating (half stars allowed). */
@Component({
  selector: 'app-stars',
  template: `<span class="stars" [attr.aria-label]="value() + ' / 5'" [style.font-size.px]="size()">
    @for (s of icons(); track $index) {<span [class]="s">★</span>}
  </span>`,
  styles: `
    .stars { letter-spacing: 1px; white-space: nowrap; }
    .full { color: #f4a300; }
    .half { background: linear-gradient(90deg, #f4a300 50%, #d6d6d6 50%); -webkit-background-clip: text; background-clip: text; color: transparent; }
    .empty { color: #d6d6d6; }
  `,
})
export class Stars {
  readonly value = input.required<number>();
  readonly size = input(14);
  protected icons = computed(() =>
    [0, 1, 2, 3, 4].map((i) => (this.value() >= i + 0.75 ? 'full' : this.value() >= i + 0.25 ? 'half' : 'empty')),
  );
}

/** Clickable 1–5 stars. */
@Component({
  selector: 'app-star-picker',
  template: `<div class="picker" role="radiogroup">
    @for (i of [1, 2, 3, 4, 5]; track i) {
      <button type="button" role="radio" [attr.aria-checked]="value() === i" [attr.aria-label]="i + ' / 5'"
        [class.on]="i <= value()" (click)="value.set(i)" [attr.data-star]="i">★</button>
    }
  </div>`,
  styles: `
    .picker button { border: 0; background: none; font-size: 34px; color: #d6d6d6; cursor: pointer; padding: 0 2px; }
    .picker button.on { color: #f4a300; }
    .picker button:hover { transform: scale(1.1); }
  `,
})
export class StarPicker {
  readonly value = model(0);
}
