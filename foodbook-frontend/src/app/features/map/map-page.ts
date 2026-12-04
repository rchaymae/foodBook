import { Component, DestroyRef, ElementRef, afterNextRender, effect, inject, untracked, viewChild } from '@angular/core';
import { RouterOutlet } from '@angular/router';
import * as L from 'leaflet';
import { CATEGORY_COLOR, CATEGORY_EMOJI } from '../../core/format';
import { I18nService } from '../../core/i18n.service';
import { ToastService } from '../../core/toast.service';
import { PlaceSummary } from '../../core/models';
import { MapState } from './map-state.service';
import { Router } from '@angular/router';

/**
 * The map layout: a side panel (results, a place, the review editor or "add a place") next to an
 * OpenStreetMap map drawn with Leaflet. The panel's content comes from the child routes.
 */
@Component({
  selector: 'app-map-page',
  imports: [RouterOutlet],
  template: `
    <div class="layout">
      <aside class="panel"><router-outlet /></aside>
      <section class="map-wrap">
        <div #map class="map" data-testid="map"></div>
        @if (state.moved() && !state.picking()) {
          <button class="area-btn" (click)="state.searchArea()">↻ {{ i18n.t('searchThisArea') }}</button>
        }
        @if (state.picking()) {
          <div class="pick-hint">📍 {{ i18n.t('placeOnMap') }}</div>
        }
        <button class="locate" [title]="i18n.t('myLocation')" [attr.aria-label]="i18n.t('myLocation')" (click)="locate(true)">◎</button>
      </section>
    </div>
  `,
  styleUrl: './map-page.scss',
})
export class MapPage {
  protected state = inject(MapState);
  protected i18n = inject(I18nService);
  private toast = inject(ToastService);
  private router = inject(Router);
  private mapEl = viewChild.required<ElementRef<HTMLElement>>('map');

  private map: L.Map | null = null;
  private markers = L.layerGroup();
  private meMarker: L.CircleMarker | null = null;
  private pickMarker: L.Marker | null = null;
  private focusMarker: L.Marker | null = null;
  private markerById = new Map<number, L.Marker>();
  private resize: ResizeObserver | null = null;

  constructor() {
    afterNextRender(() => this.init());
    inject(DestroyRef).onDestroy(() => {
      this.resize?.disconnect();
      this.map?.remove();
      this.map = null;
    });

    // redraw pins when results change
    effect(() => {
      const items = this.state.result()?.items ?? [];
      untracked(() => this.drawMarkers(items));
    });
    // highlight the hovered / open place
    effect(() => {
      this.state.hoveredId();
      this.state.focused();
      untracked(() => this.highlight());
    });
    // show the open place, with its own pin when it is not among the results
    effect(() => {
      const f = this.state.focused();
      this.state.result();
      untracked(() => this.drawFocus());
    });
    effect(() => {
      const f = this.state.focused();
      if (f && this.map) {
        untracked(() => {
          const map = this.map!;
          map.invalidateSize();
          const zoom = Math.max(map.getZoom(), 15);
          if (map.getBounds().pad(-0.1).contains([f.lat, f.lng])) {
            map.panTo([f.lat, f.lng]);
          } else {
            map.setView([f.lat, f.lng], zoom);
          }
        });
      }
    });
    // zoom to the results of a text search
    effect(() => {
      if (this.state.fitRequest() === 0 || !this.map) return;
      untracked(() => {
        const items = this.state.result()?.items ?? [];
        if (items.length === 1) {
          this.map!.setView([items[0].latitude, items[0].longitude], 16);
        } else if (items.length > 1) {
          this.map!.fitBounds(L.latLngBounds(items.map((p) => [p.latitude, p.longitude] as L.LatLngTuple)), { padding: [40, 40] });
        }
        this.state.moved.set(false);
      });
    });
    // "add a place": a draggable pin
    effect(() => {
      const picked = this.state.picked();
      const picking = this.state.picking();
      untracked(() => this.drawPick(picking ? picked : null));
    });
  }

