// "Carta viva": a carta de mutação ganha tecido vivo que cresce com o degrau da mutação (--g, vindo do servidor).
// Cada naipe cresce de um jeito: Copas veias, Ouros raízes, Espadas células, Paus névoa com esporos. A mutação fica
// por trás do desenho (recorte do assunto em cards/cut/, ou mistura "lighten" quando não há recorte), anima sozinha
// e, com o ponteiro sobre a carta (data-card-raised, de mutation_card_motion.js), avança e acelera.
// Só apresentação. Protótipo de referência: design_lab/carta-viva.html.

export const VIEW = { W: 300, H: 440 };
const { W, H } = VIEW;

export function mulberry32(a) {
  return () => {
    a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}

// Mesma chave => mesma semente => mesmo desenho, sempre.
export function seedFor(key) {
  return [...String(key)].reduce((acc, ch) => (acc * 31 + ch.charCodeAt(0)) % 100000, 7);
}

const f1 = (n) => n.toFixed(1);
export function smoothPath(pts, closed = false) {
  const n = pts.length, at = (i) => (closed ? pts[(i + n) % n] : pts[Math.max(0, Math.min(n - 1, i))]);
  let d = `M${f1(pts[0][0])} ${f1(pts[0][1])}`;
  for (let i = 0; i < (closed ? n : n - 1); i++) {
    const p0 = at(i - 1), p1 = at(i), p2 = at(i + 1), p3 = at(i + 2);
    d += ` C${f1(p1[0] + (p2[0] - p0[0]) / 6)} ${f1(p1[1] + (p2[1] - p0[1]) / 6)} ${f1(p2[0] - (p3[0] - p1[0]) / 6)} ${f1(p2[1] - (p3[1] - p1[1]) / 6)} ${f1(p2[0])} ${f1(p2[1])}`;
  }
  return closed ? `${d}Z` : d;
}

// Galhos que nascem das bordas (veias de Copas, raízes de Ouros). t = degrau a partir do qual o galho aparece.
export function branches(rng, opts) {
  const out = [];
  function grow(x, y, a, w, depth, t) {
    if (out.length > opts.max) return;
    const pts = [[x, y]]; let wob = 0; const steps = Math.round(opts.steps - depth * 2 + rng() * 4);
    for (let i = 0; i < steps; i++) {
      wob = wob * 0.7 + (rng() - 0.5) * opts.wobble;
      a += wob + (opts.pull ? (Math.atan2(opts.pull[1] - y, opts.pull[0] - x) - a) * 0.04 : 0);
      x += Math.cos(a) * opts.len; y += Math.sin(a) * opts.len; pts.push([x, y]);
      if (depth < 3 && rng() < 0.2) grow(x, y, a + (rng() < 0.5 ? -1 : 1) * (0.5 + rng() * 0.6), w * 0.6, depth + 1, t + 0.06 + i / steps * 0.15);
    }
    out.push({ d: smoothPath(pts), w, t });
  }
  opts.roots(rng).forEach(([x, y, a, t]) => grow(x, y, a, opts.width * (0.7 + rng() * 0.5), 0, t));
  return out;
}

const veinRoots = (r) => Array.from({ length: 12 }, (_, i) => {
  const side = i % 4, u = r();
  return side === 0 ? [u * W, -4, Math.PI / 2 + (r() - 0.5), r() * 0.5] : side === 1 ? [W + 4, u * H, Math.PI + (r() - 0.5), r() * 0.5]
    : side === 2 ? [u * W, H + 4, -Math.PI / 2 + (r() - 0.5), r() * 0.5] : [-4, u * H, (r() - 0.5), r() * 0.5];
});
const rootRoots = (r) => Array.from({ length: 9 }, (_, i) => (i % 3 === 2
  ? [r() * W, H + 4, -Math.PI / 2 + (r() - 0.5) * 0.5, r() * 0.5]
  : [r() * W, -4, Math.PI / 2 + (r() - 0.5) * 0.5, r() * 0.5]));

function filters(id) {
  return `<filter id="${id}-blur"><feGaussianBlur stdDeviation="2.4"/></filter>
    <filter id="${id}-mist" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="14"/></filter>
    <filter id="${id}-wet" filterUnits="userSpaceOnUse" x="0" y="0" width="${W}" height="${H}">
      <feGaussianBlur in="SourceAlpha" stdDeviation="1" result="h"/>
      <feSpecularLighting in="h" surfaceScale="2.2" specularConstant=".7" specularExponent="24" lighting-color="#ffffff" result="sp"><feDistantLight azimuth="235" elevation="50"/></feSpecularLighting>
      <feComposite in="sp" in2="SourceAlpha" operator="in" result="sheen"/>
      <feComposite in="SourceGraphic" in2="sheen" operator="arithmetic" k1="0" k2="1" k3=".45" k4="0"/>
    </filter>`;
}

// SVG da mutação de um naipe. `id` deixa os filtros únicos por carta.
export function growthSvg(suit, seed, id) {
  const rng = mulberry32(seed);
  const pathEl = (d, w, t, color, o = 1) => `<path class="lv-el" d="${d}" stroke="${color}" stroke-width="${w.toFixed(2)}" style="--t:${t.toFixed(3)};--o:${o}"/>`;
  let body = "";
  if (suit === "F" || suit === "G") {
    const list = branches(rng, suit === "F"
      ? { max: 70, steps: 12, len: 9, wobble: 0.5, width: 2.2, roots: veinRoots, pull: [W / 2, H * 0.35] }
      : { max: 55, steps: 14, len: 11, wobble: 0.22, width: 3.2, roots: rootRoots });
    body += `<g filter="url(#${id}-blur)">${list.map((b) => pathEl(b.d, b.w * 2.4, b.t, "var(--lv-deep)", 0.8)).join("")}</g>`;
    body += `<g filter="url(#${id}-wet)">${list.map((b) => pathEl(b.d, b.w, b.t, b.w > 1.5 ? "var(--c)" : "var(--c-soft)", 0.9)).join("")}</g>`;
    // sangue (Copas) ou seiva (Ouros) correndo da raiz para a ponta, cada veia no seu ritmo
    body += `<g>${list.filter((b) => b.w > 0.9).map((b) => `<path class="lv-flow" d="${b.d}" stroke-width="${Math.max(0.8, b.w * 0.55).toFixed(2)}" style="--t:${b.t.toFixed(3)};--fd:${(suit === "F" ? 1.1 + rng() * 1.4 : 2.2 + rng() * 2).toFixed(2)}s;--delay:${(-rng() * 3).toFixed(2)}s"/>`).join("")}</g>`;
  } else if (suit === "H") {
    let cells = "";
    for (let i = 0; i < 70; i++) {
      const edge = rng(), k = rng();
      const x = edge < 0.5 ? (rng() < 0.5 ? k * 46 : W - k * 46) : rng() * W;
      const y = edge < 0.5 ? rng() * H : (rng() < 0.6 ? k * 52 : H - k * 40);
      const r = 5 + rng() * 13, t = k * 0.7 + rng() * 0.25;
      cells += `<g class="lv-drift" style="--dd:${(5 + rng() * 6).toFixed(1)}s;--delay:${(-rng() * 8).toFixed(1)}s">`
        + `<circle class="lv-el" cx="${f1(x)}" cy="${f1(y)}" r="${f1(r)}" fill="color-mix(in srgb, var(--c) 14%, transparent)" stroke="var(--c)" stroke-width=".9" style="--t:${t.toFixed(3)};--o:.85"/>`
        + `<g class="lv-jiggle" style="--dj:${(1 + rng() * 1.4).toFixed(2)}s;--delay:${(-rng() * 2).toFixed(2)}s"><circle class="lv-el" cx="${f1(x + (rng() - 0.5) * r * 0.6)}" cy="${f1(y + (rng() - 0.5) * r * 0.6)}" r="${f1(r * 0.28)}" fill="var(--c-soft)" style="--t:${(t + 0.04).toFixed(3)};--o:.7"/></g></g>`;
    }
    body += `<g filter="url(#${id}-wet)">${cells}</g>`;
  } else {
    let mist = "";
    for (let i = 0; i < 14; i++) {
      const x = rng() * W, y = H * (0.55 + rng() * 0.5), t = rng() * 0.7;
      mist += `<g class="lv-wander" style="--dw:${(10 + rng() * 10).toFixed(1)}s;--delay:${(-rng() * 10).toFixed(1)}s"><ellipse class="lv-el" cx="${f1(x)}" cy="${f1(y)}" rx="${f1(40 + rng() * 60)}" ry="${f1(14 + rng() * 22)}" fill="color-mix(in srgb, var(--c) 22%, transparent)" style="--t:${t.toFixed(3)};--o:.6"/></g>`;
    }
    for (let i = 0; i < 9; i++) {
      const top = rng() < 0.5, x = rng() * W, t = rng() * 0.6;
      mist += `<g class="lv-wander" style="--dw:${(12 + rng() * 10).toFixed(1)}s;--delay:${(-rng() * 10).toFixed(1)}s"><ellipse class="lv-el" cx="${f1(x)}" cy="${top ? -10 : H * 0.5}" rx="${f1(50 + rng() * 50)}" ry="${f1(18 + rng() * 18)}" fill="color-mix(in srgb, var(--c) 22%, transparent)" style="--t:${(t + 0.2).toFixed(3)};--o:.6"/></g>`;
    }
    let spores = "";
    for (let i = 0; i < 46; i++) {
      const x = rng() * W, y = H * (0.3 + rng() * 0.7), t = rng() * 0.9;
      spores += `<g class="lv-spore-gate" style="--t:${t.toFixed(3)}"><circle class="lv-spore" cx="${f1(x)}" cy="${f1(y)}" r="${f1(0.7 + rng() * 1.4)}" fill="var(--c-soft)" style="--o:${(0.4 + rng() * 0.5).toFixed(2)};--d:${(5 + rng() * 6).toFixed(1)}s;--delay:${(-rng() * 8).toFixed(1)}s"/></g>`;
    }
    body += `<g filter="url(#${id}-mist)">${mist}</g>${spores}`;
  }
  return `<svg class="mc-growth" viewBox="0 0 ${W} ${H}" preserveAspectRatio="none" aria-hidden="true" focusable="false"><defs>${filters(id)}</defs>${body}</svg>`;
}

// Contorno de cartão arredondado levemente ondulado, como uma membrana esticada. Devolve [x, y, nx, ny].
export function perimeter(inset, r, n, rng, wobble) {
  const pts = [], w = W - inset * 2, h = H - inset * 2;
  const segs = [w - 2 * r, Math.PI * r / 2, h - 2 * r, Math.PI * r / 2, w - 2 * r, Math.PI * r / 2, h - 2 * r, Math.PI * r / 2];
  const per = segs.reduce((a, b) => a + b, 0), phase = [rng() * 6.3, rng() * 6.3];
  const L = inset, T = inset, R = W - inset, B = H - inset;
  for (let i = 0; i < n; i++) {
    let s = (i / n) * per, k = 0;
    while (s > segs[k]) { s -= segs[k]; k++; }
    const arc = (cx, cy, a0) => { const a = a0 + s / r; return [cx + Math.cos(a) * r, cy + Math.sin(a) * r, Math.cos(a), Math.sin(a)]; };
    const [x, y, nx, ny] = k === 0 ? [L + r + s, T, 0, -1] : k === 1 ? arc(R - r, T + r, -Math.PI / 2) : k === 2 ? [R, T + r + s, 1, 0]
      : k === 3 ? arc(R - r, B - r, 0) : k === 4 ? [R - r - s, B, 0, 1] : k === 5 ? arc(L + r, B - r, Math.PI / 2)
      : k === 6 ? [L, B - r - s, -1, 0] : arc(L + r, T + r, Math.PI);
    const off = (Math.sin(i / n * 6.283 * 7 + phase[0]) * 0.6 + Math.sin(i / n * 6.283 * 17 + phase[1]) * 0.4) * wobble;
    pts.push([x + nx * off, y + ny * off, nx, ny]);
  }
  return pts;
}

// Borda-membrana com o detalhe do naipe: capilares, fio de raiz com nós, colar de células ou esporos.
export function rimSvg(suit, seed) {
  const rng = mulberry32(seed + 7);
  const outer = perimeter(3, 15, 120, rng, 0.8), inner = perimeter(9, 10, 120, rng, 0.5);
  let detail = "";
  if (suit === "F") {
    for (let i = 0; i < 26; i++) {
      const p = inner[Math.floor(rng() * inner.length)];
      let x = p[0], y = p[1], a = Math.atan2(p[3], p[2]) + (rng() - 0.5) * 1.2; const pts = [[x, y]];
      for (let j = 0; j < 3; j++) { a += (rng() - 0.5) * 0.9; x += Math.cos(a) * (2 + rng() * 2.5); y += Math.sin(a) * (2 + rng() * 2.5); pts.push([x, y]); }
      detail += `<path class="rim-detail" d="${smoothPath(pts)}" stroke-width="${(0.5 + rng() * 0.5).toFixed(2)}"/>`;
    }
  } else if (suit === "G") {
    const twist = (k) => inner.map((p, i) => [p[0] + p[2] * (2.6 + Math.sin(i * 0.9 + k) * 2.2), p[1] + p[3] * (2.6 + Math.sin(i * 0.9 + k) * 2.2)]);
    detail += `<path class="rim-detail" d="${smoothPath(twist(0), true)}" stroke-width=".7"/><path class="rim-detail" d="${smoothPath(twist(Math.PI), true)}" stroke-width=".7" opacity=".6"/>`;
    for (const [cx, cy] of [[14, 14], [W - 14, 14], [14, H - 14], [W - 14, H - 14]]) detail += `<circle class="rim-knot" cx="${cx}" cy="${cy}" r="4.5"/><circle class="rim-dot" cx="${cx - 1}" cy="${cy - 1}" r="1.2"/>`;
  } else if (suit === "H") {
    for (let i = 0; i < inner.length; i += 3) {
      const p = inner[i];
      detail += `<circle class="rim-bead" cx="${f1(p[0] + p[2] * 3)}" cy="${f1(p[1] + p[3] * 3)}" r="${f1(1.6 + rng() * 1.8)}"/>`;
      if (rng() < 0.5) detail += `<circle class="rim-dot" cx="${f1(p[0] + p[2] * 3)}" cy="${f1(p[1] + p[3] * 3)}" r=".6"/>`;
    }
  } else {
    for (const p of inner) {
      if (rng() > (p[1] > H * 0.6 ? 0.9 : 0.45)) continue;
      detail += `<circle class="rim-dot" cx="${f1(p[0] + p[2] * (2 + rng() * 3))}" cy="${f1(p[1] + p[3] * (2 + rng() * 3))}" r="${f1(0.5 + rng() * 0.9)}" opacity="${(0.3 + rng() * 0.6).toFixed(2)}"/>`;
    }
  }
  return `<svg class="mc-rim" viewBox="0 0 ${W} ${H}" preserveAspectRatio="none" aria-hidden="true" focusable="false"><path class="rim-outer" d="${smoothPath(outer, true)}"/><path class="rim-inner" d="${smoothPath(inner, true)}"/>${detail}</svg>`;
}

// Membrana ondulada separando a arte do texto.
export function membraneSvg(seed) {
  const rng = mulberry32(seed + 3), ph = rng() * 6, pts = [];
  for (let i = 0; i <= 24; i++) pts.push([i / 24 * W, 26 + Math.sin(i * 0.55 + ph) * 4 + Math.sin(i * 1.7 + ph * 2) * 2]);
  const edge = smoothPath(pts), edge2 = smoothPath(pts.map(([x, y]) => [x, y + 4]));
  return `<svg class="mc-membrane" viewBox="0 0 ${W} 46" preserveAspectRatio="none" aria-hidden="true" focusable="false"><path class="mb-fill" d="${edge} L${W} 46 L0 46Z"/><path class="mb-edge-2" d="${edge2}"/><path class="mb-edge" d="${edge}"/></svg>`;
}

let counter = 0;
export function bringToLife(card, win) {
  if (!card || card.dataset.living === "true") return;
  const art = card.querySelector(".mc-art");
  const paper = card.querySelector(".mc");
  if (!art || !paper) return;
  const suit = card.dataset.mutationCategory || "F";
  const seed = seedFor(card.dataset.cardKey || card.dataset.mutationKey || card.getAttribute("aria-label") || "");
  const id = `lv${++counter}`;
  const tmp = card.ownerDocument.createElement("div");
  tmp.innerHTML = growthSvg(suit, seed, id);
  const growth = tmp.firstElementChild;
  // A mutação cobre o papel inteiro da carta. Com recorte (.mc-art-cut), ela fica entre a arte e o assunto
  // recortado; sem recorte, fica atrás da arte, que é desenhada com "lighten" (o CSS decide pela classe has-cut).
  paper.insertBefore(growth, paper.firstChild);
  art.insertAdjacentHTML("beforeend", membraneSvg(seed));
  card.insertAdjacentHTML("beforeend", rimSvg(suit, seed));
  growth.querySelectorAll("path.lv-el").forEach((p) => p.style.setProperty("--len", `${Math.ceil(p.getTotalLength?.() || 0) + 2}px`));
  card.dataset.living = "true";
  // fora da tela a carta para de animar
  if (win.IntersectionObserver) {
    const seen = (bringToLife.observer ||= new win.IntersectionObserver((entries) => entries.forEach((e) => e.target.classList.toggle("is-offscreen", !e.isIntersecting)), { rootMargin: "200px" }));
    seen.observe(card);
  }
}

// Com o ponteiro sobre a carta, tudo dentro da mutação corre ~2,4x mais rápido.
export function setLivingSpeed(card, rate) {
  const growth = card?.querySelector?.(".mc-growth");
  growth?.getAnimations?.({ subtree: true }).forEach((a) => a.updatePlaybackRate(rate));
}

export function installMutationCardLiving(doc, win) {
  const wake = (root) => root.querySelectorAll?.(".sheet-mutation-card.mc-living:not([data-living])").forEach((card) => bringToLife(card, win));
  wake(doc);
  // cartas que chegam pela sincronização ou por atualização parcial também ganham vida
  new win.MutationObserver((records) => records.forEach((r) => r.addedNodes.forEach((n) => {
    if (n.nodeType !== 1) return;
    if (n.matches?.(".sheet-mutation-card.mc-living")) bringToLife(n, win); else wake(n);
  }))).observe(doc.body, { childList: true, subtree: true });
  const cardFor = (t) => t?.closest?.(".sheet-mutation-card.mc-living");
  doc.addEventListener("pointerover", (e) => { const c = cardFor(e.target); if (c && !c.contains(e.relatedTarget)) win.requestAnimationFrame(() => setLivingSpeed(c, 2.4)); });
  doc.addEventListener("pointerout", (e) => { const c = cardFor(e.target); if (c && !c.contains(e.relatedTarget)) setLivingSpeed(c, 1); });
}

if (typeof document !== "undefined") installMutationCardLiving(document, window);
