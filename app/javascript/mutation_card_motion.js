// Delegated pointer handling also covers cards replaced by synchronization and inline updates.
export function installMutationCardMotion(doc) {
  const cardFor = (target) => target?.closest?.(".sheet-mutation-card");
  const page = doc.body;
  let activeCard;
  function illuminate(card) {
    if (!page || !card?.dataset?.mutationPalette) return;
    activeCard = card;
    page.style.setProperty("--active-mutation-rgb", card.dataset.mutationPalette);
    page.dataset.mutationAtmosphere = "true";
  }
  function clearIllumination(card) {
    if (activeCard !== card || !page) return;
    activeCard = undefined;
    delete page.dataset.mutationAtmosphere;
  }
  function lower(card) {
    if (!card) return;
    delete card.dataset.cardRaised;
    for (const name of ["--card-tilt-x", "--card-tilt-y", "--glare-x", "--glare-y", "--shadow-x", "--shadow-y"]) card.style.removeProperty(name);
    clearIllumination(card);
  }
  doc.addEventListener("pointerover", (event) => {
    if (event.pointerType === "touch") return;
    const card = cardFor(event.target);
    if (card && !card.contains(event.relatedTarget)) {
      card.dataset.cardRaised = "true";
      illuminate(card);
    }
  });
  doc.addEventListener("pointermove", (event) => {
    if (event.pointerType === "touch") return;
    const card = cardFor(event.target);
    if (!card) return;
    card.dataset.cardRaised = "true";
    illuminate(card);
    const rect = card.getBoundingClientRect();
    const x = Math.max(-1, Math.min(1, (event.clientX - rect.left) / rect.width * 2 - 1));
    const y = Math.max(-1, Math.min(1, (event.clientY - rect.top) / rect.height * 2 - 1));
    card.style.setProperty("--card-tilt-x", (5 - y * 5).toFixed(2) + "deg");
    card.style.setProperty("--card-tilt-y", (x * 7).toFixed(2) + "deg");
    // A luz vem do ponteiro e a sombra cai do lado oposto, como numa carta de papel sobre a mesa.
    card.style.setProperty("--glare-x", ((x + 1) * 50).toFixed(1) + "%");
    card.style.setProperty("--glare-y", ((y + 1) * 50).toFixed(1) + "%");
    card.style.setProperty("--shadow-x", (-x * 16).toFixed(1) + "px");
    card.style.setProperty("--shadow-y", (-y * 8).toFixed(1) + "px");
  });
  doc.addEventListener("pointerout", (event) => {
    const card = cardFor(event.target);
    if (card && !card.contains(event.relatedTarget)) lower(card);
  });
  doc.addEventListener("pointercancel", (event) => lower(cardFor(event.target)));
  doc.addEventListener("focusin", (event) => illuminate(cardFor(event.target)));
  doc.addEventListener("focusout", (event) => {
    const card = cardFor(event.target);
    if (card && !card.contains(event.relatedTarget)) clearIllumination(card);
  });
}

if (typeof document !== "undefined") installMutationCardMotion(document);
