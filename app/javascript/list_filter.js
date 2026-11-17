// Filtros de lista (busca por texto e por situação), sem recarregar a página.
// Uso: <div data-list-filter data-filter-items=".item-selector"> com [data-filter-search] e [data-filter-status="valor"]
export function normalize(value) {
  return String(value).normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim();
}

export function matches(text, status, query, wanted) {
  if (wanted && wanted !== "all" && status !== wanted) return false;
  const words = normalize(query).split(/\s+/).filter(Boolean);
  const haystack = normalize(text);
  return words.every((word) => haystack.includes(word));
}

function itemStatus(item) {
  return item.dataset.status || item.querySelector("[data-status]")?.dataset.status || "";
}

export function applyFilter(root) {
  const items = [...document.querySelectorAll(root.dataset.filterItems)];
  const query = root.querySelector("[data-filter-search]")?.value || "";
  const wanted = root.querySelector("[data-filter-status][aria-pressed=true]")?.dataset.filterStatus || "all";
  let visible = 0;
  items.forEach((item) => {
    const show = matches(item.textContent, itemStatus(item), query, wanted);
    item.hidden = !show;
    if (show) visible += 1;
  });
  const empty = root.querySelector("[data-filter-empty]");
  if (empty) empty.hidden = visible > 0 || items.length === 0;
  const count = root.querySelector("[data-filter-count]");
  if (count) count.textContent = `${visible} de ${items.length}`;
}

if (typeof document !== "undefined") {
  document.addEventListener("input", (event) => {
    const root = event.target.closest?.("[data-list-filter]");
    if (root && event.target.matches("[data-filter-search]")) applyFilter(root);
  });
  document.addEventListener("click", (event) => {
    const chip = event.target.closest?.("[data-filter-status]");
    const root = chip?.closest("[data-list-filter]");
    if (!root) return;
    root.querySelectorAll("[data-filter-status]").forEach((other) => other.setAttribute("aria-pressed", String(other === chip)));
    applyFilter(root);
  });
}
