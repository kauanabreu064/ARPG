import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const source = readFileSync(new URL('../../app/javascript/sheet_veins.js', import.meta.url), 'utf8');
const { NETS, MYC_COLONIES, generateNet, contactAmount, asmStrength, netColor, planBeat, restOpacity, pulseAmplitude } =
  await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

const sequence = (values) => { let i = 0; return () => values[i++ % values.length]; };

test('a mesma ficha gera sempre as mesmas redes; fichas diferentes, desenhos diferentes', () => {
  for (const net of [NETS.vein, NETS.myc]) {
    assert.deepEqual(generateNet(137, net), generateNet(137, net));
    assert.notDeepEqual(generateNet(137, net).map((h) => h.pts[1]), generateNet(138, net).map((h) => h.pts[1]));
  }
});

test('veias e micélio saem de lugares diferentes', () => {
  const firstPoint = (net) => generateNet(5, net)[0].pts[0];
  assert.notDeepEqual(firstPoint(NETS.vein), firstPoint(NETS.myc));
});

test('a escala do celular desenha menos fios', () => {
  assert.ok(generateNet(42, NETS.myc, 0.6).length < generateNet(42, NETS.myc).length);
  assert.ok(generateNet(42, NETS.vein, 0.6).length < generateNet(42, NETS.vein).length);
});

test('cada fio aparece depois de onde ele nasce: limiares crescem com a distância e ficam entre 0 e 1', () => {
  for (const h of generateNet(9, NETS.myc)) {
    assert.ok(h.t0 >= 0 && h.t1 <= 1, `${h.t0} ${h.t1}`);
    assert.ok(h.t1 >= h.t0);
    for (const [, , t] of h.forks) assert.ok(t >= h.t0 && t <= h.t1 + 1e-9);
  }
  const roots = generateNet(9, NETS.myc).filter((h) => h.depth === 0);
  assert.ok(Math.min(...roots.map((h) => h.t0)) === 0, 'a primeira colônia começa no nível mais baixo');
});

test('o centro da tela (onde está o texto) nunca é atravessado', () => {
  const cx = 800, cy = 900 * 0.46;
  for (const net of [NETS.vein, NETS.myc]) for (const h of generateNet(3, net)) {
    for (const [x, y] of h.pts.slice(0, -1)) assert.ok(Math.hypot(x - cx, y - cy) >= net.hole);
  }
});

test('veias perto de uma colônia de micélio podem ser tomadas; longe, não', () => {
  const [x, y] = MYC_COLONIES[0];
  assert.ok(contactAmount([x - 40, y + 40]) > 0.8);
  assert.equal(contactAmount([800, 480]), 0);
});

test('força do micélio: zero sem Assimilação, um começo no nível 1, tudo no 10', () => {
  assert.equal(asmStrength(0), 0);
  assert.ok(asmStrength(1) > 0 && asmStrength(1) < 0.05);
  assert.equal(asmStrength(10), 1);
  assert.ok(asmStrength(6) > asmStrength(5));
});

test('micélio é roxo e veia é vermelha', () => {
  const [r, g, b] = netColor('myc', 0.5).match(/\d+/g).map(Number);
  assert.ok(b > r && b > g);
  const [r2, g2, b2] = netColor('vein', 0.5).match(/\d+/g).map(Number);
  assert.ok(r2 > g2 && r2 > b2);
});

test('pulso: mais dano deixa o repouso mais apagado e a batida mais forte', () => {
  assert.ok(restOpacity(1) < restOpacity(0));
  assert.ok(pulseAmplitude(1) > pulseAmplitude(0.2) * 2);
});

test('batidas variam: falha, arritmia, espasmo e batida comum', () => {
  assert.equal(planBeat(1, sequence([0])).kind, 'skip');
  const flutter = planBeat(1, sequence([0.2, 0.5]));
  assert.equal(flutter.kind, 'flutter');
  assert.ok(flutter.throbs.length >= 3);
  assert.equal(planBeat(1, sequence([0.35, 0.5])).kind, 'spasm');
  const common = planBeat(0.3, sequence([0.9, 0.5]));
  assert.equal(common.kind, 'beat');
  assert.ok(common.pause > 0);
});
