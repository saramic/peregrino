import { Controller } from "@hotwired/stimulus";

const MELBOURNE = { lat: -37.8136, lng: 144.9631 };
const OUTPUT_MODE_KEY = "peregrino:outputMode";
const INTEREST_KEY = "peregrino:travellerInterests";
const PREFERRED_VOICE_NAMES = ["Catherine", "Google English (Australia)"];
// Sampled from apaiser's "Colours of Australia" stone swatch chart — same
// palette as InterestPickerComponent::PALETTE. Cycled decoratively across
// topic chips, not tied to any particular interest.
const TOPIC_PALETTE = [
  "#B36754", // Red Earth
  "#AEAFA9", // Daintree Haze
  "#E7E8E0", // Ghost Gum
  "#4A574E", // Saltbush
  "#656668", // Brolga Grey
  "#111C28", // Mangrove
];

export default class extends Controller {
  static targets = [
    "steps",
    "locationIcon",
    "locationDetail",
    "locationRetry",
    "topicStep",
    "topicIcon",
    "topicDetail",
    "dataStep",
    "dataIcon",
    "audioStep",
    "audioIcon",
    "startControls",
    "audioControls",
    "pauseIcon",
    "playIcon",
    "pauseLabel",
    "outputToggle",
    "narrativeText",
    "nextTopicsContainer",
    "interestButtons",
    "interestShelf",
    "interestOverlay",
    "interestTab",
  ];

  #paused = false;
  #textMode = false;
  #lat = null;
  #lng = null;
  #place = null;
  #lastNarrative = null;
  #voices = [];
  #interests = new Set();

