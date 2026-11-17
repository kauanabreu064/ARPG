// Estados de carregamento do Acampamento e do Histórico: esqueletos que seguem a estrutura real das páginas,
// erro com "tentar novamente" e feedback de mudança nas Reservas. Nada aqui cria atraso artificial.
const bar = (cls = "") => `<span class="skel ${cls}" aria-hidden="true"></span>`;

export function campSkeletonHtml() {
  const attribute = () => `<div>${bar("skel-label")}${bar("skel-value")}</div>`;
  const reserve = () => `<div class="camp-reserve">${bar("skel-label")}${bar("skel-value")}</div>`;
  const record = () => `<div class="camp-player-record">${bar("skel-avatar")}<div class="camp-inhabitant-identity">${bar("skel-title-sm")}${bar("skel-label")}</div></div>`;
  return `<div class="camp-state camp-skeleton" role="status" aria-label="Carregando o acampamento">
    <section class="camp-base-overview"><header>${bar("skel-eyebrow")}${bar("skel-title")}${bar("skel-line")}</header>
      <div class="camp-base-attributes">${Array.from({ length: 7 }, attribute).join("")}</div></section>
    <section class="camp-reserves"><header class="camp-section-heading">${bar("skel-eyebrow")}${bar("skel-title-sm")}</header>
      <div class="camp-reserve-grid">${Array.from({ length: 12 }, reserve).join("")}</div></section>
    <div class="camp-community">
      <section class="camp-shared-notes">${bar("skel-eyebrow")}${bar("skel-title-sm")}${bar("skel-line")}${bar("skel-line")}${bar("skel-line skel-short")}</section>
      <section class="camp-inhabitants">${bar("skel-eyebrow")}${bar("skel-title-sm")}${Array.from({ length: 3 }, record).join("")}</section>
    </div></div>`;
}

export function historySkeletonHtml() {
  const entry = () => `<li class="history-entry">${bar("skel-time")}<div class="history-entry-body">${bar("skel-label")}${bar("skel-line")}${bar("skel-line skel-short")}</div></li>`;
  const day = (count) => `<section class="history-day">${bar("skel-title-sm")}<ol class="history-timeline">${Array.from({ length: count }, entry).join("")}</ol></section>`;
  return `<div class="history-skeleton" role="status" aria-label="Carregando histórico">${day(3)}${day(2)}</div>`;
}

export function errorHtml(kind) {
  const [title, hint, attribute] = kind === "camp"
    ? ["Não foi possível carregar o acampamento.", "Confira a conexão e tente de novo.", "data-camp-retry"]
    : ["Não foi possível carregar o histórico.", "Confira a conexão e tente de novo.", "data-history-retry"];
  return `<div class="load-error" role="alert"><span class="load-error-mark" aria-hidden="true">◆</span><p><strong>${title}</strong><small>${hint}</small></p><button type="button" ${attribute}>Tentar novamente</button></div>`;
}

export function readReserves(root) {
  const map = {};
  root.querySelectorAll("[data-camp-resource]").forEach((element) => {
    const input = element.querySelector("input");
    const value = Number(input ? input.value : element.querySelector("dd")?.textContent?.trim());
    if (Number.isFinite(value)) map[element.dataset.campResource] = value;
  });
  return map;
}

// "up" | "down" por recurso que realmente mudou; recursos novos ou iguais não entram.
export function diffReserves(before, after) {
  const changes = {};
  for (const key of Object.keys(after)) {
    if (!(key in before) || before[key] === after[key]) continue;
    changes[key] = after[key] > before[key] ? "up" : "down";
  }
  return changes;
}

export function flashReserves(root, changes, ms = 700) {
  for (const [key, direction] of Object.entries(changes)) {
    const element = root.querySelector(`[data-camp-resource="${key}"]`);
    if (!element) continue;
    element.classList.remove("is-up", "is-down");
    void element.offsetWidth;
    element.classList.add(direction === "up" ? "is-up" : "is-down");
    setTimeout(() => element.classList.remove("is-up", "is-down"), ms);
  }
}
