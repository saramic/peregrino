// Shared row-level feedback for "this was added to the queue" / "this was
// dismissed" — used by both the spot shelf and the next-topics list. Each
// row is expected to have a `[data-role="actions"]` child holding the
// action buttons to fade out.

export function markQueued(row) {
  row.dataset.queued = "true";
  const actions = row.querySelector("[data-role='actions']");
  if (!actions) return;

  actions.classList.add("opacity-0", "pointer-events-none");
  actions.addEventListener(
    "transitionend",
    () => {
      const badge = document.createElement("span");
      badge.dataset.testid = "queued-badge";
      badge.className = "text-xs font-semibold text-brand";
      badge.textContent = "✓ Queued";
      actions.replaceWith(badge);
    },
    { once: true },
  );
}

export function collapseRow(row) {
  row.classList.add("opacity-0", "-translate-x-2");
  row.addEventListener("transitionend", () => row.remove(), { once: true });
}
