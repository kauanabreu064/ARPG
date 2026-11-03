// Delegated pointer handling also covers cards replaced by synchronization and inline updates.
export function installMutationCardMotion(doc) {
  const cardFor = (target) => target?.closest?.(".sheet-mutation-card");
  function lower(card) {
    if (!card) return;
    delete card.dataset.cardRaised;
    card.style.removeProperty("--card-tilt-x");
    card.style.removeProperty("--card-tilt-y");
  }
  doc.addEventListener("pointerover", (event) => {
    if (event.pointerType === "touch") return;
    const card = cardFor(event.target);
    if (card && !card.contains(event.relatedTarget)) card.dataset.cardRaised = "true";
  });
  doc.addEventListener("pointermove", (event) => {
    if (event.pointerType === "touch") return;
    const card = cardFor(event.target);
    if (!card) return;
    card.dataset.cardRaised = "true";
    const rect = card.getBoundingClientRect();
    const x = Math.max(-1, Math.min(1, (event.clientX - rect.left) / rect.width * 2 - 1));
    const y = Math.max(-1, Math.min(1, (event.clientY - rect.top) / rect.height * 2 - 1));
    card.style.setProperty("--card-tilt-x", (5 - y * 5).toFixed(2) + "deg");
    card.style.setProperty("--card-tilt-y", (x * 7).toFixed(2) + "deg");
  });
  doc.addEventListener("pointerout", (event) => {
    const card = cardFor(event.target);
    if (card && !card.contains(event.relatedTarget)) lower(card);
  });
  doc.addEventListener("pointercancel", (event) => lower(cardFor(event.target)));
}

if (typeof document !== "undefined") installMutationCardMotion(document);
