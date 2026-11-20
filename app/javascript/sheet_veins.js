// Veias da ficha "Arquivo Biológico": quanto mais dano, mais veias surgem ao fundo, pulsando num ritmo irregular.
// Só apresentação. O dano vem de --injury-strength (0–1) na .sheet-injury-atmosphere, calculado em show.html.erb
// e atualizado ao vivo por sheet_visuals.js. O desenho é sorteado com a ficha como semente: cada personagem tem
// o próprio mapa de veias, sempre o mesmo. Protótipo de referência: design_lab/veias-v2.html.

export const VIEW = { W: 1600, H: 900 };
const CX = VIEW.W / 2, CY = VIEW.H * 0.46;

// vermelha: rede principal (troncos grossos que afinam até capilar). azul: rede menor e mais fina por cima.
export const NETWORKS = {
  red:  { max: 240, roots: [10, 13], width: [4.2, 6.8], t: [0.02, 0.34], salt: 49297, minBranch: 0.55 },
  blue: { max: 200, roots: [14, 19], width: [1.3, 2.4], t: [0.06, 0.5], salt: 7717, minBranch: 0.35 }
};

export function mulberry32(a) {
  return () => {
    a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}

// Catmull-Rom -> cúbicas no intervalo [i0, i1], usando os vizinhos para a curva seguir lisa entre trechos.
export function smoothPath(pts, i0 = 0, i1 = pts.length - 1) {
  const f = (n) => n.toFixed(1);
  let d = `M${f(pts[i0][0])} ${f(pts[i0][1])}`;
  for (let i = i0; i < i1; i++) {
    const p0 = pts[i - 1] || pts[i], p1 = pts[i], p2 = pts[i + 1], p3 = pts[i + 2] || p2;
    d += ` C${f(p1[0] + (p2[0] - p0[0]) / 6)} ${f(p1[1] + (p2[1] - p0[1]) / 6)} ${f(p2[0] - (p3[0] - p1[0]) / 6)} ${f(p2[1] - (p3[1] - p1[1]) / 6)} ${f(p2[0])} ${f(p2[1])}`;
  }
  return d;
}

// Cor por espessura: vermelhas grossas em vinho, capilares em vermelho aberto; azuis finas mais claras.
export function veinColor(width, blue = false) {
  if (blue) {
    const k = Math.min(1, Math.max(0, (width - 0.3) / 2));
    return `rgb(${Math.round(78 - k * 34)} ${Math.round(112 - k * 48)} ${Math.round(196 - k * 62)})`;
  }
  const k = Math.min(1, Math.max(0, (width - 0.4) / 5));
  return `rgb(${Math.round(150 - k * 72)} ${Math.round(22 - k * 12)} ${Math.round(38 - k * 12)})`;
}

// Galhos: { pts, width, t, depth }. t é o dano a partir do qual o galho começa a aparecer.
export function generateNetwork(seed, net = NETWORKS.red, scale = 1) {
  const rng = mulberry32(seed * 9301 + net.salt);
  const { W, H } = VIEW;
  const branches = [];
  const max = Math.round(net.max * scale);
  let budget = 0;   // o limite é dividido entre os troncos, para nenhuma borda ficar sem veias

  function grow(x, y, angle, width, depth, t) {
    if (budget <= 0) return;
    const pts = [[x, y]];
    const steps = Math.max(5, Math.round(16 + rng() * 14 - depth * 4));
    const children = [];
    let wobble = 0;
    for (let i = 0; i < steps; i++) {
      const toCenter = Math.atan2(CY - y, CX - x);
      let diff = toCenter - angle; diff = Math.atan2(Math.sin(diff), Math.cos(diff));
      wobble = wobble * 0.7 + (rng() - 0.5) * 0.35;      // curva suave, nunca reta nem zigue-zague
      angle += diff * (0.06 / (depth + 1)) + wobble;
      const len = (11 + rng() * 13) * (1 - depth * 0.1);
      x += Math.cos(angle) * len; y += Math.sin(angle) * len;
      pts.push([x, y]);
      if (x < -80 || x > W + 80 || y < -80 || y > H + 80) break;
      if (Math.hypot(x - CX, y - CY) < 110) break;
      const here = width * (1 - 0.65 * i / steps);
      if (depth < 5 && here > net.minBranch && i > 1 && rng() < 0.21 - depth * 0.025) {
        const side = rng() < 0.5 ? -1 : 1;
        children.push([x, y, angle + side * (0.35 + rng() * 0.8), here * (0.5 + rng() * 0.2), depth + 1,
          t + (i / steps) * 0.16 + 0.03 + rng() * 0.05]);
      }
    }
    if (pts.length < 4) return;
    budget--;
    branches.push({ pts, width, t, depth });
    children.forEach((c) => grow(...c));
  }

  const roots = net.roots[0] + Math.floor(rng() * (net.roots[1] - net.roots[0] + 1));
  for (let r = 0; r < roots; r++) {
    const s = ((r + rng() * 0.6) / roots) * 2 * (W + H);
    let x, y;
    if (s < W) { x = s; y = -10; }
    else if (s < W + H) { x = W + 10; y = s - W; }
    else if (s < 2 * W + H) { x = W - (s - W - H); y = H + 10; }
    else { x = -10; y = H - (s - 2 * W - H); }
    const angle = Math.atan2(CY - y, CX - x) + (rng() - 0.5) * 0.9;
    budget = Math.floor(max * (r + 1) / roots) - branches.length;
    grow(x, y, angle, net.width[0] + rng() * (net.width[1] - net.width[0]), 0, net.t[0] + rng() * (net.t[1] - net.t[0]));
  }
  return branches;
}

// Cada galho vira trechos que afinam da raiz à ponta e aparecem em sequência.
export function branchSegments(branch, chunks, taper) {
  const n = branch.pts.length - 1, count = Math.min(chunks, n), out = [];
  for (let c = 0; c < count; c++) {
    const i0 = Math.floor(c * n / count), i1 = Math.floor((c + 1) * n / count);
    out.push({ d: smoothPath(branch.pts, i0, i1), width: Math.max(0.3, branch.width * (1 - taper * (c + 0.5) / count)), t: branch.t + c * 0.05 });
  }
  return out;
}

// Próxima batida. Quanto mais ferido, mais rápido e mais errático: falhas, arritmias e espasmos.
// Devolve { kind, throbs: [{ at, strength, ms }], surges, pause } — tempos em ms.
export function planBeat(injury, rnd = Math.random) {
  const between = (a, b) => a + rnd() * (b - a);
  const base = 1900 - injury * 1200;
  const chaos = 0.25 + injury * 0.6;
  const roll = rnd();
  if (roll < chaos * 0.18) return { kind: "skip", throbs: [], surges: 0, pause: base * between(1.3, 2.1) };
  if (roll < chaos * 0.35) {
    const throbs = [];
    let at = 0;
    for (let i = 0, count = 3 + Math.floor(rnd() * 3); i < count; i++) {
      const ms = between(160, 260);
      throbs.push({ at, strength: between(0.25, 0.6), ms });
      at += ms * between(0.55, 0.9);
    }
    return { kind: "flutter", throbs, surges: 1 + Math.floor(rnd() * 2), pause: at + base * between(0.5, 1) };
  }
  if (roll < chaos * 0.45) {
    return { kind: "spasm", throbs: [{ at: 0, strength: between(1.3, 1.7), ms: 900 }], surges: 3 + Math.floor(rnd() * 3), pause: base * between(1, 1.6) };
  }
  const first = between(0.55, 1), throbs = [{ at: 0, strength: first, ms: between(380, 620) }];
  if (rnd() < 0.75) throbs.push({ at: between(110, 300), strength: first * between(0.45, 0.9), ms: between(300, 520) });
  return { kind: "beat", throbs, surges: rnd() < 0.35 + injury * 0.4 ? 1 : 0, pause: base * between(1 - chaos * 0.55, 1 + chaos * 0.7) };
}

// Repouso mais apagado e batida mais forte conforme o dano: o contraste do pulso cresce.
export const restOpacity = (injury) => 0.74 - injury * 0.24;
export const pulseAmplitude = (injury) => 0.35 + injury * 1.25;

const NS = "http://www.w3.org/2000/svg";
const DEFS = `
  <filter id="veins-under" filterUnits="userSpaceOnUse" x="0" y="0" width="${VIEW.W}" height="${VIEW.H}"><feGaussianBlur stdDeviation="3.2"/></filter>
  <filter id="veins-wet" filterUnits="userSpaceOnUse" x="0" y="0" width="${VIEW.W}" height="${VIEW.H}">
    <feGaussianBlur in="SourceAlpha" stdDeviation="1.3" result="h"/>
    <feSpecularLighting in="h" surfaceScale="2.6" specularConstant=".75" specularExponent="26" lighting-color="#ffb4bd" result="s"><feDistantLight azimuth="235" elevation="52"/></feSpecularLighting>
    <feComposite in="s" in2="SourceAlpha" operator="in" result="sheen"/>
    <feComposite in="SourceGraphic" in2="sheen" operator="arithmetic" k1="0" k2="1" k3=".5" k4="0"/>
  </filter>
  <filter id="veins-wave" filterUnits="userSpaceOnUse" x="0" y="0" width="${VIEW.W}" height="${VIEW.H}"><feGaussianBlur stdDeviation="2.2"/></filter>`;

function svgPath(d, cls, width, color) {
  const p = document.createElementNS(NS, "path");
  p.setAttribute("d", d); p.setAttribute("class", cls); p.setAttribute("stroke-width", width.toFixed(2));
  if (color) p.setAttribute("stroke", color);
  return p;
}

function buildVeins(host, seed, scale) {
  host.replaceChildren();
  const beat = document.createElement("div"); beat.className = "veins-beat";
  const flush = document.createElement("div"); flush.className = "veins-flush";
  const svg = document.createElementNS(NS, "svg");
  svg.setAttribute("viewBox", `0 0 ${VIEW.W} ${VIEW.H}`); svg.setAttribute("preserveAspectRatio", "xMidYMid slice");
  svg.innerHTML = `<defs>${DEFS}</defs>`;
  const group = (filter) => { const g = document.createElementNS(NS, "g"); g.setAttribute("filter", `url(#${filter})`); svg.appendChild(g); return g; };
  const under = group("veins-under"), core = group("veins-wet"), waveLayer = group("veins-wave");
  const measure = [], waves = [];

  for (const b of generateNetwork(seed, NETWORKS.red, scale)) {
    for (const s of branchSegments(b, 4, 0.72)) {
      const u = svgPath(s.d, "vein vein-under", s.width * 2.6), c = svgPath(s.d, "vein vein-core", s.width, veinColor(s.width));
      c.style.setProperty("--o", (0.55 + Math.min(1, s.width / 3) * 0.45).toFixed(2));
      under.appendChild(u); core.appendChild(c); measure.push([u, s.t], [c, s.t]);
    }
    if (b.depth < 2) {
      const w = svgPath(smoothPath(b.pts), "vein-wave", Math.max(1.2, b.width * 0.75));
      waveLayer.appendChild(w); waves.push({ el: w, t: b.t, len: 0 });
    }
  }
  // azuis por cima das vermelhas
  for (const b of generateNetwork(seed, NETWORKS.blue, scale)) {
    for (const s of branchSegments(b, 3, 0.7)) {
      const u = svgPath(s.d, "vein vein-under-blue", s.width * 2.2), c = svgPath(s.d, "vein vein-core", s.width, veinColor(s.width, true));
      c.style.setProperty("--o", (0.5 + Math.min(1, s.width / 2) * 0.35).toFixed(2));
      under.appendChild(u); core.appendChild(c); measure.push([u, s.t], [c, s.t]);
    }
  }
  beat.append(flush, svg);
  host.appendChild(beat);
  host.classList.add("has-veins");   // sem JS fica o brilho antigo; com JS, as veias tomam o lugar
  for (const [el, t] of measure) {
    el.style.setProperty("--len", `${Math.ceil(el.getTotalLength()) + 2}px`);
    el.style.setProperty("--t", t.toFixed(3));
  }
  for (const w of waves) w.len = w.el.getTotalLength();
  return { beat, waves };
}

export function installSheetVeins(doc, win) {
  const host = doc.querySelector(".sheet-a .sheet-injury-atmosphere[data-veins-seed]");
  if (!host || typeof host.animate !== "function") return;
  const seed = Number(host.dataset.veinsSeed) || 1;
  const scale = win.innerWidth < 700 ? 0.6 : 1;   // celular: menos veias, mesmo desenho geral
  const { beat, waves } = buildVeins(host, seed, scale);
  const rnd = Math.random;
  const between = (a, b) => a + rnd() * (b - a);
  const reduced = win.matchMedia?.("(prefers-reduced-motion: reduce)");
  const still = () => Boolean(reduced?.matches) && doc.documentElement.dataset.motion !== "full";
  const readInjury = () => Math.min(1, Math.max(0, Number.parseFloat(win.getComputedStyle(host).getPropertyValue("--injury-strength")) || 0));
  let injury = readInjury(), timer = null;

  const setRest = () => { beat.style.opacity = restOpacity(injury).toFixed(3); };
  const throb = (strength, ms) => {
    const s = strength * pulseAmplitude(injury), r = restOpacity(injury);
    beat.animate([
      { opacity: r, transform: "scale(1)", filter: "brightness(1)" },
      { opacity: Math.min(1, r + 0.32 * s), transform: `scale(${1 + 0.007 * s})`, filter: `brightness(${1 + 0.42 * s}) saturate(${1 + 0.15 * s})`, offset: 0.18 },
      { opacity: r, transform: "scale(1)", filter: "brightness(1)" }
    ], { duration: ms, easing: "cubic-bezier(.3,0,.2,1)" });
  };
  // onda de sangue: um trecho mais vivo corre da raiz até a ponta de uma veia grossa já visível
  const surge = (count) => {
    const visible = waves.filter((w) => w.t + 0.12 < injury);
    for (let i = 0; i < count && visible.length; i++) {
      const w = visible.splice(Math.floor(rnd() * visible.length), 1)[0];
      const seg = between(40, 110), speed = between(260, 620);
      w.el.style.strokeDasharray = `${seg} ${w.len + seg}`;
      w.el.animate([
        { strokeDashoffset: seg, opacity: 0 },
        { opacity: between(0.35, 0.7), offset: 0.15 },
        { opacity: between(0.25, 0.5), offset: 0.7 },
        { strokeDashoffset: -w.len, opacity: 0 }
      ], { duration: (w.len + seg) / speed * 1000, delay: between(0, 180), easing: "cubic-bezier(.25,.6,.35,1)" });
    }
  };
  const tick = () => {
    if (still() || doc.hidden || injury < 0.02) { timer = win.setTimeout(tick, 800); return; }
    const plan = planBeat(injury, rnd);
    for (const t of plan.throbs) win.setTimeout(() => throb(t.strength, t.ms), t.at);
    if (plan.surges) surge(plan.surges);
    timer = win.setTimeout(tick, Math.max(320, plan.pause));
  };
  const hit = () => {
    if (still()) return;
    beat.animate([
      { opacity: 1, transform: "scale(1.02)", filter: "brightness(2.4) saturate(1.3)" },
      { opacity: restOpacity(injury), transform: "scale(1)", filter: "brightness(1)" }
    ], { duration: 750, easing: "ease-out" });
    win.setTimeout(() => surge(4), 120);
    win.clearTimeout(timer); timer = win.setTimeout(tick, 650);
  };

  setRest();
  // sheet_visuals.js troca o estilo da camada quando a Saúde muda sem recarregar
  new win.MutationObserver(() => {
    const before = injury;
    injury = readInjury(); setRest();
    if (injury > before + 0.001) hit();
  }).observe(host, { attributes: true, attributeFilter: ["style"] });
  // dano percebido no carregamento (sheet_visuals compara com a visita anterior)
  if (doc.body.dataset.sheetImpact === "damage") hit(); else tick();
}

if (typeof document !== "undefined") installSheetVeins(document, window);
