// Gerenciador único de recursos (Saúde, Determinação, Assimilação). A tela só escolhe operação e quantidade;
// valores, limites, condição física e avisos de regra vêm da prévia do servidor (ResourcePreview), e a gravação
// usa o formulário e o controller que já existiam.
export const KINDS = {
  health_points: { kind: "health", spend: "Sofrer dano", recover: "Recuperar", spendVerb: (n) => `Sofrer ${n} de dano`, recoverVerb: (n) => `Recuperar ${n} ${n === 1 ? "ponto" : "pontos"}` },
  determination_points: { kind: "determination", spend: "Gastar pontos", recover: "Recuperar", spendVerb: (n) => `Gastar ${n} ${n === 1 ? "ponto" : "pontos"}`, recoverVerb: (n) => `Recuperar ${n} ${n === 1 ? "ponto" : "pontos"}` },
  assimilation_points: { kind: "assimilation", spend: "Gastar pontos", recover: "Recuperar", spendVerb: (n) => `Gastar ${n} ${n === 1 ? "ponto" : "pontos"}`, recoverVerb: (n) => `Recuperar ${n} ${n === 1 ? "ponto" : "pontos"}` },
};

export function parseAmount(text) {
  const digits = String(text ?? "").replace(/\D/g, "").slice(0, 6);
  return digits === "" ? null : Number(digits);
}

// Maior quantidade permitida para a operação: gastar até o atual; recuperar até o máximo.
export function amountLimit(direction, current, maximum) {
  if (!Number.isFinite(current) || !Number.isFinite(maximum)) return 0;
  return Math.max(direction < 0 ? current : maximum - current, 0);
}

export function clampAmount(value, limit) {
  if (limit < 1) return 1;
  const n = value === null || Number.isNaN(value) ? 1 : value;
  return Math.min(Math.max(n, 1), limit);
}

export function confirmLabel(resource, direction, amount) {
  const spec = KINDS[resource] || KINDS.health_points;
  return direction < 0 ? spec.spendVerb(amount) : spec.recoverVerb(amount);
}

// Células da reserva: cur/tgt (0–1) antes e depois. Saúde = 6 níveis; pontos = um por ponto do Nível.
export function pipCells(kind, current, target, maximum, perLevel) {
  if (kind === "health") {
    const per = Math.max(perLevel || 1, 1);
    return Array.from({ length: 6 }, (_, i) => ({
      cur: Math.min(Math.max((current - i * per) / per, 0), 1),
      tgt: Math.min(Math.max((target - i * per) / per, 0), 1),
    }));
  }
  const count = Math.max(Math.min(maximum, 10), 0);
  return Array.from({ length: count }, (_, i) => ({ cur: i < current ? 1 : 0, tgt: i < target ? 1 : 0 }));
}

