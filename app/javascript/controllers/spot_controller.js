import { Controller } from "@hotwired/stimulus";

import { candidateLabel, kindLabel } from "../lib/candidate";
import { createPlaybackStore } from "../lib/playback_store";
import { collapseRow, markQueued } from "../lib/queue_row_animations";

export default class extends Controller {
  static targets = [
    "tab",
    "overlay",
    "shelf",
    "triggerButtons",
    "status",
    "resultList",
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

  async playNow(event) {
    await this.#enqueue(event, "next");
    window.dispatchEvent(new CustomEvent("playback-queue:play"));
  }

  async queueNext(event) {
    await this.#enqueue(event, "next");
  }

  async queueEnd(event) {
    await this.#enqueue(event, "end");
  }

  dismiss(event) {
    collapseRow(event.currentTarget.closest("[data-candidate]"));
  }

  async #enqueue(event, edge) {
    const row = event.currentTarget.closest("[data-candidate]");
    const candidate = JSON.parse(row.dataset.candidate);
    const store = createPlaybackStore();
    const opts = { type: "spot", kind: candidate.kind };
    await (edge === "next"
      ? store.enqueueNext(candidate, opts)
      : store.enqueueEnd(candidate, opts));
    window.dispatchEvent(new CustomEvent("playback-queue:changed"));
    markQueued(row);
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
      if (!data.candidates?.length) {
        this.#showEmpty();
        return;
      }
      this.#showResult(data.candidates);
    } catch {
      this.#showError();
    }
  }

  #showResult(candidates) {
    this.statusTarget.classList.add("hidden");
    this.#stopLoading();
    this.resultListTarget.innerHTML = "";
    candidates.forEach((candidate) => {
      this.resultListTarget.appendChild(this.#buildRow(candidate));
    });
    this.resultListTarget.classList.remove("hidden");
  }

  #buildRow(candidate) {
    const row = document.createElement("div");
    row.dataset.testid = "spot-result";
    row.dataset.candidate = JSON.stringify(candidate);
    row.className =
      "w-full rounded-lg border border-muted/20 px-4 py-3 text-left flex flex-col gap-2 transition-[opacity,transform] duration-300";

    const kindEl = document.createElement("p");
    kindEl.dataset.spotTarget = "resultKind";
    kindEl.className =
      "text-xs font-semibold uppercase tracking-wide text-brand";
    kindEl.textContent = kindLabel(candidate.kind);

    const nameEl = document.createElement("p");
    nameEl.dataset.spotTarget = "resultName";
    nameEl.className = "text-sm font-semibold text-prose";
    nameEl.textContent = candidateLabel(candidate);

    const distanceEl = document.createElement("p");
    distanceEl.dataset.spotTarget = "resultDistance";
    distanceEl.className = "text-xs text-muted";
    distanceEl.textContent = `${Math.round(candidate.distance_m)}m away`;

    const actions = document.createElement("div");
    actions.dataset.role = "actions";
    actions.className = "mt-1 flex gap-2 transition-opacity duration-200";
    actions.append(
      this.#buildActionButton(
        "Queue next",
        "spot#queueNext",
        "spot-queue-next",
      ),
      this.#buildActionButton("Queue end", "spot#queueEnd", "spot-queue-end"),
      this.#buildDismissButton(),
    );

    row.append(kindEl, nameEl, distanceEl, actions);
    return row;
  }

  #buildActionButton(label, action, testid) {
    const button = document.createElement("button");
    button.type = "button";
    button.dataset.action = action;
    button.dataset.testid = testid;
    button.className =
      "flex-1 rounded-md border border-muted/50 px-2 py-1 text-xs font-semibold text-muted transition-colors hover:border-brand hover:text-brand";
    button.textContent = label;
    return button;
  }

  #buildDismissButton() {
    const button = document.createElement("button");
    button.type = "button";
    button.dataset.action = "spot#dismiss";
    button.dataset.testid = "spot-dismiss";
    button.setAttribute("aria-label", "Not interested");
    button.className =
      "shrink-0 rounded-md border border-muted/30 px-2 py-1 text-xs text-muted transition-colors hover:border-red-400 hover:text-red-400";
    button.textContent = "✕";
    return button;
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
    this.resultListTarget.classList.add("hidden");
    this.resultListTarget.innerHTML = "";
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
