import { Controller } from "@hotwired/stimulus";

const MELBOURNE = { lat: -37.8136, lng: 144.9631 };
const OUTPUT_MODE_KEY = "peregrino:outputMode";
const INTEREST_KEY = "peregrino:travellerInterests";
const SNIPPET_KEY = "peregrino:snippetMode";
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

// The Overview page's content — drives the location→locality→narrate fetch
// chain and reports progress to the shared header (falcon target) via
// window events, since the header is owned by journey_controller and
// persists across pages that this controller isn't mounted on.
export default class extends Controller {
  static targets = [
    "locationIcon",
    "locationDetail",
    "locationRetry",
    "topicDetail",
    "narrativeText",
    "nextTopicsContainer",
    "whatsThatInput",
  ];

  #textMode = false;
  #lat = null;
  #lng = null;
  #place = null;
  #lastNarrative = null;
  #voices = [];
  #interests = new Set();
  #snippets = false;

  connect() {
    this.#textMode = localStorage.getItem(OUTPUT_MODE_KEY) === "text";
    this.#loadVoices();
    this.#interests = new Set(this.#loadValidInterests());
    this.#snippets = localStorage.getItem(SNIPPET_KEY) === "true";

    this.requestLocation();
  }

  onOutputModeChange(event) {
    this.#textMode = event.detail.textMode;
    if (this.#textMode && this.#lastNarrative) {
      window.speechSynthesis?.cancel();
      this.narrativeTextTarget.textContent = this.#lastNarrative;
      this.narrativeTextTarget.classList.remove("hidden");
    } else if (!this.#textMode) {
      this.narrativeTextTarget.classList.add("hidden");
    }
  }

  #loadVoices() {
    const synth = window.speechSynthesis;
    if (!synth || typeof synth.getVoices !== "function") return;
    // Safari loads voices asynchronously — getVoices() returns [] until
    // voiceschanged fires, so cache the list once it's ready.
    this.#voices = synth.getVoices();
    synth.addEventListener?.("voiceschanged", () => {
      this.#voices = synth.getVoices();
    });
  }

  requestLocation() {
    window.speechSynthesis?.cancel();
    window.speechSynthesis?.speak(new SpeechSynthesisUtterance(""));

    this.#setStatus(this.locationIconTarget, "active");
    this.locationDetailTarget.classList.add("hidden");
    this.locationRetryTarget.classList.add("hidden");
    this.topicDetailTarget.classList.add("hidden");

    window.dispatchEvent(new CustomEvent("falcon:fly"));

    this.#lastNarrative = null;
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
    this.#askAbout(event.currentTarget.dataset.topic);
  }

  // "What's that?" — a free-text version of selectTopic, for anything
  // heard in passing that isn't one of the pre-generated next-topic chips.
  submitWhatsThat(event) {
    event.preventDefault();
    const topic = this.whatsThatInputTarget.value.trim();
    if (!topic || !this.#lat) return;

    this.#askAbout(topic);
    this.whatsThatInputTarget.value = "";
  }

  #askAbout(topic) {
    this.#clearTopicButtons();
    this.narrativeTextTarget.classList.add("hidden");

    // Show what they're about to hear right away, before the new
    // narrative even arrives.
    this.topicDetailTarget.textContent = topic;
    this.topicDetailTarget.classList.remove("hidden");

    window.dispatchEvent(new CustomEvent("falcon:fly"));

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

    // Icon stays "active" — the combined Location/Topic step isn't done
    // until the locality lookup below finishes too.
    this.locationDetailTarget.textContent = `${lat.toFixed(4)}, ${lng.toFixed(4)}  ·  ${source}`;
    this.locationDetailTarget.classList.remove("hidden");
    this.locationRetryTarget.classList.remove("hidden");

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
      this.#setStatus(this.locationIconTarget, "done");
      const interestLabels = this.#interestLabels();
      this.topicDetailTarget.textContent = interestLabels
        ? `${data.place}  ·  ${interestLabels}`
        : data.place;
      this.topicDetailTarget.classList.remove("hidden");

      this.#fetchNarrative(lat, lng, data.place);
    } catch {
      // locality timed out or failed — skip topic, attempt narrate anyway
      this.#setStatus(this.locationIconTarget, "done");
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
      if (this.#snippets) params.set("snippet", "true");
      const res = await this.#timedFetch(`/journey/narrate?${params}`, 30000);
      if (!res.ok) {
        this.#showNarrativeFallback(
          "Couldn't fetch a story for this location. Try Re-locate as you move.",
        );
        return;
      }
      const data = await res.json();

      window.dispatchEvent(new CustomEvent("falcon:land"));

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
      // narrate timed out or failed — surface it rather than landing the
      // falcon with no explanation and no next-topic chips.
      this.#showNarrativeFallback(
        "Couldn't fetch a story for this location. Try Re-locate as you move.",
      );
    }
  }

  #timedFetch(url, ms) {
    const ctrl = new AbortController();
    const id = setTimeout(() => ctrl.abort(), ms);
    return fetch(url, { signal: ctrl.signal }).finally(() => clearTimeout(id));
  }

  #speak(text) {
    if (this.#textMode) {
      this.narrativeTextTarget.textContent = text;
      this.narrativeTextTarget.classList.remove("hidden");
      return;
    }

    try {
      const utterance = new SpeechSynthesisUtterance(text);
      const voice = this.#pickVoice();
      if (voice) utterance.voice = voice;
      utterance.rate = 1.0;
      utterance.pitch = 1.0;
      utterance.volume = 1.0;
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
    this.narrativeTextTarget.textContent = message;
    this.narrativeTextTarget.classList.remove("hidden");
    window.dispatchEvent(new CustomEvent("falcon:land"));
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
      btn.dataset.action = "overview#selectTopic";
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

  // A wheel redesign can rename or remove an interest code (as happened
  // splitting "Nature & Engineering" into two) — without this, a returning
  // visitor's old code has no wedge left to render or deselect it from, so
  // it sits invisibly in storage forever, eating one of their 3 slots.
  #loadValidInterests() {
    const known = new Set(
      Array.from(document.querySelectorAll("[data-interest]")).map(
        (el) => el.dataset.interest,
      ),
    );
    const stored = (localStorage.getItem(INTEREST_KEY) || "")
      .split("")
      .filter(Boolean);
    const valid = stored.filter((code) => known.has(code)).slice(0, 3);

    if (valid.length !== stored.length) {
      if (valid.length) {
        localStorage.setItem(INTEREST_KEY, valid.join(""));
      } else {
        localStorage.removeItem(INTEREST_KEY);
      }
    }
    return valid;
  }

  // Reads each selected interest's full label straight off the wheel's own
  // aria-label, so the display text has a single source of truth rather
  // than a second copy of the label strings living here.
  #interestLabels() {
    return Array.from(this.#interests)
      .map((code) =>
        document
          .querySelector(`[data-interest="${code}"]`)
          ?.getAttribute("aria-label"),
      )
      .filter(Boolean)
      .join(", ");
  }

  #setStatus(el, status) {
    el.dataset.status = status;
  }
}
