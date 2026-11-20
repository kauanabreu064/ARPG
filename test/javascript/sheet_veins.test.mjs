import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const source = readFileSync(new URL('../../app/javascript/sheet_veins.js', import.meta.url), 'utf8');
const { NETWORKS, generateNetwork, branchSegments, planBeat, restOpacity, pulseAmplitude, veinColor } =
  await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

const sequence = (values) => { let i = 0; return () => values[i++ % values.length]; };

test('a mesma ficha gera sempre as mesmas veias; fichas diferentes, desenhos diferentes', () => {
  const a = generateNetwork(137), b = generateNetwork(137), c = generateNetwork(138);
  assert.deepEqual(a, b);
  assert.notDeepEqual(a.map((x) => x.pts[0]), c.map((x) => x.pts[0]));
});

test('respeita o limite de galhos e a escala reduzida do celular', () => {
  assert.ok(generateNetwork(42, NETWORKS.red).length <= NETWORKS.red.max);
  assert.ok(generateNetwork(42, NETWORKS.blue, 0.6).length <= Math.round(NETWORKS.blue.max * 0.6));
});

test('galhos filhos só aparecem depois do tronco (limiar de dano maior)', () => {
  const branches = generateNetwork(7);
  const roots = branches.filter((b) => b.depth === 0);
  assert.ok(roots.length >= NETWORKS.red.roots[0]);
  for (const b of branches) assert.ok(b.t >= NETWORKS.red.t[0] && b.t < 2);
  const minChild = Math.min(...branches.filter((b) => b.depth > 0).map((b) => b.t));
  assert.ok(minChild > NETWORKS.red.t[0]);
});

test('trechos afinam da raiz à ponta e aparecem em sequência', () => {
  const [branch] = generateNetwork(9);
  const segs = branchSegments(branch, 4, 0.72);
  for (let i = 1; i < segs.length; i++) {
    assert.ok(segs[i].width < segs[i - 1].width);
    assert.ok(segs[i].t > segs[i - 1].t);
  }
});

test('veias azuis têm tom azul e vermelhas, tom vermelho', () => {
  const [r, g, b] = veinColor(1.5, true).match(/\d+/g).map(Number);
  assert.ok(b > r && b > g);
  const [r2, , b2] = veinColor(4).match(/\d+/g).map(Number);
  assert.ok(r2 > b2);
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

test('ferimento grave acelera o coração', () => {
  const calm = planBeat(0.1, sequence([0.99, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5]));
  const critical = planBeat(0.95, sequence([0.99, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5]));
  assert.ok(critical.pause < calm.pause);
});