  private init() {
    const f = this.state.focused();
    const map = L.map(this.mapEl().nativeElement, { zoomControl: true })
      .setView(f ? [f.lat, f.lng] : this.state.center(), f ? 15 : 14);
    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19,
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
    }).addTo(map);
    this.markers.addTo(map);
    this.map = map;

    const syncBounds = () => {
      const b = map.getBounds();
      const c = map.getCenter();
      this.state.bounds.set({ north: b.getNorth(), south: b.getSouth(), east: b.getEast(), west: b.getWest() });
      this.state.center.set([c.lat, c.lng]);
    };
    syncBounds();
    map.on('moveend', () => {
      syncBounds();
      this.state.moved.set(true);
    });
    map.on('click', (e: L.LeafletMouseEvent) => {
      if (this.state.picking()) this.state.picked.set([e.latlng.lat, e.latlng.lng]);
    });
    // Leaflet measures the container once; the panel layout can change its size
    this.resize = new ResizeObserver(() => this.map?.invalidateSize());
    this.resize.observe(this.mapEl().nativeElement);

    if (this.state.result()) {
      this.drawMarkers(this.state.result()!.items);
      this.drawFocus();
      this.state.moved.set(false);
    } else {
      this.state.searchArea();
    }
    this.locate(false);
  }

  /** Centres on the user; the first time, only if they allow it (otherwise Casablanca stays). */
  protected locate(userAsked: boolean) {
    if (!('geolocation' in navigator)) return;
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        const here: [number, number] = [pos.coords.latitude, pos.coords.longitude];
        this.state.me.set(here);
        if (!this.meMarker && this.map) {
          this.meMarker = L.circleMarker(here, { radius: 8, color: '#fff', weight: 3, fillColor: '#1e88e5', fillOpacity: 1 }).addTo(this.map);
        }
        this.meMarker?.setLatLng(here);
        this.map?.setView(here, 15);
        this.state.searchArea();
      },
      () => {
        if (userAsked) this.toast.show(this.i18n.t('locationDenied'));
      },
      { timeout: 10000, maximumAge: 60000 },
    );
  }

  private drawMarkers(items: PlaceSummary[]) {
    this.markers.clearLayers();
    this.markerById.clear();
    for (const p of items) {
      const icon = L.divIcon({
        className: 'pin',
        html: `<span style="background:${CATEGORY_COLOR[p.category]}">${CATEGORY_EMOJI[p.category]}</span>`,
        iconSize: [34, 34],
        iconAnchor: [17, 17],
      });
      const marker = L.marker([p.latitude, p.longitude], { icon, title: p.name, riseOnHover: true })
        .on('click', (e: L.LeafletMouseEvent) => {
          // while placing a new place, a click on a pin moves the new pin instead of leaving the form
          if (this.state.picking()) this.state.picked.set([e.latlng.lat, e.latlng.lng]);
          else this.router.navigate(['/places', p.id]);
        })
        .on('mouseover', () => this.state.hoveredId.set(p.id))
        .on('mouseout', () => this.state.hoveredId.set(null));
      marker.bindTooltip(p.name, { direction: 'top', offset: [0, -16] });
      marker.addTo(this.markers);
      this.markerById.set(p.id, marker);
    }
    this.highlight();
  }

  private highlight() {
    const hovered = this.state.hoveredId();
    const focused = this.state.focused()?.id ?? null;
    for (const [id, m] of this.markerById) {
      const on = id === hovered || id === focused;
      m.getElement()?.classList.toggle('active', on);
      m.setZIndexOffset(on ? 1000 : 0);
    }
  }

  private drawFocus() {
    const f = this.state.focused();
    this.focusMarker?.remove();
    this.focusMarker = null;
    if (!this.map || !f || this.markerById.has(f.id)) return;
    this.focusMarker = L.marker([f.lat, f.lng], {
      icon: L.divIcon({ className: 'pin active', html: '<span style="background:#e0533d">📍</span>', iconSize: [34, 34], iconAnchor: [17, 17] }),
      zIndexOffset: 1000,
      interactive: false,
    }).addTo(this.map);
  }

  private drawPick(at: [number, number] | null) {
    if (!this.map) return;
    if (!at) {
      this.pickMarker?.remove();
      this.pickMarker = null;
      return;
    }
    if (!this.pickMarker) {
      this.pickMarker = L.marker(at, {
        draggable: true,
        icon: L.divIcon({ className: 'pin pick', html: '<span>📍</span>', iconSize: [40, 40], iconAnchor: [20, 38] }),
      })
        .on('dragend', () => {
          const ll = this.pickMarker!.getLatLng();
          this.state.picked.set([ll.lat, ll.lng]);
        })
        .addTo(this.map);
    } else {
      this.pickMarker.setLatLng(at);
    }
  }
}
