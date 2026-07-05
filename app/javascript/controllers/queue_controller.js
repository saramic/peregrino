import { Controller } from "@hotwired/stimulus";

import { itemKindLabel, itemLabel } from "../lib/candidate";
import { createPlaybackStore } from "../lib/playback_store";
import { loadVoices, speak } from "../lib/speech";

export default class extends Controller {
  static targets = [
    "tab",
    "overlay",
    "shelf",
    "playButton",
    "nowPlaying",
    "pendingList",
    "pendingEmpty",
    "historyList",
    "historyEmpty",
  ];

  #store;
  #voices = [];
  #playing = false;
  #currentId = null;
  #lastAmbientSummary = null;
  #onChanged;
  #onPlayRequested;

  connect() {
    this.#store = createPlaybackStore();
    this.#voices = loadVoices((voices) => {
      this.#voices = voices;
    });
    this.#onChanged = () => this.refresh();
    this.#onPlayRequested = () => this.play();
    window.addEventListener("playback-queue:changed", this.#onChanged);
    window.addEventListener("playback-queue:play", this.#onPlayRequested);
    this.refresh();
  }

  disconnect() {
    window.removeEventListener("playback-queue:changed", this.#onChanged);
    window.removeEventListener("playback-queue:play", this.#onPlayRequested);
  }

  toggleShelf() {
    if (this.shelfTarget.classList.contains("translate-x-full")) {
      window.dispatchEvent(
        new CustomEvent("shelf:open", { detail: { source: "queue" } }),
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
    if (event.detail.source !== "queue") this.closeShelf();
  }

  async refresh() {
    const [pending, history] = await Promise.all([
      this.#store.listPending(),
      this.#store.listHistory(),
    ]);
    this.#renderPending(pending);
    this.#renderHistory(history);
  }

  async play() {
    if (this.#playing) return;
    this.#playing = true;
    this.playButtonTarget.textContent = "Playing…";
    this.playButtonTarget.disabled = true;
    await this.#playNext();
  }

  async skipCurrent() {
    if (!this.#currentId) return;
    const id = this.#currentId;
    window.speechSynthesis?.cancel();
    await this.#advance(id, "skipped");
  }

  async skipPending(event) {
    const id = event.currentTarget.closest("[data-item-id]").dataset.itemId;
    await this.#store.markSkipped(id);
    await this.refresh();
  }

  async moveEarlier(event) {
    const id = event.currentTarget.closest("[data-item-id]").dataset.itemId;
    await this.#store.moveEarlier(id);
    await this.refresh();
  }

  async moveLater(event) {
    const id = event.currentTarget.closest("[data-item-id]").dataset.itemId;
    await this.#store.moveLater(id);
    await this.refresh();
  }

  async #playNext() {
    if (!this.#playing) return;

    const [next] = await this.#store.listPending();
    if (!next) {
      this.#finishPlaying();
      return;
    }

    this.#currentId = next.id;
    await this.#store.markPlaying(next.id);
    await this.refresh();

    const summary = next.summary || (await this.#narrate(next));
    if (!summary) {
      await this.#advance(next.id, "skipped");
      return;
    }
    if (!next.summary) await this.#store.setSummary(next.id, summary);
    if (next.type === "ambient") this.#lastAmbientSummary = summary;

    this.#renderNowPlaying(next);

    // This is the single owner of window.speechSynthesis — ambient
    // narration and spotted items both enqueue here rather than speaking
    // directly, so cancelling before speaking only ever guards against our
    // own previous utterance, not a competing caller.
    window.speechSynthesis?.cancel();
    speak(summary, {
      cachedVoices: this.#voices,
      onend: () => this.#advance(next.id, "played"),
      onerror: () => this.#advance(next.id, "played"),
    });
  }

  // Guards against double-advancing: cancelling speech and an explicit skip
  // can both eventually call this for the same item.
  async #advance(id, outcome) {
    if (this.#currentId !== id) return;
    this.#currentId = null;

    if (outcome === "played") await this.#store.markPlayed(id);
    else await this.#store.markSkipped(id);

    await this.refresh();
    await this.#playNext();
  }

  #finishPlaying() {
    this.#playing = false;
    this.#currentId = null;
    this.playButtonTarget.textContent = "Play queue";
    this.playButtonTarget.disabled = false;
    this.#renderNowPlaying(null);
  }

  async #narrate(item) {
    return item.type === "ambient"
      ? this.#narrateAmbient(item.candidate)
      : this.#narrateSpot(item.candidate);
  }

  async #narrateSpot(candidate) {
    try {
      const res = await fetch("/journey/spot/narrate", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')
            ?.content,
        },
        body: JSON.stringify({ candidate }),
      });
      if (!res.ok) return null;
      const data = await res.json();
      return data.summary ?? null;
    } catch {
      return null;
    }
  }

  // Topics queued via journey#queueTopicNext/queueTopicEnd carry only
  // lat/lng/place/topic — the actual story is fetched here, right before it
  // plays, using whatever ambient narration last completed as context so
  // the story continues coherently across queued topics.
  async #narrateAmbient(candidate) {
    try {
      const params = new URLSearchParams({
        lat: candidate.lat,
        lng: candidate.lng,
      });
      if (candidate.place) params.set("place", candidate.place);
      if (candidate.topic) params.set("topic", candidate.topic);
      if (this.#lastAmbientSummary)
        params.set("previous_narrative", this.#lastAmbientSummary);
      if (candidate.interests) params.set("interests", candidate.interests);

      const res = await fetch(`/journey/narrate?${params}`);
      if (!res.ok) return null;
      const data = await res.json();
      if (!data.summary) return null;

      window.dispatchEvent(
        new CustomEvent("playback-queue:ambient-narrated", {
          detail: {
            place: data.place,
            topic: candidate.topic,
            summary: data.summary,
            nextTopics: data.next_topics || [],
          },
        }),
      );
      return data.summary;
    } catch {
      return null;
    }
  }

  #renderPending(items) {
    this.pendingListTarget.innerHTML = "";
    items.forEach((item, index) => {
      this.pendingListTarget.appendChild(
        this.#buildPendingRow(item, index, items.length),
      );
    });
    this.pendingEmptyTarget.classList.toggle("hidden", items.length > 0);
  }

  #renderHistory(items) {
    this.historyListTarget.innerHTML = "";
    items.forEach((item) => {
      this.historyListTarget.appendChild(this.#buildHistoryRow(item));
    });
    this.historyEmptyTarget.classList.toggle("hidden", items.length > 0);
  }

  #renderNowPlaying(item) {
    this.nowPlayingTarget.innerHTML = "";
    if (!item) {
      this.nowPlayingTarget.classList.add("hidden");
      return;
    }

    const label = document.createElement("p");
    label.className = "text-sm font-semibold text-prose";
    label.textContent = `Now playing: ${itemLabel(item)}`;

    const skipButton = this.#actionButton(
      "Skip",
      "queue#skipCurrent",
      "queue-skip-current",
    );

    this.nowPlayingTarget.append(label, skipButton);
    this.nowPlayingTarget.classList.remove("hidden");
  }

  #buildPendingRow(item, index, total) {
    const row = document.createElement("div");
    row.dataset.itemId = item.id;
    row.dataset.testid = "queue-pending-item";
    row.className =
      "flex items-center justify-between gap-2 rounded-lg border border-muted/20 px-3 py-2 text-left";

    const info = document.createElement("div");
    const kindEl = document.createElement("p");
    kindEl.className =
      "text-xs font-semibold uppercase tracking-wide text-brand";
    kindEl.textContent = itemKindLabel(item);
    const nameEl = document.createElement("p");
    nameEl.className = "text-sm text-prose";
    nameEl.textContent = itemLabel(item);
    info.append(kindEl, nameEl);

    const actions = document.createElement("div");
    actions.className = "flex shrink-0 gap-1";
    const upButton = this.#actionButton(
      "↑",
      "queue#moveEarlier",
      "queue-move-earlier",
    );
    upButton.disabled = index === 0;
    const downButton = this.#actionButton(
      "↓",
      "queue#moveLater",
      "queue-move-later",
    );
    downButton.disabled = index === total - 1;
    const skipButton = this.#actionButton(
      "Skip",
      "queue#skipPending",
      "queue-skip-pending",
    );
    actions.append(upButton, downButton, skipButton);

    row.append(info, actions);
    return row;
  }

  #buildHistoryRow(item) {
    const row = document.createElement("div");
    row.dataset.testid = "queue-history-item";
    row.className =
      "rounded-lg border border-muted/10 px-3 py-2 text-left opacity-80";

    const kindEl = document.createElement("p");
    kindEl.className =
      "text-xs font-semibold uppercase tracking-wide text-muted";
    kindEl.textContent = itemKindLabel(item);

    const nameEl = document.createElement("p");
    nameEl.className = "text-sm text-prose";
    nameEl.textContent = itemLabel(item);

    const statusEl = document.createElement("p");
    statusEl.className = "mt-1 text-xs text-muted";
    statusEl.textContent =
      item.status === "skipped" ? "Skipped" : item.summary || "";

    row.append(kindEl, nameEl, statusEl);
    return row;
  }

  #actionButton(label, action, testid) {
    const button = document.createElement("button");
    button.type = "button";
    button.dataset.action = action;
    button.dataset.testid = testid;
    button.className =
      "rounded-md border border-muted/40 px-2 py-1 text-xs text-muted transition-colors hover:border-brand hover:text-brand disabled:cursor-not-allowed disabled:opacity-30";
    button.textContent = label;
    return button;
  }
}
