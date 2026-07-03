import { Controller } from "@hotwired/stimulus";

const STORAGE_KEY = "peregrino:devLocationOverride";

export default class extends Controller {
  static targets = [
    "banner",
    "bannerCoords",
    "shelf",
    "map",
    "overlay",
    "coordsDisplay",
    "useButton",
    "activeIndicator",
  ];

  #pendingLat = null;
  #pendingLng = null;
  #leafletMap = null;
  #marker = null;
  #originalGPS = null;

  connect() {
    try {
      this.#originalGPS = navigator.geolocation.getCurrentPosition.bind(
        navigator.geolocation,
      );
    } catch {
      /* geolocation unavailable in this environment */
    }
    this.#loadOverride();
    // Auto-init map when shelf is already visible (e.g. lookbook shelf_open preview)
    if (!this.shelfTarget.classList.contains("translate-x-full")) {
      requestAnimationFrame(() => this.#initMap());
    }
  }

  openShelf() {
    this.overlayTarget.classList.remove("hidden");
    this.shelfTarget.classList.remove("translate-x-full");
    requestAnimationFrame(() => this.#initMap());
  }

  closeShelf() {
    this.shelfTarget.classList.add("translate-x-full");
    this.overlayTarget.classList.add("hidden");
  }

  useLocation() {
    if (this.#pendingLat === null || this.#pendingLng === null) return;
    const override = { lat: this.#pendingLat, lng: this.#pendingLng };
    localStorage.setItem(STORAGE_KEY, JSON.stringify(override));
    this.#applyShim(override.lat, override.lng);
    this.#showBanner(override.lat, override.lng);
    this.activeIndicatorTarget.classList.remove("hidden");
    this.closeShelf();
  }

  clearOverride() {
    localStorage.removeItem(STORAGE_KEY);
    this.bannerTarget.classList.add("hidden");
    this.activeIndicatorTarget.classList.add("hidden");
    this.#removeShim();
    this.#pendingLat = null;
    this.#pendingLng = null;
    if (this.#marker && this.#leafletMap) {
      this.#leafletMap.removeLayer(this.#marker);
      this.#marker = null;
    }
    this.coordsDisplayTarget.textContent = "Click map to pick";
    this.useButtonTarget?.removeAttribute("disabled");
  }

  // ── Private ──────────────────────────────────────────────────────────────

  #loadOverride() {
    const stored = localStorage.getItem(STORAGE_KEY);
    if (!stored) return;
    const { lat, lng } = JSON.parse(stored);
    this.#pendingLat = lat;
    this.#pendingLng = lng;
    this.#applyShim(lat, lng);
    this.#showBanner(lat, lng);
    this.coordsDisplayTarget.textContent = `${lat.toFixed(4)}, ${lng.toFixed(4)}`;
    this.activeIndicatorTarget.classList.remove("hidden");
  }

  #applyShim(lat, lng) {
    try {
      navigator.geolocation.getCurrentPosition = (success) => {
        success({ coords: { latitude: lat, longitude: lng, accuracy: 10 } });
      };
    } catch {
      /* geolocation unavailable in this environment */
    }
  }

  #removeShim() {
    try {
      if (this.#originalGPS) {
        navigator.geolocation.getCurrentPosition = this.#originalGPS;
      }
    } catch {
      /* geolocation unavailable in this environment */
    }
  }

  #showBanner(lat, lng) {
    this.bannerCoordsTarget.textContent = `${lat.toFixed(4)}, ${lng.toFixed(4)}`;
    this.bannerTarget.classList.remove("hidden");
  }

  async #initMap() {
    await this.#loadLeaflet();

    if (this.#leafletMap) {
      this.#leafletMap.invalidateSize();
      return;
    }

    const stored = localStorage.getItem(STORAGE_KEY);
    const center = stored
      ? JSON.parse(stored)
      : { lat: -33.8688, lng: 151.2093 };

    this.#leafletMap = window.L.map(this.mapTarget).setView(
      [center.lat, center.lng],
      13,
    );

    window.L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
      attribution:
        '© <a href="https://www.openstreetmap.org/copyright">OSM</a>',
      maxZoom: 19,
    }).addTo(this.#leafletMap);

    if (this.#pendingLat !== null) {
      this.#marker = window.L.marker([
        this.#pendingLat,
        this.#pendingLng,
      ]).addTo(this.#leafletMap);
    }

    this.#leafletMap.on("click", (e) => {
      const { lat, lng } = e.latlng;
      this.#pendingLat = lat;
      this.#pendingLng = lng;
      if (this.#marker) {
        this.#marker.setLatLng([lat, lng]);
      } else {
        this.#marker = window.L.marker([lat, lng]).addTo(this.#leafletMap);
      }
      this.coordsDisplayTarget.textContent = `${lat.toFixed(4)}, ${lng.toFixed(4)}`;
    });
  }

  #loadLeaflet() {
    if (typeof window.L !== "undefined") return Promise.resolve();
    return new Promise((resolve, reject) => {
      if (!document.querySelector('link[href*="leaflet"]')) {
        const link = document.createElement("link");
        link.rel = "stylesheet";
        link.href = "https://unpkg.com/leaflet@1.9.4/dist/leaflet.css";
        document.head.appendChild(link);
      }
      const script = document.createElement("script");
      script.src = "https://unpkg.com/leaflet@1.9.4/dist/leaflet.js";
      script.onload = resolve;
      script.onerror = reject;
      document.head.appendChild(script);
    });
  }
}
