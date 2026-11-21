// Fundo vivo da ficha "Arquivo Biológico": duas redes no mesmo traço, desenhadas atrás de tudo.
//  · veias (dano): vermelhas, saem das laterais e de baixo, surgem conforme a Saúde cai e batem num ritmo irregular;
//  · micélio (Assimilação): roxo, nasce em colônias nos cantos e se espalha em frentes circulares conforme o nível.
// As duas disputam espaço: perto das colônias as veias vão ficando violeta (tomadas) conforme o nível sobe.
// Cada trecho tem um limiar (--t) e aparece quando o dano (--injury) ou a Assimilação (--asm) passa dele.

export const VIEW = { W: 1600, H: 900 };
const { W, H } = VIEW;

export function mulberry32(a) {
  return () => {
    a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}

// Curva suave por pontos médios (quadráticas), entre os índices i0 e i1.
export function smoothPath(pts, i0 = 0, i1 = pts.length - 1) {
  const f = (n) => n.toFixed(1);
  let d = `M${f(pts[i0][0])} ${f(pts[i0][1])}`;
  for (let i = i0; i < i1; i++) {
    const p0 = pts[i - 1] || pts[i], p1 = pts[i], p2 = pts[i + 1], p3 = pts[i + 2] || p2;
    d += ` C${f(p1[0] + (p2[0] - p0[0]) / 6)} ${f(p1[1] + (p2[1] - p0[1]) / 6)} ${f(p2[0] - (p3[0] - p1[0]) / 6)} ${f(p2[1] - (p3[1] - p1[1]) / 6)} ${f(p2[0])} ${f(p2[1])}`;
  }
  return d;
}

// Colônias: [x, y, nível (0..1) em que começam a crescer].
export const MYC_COLONIES = [[W + 20, -30, 0], [-30, H + 20, 0.07], [W * 0.78, H + 30, 0.28], [-30, H * 0.18, 0.42], [W * 0.42, -30, 0.58], [W + 30, H * 0.72, 0.7]];
export const VEIN_COLONIES = [[-30, H * 0.5, 0], [W + 30, H * 0.56, 0.04], [W * 0.22, H + 30, 0.22], [W * 0.82, H + 30, 0.36], [-30, H * 0.08, 0.52], [W + 30, H * 0.1, 0.66]];
const BASE = { W, H, reach: 1250, pad: 120, hole: 120, len: [9, 9], fan: 7, spread: 2.3, minW: 0.35, blur: 2.2, sporeSpread: 14 };
export const NETS = {
  myc: { ...BASE, salt: 31337, budget: 64, wobble: 0.32, fork: 0.2, width: [1.9, 0.6], nodes: 1, nodeR: [1.1, 1.6], spores: 0.3, flowSpeed: [7, 6], colonies: MYC_COLONIES },
  vein: { ...BASE, salt: 49297, budget: 60, wobble: 0.42, fork: 0.18, width: [2.6, 0.8], nodes: 0.55, nodeR: [1.2, 1.4], spores: 0.15, flowSpeed: [3.5, 3], colonies: VEIN_COLONIES, contact: MYC_COLONIES, contactR: 470 }
};

// Hifas que saem de cada colônia em leque, quase retas, bifurcando em ângulo agudo. O limiar de cada trecho cresce
// com a distância percorrida desde a colônia: a rede avança como uma frente.
export function generateNet(seed, net = NETS.myc, scale = 1) {
  const rng = mulberry32(seed * 7919 + net.salt), out = [];
  const cx = net.W / 2, cy = net.H * 0.46;
  net.colonies.forEach(([ox, oy, start], ci) => {
    const span = (1 - start) * 0.97, ph = rng() * 5;
    const tAt = (dist) => start + Math.min(1, dist / net.reach) * span;
    let budget = Math.round((net.budget - ci * 4) * scale);
    function hypha(x, y, a, w, dist, depth) {
      if (budget-- <= 0) return;
      const pts = [[x, y]], forks = []; let d = dist;
      const steps = 10 + Math.floor(rng() * 12) - depth * 2;
      for (let i = 0; i < steps; i++) {
        a += (rng() - 0.5) * net.wobble;
        const len = net.len[0] + rng() * net.len[1];
        x += Math.cos(a) * len; y += Math.sin(a) * len; d += len; pts.push([x, y]);
        if (x < -net.pad || x > net.W + net.pad || y < -net.pad || y > net.H + net.pad) break;
        if (Math.hypot(x - cx, y - cy) < net.hole) break;   // o centro, onde está o texto, nunca é coberto
        if (depth < 6 && i > 1 && rng() < net.fork) forks.push([x, y, a + (rng() < 0.5 ? -1 : 1) * (0.45 + rng() * 0.5), w * 0.72, d, depth + 1]);
      }
      if (pts.length < 3) return;
      out.push({ pts, w, depth, ph, t0: tAt(dist), t1: tAt(d), d0: dist / net.reach, d1: d / net.reach, forks: forks.map((f) => [f[0], f[1], tAt(f[4])]) });
      forks.forEach((f) => hypha(...f));
    }
    const inward = Math.atan2(cy - oy, cx - ox), n = Math.max(3, Math.round((net.fan + rng() * 3) * scale));
    for (let k = 0; k < n; k++) hypha(ox, oy, inward + (k / (n - 1) - 0.5) * net.spread + (rng() - 0.5) * 0.2, net.width[0] + rng() * net.width[1], 0, 0);
  });
  return out;
}

// O quanto um ponto de veia está ao alcance do micélio (0..1): perto de colônias que nascem cedo, mais.
export function contactAmount([x, y], colonies = MYC_COLONIES, radius = 470) {
  const c = Math.max(0, ...colonies.map(([cx, cy, start]) => (1 - Math.hypot(x - cx, y - cy) / radius) * (1 - start * 0.5)));
  return Math.min(1, c * 1.25);
}

// Nível de Assimilação (0–10) → força do micélio (0..1). O nível 1 já mostra um começo nos cantos.
export const asmStrength = (level) => (level <= 0 ? 0 : Math.min(1, (Math.min(level, 10) - 1) / 9 * 0.97 + 0.03));

// Cores: troncos escuros e saturados, pontas claras.
export function netColor(kind, k) {
  return kind === "myc"
    ? `rgb(${Math.round(200 - k * 70)} ${Math.round(171 - k * 70)} ${Math.round(235 - k * 45)})`
    : `rgb(${Math.round(224 - k * 90)} ${Math.round(70 - k * 46)} ${Math.round(84 - k * 50)})`;
}

// Batimento das veias: base mais rápida e mais caótica com o dano; às vezes falha, dispara ou dá espasmo.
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

// Monta uma rede dentro de `host` (camada fixa do fundo). Devolve o elemento que bate (veias) ou respira (micélio).
function buildNet(doc, host, kind, seed, scale) {
  const net = NETS[kind], rng = mulberry32(seed + 5), id = `sg-${kind}-soft`;
  const svg = doc.createElementNS(NS, "svg");
  svg.setAttribute("viewBox", `0 0 ${W} ${H}`); svg.setAttribute("preserveAspectRatio", "xMidYMid slice");
  svg.innerHTML = `<defs><filter id="${id}" filterUnits="userSpaceOnUse" x="0" y="0" width="${W}" height="${H}"><feGaussianBlur stdDeviation="${net.blur}"/></filter></defs><g filter="url(#${id})"></g><g></g><g></g><g></g>`;
  const [under, core, glow, nodes] = svg.querySelectorAll("g"), measure = [];
  const path = (d, cls, w) => { const p = doc.createElementNS(NS, "path"); p.setAttribute("d", d); p.setAttribute("class", cls); p.setAttribute("stroke-width", w.toFixed(2)); return p; };
  const dot = (x, y, r, t, cls = "sg-node") => {
    const c = doc.createElementNS(NS, "circle");
    c.setAttribute("cx", x.toFixed(1)); c.setAttribute("cy", y.toFixed(1)); c.setAttribute("r", r.toFixed(1)); c.setAttribute("class", cls); c.style.setProperty("--t", t.toFixed(3));
    nodes.appendChild(c);
  };
  for (const h of generateNet(seed, net, scale)) {
    const n = h.pts.length - 1, chunks = Math.min(3, n);
    for (let c = 0; c < chunks; c++) {
      const i0 = Math.floor(c * n / chunks), i1 = Math.floor((c + 1) * n / chunks), u = c / chunks;
      const d = smoothPath(h.pts, i0, i1), w = Math.max(net.minW, h.w * (1 - 0.55 * u)), t = h.t0 + (h.t1 - h.t0) * u;
      const k = Math.min(1, (w - net.minW) / (net.width[0] + net.width[1] - net.minW));
      const cp = path(d, "sg-hy sg-core", w); cp.style.setProperty("--o", (0.45 + k * 0.45).toFixed(2));
      if (net.contact) {
        const amount = contactAmount(h.pts[Math.floor((i0 + i1) / 2)], net.contact, net.contactR);
        cp.style.setProperty("--vc", netColor(kind, k)); cp.style.setProperty("--c", amount.toFixed(2)); cp.classList.add("sg-takeable");
        if (amount > 0.5 && rng() < 0.3) { const [ex, ey] = h.pts[i1]; dot(ex, ey, 0.8 + rng() * 1.1, t + 0.03, "sg-node sg-taken"); }
      } else cp.setAttribute("stroke", netColor(kind, k));
      const up = path(d, "sg-hy sg-under", w * 2.4);
      under.appendChild(up); core.appendChild(cp); measure.push([up, t], [cp, t]);
      if (h.depth < 3) {
        const g = path(d, "sg-glow", w * 1.3);
        g.style.setProperty("--t", t.toFixed(3)); g.style.setProperty("--d", (h.d0 + (h.d1 - h.d0) * u).toFixed(3)); g.style.setProperty("--ph", `${h.ph.toFixed(2)}s`);
        glow.appendChild(g);
      }
    }
    if (h.depth === 0 && rng() < 0.55) {
      const f = path(smoothPath(h.pts), "sg-flow", 1.4);
      f.style.setProperty("--t", h.t1.toFixed(3)); f.style.setProperty("--fd", `${(net.flowSpeed[0] + rng() * net.flowSpeed[1]).toFixed(1)}s`); f.style.setProperty("--ph", `${(-rng() * 9).toFixed(1)}s`);
      glow.appendChild(f);
    }
    for (const [x, y, t] of h.forks) if (rng() < net.nodes) dot(x, y, net.nodeR[0] + rng() * net.nodeR[1], t + 0.02);
    if (h.depth >= 2 && rng() < net.spores) {
      const [x, y] = h.pts[h.pts.length - 1];
      for (let s = 0; s < 4; s++) dot(x + (rng() - 0.5) * net.sporeSpread, y + (rng() - 0.5) * net.sporeSpread, net.nodeR[0] * 0.55 + rng() * net.nodeR[1] * 0.6, Math.min(0.99, h.t1 + 0.08), "sg-node sg-spore");
    }
  }
  const beat = doc.createElement("div"); beat.className = "sg-beat";
  const tint = doc.createElement("div"); tint.className = "sg-tint";
  beat.append(tint, svg);
  host.replaceChildren(beat);
  host.classList.add("sg-net", kind === "myc" ? "is-myc" : "is-vein");
  for (const [el, t] of measure) { el.style.setProperty("--len", `${Math.ceil(el.getTotalLength()) + 2}px`); el.style.setProperty("--t", t.toFixed(3)); }
  return beat;
}

export function installSheetVeins(doc, win) {
  const veinsHost = doc.querySelector(".sheet-a .sheet-injury-atmosphere[data-veins-seed]");
  const growthHost = doc.querySelector(".sheet-a .sheet-assimilation-growth[data-growth-seed]");
  if (!veinsHost || typeof veinsHost.animate !== "function") return;
  const seed = Number(veinsHost.dataset.veinsSeed) || 1;
  const scale = win.innerWidth < 700 ? 0.6 : 1;   // celular: menos fios, mesmo desenho geral

  // Força do micélio no <body>, para as veias também saberem onde foram tomadas.
  const syncAsm = () => { if (growthHost) doc.body.style.setProperty("--asm-strength", win.getComputedStyle(growthHost).getPropertyValue("--asm-strength").trim() || "0"); };
  if (growthHost) {
    const net = doc.createElement("div"); net.className = "sg-myc-layer";
    const cool = doc.createElement("div"); cool.className = "sg-cool";
    growthHost.replaceChildren(cool, net);
    buildNet(doc, net, "myc", seed * 17 + 5, scale);
    syncAsm();
    // a ficha troca o painel depois de cada ação; a camada fica, só o estilo (nível) é copiado da página nova
    doc.addEventListener("sheet:state-updated", (event) => {
      const next = event.detail?.page?.querySelector(".sheet-assimilation-growth");
      if (next) { growthHost.setAttribute("style", next.getAttribute("style")); syncAsm(); }
    });
  }

  const beat = buildNet(doc, veinsHost, "vein", seed * 31 + 1, scale);
  veinsHost.classList.add("has-veins");   // sem JS fica o brilho antigo; com JS, as veias tomam o lugar
  const rnd = Math.random;
  const reduced = win.matchMedia?.("(prefers-reduced-motion: reduce)");
  const still = () => Boolean(reduced?.matches) && doc.documentElement.dataset.motion !== "full";
  const readInjury = () => Math.min(1, Math.max(0, Number.parseFloat(win.getComputedStyle(veinsHost).getPropertyValue("--injury-strength")) || 0));
  let injury = readInjury(), timer = null;

  // o dano também vai para o <body>: o micélio recua um pouco quando as veias estão fortes
  const setRest = () => { beat.style.opacity = restOpacity(injury).toFixed(3); doc.body.style.setProperty("--injury-now", injury.toFixed(3)); };
  const throb = (strength, ms) => {
    const s = strength * pulseAmplitude(injury), r = restOpacity(injury);
    beat.animate([
      { opacity: r, transform: "scale(1)", filter: "brightness(1)" },
      { opacity: Math.min(1, r + 0.32 * s), transform: `scale(${1 + 0.007 * s})`, filter: `brightness(${1 + 0.42 * s}) saturate(${1 + 0.15 * s})`, offset: 0.18 },
      { opacity: r, transform: "scale(1)", filter: "brightness(1)" }
    ], { duration: ms, easing: "cubic-bezier(.3,0,.2,1)" });
  };
  const tick = () => {
    if (still() || doc.hidden || injury < 0.02) { timer = win.setTimeout(tick, 800); return; }
    const plan = planBeat(injury, rnd);
    for (const t of plan.throbs) win.setTimeout(() => throb(t.strength, t.ms), t.at);
    timer = win.setTimeout(tick, Math.max(320, plan.pause));
  };
  const hit = () => {
    if (still()) return;
    beat.animate([
      { opacity: 1, transform: "scale(1.02)", filter: "brightness(2.4) saturate(1.3)" },
      { opacity: restOpacity(injury), transform: "scale(1)", filter: "brightness(1)" }
    ], { duration: 750, easing: "ease-out" });
    win.clearTimeout(timer); timer = win.setTimeout(tick, 650);
  };

  setRest();
  // sheet_visuals.js troca o estilo da camada quando a Saúde muda sem recarregar
  new win.MutationObserver(() => {
    const before = injury;
    injury = readInjury(); setRest();
    if (injury > before + 0.001) hit();
  }).observe(veinsHost, { attributes: true, attributeFilter: ["style"] });
  // dano percebido no carregamento (sheet_visuals compara com a visita anterior)
  if (doc.body.dataset.sheetImpact === "damage") hit(); else tick();
}

if (typeof document !== "undefined") installSheetVeins(document, window);
