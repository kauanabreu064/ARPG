import { firstNumber, changeKind, pressureTier, BAR_FX_MS } from "./session_bar_logic";

const sessionBar = document.querySelector("[data-sheet-session-bar]");

if (sessionBar) {
  let pending = false;
  const last = {}; // última leitura por recurso; só serve para detectar mudança real
  const timers = {};
  const compact = window.matchMedia("(max-width: 650px)");

  function react(item, kind) {
    item.dataset.fx = kind;
    clearTimeout(timers[item.dataset.sessionResource]);
    timers[item.dataset.sessionResource] = setTimeout(() => { delete item.dataset.fx; }, BAR_FX_MS + 40);
  }

  function refresh() {
    pending = false;
    const profile = document.querySelector(".character-dashboard .sheet-profile");
    if (!profile) return;
    const toolbar = document.querySelector(".sheet-toolbar");
    if (toolbar && !compact.matches) sessionBar.style.top = `${Math.max(0, toolbar.getBoundingClientRect().bottom)}px`;
    else sessionBar.style.removeProperty("top");

    const name = profile.querySelector("h1")?.textContent?.trim();
    if (name) sessionBar.querySelector("[data-session-name]").textContent = name;

    // Os valores vêm do próprio DOM da ficha (e do marcador de estado): sem cópia paralela.
    const marker = document.querySelector("[data-ficha-state]");
    const readings = {};
    for (const resource of ["health", "determination", "assimilation", "xp"]) {
      const value = profile.querySelector(`[data-vital="${resource}"] dd`)?.textContent?.trim();
      const destination = sessionBar.querySelector(`[data-session-value="${resource}"]`);
      if (value && destination) { destination.textContent = value.replace(/\s+/g, " "); readings[resource] = firstNumber(value); }
    }
    if (marker?.dataset?.pressure !== undefined) {
      const pressure = Number(marker.dataset.pressure);
      const destination = sessionBar.querySelector('[data-session-value="pressure"]');
      if (destination) destination.textContent = String(pressure);
      const item = sessionBar.querySelector('[data-session-resource="pressure"]');
      if (item) item.dataset.tier = String(pressureTier(pressure));
      readings.pressure = pressure;
    }
    for (const [resource, value] of Object.entries(readings)) {
      const kind = changeKind(last[resource], value);
      const item = sessionBar.querySelector(`[data-session-resource="${resource}"]`);
      if (kind && item) react(item, kind);
      last[resource] = value;
    }

    const camp = document.querySelector("[data-sheet-camp-panel]");
    const history = document.querySelector("[data-sheet-history-dialog]");
    const anchor = profile.querySelector("[data-vital]") || profile;
    const visible = anchor.getBoundingClientRect().bottom < 80 &&
      (!camp || camp.hidden) && (!history || !history.open);
    sessionBar.classList.toggle("is-visible", visible);
    sessionBar.setAttribute("aria-hidden", String(!visible));
    sessionBar.inert = !visible;
  }

  function scheduleRefresh() {
    if (pending) return;
    pending = true;
    requestAnimationFrame(refresh);
  }

  // Clicar num recurso abre o controle que a ficha já tem para ele (mesmo estado, mesma validação).
  sessionBar.addEventListener("click", (event) => {
    const item = event.target.closest("[data-session-picker]");
    if (!item) return;
    const picker = document.querySelector(`.character-dashboard [data-resource-picker="${item.dataset.sessionPicker}"]`);
    if (picker && !picker.disabled) { event.preventDefault(); picker.click(); }
  });

  window.addEventListener("scroll", scheduleRefresh, { passive: true });
  window.addEventListener("resize", scheduleRefresh);
  document.addEventListener("sheet:state-updated", scheduleRefresh);
  document.addEventListener("click", scheduleRefresh);
  refresh();
  // rAF não corre em abas ocultas: garante a leitura após atualizações inline
  document.addEventListener("sheet:state-updated", () => setTimeout(refresh, 0));
}
