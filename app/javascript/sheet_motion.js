// Camada de microinterações da ficha "Arquivo Biológico". Só apresentação: compara dois retratos do estado
// (lidos de [data-ficha-state]) e liga classes/atributos temporários nos elementos que mudaram de verdade.
// Nada dispara no primeiro carregamento nem quando os dados são atualizados sem mudança real.
const num = (v) => (v === undefined || v === "" || Number.isNaN(Number(v)) ? null : Number(v));
const list = (v) => (v ? String(v).split(",") : []);

export function parseState(ds = {}) {
  return {
    level: num(ds.level),
    detLevel: num(ds.detLevel),
    assimLevel: num(ds.assimLevel),
    pressure: num(ds.pressure),
    health: num(ds.health),
    hp: num(ds.hp),
    hpMarks: list(ds.hpMarks).map(Number),
    xp: num(ds.xp),
    aptitudes: list(ds.aptitudes).map(Number),
    mutations: list(ds.mutations),
    inventory: Object.fromEntries((ds.inventory ? String(ds.inventory).split("|") : []).map((row) => [row.split(":")[0], row])),
  };
}

const dir = (a, b) => (a === null || b === null || a === b ? null : b > a ? "up" : "down");

export function pressureTier(value) {
  const v = Number(value) || 0;
  return v >= 10 ? 4 : v >= 7 ? 3 : v >= 4 ? 2 : 1;
}

// Diferenças reais entre dois retratos. Gastar pontos (hp, XP) não conta como mudança de Nível.
export function diffState(prev, next) {
  if (!prev || !next) return {};
  const out = {};
  const det = dir(prev.detLevel, next.detLevel);
  const assim = dir(prev.assimLevel, next.assimLevel);
  if (det || assim) out.tug = { det, assim, level: dir(prev.level, next.level) };
  const pressure = dir(prev.pressure, next.pressure);
  if (pressure) out.pressure = pressure;
  const hp = dir(prev.hp, next.hp);
  const health = dir(prev.health, next.health);
  if (hp || health) out.health = { dir: hp || (health === "up" ? "down" : "up"), marks: next.hpMarks.map((m, i) => m !== prev.hpMarks[i]) };
  const apts = next.aptitudes.map((v, i) => (prev.aptitudes[i] !== undefined && v > prev.aptitudes[i] ? i : -1)).filter((i) => i >= 0);
  if (apts.length) out.aptitudes = apts;
  if (dir(prev.xp, next.xp)) out.xp = dir(prev.xp, next.xp);
  const added = next.mutations.filter((k) => !prev.mutations.includes(k));
  if (added.length) out.mutations = added;
  const inv = { added: [], removed: [], changed: [] };
  for (const id of Object.keys(next.inventory)) {
    if (!(id in prev.inventory)) inv.added.push(id);
    else if (prev.inventory[id] !== next.inventory[id]) inv.changed.push(id);
  }
  for (const id of Object.keys(prev.inventory)) if (!(id in next.inventory)) inv.removed.push(id);
  if (inv.added.length || inv.removed.length || inv.changed.length) out.inventory = inv;
  return out;
}

function flash(node, name, ms) {
  if (!node) return;
  node.classList.remove(name);
  void node.offsetWidth; // reinicia a animação se repetir
  node.classList.add(name);
  setTimeout(() => node.classList.remove(name), ms);
}

function setFx(main, name, value, ms) {
  main.dataset[name] = value;
  clearTimeout(main[`_t${name}`]);
  main[`_t${name}`] = setTimeout(() => { delete main.dataset[name]; }, ms);
}

