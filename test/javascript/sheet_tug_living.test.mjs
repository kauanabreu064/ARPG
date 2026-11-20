import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const source = readFileSync(new URL('../../app/javascript/sheet_tug_living.js', import.meta.url), 'utf8');
const { trianglePoints, brushTriangle, inkTriangle, brushCircle, tornMask, riftPercent, readState, mulberry32 } =
  await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

test('lê os três vértices dos triângulos que o servidor desenha', () => {
  assert.deepEqual(trianglePoints('M3 3 L28 16 L3 29 Z'), [[3, 3], [28, 16], [3, 29]]);
  assert.deepEqual(trianglePoints('M53 3 L28 16 L53 29 Z'), [[53, 3], [28, 16], [53, 29]]);
  assert.equal(trianglePoints('M0 0'), null);
});

test('o traço de pincel é sempre o mesmo para a mesma semente e fica perto do triângulo original', () => {
  const pts = [[3, 3], [28, 16], [3, 29]];
  assert.equal(brushTriangle(pts, mulberry32(1)), brushTriangle(pts, mulberry32(1)));
  const coords = (brushTriangle(pts, mulberry32(2)).match(/-?\d+(\.\d+)?/g) || []).map(Number);
  for (let i = 0; i < coords.length; i += 2) {
    assert.ok(coords[i] > -1 && coords[i] < 30, `x ${coords[i]}`);
    assert.ok(coords[i + 1] > 0 && coords[i + 1] < 32, `y ${coords[i + 1]}`);
  }
});

test('a tinta fica dentro do traço', () => {
  const coords = inkTriangle([[3, 3], [28, 16], [3, 29]]).match(/-?\d+(\.\d+)?/g).map(Number);
  assert.ok(Math.min(...coords.filter((_, i) => i % 2 === 0)) > 3);
  assert.ok(Math.max(...coords.filter((_, i) => i % 2 === 0)) < 28);
});

test('círculo a pincel cabe no quadro e a borda rasgada vira uma máscara', () => {
  const coords = brushCircle(mulberry32(3), 44, true).match(/-?\d+(\.\d+)?/g).map(Number);
  for (const c of coords) assert.ok(c > 2 && c < 98);
  assert.match(tornMask(mulberry32(4)), /^url\("data:image\/svg\+xml,/);
});

test('a divisa fica no fim do território da Determinação, em % da linha', () => {
  const row = { left: 0, width: 1000 }, track = { left: 100, width: 800 };
  assert.equal(riftPercent(row, track, 6), 58);
  assert.equal(riftPercent(row, track, 0), 10);
  assert.equal(riftPercent(row, track, 10), 90);
  assert.equal(riftPercent({ left: 0, width: 0 }, track, 6), 50);
});

test('o estado vem dos atributos da seção', () => {
  assert.deepEqual(readState({ dataset: { tugDetLevel: '6', tugDet: '4', tugAsm: '3' } }), { lim: 6, det: 4, asm: 3 });
  assert.deepEqual(readState({ dataset: {} }), { lim: 0, det: 0, asm: 0 });
});
