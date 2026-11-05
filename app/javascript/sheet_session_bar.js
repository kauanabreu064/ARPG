const sessionBar = document.querySelector("[data-sheet-session-bar]");

if (sessionBar) {
  let pending = false;

  function refresh() {
    pending = false;
    const profile = document.querySelector(".character-dashboard .sheet-profile");
    if (!profile) return;
    const toolbar = document.querySelector(".sheet-toolbar");
    if (toolbar) sessionBar.style.top = `${Math.max(0, toolbar.getBoundingClientRect().bottom)}px`;

    const name = profile.querySelector("h1")?.textContent?.trim();
    if (name) sessionBar.querySelector("[data-session-name]").textContent = name;
    for (const resource of ["health", "determination", "assimilation", "xp"]) {
      const value = profile.querySelector(`[data-vital="${resource}"] dd`)?.textContent?.trim();
      const destination = sessionBar.querySelector(`[data-session-value="${resource}"]`);
      if (value && destination) destination.textContent = value.replace(/\s+/g, " ");
    }

    const camp = document.querySelector("[data-sheet-camp-panel]");
    const history = document.querySelector("[data-sheet-history-dialog]");
    const visible = profile.getBoundingClientRect().bottom < 80 &&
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

  window.addEventListener("scroll", scheduleRefresh, { passive: true });
  window.addEventListener("resize", scheduleRefresh);
  document.addEventListener("sheet:state-updated", scheduleRefresh);
  document.addEventListener("click", scheduleRefresh);
  refresh();
}
