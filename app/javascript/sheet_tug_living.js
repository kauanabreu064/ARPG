// Cabo de Guerra do livro, vivo (Arquivo Biológico).
// O servidor continua mandando os mesmos botões/triângulos; aqui eles viram laços ▷◁ a pincel, os números
// ganham círculos a pincel, a tira de papel rasgado acompanha o nível e a divisa vira uma fenda que respira.
// Depois de cada ação o painel inteiro é trocado (.character-dashboard), então a seção é refeita a cada vez e o
// estado anterior fica guardado aqui para animar só o que mudou (tinta enchendo, tranco, divisa deslizando).

const NS = "http://www.w3.org/2000/svg";

export function mulberry32(seed) {
  return () => {
    seed |= 0; seed = seed + 0x6d2b79f5 | 0;
    let t = Math.imul(seed ^ seed >>> 15, 1 | seed);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
    return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}
const f1 = (n) => n.toFixed(1);

export function smoothPath(pts) {
  let d = `M${f1(pts[0][0])} ${f1(pts[0][1])}`;
  for (let i = 1; i < pts.length - 1; i++) {
    const mx = (pts[i][0] + pts[i + 1][0]) / 2, my = (pts[i][1] + pts[i + 1][1]) / 2;
    d += ` Q${f1(pts[i][0])} ${f1(pts[i][1])} ${f1(mx)} ${f1(my)}`;
  }
  const last = pts[pts.length - 1];
  return `${d} L${f1(last[0])} ${f1(last[1])}`;
}

// Os três vértices do triângulo que o servidor desenhou ("M3 3 L28 16 L3 29 Z").
export function trianglePoints(d) {
  const n = (d.match(/-?\d+(\.\d+)?/g) || []).map(Number);
  return n.length >= 6 ? [[n[0], n[1]], [n[2], n[3]], [n[4], n[5]]] : null;
}

// Traço de pincel sobre o triângulo: lados levemente tortos e a primeira ponta passando um pouco do canto.
export function brushTriangle(points, rng, wobble = 0.9) {
  const j = (a) => (rng() - 0.5) * a;
  const P = points.map(([x, y]) => [x + j(1.2), y + j(1.2)]);
  const seg = (p, q) => Array.from({ length: 4 }, (_, k) => {
    const t = (k + 1) / 4;
    return [p[0] + (q[0] - p[0]) * t + j(wobble), p[1] + (q[1] - p[1]) * t + j(wobble)];
  });
  const start = [P[0][0] + (P[0][0] - P[1][0]) * 0.06, P[0][1] + (P[0][1] - P[1][1]) * 0.06];
  return smoothPath([start, ...seg(P[0], P[1]), ...seg(P[1], P[2]), ...seg(P[2], P[0]).slice(0, -1), P[0]]);
}

// Tinta: o mesmo triângulo encolhido para dentro do traço.
export function inkTriangle(points, inset = 0.78) {
  const c = points.reduce((a, p) => [a[0] + p[0] / 3, a[1] + p[1] / 3], [0, 0]);
  const q = points.map(([x, y]) => [c[0] + (x - c[0]) * inset, c[1] + (y - c[1]) * inset]);
  return `M${f1(q[0][0])} ${f1(q[0][1])} L${f1(q[1][0])} ${f1(q[1][1])} L${f1(q[2][0])} ${f1(q[2][1])} Z`;
}

// Círculo a pincel (viewBox 0 0 100 100), aberto como no livro quando `open`.
export function brushCircle(rng, radius, open) {
  const pts = [], a0 = rng() * Math.PI * 2, span = Math.PI * 2 * (open ? 0.94 : 1.04);
  for (let k = 0; k <= 26; k++) {
    const a = a0 + span * k / 26, r = radius + (rng() - 0.5) * 2.4 + Math.sin(a * 3) * 0.8;
    pts.push([50 + Math.cos(a) * r, 50 + Math.sin(a) * r]);
  }
  return smoothPath(pts);
}

// Borda rasgada da tira, como máscara (data URL) esticada na linha toda.
export function tornMask(rng) {
  let d = "M0 14";
  for (let x = 0; x <= 1000; x += 14) d += ` L${x} ${f1(10 + (rng() - 0.5) * 9)}`;
  for (let x = 1000; x >= 0; x -= 14) d += ` L${x} ${f1(90 + (rng() - 0.5) * 9)}`;
  const svg = `<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 1000 100' preserveAspectRatio='none'><path d='${d} Z'/></svg>`;
  return `url("data:image/svg+xml,${encodeURIComponent(svg)}")`;
}

function veins(rng, phase) {
  let out = "";
  for (let k = 0; k < 3; k++) {
    const pts = [];
    for (let x = 0; x <= 1000; x += 18) pts.push([x, 50 + Math.sin(x / 41 + k * 2 + phase) * (5 + k * 6) + (rng() - 0.5) * 2]);
    const d = smoothPath(pts);
    out += `<path class="tl-vein" d="${d}" style="--w:${(1.7 - k * 0.45).toFixed(2)};--o:${(0.6 - k * 0.14).toFixed(2)}"/>`;
    if (k === 0) out += `<path class="tl-vein tl-flow" d="${d}"/>`;
  }
  return out;
}

function riftSvg(rng) {
  const crack = [[10, 0]];
  for (let y = 10; y <= 90; y += 10) crack.push([10 + (rng() - 0.5) * 8, y]);
  crack.push([10, 100]);
  let caps = "";
  for (let k = 0; k < 8; k++) {
    const side = k % 2 ? 1 : -1, pts = [[10, 12 + rng() * 76]];
    for (let s = 0; s < 3; s++) { const [x, y] = pts[pts.length - 1]; pts.push([x + side * (2 + rng() * 3), y + (rng() - 0.5) * 9]); }
    caps += `<path class="tl-cap ${side < 0 ? "is-det" : "is-asm"}" d="${smoothPath(pts)}"/>`;
  }
  const d = smoothPath(crack);
  return `<svg class="tl-rift" viewBox="0 0 20 100" preserveAspectRatio="none" aria-hidden="true" focusable="false"><path class="tl-rift-glow" d="${d}"/>${caps}<path class="tl-crack" d="${d}"/></svg>`;
}

const DEFS = `<svg class="tl-defs" width="0" height="0" aria-hidden="true" focusable="false"><defs>
  <linearGradient id="tl-ink-det" x1="0" x2="1"><stop offset="0" stop-color="#7a1c22"/><stop offset="1" stop-color="#f08a7e"/></linearGradient>
  <linearGradient id="tl-ink-asm" x1="1" x2="0"><stop offset="0" stop-color="#0f4d57"/><stop offset="1" stop-color="#7fd3dc"/></linearGradient>
  <radialGradient id="tl-glow-det"><stop offset="0" stop-color="#f08a7e" stop-opacity=".6"/><stop offset="1" stop-color="#d0464a" stop-opacity="0"/></radialGradient>
  <radialGradient id="tl-glow-asm"><stop offset="0" stop-color="#7fd3dc" stop-opacity=".6"/><stop offset="1" stop-color="#2f9aa8" stop-opacity="0"/></radialGradient>
</defs></svg>`;

export function readState(section) {
  const n = (v) => Number(v) || 0;
  return { lim: n(section.dataset.tugDetLevel), det: n(section.dataset.tugDet), asm: n(section.dataset.tugAsm) };
}

// Transforma cada triângulo do servidor (o <path> fica, com as mesmas classes) num traço de pincel com tinta.
function livenTriangles(section, rng) {
  section.querySelectorAll(".sheet-tug-track svg").forEach((svg) => {
    svg.querySelectorAll("path.tug-red, path.tug-blue").forEach((path) => {
      const pts = trianglePoints(path.getAttribute("d"));
      if (!pts) return;
      const det = path.classList.contains("tug-red");
      const out = path.classList.contains("tug-out") || !!path.closest("button:disabled");
      const g = document.createElementNS(NS, "g");
      g.setAttribute("class", `tl-tri ${det ? "is-det" : "is-asm"}${path.classList.contains("active") ? " is-on" : ""}${out ? " is-out" : ""}`);
      g.style.setProperty("--bd", `${(1.25 + rng() * 1.2).toFixed(2)}s`);
      g.style.setProperty("--delay", `${(-rng() * 2).toFixed(2)}s`);
      const cx = (pts[0][0] + pts[1][0] + pts[2][0]) / 3;
      g.innerHTML = `<ellipse class="tl-glow" cx="${f1(cx)}" cy="16" rx="18" ry="22"/><path class="tl-ink" d="${inkTriangle(pts)}"/><path class="tl-stroke tl-p2" d="${brushTriangle(pts, rng, 1.6)}"/>`;
      path.replaceWith(g);
      path.setAttribute("d", brushTriangle(pts, rng));
      path.classList.add("tl-stroke", "tl-p1");
      g.appendChild(path);
    });
  });
}

function ring(el, rng, side) {
  if (!el || el.querySelector(".tl-ring")) return;
  el.insertAdjacentHTML("afterbegin", `<svg class="tl-ring ${side}" viewBox="0 0 100 100" aria-hidden="true" focusable="false"><circle class="tl-ring-glow" cx="50" cy="50" r="46"/><path class="tl-ring-1" d="${brushCircle(rng, 44, true)}"/><path class="tl-ring-2" d="${brushCircle(rng, 41.5, false)}"/></svg>`);
}

// Posição da divisa em % da linha (a tira e as veias se dividem nela): início da trilha + limite/10 da largura.
export function riftPercent(rowBox, trackBox, lim) {
  if (!rowBox.width) return 50;
  const x = (trackBox.left + trackBox.width * lim / 10 - rowBox.left) / rowBox.width * 100;
  return Math.round(Math.max(0, Math.min(100, x)) * 100) / 100;
}

let last = null;

export function bringTugToLife(section, win = window) {
  if (!section || section.dataset.tugLiving) return;
  const row = section.querySelector(".sheet-tug-current-row");
  if (!row) return;
  section.dataset.tugLiving = "true";
  section.classList.add("tug-living");
  const rng = mulberry32(7);
  const state = readState(section);

  section.insertAdjacentHTML("afterbegin", DEFS);
  row.insertAdjacentHTML("afterbegin", `<div class="tl-strip" aria-hidden="true"></div><svg class="tl-veins is-det" viewBox="0 0 1000 100" preserveAspectRatio="none" aria-hidden="true" focusable="false">${veins(rng, 0)}</svg><svg class="tl-veins is-asm" viewBox="0 0 1000 100" preserveAspectRatio="none" aria-hidden="true" focusable="false">${veins(rng, 1.3)}</svg>`);
  row.querySelector(".tl-strip").style.setProperty("--tl-mask", tornMask(rng));
  ring(row.querySelector(".tug-current-red"), rng, "is-det");
  ring(row.querySelector(".tug-current-blue"), rng, "is-asm");
  const division = section.querySelector(".tug-division");
  if (division) division.innerHTML = riftSvg(rng);
  livenTriangles(section, rng);

  const target = () => {
    const track = row.querySelector(".sheet-tug-track");
    return track ? riftPercent(row.getBoundingClientRect(), track.getBoundingClientRect(), state.lim) : 50;
  };
  const changed = last && (last.lim !== state.lim || last.det !== state.det || last.asm !== state.asm);
  if (changed && last.lim !== state.lim) {
    // a divisa e a tira partem de onde estavam e deslizam até o novo nível
    section.style.setProperty("--sheet-tug-balance", `${last.lim * 10}%`);
    row.style.setProperty("--tl-x", `${last.x}%`);
    win.requestAnimationFrame(() => win.requestAnimationFrame(() => {
      section.style.setProperty("--sheet-tug-balance", `${state.lim * 10}%`);
      row.style.setProperty("--tl-x", `${target()}%`);
    }));
  } else row.style.setProperty("--tl-x", `${target()}%`);

  if (changed) animateChange(section, row, last, state, win);
  last = { ...state, x: target() };

  if ("ResizeObserver" in win) {
    const resize = new win.ResizeObserver(() => {
      if (!row.isConnected) return resize.disconnect(); // a seção foi trocada pela próxima versão do painel
      row.style.setProperty("--tl-x", `${target()}%`);
      last = { ...state, x: target() };
    });
    resize.observe(row);
  }
}

// Tinta enchendo/escorrendo só nos triângulos que mudaram, círculo que salta e tranco para o lado que venceu.
function animateChange(section, row, before, now, win) {
  const flips = [];
  section.querySelectorAll(".tug-symbol-pair, .sheet-tug-track > svg").forEach((pair, index) => {
    const position = index + 1;
    pair.querySelectorAll(".tl-tri").forEach((tri) => {
      const det = tri.classList.contains("is-det");
      const was = det ? position <= before.det : 11 - position <= before.asm;
      const is = tri.classList.contains("is-on");
      if (was !== is && !tri.classList.contains("is-out")) { tri.classList.toggle("is-on", was); flips.push([tri, is]); }
    });
  });
  win.requestAnimationFrame(() => win.requestAnimationFrame(() => flips.forEach(([tri, on]) => tri.classList.toggle("is-on", on))));
  const replay = (el, cls, ms) => { if (!el) return; el.classList.add(cls); win.setTimeout(() => el.classList.remove(cls), ms); };
  if (before.det !== now.det) replay(row.querySelector(".tug-current-red"), "tl-hit", 650);
  if (before.asm !== now.asm) replay(row.querySelector(".tug-current-blue"), "tl-hit", 650);
  const gain = (now.det - before.det) - (now.asm - before.asm);
  if (gain) replay(row.querySelector(".sheet-tug-track"), gain > 0 ? "tl-pull-det" : "tl-pull-asm", 720);
}

export function installSheetTugLiving(doc = document, win = window) {
  if (!doc.body?.classList.contains("sheet-a")) return;
  const scan = () => doc.querySelectorAll("#ficha .sheet-tug:not([data-tug-living])").forEach((section) => bringTugToLife(section, win));
  scan();
  doc.addEventListener("sheet:state-updated", scan);
  new win.MutationObserver(scan).observe(doc.body, { childList: true, subtree: true });
}

if (typeof document !== "undefined" && typeof window !== "undefined") {
  const start = () => installSheetTugLiving(document, window);
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start);
  else start();
}
