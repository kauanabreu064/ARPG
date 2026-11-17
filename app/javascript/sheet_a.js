// Ficha "Arquivo Biológico": mantém o Nível de Assimilação (--lv) sincronizado depois de atualizações
// inline e dispara uma reação curta no Cabo de Guerra quando o nível muda. Só apresentação.
export function readLevel(doc) {
  const marker = doc.querySelector("#ficha .character-dashboard [data-ficha-state], #ficha [data-ficha-state]");
  const level = Number(marker?.dataset?.level);
  return Number.isFinite(level) ? { level, health: marker.dataset.health, pressure: marker.dataset.pressure } : null;
}

export function installSheetA(doc) {
  const main = doc.getElementById("ficha");
  if (!main) return;
  let timer;

  // Só uma mudança real de Nível (nunca o carregamento inicial nem gasto de pontos) dispara a reação.
  function react(before, after) {
    if (!Number.isFinite(before) || !Number.isFinite(after) || before === after) return;
    clearTimeout(timer);
    delete main.dataset.shift;
    void main.offsetWidth;
    main.dataset.shift = after > before ? "up" : "down";
    timer = setTimeout(() => { delete main.dataset.shift; }, 1100);
  }

  doc.addEventListener("sheet:state-updated", () => {
    const state = readLevel(doc);
    if (!state) return;
    const before = Number(main.dataset.level);
    main.dataset.level = String(state.level);
    main.dataset.health = state.health;
    main.dataset.pressure = state.pressure;
    main.style.setProperty("--lv", String(state.level)); // @property interpola --lv e todas as variáveis derivadas
    react(before, state.level);
  });
}

// Preferência de movimento: segue o sistema; quem pede movimento reduzido pode liberar a animação completa da ficha.
export function installMotionToggle(doc, win, storage) {
  const root = doc.documentElement;
  const button = doc.querySelector("[data-motion-toggle]");
  const reduced = Boolean(win?.matchMedia?.("(prefers-reduced-motion: reduce)")?.matches);
  let saved = null;
  try { saved = storage?.getItem("arpg-motion"); } catch { saved = null; }
  if (saved === "full") root.dataset.motion = "full";
  if (!button || !reduced) return;
  button.hidden = false;
  const sync = () => button.setAttribute("aria-pressed", root.dataset.motion === "full" ? "true" : "false");
  sync();
  button.addEventListener("click", () => {
    const on = root.dataset.motion !== "full";
    if (on) root.dataset.motion = "full"; else delete root.dataset.motion;
    try { storage?.setItem("arpg-motion", on ? "full" : "auto"); } catch { /* só visual */ }
    sync();
  });
}

if (typeof document !== "undefined") {
  installSheetA(document);
  let persistent = null;
  try { persistent = window.localStorage; } catch { persistent = null; }
  installMotionToggle(document, window, persistent);
}
