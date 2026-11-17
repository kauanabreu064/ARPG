// Detalhe de uma Aptidão na ficha "Arquivo Biológico": gaveta lateral no desktop, folha inferior no celular.
// Usa os mesmos dados da ficha (data-sheet-aptitude-reference); só muda a apresentação.
const KINDS = {
  instinct: { label: "Instinto", die: "d6", shape: "square", max: 5 },
  knowledge: { label: "Conhecimento", die: "d10", shape: "diamond", max: 5 },
  practice: { label: "Prática", die: "d10", shape: "diamond", max: 5 },
};

function el(doc, tag, className, text) {
  const node = doc.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined) node.textContent = text;
  return node;
}

function marks(doc, count, filled, shape) {
  const wrap = el(doc, "span", `apt-marks apt-marks--${shape}`);
  wrap.setAttribute("aria-hidden", "true");
  for (let i = 0; i < count; i++) wrap.append(el(doc, "i", i < filled ? "on" : ""));
  return wrap;
}

export function kindFor(trigger) {
  const color = trigger?.closest?.("[data-aptitude-color]")?.dataset?.aptitudeColor;
  return KINDS[color] ? color : "instinct";
}

export function buildAptitudePanel(doc, reference, kindKey) {
  const kind = KINDS[kindKey] || KINDS.instinct;
  const dialog = el(doc, "dialog", "instinct-dialog sheet-aptitude-dialog apt-panel");
  dialog.dataset.kind = kindKey;
  dialog.setAttribute("aria-label", reference.name);

  const header = el(doc, "header", "apt-head");
  const kicker = el(doc, "p", "apt-kicker");
  kicker.append(el(doc, "i", `apt-glyph apt-glyph--${kind.shape}`), `${kind.label} · ${kind.die}`);
  const close = el(doc, "button", "reference-close apt-close", "×");
  close.type = "button";
  close.setAttribute("aria-label", "Fechar descrição");
  const title = el(doc, "h3", "apt-title", reference.name);
  const now = el(doc, "div", "apt-now");
  now.append(el(doc, "span", "apt-now-label", "Seu nível"), el(doc, "strong", "apt-now-value", String(reference.current ?? 0)), el(doc, "span", "apt-now-of", `de ${kind.max}`), marks(doc, kind.max, reference.current ?? 0, kind.shape));
  header.append(kicker, close, title, now);

  const body = el(doc, "div", "apt-body");
  const about = el(doc, "section", "apt-section");
  about.append(el(doc, "h4", "apt-h", "O que é"), el(doc, "p", "apt-text", reference.description));
  body.append(about);

  const scaleSection = el(doc, "section", "apt-section");
  scaleSection.append(el(doc, "h4", "apt-h", "Escala de níveis"));
  const scale = el(doc, "ol", "apt-scale");
  (reference.levels || []).forEach((label, index) => {
    const level = reference.instinct ? index + 1 : index;
    const row = el(doc, "li", level === reference.current ? "apt-level is-current" : "apt-level");
    const num = el(doc, "span", "apt-level-num", String(level));
    const text = el(doc, "div", "apt-level-text");
    text.append(el(doc, "strong", "apt-level-name", label));
    if (reference.explanations?.[index]) text.append(el(doc, "p", "apt-level-explain", reference.explanations[index]));
    row.append(num, text, level === reference.current ? el(doc, "em", "apt-level-tag", "Você") : doc.createTextNode(""));
    scale.append(row);
  });
  scaleSection.append(scale);
  body.append(scaleSection);

  if (kindKey !== "instinct") {
    const current = Number(reference.current ?? 0);
    const evolve = el(doc, "section", "apt-section apt-evolve");
    evolve.append(el(doc, "h4", "apt-h", "Evolução"));
    evolve.append(el(doc, "p", "apt-text", current >= kind.max ? "Nível máximo alcançado." : `Avançar para o nível ${current + 1} custa ${2 * (current + 1)} XP na loja da ficha (duas vezes o novo nível).`));
    body.append(evolve);
  }

  const foot = el(doc, "footer", "apt-foot", `Assimilação RPG · página ${reference.page}`);
  dialog.append(header, body, foot);
  return { dialog, close };
}

export function installAptitudePanel(doc) {
  doc.addEventListener("click", (event) => {
    if (!doc.body.classList.contains("sheet-a")) return;
    const trigger = event.target.closest("[data-sheet-aptitude-reference]");
    if (!trigger) return;
    event.preventDefault();
    const reference = JSON.parse(trigger.dataset.sheetAptitudeReference);
    const { dialog, close } = buildAptitudePanel(doc, reference, kindFor(trigger));
    (trigger.closest("dialog") || doc.body).append(dialog);
    let closing = false;
    const finish = () => { if (dialog.open) dialog.close(); };
    const requestClose = () => {
      if (closing) return;
      closing = true;
      dialog.dataset.closing = "true";
      const reduced = doc.defaultView?.matchMedia?.("(prefers-reduced-motion: reduce)")?.matches && doc.documentElement.dataset.motion !== "full";
      if (reduced) finish(); else setTimeout(finish, 220);
    };
    close.addEventListener("click", requestClose);
    dialog.addEventListener("click", (e) => { if (e.target === dialog) requestClose(); });
    dialog.addEventListener("cancel", (e) => { e.preventDefault(); requestClose(); });
    dialog.addEventListener("close", () => { dialog.remove(); trigger.focus?.(); });
    dialog.showModal();
  });
}

if (typeof document !== "undefined") installAptitudePanel(document);
