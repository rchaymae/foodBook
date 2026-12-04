import { Component, signal } from '@angular/core';
import { Roles } from './components/roles/roles';

@Component({
  selector: 'app-root',
  imports: [Roles],
  templateUrl: './app.html',
  styleUrl: './app.css'
})
export class App {
  protected readonly title = signal('foodbook');
}
