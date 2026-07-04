import { Controller } from "@hotwired/stimulus";

const KIND_LABELS = {
  ship: "Ship",
  plane: "Aircraft",
  antenna: "Radio antenna",
};

export default class extends Controller {
  static targets = [
    "tab",
    "overlay",
    "shelf",
    "triggerButtons",
    "status",
    "result",
    "resultKind",
    "resultName",
    "resultDistance",
    "resultSummary",
    "empty",
    "error",
  ];

  toggleShelf() {
    if (this.shelfTarget.classList.contains("translate-x-full")) {
      window.dispatchEvent(
        new CustomEvent("shelf:open", { detail: { source: "spot" } }),
      );
      this.overlayTarget.classList.remove("hidden");
      this.shelfTarget.classList.remove("translate-x-full");
      this.tabTarget.dataset.active = "true";
    } else {
      this.closeShelf();
    }
  }

  closeShelf() {
    this.shelfTarget.classList.add("translate-x-full");
    this.overlayTarget.classList.add("hidden");
    this.tabTarget.dataset.active = "false";
  }

  closeOnOtherShelfOpen(event) {
    if (event.detail.source !== "spot") this.closeShelf();
  }

  spot(event) {
    const kind = event.currentTarget.dataset.kind;
    this.#reset();
    this.#setButtonsDisabled(true);
    event.currentTarget.dataset.status = "loading";
    this.statusTarget.classList.remove("hidden");

    if (!("geolocation" in navigator)) {
      this.#showError();
      return;
    }
    navigator.geolocation.getCurrentPosition(
      ({ coords }) => this.#fetchSpot(coords.latitude, coords.longitude, kind),
      () => this.#showError(),
      { timeout: 20000 },
    );
  }

  async #fetchSpot(lat, lng, kind) {
    try {
      const res = await this.#timedFetch(
        `/journey/spot?lat=${lat}&lng=${lng}&kind=${kind}`,
        20000,
      );
      if (!res.ok) {
        this.#showEmpty();
        return;
      }
      const data = await res.json();
      if (!data.summary) {
        this.#showEmpty();
        return;
      }
      this.#showResult(data);
    } catch {
      this.#showError();
    }
  }

  #showResult(data) {
    this.statusTarget.classList.add("hidden");
    this.#stopLoading();
    this.resultKindTarget.textContent = KIND_LABELS[data.kind] || data.kind;
    this.resultNameTarget.textContent =
      data.name || data.callsign || data.mmsi || data.icao24 || "Unidentified";
    this.resultDistanceTarget.textContent = `${Math.round(data.distance_m)}m away`;
    this.resultSummaryTarget.textContent = data.summary;
    this.resultTarget.classList.remove("hidden");
  }

  #showEmpty() {
    this.statusTarget.classList.add("hidden");
    this.#stopLoading();
    this.emptyTarget.classList.remove("hidden");
  }

  #showError() {
    this.statusTarget.classList.add("hidden");
    this.#stopLoading();
    this.errorTarget.classList.remove("hidden");
  }

  #reset() {
    this.resultTarget.classList.add("hidden");
    this.emptyTarget.classList.add("hidden");
    this.errorTarget.classList.add("hidden");
  }

  #setButtonsDisabled(disabled) {
    this.triggerButtonsTargets.forEach((button) => {
      button.disabled = disabled;
    });
  }

  #stopLoading() {
    this.#setButtonsDisabled(false);
    this.triggerButtonsTargets.forEach((button) => {
      button.dataset.status = "idle";
    });
  }

  #timedFetch(url, ms) {
    const ctrl = new AbortController();
    const id = setTimeout(() => ctrl.abort(), ms);
    return fetch(url, { signal: ctrl.signal }).finally(() => clearTimeout(id));
  }
}
