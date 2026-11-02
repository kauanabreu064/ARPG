// Native navigation forms stay locked until navigation finishes. AJAX forms own their locks.
export function installSubmissionGuard(doc, win) {
  const pending = new Map();
  function release(form) {
    const state = pending.get(form);
    if (!state) return;
    state.controls.forEach(([control, disabled]) => { control.disabled = disabled; });
    if (state.hidden) state.hidden.remove();
    if (state.submitter) {
      if (state.submitter.tagName === "INPUT") state.submitter.value = state.label;
      else state.submitter.innerHTML = state.label;
    }
    form.removeAttribute("aria-busy");
    form.classList.remove("submission-busy");
    pending.delete(form);
  }
  win.addEventListener("submit", (event) => {
    if (!pending.has(event.target)) return;
    event.preventDefault();
    event.stopImmediatePropagation();
  }, true);
  win.addEventListener("submit", (event) => {
    const form = event.target;
    if (event.defaultPrevented || form.tagName !== "FORM" || ["get", "dialog"].includes(form.method.toLowerCase())) return;
    const submitter = event.submitter;
    // Disabled submit buttons are omitted from native FormData. Preserve the chosen action.
    let hidden;
    if (submitter?.name) {
      hidden = doc.createElement("input");
      hidden.type = "hidden";
      hidden.name = submitter.name;
      hidden.value = submitter.value;
      form.append(hidden);
    }
    const controls = [...form.querySelectorAll('button[type="submit"], button:not([type]), input[type="submit"], input[type="image"]')].map((control) => [control, control.disabled]);
    const label = submitter?.tagName === "INPUT" ? submitter.value : submitter?.innerHTML;
    pending.set(form, { controls, hidden, submitter, label });
    form.setAttribute("aria-busy", "true");
    form.classList.add("submission-busy");
    controls.forEach(([control]) => { control.disabled = true; });
    if (submitter) {
      if (submitter.tagName === "INPUT") submitter.value = "Enviando…";
      else submitter.textContent = "Enviando…";
    }
  });
  const releaseAll = () => [...pending.keys()].forEach(release);
  win.addEventListener("pageshow", releaseAll);
  doc.addEventListener("turbo:before-cache", releaseAll);
}

if (typeof document !== "undefined") installSubmissionGuard(document, window);
