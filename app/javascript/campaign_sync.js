// Campaign invalidations contain only a revision; each page reloads through its own permissions.
const endpoint = document.querySelector('meta[name="campaign-sync-url"]')?.content;
if (endpoint) {
  let version = document.querySelector('meta[name="campaign-sync-version"]').content;
  let checking = false;
  let pending = false;
  let lastInteraction = 0;
  const baselines = new WeakMap();
  const dirty = new Set();
  const submitting = new Set();
  const stateKey = `arpg-sync-view:${location.pathname}${location.search}`;
  const status = document.createElement("p");
  status.className = "campaign-sync-status";
  status.setAttribute("role", "status");
  status.hidden = true;
  document.body.append(status);

  function signature(form, data = new FormData(form)) {
    return JSON.stringify([...form.elements].filter((field) => field.name && !["submit", "button", "search"].includes(field.type) && (field.type !== "hidden" || field.matches("[data-card-selection-value]"))).map((field) => [field.name, data.getAll(field.name)]));
  }
  function rememberForms() { document.querySelectorAll("form").forEach((form) => { if (!baselines.has(form)) baselines.set(form, signature(form)); }); }
  rememberForms();
  new MutationObserver(rememberForms).observe(document.body, { childList: true, subtree: true });
  function message(text) { status.textContent = text; status.hidden = !text; }
  function blocked(root = document, allowedDialog = null) {
    for (const form of dirty) { if (!form.isConnected || signature(form) === baselines.get(form)) dirty.delete(form); }
    for (const form of submitting) { if (!form.isConnected) submitting.delete(form); }
    return [...dirty, ...submitting].some((form) => root.contains(form)) || [...document.querySelectorAll("dialog[open]")].some((dialog) => dialog !== allowedDialog) || Date.now() - lastInteraction < 1500 || (root.contains(document.activeElement) && document.activeElement?.matches('input:not([readonly]), textarea, select, [contenteditable="true"]'));
  }
  function recordInput(event) {
    if (event.target.type === "search" || event.target.matches("[data-master-rule-search], [data-inventory-catalog-search], [data-inventory-catalog-kind]")) return;
    const form = event.target.form || event.target.closest("form");
    if (form) dirty.add(form);
    lastInteraction = Date.now();
  }
  document.addEventListener("input", recordInput);
  document.addEventListener("change", recordInput);
  document.addEventListener("click", () => { lastInteraction = Date.now(); }, true);
  document.addEventListener("submit", (event) => { if (event.target.method.toLowerCase() !== "get") submitting.add(event.target); });
  document.addEventListener("campaign:write-finished", (event) => { submitting.delete(event.detail.form); });
  document.addEventListener("close", (event) => {
    if (!event.target.matches?.("dialog")) return;
    event.target.querySelectorAll("form").forEach((form) => {
      dirty.delete(form);
      submitting.delete(form);
      baselines.set(form, signature(form));
    });
  }, true);
  document.addEventListener("campaign:form-saved", (event) => {
    const { form, data } = event.detail;
    baselines.set(form, signature(form, data));
    if (signature(form) === baselines.get(form)) dirty.delete(form);
    submitting.delete(form);
  });

  document.addEventListener("campaign:page-refreshed", (event) => {
    if (event.detail.version) version = String(event.detail.version);
    pending = false;
    message("");
  });

  const detailsKey = (element) => element.id || element.querySelector("summary")?.textContent.trim();
  function saveView() {
    sessionStorage.setItem(stateKey, JSON.stringify({ y: scrollY, camp: Boolean(document.querySelector("[data-sheet-camp-panel]:not([hidden])")), details: [...document.querySelectorAll("details")].map((element) => [detailsKey(element), element.open]) }));
  }
  function restoreView() {
    let saved;
    try { saved = JSON.parse(sessionStorage.getItem(stateKey)); sessionStorage.removeItem(stateKey); } catch { return; }
    if (!saved) return;
    const restoreScroll = () => {
      document.querySelectorAll("details").forEach((element) => { const entry = saved.details.find(([key]) => key === detailsKey(element)); if (entry) element.open = entry[1]; });
      requestAnimationFrame(() => scrollTo(0, saved.y));
    };
    if (saved.camp && document.querySelector("[data-sheet-camp-open]")) {
      document.addEventListener("campaign:camp-loaded", restoreScroll, { once: true });
      document.querySelector("[data-sheet-camp-open]").click();
    } else { (document.fonts?.ready || Promise.resolve()).then(restoreScroll); }
  }
  // The main application registers its panel handlers after this imported module.
  setTimeout(restoreView, 0);

  async function synchronize() {
    if (checking || document.hidden) return;
    checking = true;
    try {
      const response = await fetch(endpoint, { headers: { Accept: "application/json" }, cache: "no-store", credentials: "same-origin" });
      if (response.status === 404) { location.assign("/campaigns"); return; }
      if (!response.ok || response.redirected || !response.headers.get("content-type")?.includes("application/json")) throw new Error("sync");
      const current = String((await response.json()).version);
      if (current === version) { message(""); return; }
      pending = true;
      const camp = document.querySelector("[data-sheet-camp-panel]:not([hidden]) [data-sheet-camp-content]");
      const historyDialog = document.querySelector("[data-sheet-history-dialog][open]");
      const history = historyDialog?.querySelector("[data-sheet-history-content]");
      const panel = history || camp;
      if (blocked(panel || document, historyDialog)) { message("Há atualizações na campanha. Elas aparecerão quando você terminar este ajuste."); return; }
      if (panel) {
        const url = history ? historyDialog.dataset.syncUrl : document.querySelector("[data-sheet-camp-open]").href;
        if (!url || panel.getAttribute("aria-busy") === "true") return;
        if (panel.dataset.syncRevision === current) { message(""); return; }
        const panelResponse = await fetch(url, { headers: { Accept: "text/html" }, cache: "no-store" });
        if (!panelResponse.ok || panelResponse.redirected) throw new Error("panel");
        const page = new DOMParser().parseFromString(await panelResponse.text(), "text/html");
        page.querySelectorAll(".sheet-toasts, .ds-appbar").forEach((node) => node.remove()); // o painel não recebe cabeçalho nem avisos do site
        // Recheck after fetching: never replace a form edited during the request.
        if (blocked(panel, historyDialog)) { message("Há atualizações na campanha. Elas aparecerão quando você terminar este ajuste."); return; }
        if (history && historyDialog.dataset.syncUrl !== url) return;
        const expanded = [...panel.querySelectorAll("details[open]")].map(detailsKey);
        const scroll = panel.scrollTop;
        panel.innerHTML = page.body.innerHTML;
        panel.querySelectorAll("details").forEach((element) => { if (expanded.includes(detailsKey(element))) element.open = true; });
        panel.scrollTop = scroll;
        panel.dataset.syncRevision = current;
        document.dispatchEvent(new CustomEvent("campaign:panel-refreshed", { detail: { kind: history ? "history" : "camp" } }));
        message("");
      } else {
        // Página que veio de um envio recusado: recarregar reenviaria o formulário antigo.
        if (document.querySelector('meta[name="page-from-submit"]')) { message("Há atualizações na campanha. Recarregue a página quando terminar este ajuste."); return; }
        try { saveView(); } catch { /* Storage may be unavailable; refresh still works. */ }
        location.reload();
      }
    } catch { message("Sincronização indisponível. Tentando reconectar…"); }
    finally { checking = false; }
  }
  // Keep open tabs current without making every tab query the database at once.
  const pollingInterval = 6000 + Math.floor(Math.random() * 2000);
  setInterval(synchronize, pollingInterval);
  document.addEventListener("visibilitychange", () => { if (!document.hidden) synchronize(); });
  window.addEventListener("focus", synchronize);
  document.addEventListener("focusout", () => { if (pending) setTimeout(synchronize, 1600); });
}
