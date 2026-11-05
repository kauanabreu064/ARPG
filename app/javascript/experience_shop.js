let busy = false;
document.addEventListener("submit", async (event) => {
  const form = event.target.closest("#experience-shop form");
  if (!form) return;
  event.preventDefault();
  if (busy) return;
  busy = true;
  const shop = form.closest("#experience-shop");
  const feedback = shop.querySelector("[data-shop-feedback]");
  const keyFor = (item) => item.dataset.shopCard || "purchase-" + item.dataset.shopPurchase;
  const card = form.closest("[data-shop-card],[data-shop-purchase]");
  const anchorKey = card && keyFor(card);
  const heights = new Map([...shop.querySelectorAll("[data-shop-card]")].map((item) => [item.dataset.shopCard, item.getBoundingClientRect().height]));
  const data = new FormData(form);
  if (event.submitter?.name) data.append(event.submitter.name, event.submitter.value);
  const controls = [...shop.querySelectorAll('button[type="submit"],input[type="submit"]')].map((button) => [button, button.disabled]);
  controls.forEach(([button]) => { button.disabled = true; });
  form.setAttribute("aria-busy", "true");
  feedback.textContent = "Registrando investimento…";
  try {
    const response = await fetch(form.action, { method: form.method.toUpperCase(), body: data, credentials: "same-origin", headers: { Accept: "text/html", "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]').content } });
    if (!response.ok) throw new Error("Não foi possível confirmar a operação. Confira a ficha antes de tentar novamente.");
    const page = new DOMParser().parseFromString(await response.text(), "text/html");
    const updated = page.querySelector("#experience-shop");
    if (!updated) throw new Error("Sua sessão ou a fase da campanha mudou. Recarregue para continuar.");
    updated.open = shop.open;
    updated.querySelectorAll("[data-shop-card]").forEach((item) => {
      if (heights.has(item.dataset.shopCard)) item.style.minHeight = heights.get(item.dataset.shopCard) + "px";
    });
    const anchorTop = card?.getBoundingClientRect().top;
    const scroll = window.scrollY;
    shop.replaceWith(updated);
    const dashboard = page.querySelector(".character-dashboard");
    if (dashboard) document.querySelector(".character-dashboard").innerHTML = dashboard.innerHTML;
    document.dispatchEvent(new CustomEvent("sheet:state-updated", { detail: { page } }));
    document.dispatchEvent(new CustomEvent("sheet:visual-event", { detail: { kind: "xp", message: "Investimento registrado" } }));
    const anchor = [...updated.querySelectorAll("[data-shop-card],[data-shop-purchase]")].find((item) => keyFor(item) === anchorKey);
    if (anchor) anchor.focus({ preventScroll: true });
    window.scrollTo({ top: anchor ? scroll + anchor.getBoundingClientRect().top - anchorTop : scroll, behavior: "instant" });
    document.dispatchEvent(new CustomEvent("campaign:page-refreshed", { detail: { version: page.querySelector('meta[name="campaign-sync-version"]')?.content } }));
  } catch (error) {
    feedback.textContent = error instanceof TypeError ? "Conexão interrompida. Confira o saldo antes de repetir a operação." : error.message;
  } finally {
    controls.forEach(([button, disabled]) => { button.disabled = disabled; });
    form.removeAttribute("aria-busy");
    busy = false;
    document.dispatchEvent(new CustomEvent("campaign:write-finished", { detail: { form } }));
  }
});
