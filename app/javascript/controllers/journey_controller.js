import { Controller } from "@hotwired/stimulus";
import { Turbo } from "@hotwired/turbo-rails";

const OUTPUT_MODE_KEY = "peregrino:outputMode";
const INTEREST_KEY = "peregrino:travellerInterests";
const SNIPPET_KEY = "peregrino:snippetMode";

// The shared header — present on every page (landing + all three journey
// tabs). Owns the falcon, output-mode toggle, interest shelf, and the
// Start/Pause/Restart controls, since those all live in the header's own
// markup regardless of which tab is active. The fetch chain that actually
// drives the falcon and narrative lives in overview_controller.js; this
// controller just relays across via window events (falcon:fly/falcon:land,
// outputmode:change) the same way shelf mutual-exclusion already works.
export default class extends Controller {
  static targets = [
    "falcon",
    "pauseIcon",
    "playIcon",
    "pauseLabel",
    "outputToggle",
    "interestButtons",
    "interestShelf",
    "interestOverlay",
    "interestTab",
    "snippetToggle",
  ];

  #paused = false;
  #textMode = false;
  #interests = new Set();
  #snippets = false;

  connect() {
    this.#textMode = localStorage.getItem(OUTPUT_MODE_KEY) === "text";
    this.#syncOutputToggle();
    this.#interests = new Set(this.#loadValidInterests());
    this.#syncInterestButtons();
    this.#snippets = localStorage.getItem(SNIPPET_KEY) === "true";
    this.#syncSnippetToggle();
  }

  // Unlock iOS Speech Synthesis while we're still inside the user gesture,
  // then hand off to the Overview page — its own connect() kicks off the
  // location→locality→narrate chain.
  beginJourney() {
    window.speechSynthesis?.cancel();
    window.speechSynthesis?.speak(new SpeechSynthesisUtterance(""));
    Turbo.visit("/journey/overview");
  }

  toggleOutputMode() {
    this.#textMode = !this.#textMode;
    localStorage.setItem(OUTPUT_MODE_KEY, this.#textMode ? "text" : "vocal");
    this.#syncOutputToggle();
    window.dispatchEvent(
      new CustomEvent("outputmode:change", {
        detail: { textMode: this.#textMode },
      }),
    );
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

  toggleSnippetMode() {
    this.#snippets = !this.#snippets;
    localStorage.setItem(SNIPPET_KEY, String(this.#snippets));
    this.#syncSnippetToggle();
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

  onFalconFly() {
    this.#setStatus(this.falconTarget, "flying");
  }

  onFalconLand() {
    this.#setStatus(this.falconTarget, "landed");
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
    Turbo.visit("/");
  }

  #syncOutputToggle() {
    if (this.hasOutputToggleTarget) {
      this.outputToggleTarget.dataset.mode = this.#textMode ? "text" : "vocal";
    }
  }

  // A wheel redesign can rename or remove an interest code (as happened
  // splitting "Nature & Engineering" into two) — without this, a returning
  // visitor's old code has no wedge left to render or deselect it from, so
  // it sits invisibly in storage forever, eating one of their 3 slots.
  #loadValidInterests() {
    const known = this.hasInterestButtonsTarget
      ? new Set(
          Array.from(
            this.interestButtonsTarget.querySelectorAll("[data-interest]"),
          ).map((btn) => btn.dataset.interest),
        )
      : new Set();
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

  #syncSnippetToggle() {
    if (!this.hasSnippetToggleTarget) return;
    this.snippetToggleTarget.dataset.checked = String(this.#snippets);
    this.snippetToggleTarget.setAttribute(
      "aria-checked",
      String(this.#snippets),
    );
  }

  #setStatus(el, status) {
    el.dataset.status = status;
  }
}
