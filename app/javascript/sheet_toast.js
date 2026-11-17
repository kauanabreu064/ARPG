// Avisos da ficha ("Retrato atualizado.", erros de validação): entram suavemente, saem sozinhos e podem ser fechados.
// Também aceita avisos novos via document.dispatchEvent(new CustomEvent("sheet:toast", { detail: { message, kind } })).
export function toastDuration(kind, message = "") {
  const base = kind === "alert" ? 8000 : 5000;
  return base + Math.min(String(message).length, 160) * 20;
}

function reducedMotion(doc) {
  return doc.defaultView?.matchMedia?.("(prefers-reduced-motion: reduce)")?.matches && doc.documentElement.dataset.motion !== "full";
}

function dismiss(doc, toast) {
  if (toast.dataset.leaving) return;
  toast.dataset.leaving = "true";
  setTimeout(() => toast.remove(), reducedMotion(doc) ? 0 : 260);
}

function arm(doc, toast) {
  if (toast.dataset.armed) return;
  toast.dataset.armed = "true";
  let remaining = toastDuration(toast.classList.contains("is-alert") ? "alert" : "notice", toast.textContent);
  toast.style.setProperty("--toast-ms", remaining + "ms"); // barra fina de tempo restante
  let started = Date.now();
  let timer = setTimeout(() => dismiss(doc, toast), remaining);
  toast.addEventListener("pointerenter", () => { clearTimeout(timer); remaining -= Date.now() - started; });
  toast.addEventListener("pointerleave", () => { started = Date.now(); timer = setTimeout(() => dismiss(doc, toast), Math.max(remaining, 1500)); });
  toast.addEventListener("focusin", () => clearTimeout(timer));
  setTimeout(() => toast.classList.add("is-in"), 30); // abas ocultas não rodam rAF
}

// Mensagem de ação da ficha ("Salvando…", "Recursos atualizados."): mesmo cartão dos avisos, some sozinha.
export function installActionStatus(doc) {
  const status = doc.querySelector("[data-sheet-action-status]");
  if (!status || status.dataset.statusWatched) return;
  status.dataset.statusWatched = "true";
  let timer;
  new MutationObserver(() => {
    clearTimeout(timer);
    const text = status.textContent.trim();
    if (!text) { delete status.dataset.state; delete status.dataset.leaving; return; }
    delete status.dataset.leaving;
    const error = status.classList.contains("sheet-action-error") || status.classList.contains("camp-save-error");
    status.dataset.state = /…$/.test(text) ? "saving" : error ? "error" : "done";
    if (status.dataset.state === "saving") return;
    timer = setTimeout(() => {
      status.dataset.leaving = "true";
      setTimeout(() => { status.textContent = ""; status.classList.remove("sheet-action-error"); }, reducedMotion(doc) ? 0 : 240);
    }, toastDuration(error ? "alert" : "notice", text));
  }).observe(status, { childList: true, characterData: true, subtree: true });
}

export function installSheetToasts(doc) {
  installActionStatus(doc);
  doc.addEventListener("turbo:load", () => installActionStatus(doc));
  const armAll = () => doc.querySelectorAll("[data-sheet-toast]").forEach((toast) => arm(doc, toast));
  armAll();
  doc.addEventListener("turbo:load", armAll);
  doc.addEventListener("turbo:render", armAll);

  doc.addEventListener("click", (event) => {
    const close = event.target.closest?.("[data-sheet-toast-close]");
    if (close) dismiss(doc, close.closest("[data-sheet-toast]"));
  });

  doc.addEventListener("sheet:toast", (event) => {
    const host = doc.querySelector("[data-sheet-toasts]");
    const { message, kind } = event.detail || {};
    if (!host || !message) return;
    const toast = doc.createElement("div");
    toast.className = kind === "alert" ? "sheet-toast is-alert" : "sheet-toast";
    toast.dataset.sheetToast = "";
    toast.setAttribute("role", kind === "alert" ? "alert" : "status");
    const mark = doc.createElement("span"); mark.className = "sheet-toast-mark"; mark.setAttribute("aria-hidden", "true"); mark.textContent = "◆";
    const text = doc.createElement("p"); text.textContent = message;
    const close = doc.createElement("button"); close.type = "button"; close.className = "sheet-toast-close"; close.setAttribute("data-sheet-toast-close", ""); close.setAttribute("aria-label", "Fechar aviso"); close.textContent = "×";
    toast.append(mark, text, close);
    host.append(toast);
    arm(doc, toast);
  });
}

if (typeof document !== "undefined") installSheetToasts(document);