export function applyEffects(doc, main, diff) {
  if (diff.tug) setFx(main, "fxTug", diff.tug.assim ? (diff.tug.assim === "up" ? "assim-up" : "assim-down") : `det-${diff.tug.det}`, 900);
  if (diff.pressure) setFx(main, "fxPressure", diff.pressure, 1100);
  if (diff.health) {
    setFx(main, "fxHealth", diff.health.dir === "down" ? "hit" : "heal", 600);
    const rows = doc.querySelectorAll(".sheet-health-marks");
    diff.health.marks.forEach((changed, i) => changed && flash(rows[i], "fx-mark", 700));
  }
  if (diff.aptitudes) {
    const cells = doc.querySelectorAll(".sheet-aptitudes dd");
    diff.aptitudes.forEach((i) => flash(cells[i], "fx-evolve", 900));
  }
  if (diff.xp) flash(doc.querySelector('[data-vital="xp"] dd'), "fx-xp", 700);
  if (diff.mutations) {
    diff.mutations.forEach((key, i) => {
      const card = doc.querySelector(`.sheet-mutation-card[data-mutation-key="${CSS.escape(key)}"]`);
      if (!card) return;
      card.style.setProperty("--reveal-delay", `${i * 280}ms`);
      flash(card, "is-revealing", 1500 + i * 280);
    });
  }
  if (diff.inventory) {
    const find = (id) => doc.querySelector(`[data-inventory-item="${CSS.escape(id)}"]`);
    diff.inventory.added.forEach((id) => flash(find(id), "fx-in", 450));
    diff.inventory.changed.forEach((id) => flash(find(id), "fx-edit", 600));
  }
}

// Itens removidos já saíram do HTML novo: recoloca uma cópia que recolhe e some.
function ghostRemoved(doc, ids, ghosts) {
  for (const id of ids) {
    const clone = ghosts.get(id);
    const list = doc.querySelector("#inventory-state [data-inventory-list], #inventory-state .sheet-inventory-list") || doc.querySelector("[data-inventory-item]")?.parentElement;
    if (!clone || !list) continue;
    const ghost = clone.cloneNode(true);
    ghost.classList.add("fx-out");
    ghost.setAttribute("aria-hidden", "true");
    ghost.inert = true;
    list.prepend(ghost);
    setTimeout(() => ghost.remove(), 320);
  }
}

export function installSheetMotion(doc, storage) {
  const main = doc.getElementById("ficha");
  const read = () => {
    const marker = doc.querySelector("#ficha [data-ficha-state]");
    return marker ? parseState(marker.dataset) : null;
  };
  const key = `arpg-ficha-snap:${doc.location?.pathname || ""}`;
  if (!main) return;
  const ghosts = new Map();
  const remember = () => {
    ghosts.clear();
    doc.querySelectorAll("[data-inventory-item]").forEach((n) => ghosts.set(n.dataset.inventoryItem, n.cloneNode(true)));
  };
  let last = read();
  remember();

  // Mutações adquiridas entre visitas (a escolha da carta acontece no descanso, em outra página).
  let stored = null;
  try { stored = JSON.parse(storage?.getItem(key) || "null"); } catch { stored = null; }
  if (last && stored && Array.isArray(stored.mutations)) {
    const added = last.mutations.filter((k) => !stored.mutations.includes(k));
    if (added.length) setTimeout(() => applyEffects(doc, main, { mutations: added }), 0);
  }
  const save = (state) => { try { if (state) storage?.setItem(key, JSON.stringify({ mutations: state.mutations })); } catch { /* só visual */ } };
  save(last);

  doc.addEventListener("sheet:state-updated", () => {
    const next = read();
    if (!next) return;
    const diff = diffState(last, next);
    if (diff.pressure !== undefined || next.pressure !== null) main.dataset.pressureTier = String(pressureTier(next.pressure));
    if (Object.keys(diff).length) {
      setTimeout(() => {
        applyEffects(doc, main, diff);
        if (diff.inventory?.removed.length) ghostRemoved(doc, diff.inventory.removed, ghosts);
        remember();
      }, 0);
    } else remember();
    last = next;
    save(next);
  });
  if (last) main.dataset.pressureTier = String(pressureTier(last.pressure));
}

if (typeof document !== "undefined") {
  let storage = null;
  try { storage = window.sessionStorage; } catch { storage = null; }
  installSheetMotion(document, storage);
}