  connect() {
    this.#textMode = localStorage.getItem(OUTPUT_MODE_KEY) === "text";
    this.#syncOutputToggle();
    this.#loadVoices();
    this.#interests = new Set(
      (localStorage.getItem(INTEREST_KEY) || "")
        .split("")
        .filter(Boolean)
        .slice(0, 3),
    );
    this.#syncInterestButtons();
  }

  #loadVoices() {
    const synth = window.speechSynthesis;
    if (!synth) return;
    // Safari loads voices asynchronously — getVoices() returns [] until
    // voiceschanged fires, so cache the list once it's ready.
    this.#voices = synth.getVoices();
    synth.addEventListener?.("voiceschanged", () => {
      this.#voices = synth.getVoices();
    });
  }

  toggleOutputMode() {
    this.#textMode = !this.#textMode;
    localStorage.setItem(OUTPUT_MODE_KEY, this.#textMode ? "text" : "vocal");
    this.#syncOutputToggle();

    const pending = this.element.dataset.pendingNarrative;
    if (this.#textMode && pending) {
      window.speechSynthesis?.cancel();
      this.narrativeTextTarget.textContent = pending;
      this.narrativeTextTarget.classList.remove("hidden");
      this.#setStatus(this.audioIconTarget, "done");
    } else if (!this.#textMode) {
      this.narrativeTextTarget.classList.add("hidden");
    }
  }

  toggleInterest(event) {
    const code = event.currentTarget.dataset.interest;
    if (this.#interests.has(code)) {
      this.#interests.delete(code);
    } else if (this.#interests.size < 3) {
      this.#interests.add(code);
    } else {
      return;
    }
    const joined = Array.from(this.#interests).join("");
    if (joined) {
      localStorage.setItem(INTEREST_KEY, joined);
    } else {
      localStorage.removeItem(INTEREST_KEY);
    }
    this.#syncInterestButtons();
  }

  toggleInterestShelf() {
    if (this.interestShelfTarget.classList.contains("translate-x-full")) {
      window.dispatchEvent(
        new CustomEvent("shelf:open", { detail: { source: "interest" } }),
      );
      this.interestOverlayTarget.classList.remove("hidden");
      this.interestShelfTarget.classList.remove("translate-x-full");
      this.interestTabTarget.dataset.active = "true";
    } else {
      this.closeInterestShelf();
    }
  }

  closeInterestShelf() {
    this.interestShelfTarget.classList.add("translate-x-full");
    this.interestOverlayTarget.classList.add("hidden");
    this.interestTabTarget.dataset.active = "false";
  }

  closeOnOtherShelfOpen(event) {
    if (event.detail.source !== "interest") this.closeInterestShelf();
  }

  locateUser() {
    this.stepsTarget.classList.remove("hidden");
    this.#setStatus(this.locationIconTarget, "active");
    // Unlock iOS Speech Synthesis while we're still inside the user gesture.
    window.speechSynthesis?.cancel();
    window.speechSynthesis?.speak(new SpeechSynthesisUtterance(""));

    if ("geolocation" in navigator) {
      navigator.geolocation.getCurrentPosition(
        ({ coords }) => this.#show(coords.latitude, coords.longitude, "GPS"),
        () => this.#tryIpGeolocation(),
        { timeout: 20000 },
      );
    } else {
      this.#tryIpGeolocation();
    }
  }

  togglePause() {
    if (this.#paused) {
      window.speechSynthesis?.resume();
      this.pauseIconTarget.classList.remove("hidden");
      this.playIconTarget.classList.add("hidden");
      this.pauseLabelTarget.textContent = "Pause";
    } else {
      window.speechSynthesis?.pause();
      this.pauseIconTarget.classList.add("hidden");
      this.playIconTarget.classList.remove("hidden");
      this.pauseLabelTarget.textContent = "Resume";
    }
    this.#paused = !this.#paused;
  }

  restart() {
    window.speechSynthesis?.cancel();
    window.location.reload();
  }

  requestLocation() {
    window.speechSynthesis?.cancel();
    window.speechSynthesis?.speak(new SpeechSynthesisUtterance(""));

    this.#setStatus(this.locationIconTarget, "active");
    this.locationDetailTarget.classList.add("hidden");
    this.locationRetryTarget.classList.add("hidden");

    this.topicStepTarget.classList.add("opacity-40");
    this.topicDetailTarget.classList.add("hidden");
    this.#setStatus(this.topicIconTarget, "pending");

    this.dataStepTarget.classList.add("opacity-40");
    this.#setStatus(this.dataIconTarget, "pending");

    this.audioStepTarget.classList.add("opacity-40");
    this.#setStatus(this.audioIconTarget, "pending");

    this.#lastNarrative = null;
    this.startControlsTarget.classList.remove("hidden");
    this.audioControlsTarget.classList.add("hidden");
    this.narrativeTextTarget.classList.add("hidden");
    this.#clearTopicButtons();

    if ("geolocation" in navigator) {
      navigator.geolocation.getCurrentPosition(
        ({ coords }) => this.#show(coords.latitude, coords.longitude, "GPS"),
        () => this.#tryIpGeolocation(),
        { timeout: 20000 },
      );
    } else {
      this.#tryIpGeolocation();
    }
  }

  selectTopic(event) {
    const topic = event.currentTarget.dataset.topic;
    this.#clearTopicButtons();
    this.narrativeTextTarget.classList.add("hidden");

    this.audioStepTarget.classList.add("opacity-40");
    this.#setStatus(this.audioIconTarget, "pending");

    this.dataStepTarget.classList.remove("opacity-40");
    this.#setStatus(this.dataIconTarget, "active");

    this.startControlsTarget.classList.add("hidden");
    this.audioControlsTarget.classList.remove("hidden");

    this.#fetchNarrative(
      this.#lat,
      this.#lng,
      this.#place,
      topic,
      this.#lastNarrative,
    );
  }

  async #tryIpGeolocation() {
    try {
      const res = await this.#timedFetch("/journey/locate", 5000);
      const data = await res.json();
      if (data.lat && data.lng) {
        this.#show(data.lat, data.lng, "IP");
      } else {
        this.#fallback();
      }
    } catch {
      this.#fallback();
    }
  }

  #fallback() {
    this.#show(MELBOURNE.lat, MELBOURNE.lng, "Melbourne default");
  }

  #show(lat, lng, source) {
    this.#lat = lat;
    this.#lng = lng;

    this.#setStatus(this.locationIconTarget, "done");
    this.locationDetailTarget.textContent = `${lat.toFixed(4)}, ${lng.toFixed(4)}  ·  ${source}`;
    this.locationDetailTarget.classList.remove("hidden");
    this.locationRetryTarget.classList.remove("hidden");

    this.topicStepTarget.classList.remove("opacity-40");
    this.#setStatus(this.topicIconTarget, "active");

    this.#fetchLocality(lat, lng);
  }

  async #fetchLocality(lat, lng) {
    try {
      const res = await this.#timedFetch(
        `/journey/locality?lat=${lat}&lng=${lng}`,
        10000,
      );
      if (!res.ok) throw new Error("locality unavailable");
      const data = await res.json();
      if (!data.place) throw new Error("no place");

      this.#place = data.place;
      this.#setStatus(this.topicIconTarget, "done");
      this.topicDetailTarget.textContent = data.place;
      this.topicDetailTarget.classList.remove("hidden");

      this.dataStepTarget.classList.remove("opacity-40");
      this.#setStatus(this.dataIconTarget, "active");

      this.#fetchNarrative(lat, lng, data.place);
    } catch {
      // locality timed out or failed — skip topic, attempt narrate anyway
      this.dataStepTarget.classList.remove("opacity-40");
      this.#setStatus(this.dataIconTarget, "active");
      this.#fetchNarrative(lat, lng, null);
    }
  }

  async #fetchNarrative(
    lat,
    lng,
    place,
    topic = null,
    previousNarrative = null,
  ) {
    try {
      const params = new URLSearchParams({ lat, lng });
      if (place) params.set("place", place);
      if (topic) params.set("topic", topic);
      if (previousNarrative)
        params.set("previous_narrative", previousNarrative);
      if (this.#interests.size)
        params.set("interests", Array.from(this.#interests).join(""));
      const res = await this.#timedFetch(`/journey/narrate?${params}`, 30000);
      if (!res.ok) {
        this.#showNarrativeFallback(
          "Couldn't fetch a story for this location. Try Re-locate as you move.",
        );
        return;
      }
      const data = await res.json();

      this.#setStatus(this.dataIconTarget, "done");
      this.audioStepTarget.classList.remove("opacity-40");
      this.#setStatus(this.audioIconTarget, "active");

      if (data.summary) {
        this.#lastNarrative = data.summary;
        this.#speak(data.summary);
      } else {
        this.#showNarrativeFallback(
          `No story found near ${data.place || "your location"} — try a topic or keep moving.`,
        );
      }
      this.#renderTopicButtons(data.next_topics || []);
    } catch {
      // narrate timed out or failed — leave data step, user can restart
    }
  }

  #timedFetch(url, ms) {
    const ctrl = new AbortController();
    const id = setTimeout(() => ctrl.abort(), ms);
    return fetch(url, { signal: ctrl.signal }).finally(() => clearTimeout(id));
  }

  #speak(text) {
    this.element.dataset.pendingNarrative = text;
    this.startControlsTarget.classList.add("hidden");
    this.audioControlsTarget.classList.remove("hidden");

    if (this.#textMode) {
      this.narrativeTextTarget.textContent = text;
      this.narrativeTextTarget.classList.remove("hidden");
      this.#setStatus(this.audioIconTarget, "done");
      return;
    }

    try {
      const utterance = new SpeechSynthesisUtterance(text);
      const voice = this.#pickVoice();
      if (voice) utterance.voice = voice;
      utterance.rate = 1.0;
      utterance.pitch = 1.0;
      utterance.volume = 1.0;
      utterance.onend = () => this.#setStatus(this.audioIconTarget, "done");
      window.speechSynthesis.speak(utterance);
    } catch {
      // SpeechSynthesis unavailable in this environment
    }
  }

  #pickVoice() {
    const live = window.speechSynthesis.getVoices();
    const voices = live.length ? live : this.#voices;
    return (
      PREFERRED_VOICE_NAMES.map((name) =>
        voices.find((v) => v.name === name),
      ).find(Boolean) ??
      voices.find((v) => v.lang === "en-AU") ??
      null
    );
  }

  #showNarrativeFallback(message) {
    this.startControlsTarget.classList.add("hidden");
    this.audioControlsTarget.classList.remove("hidden");
    this.narrativeTextTarget.textContent = message;
    this.narrativeTextTarget.classList.remove("hidden");
    this.#setStatus(this.audioIconTarget, "done");
  }

  #renderTopicButtons(topics) {
    const container = this.nextTopicsContainerTarget;
    container.innerHTML = "";
    if (!topics.length) {
      container.classList.add("hidden");
      return;
    }
    topics.forEach((topic, index) => {
      const btn = document.createElement("button");
      btn.textContent = topic;
      btn.dataset.topic = topic;
      btn.dataset.action = "journey#selectTopic";
      btn.className =
        "rounded-full border px-3 py-1 text-xs text-muted transition-colors hover:border-brand hover:text-brand [border-color:var(--chip-border)] [background-color:var(--chip-bg)]";
      const color = TOPIC_PALETTE[index % TOPIC_PALETTE.length];
      btn.style.setProperty("--chip-border", `${color}66`);
      btn.style.setProperty("--chip-bg", `${color}1f`);
      container.appendChild(btn);
    });
    container.classList.remove("hidden");
  }

  #clearTopicButtons() {
    this.nextTopicsContainerTarget.innerHTML = "";
    this.nextTopicsContainerTarget.classList.add("hidden");
  }

  #syncOutputToggle() {
    if (this.hasOutputToggleTarget) {
      this.outputToggleTarget.dataset.mode = this.#textMode ? "text" : "vocal";
    }
  }

  #syncInterestButtons() {
    if (!this.hasInterestButtonsTarget) return;
    const atCap = this.#interests.size >= 3;
    this.interestButtonsTarget
      .querySelectorAll("[data-interest]")
      .forEach((btn) => {
        const selected = this.#interests.has(btn.dataset.interest);
        btn.dataset.selected = String(selected);
        btn.dataset.disabled = String(atCap && !selected);
      });
  }

  #setStatus(el, status) {
    el.dataset.status = status;
  }
}
