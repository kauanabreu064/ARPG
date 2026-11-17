// Visualização ampliada das cartas de mutação (ficha "Arquivo Biológico"). Reaproveita o próprio HTML da carta,
// então ilustração, custos, efeitos, requisitos e referência ao livro são exatamente os da ficha.
export function cardTitle(card) {
  return card?.querySelector?.(".mc-name")?.textContent?.trim() || card?.getAttribute?.("aria-label") || "Carta";
}

export function openCardViewer(doc, card) {
  const dialog = doc.createElement("dialog");
  dialog.className = "card-viewer";
  dialog.setAttribute("aria-label", cardTitle(card));
  const clone = card.cloneNode(true);
  clone.removeAttribute("tabindex");
  clone.removeAttribute("data-card-raised");
  clone.querySelectorAll(".mutation-wild-aura").forEach((n) => n.remove());
  clone.classList.add("is-enlarged");
  clone.querySelectorAll("img").forEach((img) => { img.loading = "eager"; });
  dialog.append(clone);

  let closing = false;
  const finish = () => { if (dialog.open) dialog.close(); };
  const requestClose = () => {
    if (closing) return;
    closing = true;
    dialog.dataset.closing = "true";
    const reduced = doc.defaultView?.matchMedia?.("(prefers-reduced-motion: reduce)")?.matches && doc.documentElement.dataset.motion !== "full";
    if (reduced) finish(); else setTimeout(finish, 200);
  };
  clone.addEventListener("click", requestClose); // tocar na carta ampliada ou fora dela fecha
  dialog.addEventListener("click", (e) => { if (e.target === dialog) requestClose(); });
  dialog.addEventListener("cancel", (e) => { e.preventDefault(); requestClose(); });
  dialog.addEventListener("close", () => { dialog.remove(); card.focus?.({ preventScroll: true }); });
  doc.body.append(dialog);
  dialog.showModal();
  dialog.tabIndex = -1;
  dialog.focus();
  return dialog;
}

export function installCardViewer(doc) {
  const open = (event) => {
    if (!doc.body.classList.contains("sheet-a")) return;
    const card = event.target.closest?.(".sheet-mutation-card.mc-card");
    if (!card || card.classList.contains("is-enlarged") || event.target.closest("a, button")) return;
    openCardViewer(doc, card);
  };
  doc.addEventListener("click", open);
  doc.addEventListener("keydown", (event) => {
    if ((event.key === "Enter" || event.key === " ") && event.target.matches?.(".sheet-mutation-card.mc-card")) { event.preventDefault(); open(event); }
  });
}

if (typeof document !== "undefined") installCardViewer(document);