export function installResourceDialog(doc, win = doc.defaultView) {
  const dialog = doc.querySelector("[data-resource-modal]");
  if (!dialog) return;
  const q = (selector) => dialog.querySelector(selector);
  const form = q("form");
  const amountInput = q("[data-rm-amount]");
  const confirm = q("[data-rm-confirm]");
  const state = { resource: "health_points", direction: -1, amount: 1, preview: null, base: null, token: 0 };
  let timer;
  let controller;

  const spec = () => KINDS[state.resource];
  const limit = () => (state.base ? amountLimit(state.direction, state.base.current, state.base.maximum) : 0);

  function renderPips(current, target) {
    const base = state.base || {};
    const cells = pipCells(spec().kind, current, target, base.maximum ?? 0, base.per_level);
    const holder = q("[data-rm-pips]");
    if (holder.children.length !== cells.length) holder.replaceChildren(...cells.map(() => doc.createElement("i")));
    // reaproveita as células: --cur/--tgt são interpoladas pelo CSS (transição curta)
    cells.forEach((cell, index) => {
      const el = holder.children[index];
      el.style.setProperty("--cur", cell.cur);
      el.style.setProperty("--tgt", cell.tgt);
      el.className = cell.tgt < cell.cur ? "is-loss" : cell.tgt > cell.cur ? "is-gain" : "";
    });
  }

  function render() {
    const s = spec();
    dialog.dataset.kind = s.kind;
    q("[data-rm-spend-label]").textContent = s.spend;
    q("[data-rm-recover-label]").textContent = s.recover;
    const base = state.base;
    q("[data-rm-current]").textContent = base ? base.current : "–";
    q("[data-rm-max]").textContent = base ? `/ ${base.maximum}` : "/ –";
    const level = q("[data-rm-level]");
    level.hidden = !base || base.level == null;
    if (base && base.level != null) level.textContent = `Nível de ${base.label}: ${base.level} · Pontos disponíveis: ${base.current}/${base.maximum}`;
    const max = limit();
    q("[data-rm-step='-1']").disabled = state.amount <= 1;
    q("[data-rm-step='1']").disabled = state.amount >= max;
    dialog.querySelectorAll("[data-rm-quick]").forEach((button) => { button.disabled = Number(button.dataset.rmQuick) > max; button.classList.toggle("is-on", Number(button.dataset.rmQuick) === state.amount); });
    amountInput.value = String(state.amount);
    const preview = state.preview;
    const fresh = Boolean(preview && preview.delta === state.direction * state.amount);
    // A prévia é informativa e o servidor revalida ao salvar: não bloqueia a confirmação enquanto a resposta não chega.
    const ok = Boolean(state.base && max >= 1 && !(fresh && !preview.valid));
    q("[data-rm-before]").textContent = base ? `${base.current}/${base.maximum}` : "–";
    q("[data-rm-after]").textContent = preview && preview.delta === state.direction * state.amount ? `${preview.target}/${preview.maximum}` : (base ? `${base.current}/${base.maximum}` : "–");
    q("[data-rm-preview]").classList.toggle("is-invalid", Boolean(preview && !preview.valid && preview.delta !== 0));
    const condition = q("[data-rm-condition]");
    const changed = preview && preview.condition_after && preview.delta === state.direction * state.amount && preview.condition_before !== preview.condition_after;
    condition.hidden = !(preview && preview.condition_after);
    if (preview && preview.condition_after) condition.textContent = changed ? `Condição: ${preview.condition_before} → ${preview.condition_after}` : `Condição: ${preview.condition_after}`;
    condition.classList.toggle("is-changed", Boolean(changed));
    const notes = q("[data-rm-notes]");
    const lines = [];
    if (base && max < 1) lines.push(state.direction < 0 ? "Não há pontos para gastar." : "Já está no máximo.");
    else if (preview && !preview.valid && preview.error && preview.delta !== 0 && preview.delta === state.direction * state.amount) lines.push(preview.error);
    if (preview && preview.delta === state.direction * state.amount) lines.push(...(preview.notes || []));
    notes.replaceChildren(...lines.map((text) => { const li = doc.createElement("li"); li.textContent = text; return li; }));
    confirm.textContent = confirmLabel(state.resource, state.direction, state.amount);
    confirm.value = String(state.direction);
    confirm.disabled = !ok;
    form.querySelector('[name="character_sheet[expected_current]"]').value = base ? String(base.current) : "";
    const target = preview && preview.delta === state.direction * state.amount ? preview.target : (base ? base.current : 0);
    if (base) renderPips(base.current, target);
  }

  async function fetchPreview(delta) {
    controller?.abort();
    controller = new AbortController();
    const token = ++state.token;
    const url = new URL(dialog.dataset.previewUrl, win.location.origin);
    url.searchParams.set("resource", state.resource);
    url.searchParams.set("delta", String(delta));
    try {
      const response = await win.fetch(url, { signal: controller.signal, headers: { Accept: "application/json" } });
      const data = await response.json();
      if (token !== state.token) return; // resposta antiga: ignora
      if (data.resource) { if (!state.base || delta === 0) state.base = data; state.preview = data; }
      else q("[data-resource-dialog-feedback]").textContent = data.error || "Não foi possível calcular a prévia.";
    } catch (error) {
      if (error.name !== "AbortError" && token === state.token) q("[data-resource-dialog-feedback]").textContent = "Sem conexão para calcular a prévia.";
    }
    if (token === state.token) render();
  }

  function schedulePreview() {
    clearTimeout(timer);
    render();
    timer = setTimeout(() => fetchPreview(state.direction * state.amount), 90);
  }

  function setAmount(value) {
    state.amount = clampAmount(value, limit());
    schedulePreview();
  }

  function open(picker) {
    state.resource = picker.dataset.resourcePicker;
    state.direction = -1; state.amount = 1; state.preview = null; state.base = null;
    dialog.querySelector('[name="character_sheet[resource]"]').value = state.resource;
    q("[data-resource-dialog-title]").textContent = picker.dataset.resourceLabel || "Recurso";
    q("[data-resource-dialog-feedback]").textContent = "";
    dialog.querySelectorAll("[data-rm-action]").forEach((radio) => { radio.checked = Number(radio.value) === -1; });
    delete dialog.dataset.saved;
    render();
    dialog.showModal();
    amountInput.focus();
    amountInput.select();
    fetchPreview(0).then(() => { state.amount = clampAmount(state.amount, limit()); schedulePreview(); });
  }

  doc.addEventListener("click", (event) => {
    const picker = event.target.closest("[data-resource-picker]");
    if (!picker || picker.disabled) return;
    if (!KINDS[picker.dataset.resourcePicker]) return;
    event.preventDefault();
    open(picker);
  });
  dialog.addEventListener("change", (event) => {
    if (!event.target.matches("[data-rm-action]")) return;
    state.direction = Number(event.target.value);
    state.amount = clampAmount(state.amount, limit());
    schedulePreview();
  });
  dialog.addEventListener("click", (event) => {
    const step = event.target.closest("[data-rm-step]");
    const quick = event.target.closest("[data-rm-quick]");
    if (step) setAmount(state.amount + Number(step.dataset.rmStep));
    else if (quick) setAmount(Number(quick.dataset.rmQuick));
  });
  amountInput.addEventListener("input", () => {
    const parsed = parseAmount(amountInput.value);
    if (parsed === null) { amountInput.value = ""; return; }
    state.amount = clampAmount(parsed, limit());
    schedulePreview();
  });
  amountInput.addEventListener("blur", () => { state.amount = clampAmount(parseAmount(amountInput.value), limit()); render(); });
  amountInput.addEventListener("keydown", (event) => {
    if (event.key === "ArrowUp") { event.preventDefault(); setAmount(state.amount + 1); }
    if (event.key === "ArrowDown") { event.preventDefault(); setAmount(state.amount - 1); }
  });
  // Confirmação realmente salva: mostra o resultado nas reservas por um instante antes de fechar.
  form.addEventListener("resource:saved", () => { dialog.dataset.saved = state.direction < 0 ? "spend" : "recover"; });
  dialog.addEventListener("close", () => { clearTimeout(timer); controller?.abort(); state.token += 1; });
}

if (typeof document !== "undefined") installResourceDialog(document);
