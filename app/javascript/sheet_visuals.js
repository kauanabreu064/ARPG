const cue = document.querySelector("[data-sheet-event-cue]");

if (cue) {
  const key = `arpg-sheet-visual:${location.pathname}`;
  const snapshot = () => ({ health: Number(cue.dataset.health), xp: Number(cue.dataset.xp), mutations: Number(cue.dataset.mutations), at: Date.now() });
  let previous;
  try { previous = JSON.parse(sessionStorage.getItem(key)); } catch { /* Storage can be unavailable. */ }
  const current = snapshot();
  try { sessionStorage.setItem(key, JSON.stringify(current)); } catch { /* Visual feedback is optional. */ }

  let timer;
  function show(kind, message) {
    clearTimeout(timer);
    cue.dataset.kind = kind;
    cue.textContent = message;
    cue.hidden = false;
    cue.classList.remove("sheet-event-cue-enter");
    void cue.offsetWidth;
    cue.classList.add("sheet-event-cue-enter");
    timer = setTimeout(() => { cue.hidden = true; cue.classList.remove("sheet-event-cue-enter"); }, 3400);
  }

  if (previous && current.at - previous.at < 15 * 60 * 1000) {
    if (current.mutations > previous.mutations) show("mutation", "Nova mutação na ficha");
    else if (current.health < previous.health) show("damage", `Saúde ${current.health - previous.health}`);
    else if (current.xp > previous.xp) show("xp", `+${current.xp - previous.xp} XP disponível`);
  }

  document.addEventListener("sheet:visual-event", (event) => show(event.detail.kind, event.detail.message));
  document.addEventListener("sheet:state-updated", (event) => {
    const page = event.detail.page;
    const source = page?.querySelector("[data-sheet-event-cue]");
    const balance = page?.querySelector(".sheet-balance-atmosphere");
    if (balance) document.querySelector(".sheet-balance-atmosphere")?.setAttribute("style", balance.getAttribute("style"));
    const injury = page?.querySelector(".sheet-injury-atmosphere");
    if (injury) document.querySelector(".sheet-injury-atmosphere")?.setAttribute("style", injury.getAttribute("style"));
    if (!source) return;
    const before = snapshot();
    for (const name of ["health", "xp", "mutations"]) cue.dataset[name] = source.dataset[name];
    const after = snapshot();
    try { sessionStorage.setItem(key, JSON.stringify(after)); } catch { /* Visual feedback is optional. */ }
    if (after.mutations > before.mutations) show("mutation", "Nova mutação na ficha");
    else if (after.health < before.health) show("damage", `Saúde ${after.health - before.health}`);
    else if (after.health > before.health) show("recovery", `Saúde +${after.health - before.health}`);
    else if (after.xp > before.xp) show("xp", `+${after.xp - before.xp} XP disponível`);
  });
}
