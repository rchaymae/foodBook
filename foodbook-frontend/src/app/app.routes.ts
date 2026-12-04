import { Routes } from '@angular/router';
import { authGuard } from './core/auth.guard';

export const routes: Routes = [
  {
    path: '',
    loadComponent: () => import('./features/map/map-page').then((m) => m.MapPage),
    children: [
      { path: '', loadComponent: () => import('./features/map/results-panel').then((m) => m.ResultsPanel) },
      { path: 'places/:id', loadComponent: () => import('./features/map/place-panel').then((m) => m.PlacePanel) },
      {
        path: 'places/:id/review',
        canActivate: [authGuard],
        loadComponent: () => import('./features/map/review-editor').then((m) => m.ReviewEditor),
      },
      {
        path: 'add-place',
        canActivate: [authGuard],
        loadComponent: () => import('./features/map/add-place-panel').then((m) => m.AddPlacePanel),
      },
    ],
  },
  {
    path: 'community',
    loadComponent: () => import('./features/community/community-page').then((m) => m.CommunityPage),
    children: [
      { path: '', loadComponent: () => import('./features/community/community-page').then((m) => m.CommunityEmpty) },
      { path: ':id', loadComponent: () => import('./features/community/chat-panel').then((m) => m.ChatPanel) },
    ],
  },
  { path: 'saved', canActivate: [authGuard], loadComponent: () => import('./features/profile/saved-page').then((m) => m.SavedPage) },
  { path: 'users/:username', loadComponent: () => import('./features/profile/profile-page').then((m) => m.ProfilePage) },
  { path: 'login', loadComponent: () => import('./features/auth/login').then((m) => m.Login) },
  { path: '**', redirectTo: '' },
];
