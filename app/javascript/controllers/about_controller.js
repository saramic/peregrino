import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["tab", "overlay", "shelf"];

  toggleShelf() {
    if (this.shelfTarget.classList.contains("translate-x-full")) {
      window.dispatchEvent(
        new CustomEvent("shelf:open", { detail: { source: "about" } }),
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
    if (event.detail.source !== "about") this.closeShelf();
  }
}
