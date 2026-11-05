const chapterAtmosphere = document.querySelector("[data-sheet-chapter-atmosphere]");

if (chapterAtmosphere) {
  const chapters = [
    [".character-dashboard > .sheet-profile", "identity"],
    [".character-dashboard > .sheet-aptitude-group", "aptitudes"],
    [".character-dashboard > #resources", "resources"],
    [".character-dashboard > #tug-of-war", "tug"],
    [".character-dashboard > .sheet-purpose-group", "purposes"],
    [".character-dashboard > #characteristics", "characteristics"],
    [".character-dashboard > #mutations", "mutations"],
    [".character-dashboard > #inventory-state", "inventory"],
    ["#experience-shop", "experience"]
  ];
  let pending = false;

  function refresh() {
    pending = false;
    if (document.querySelector("[data-sheet-history-dialog][open]") ||
        document.querySelector("[data-sheet-camp-panel]:not([hidden])")) return;

    const focusY = window.innerHeight * 0.42;
    let closest = null;
    let distance = Infinity;
    for (const [selector, name] of chapters) {
      const element = document.querySelector(selector);
      if (!element) continue;
      const rect = element.getBoundingClientRect();
      const gap = focusY < rect.top ? rect.top - focusY : focusY > rect.bottom ? focusY - rect.bottom : 0;
      if (gap < distance) { closest = name; distance = gap; }
    }
    if (closest) chapterAtmosphere.dataset.chapter = closest;
  }

  function scheduleRefresh() {
    if (pending) return;
    pending = true;
    requestAnimationFrame(refresh);
  }

  window.addEventListener("scroll", scheduleRefresh, { passive: true });
  window.addEventListener("resize", scheduleRefresh);
  document.addEventListener("sheet:state-updated", scheduleRefresh);
  refresh();
}
