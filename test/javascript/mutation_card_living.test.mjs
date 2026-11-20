import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const source = readFileSync(new URL('../../app/javascript/mutation_card_living.js', import.meta.url), 'utf8');
const { seedFor, growthSvg, rimSvg, membraneSvg, perimeter, mulberry32 } =
  await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

test('a mesma carta gera sempre o mesmo desenho; cartas diferentes, desenhos diferentes', () => {
  assert.equal(seedFor('7F'), seedFor('7F'));
  assert.notEqual(seedFor('7F'), seedFor('8F'));
  assert.equal(growthSvg('F', seedFor('7F'), 'a'), growthSvg('F', seedFor('7F'), 'a'));
  assert.notEqual(growthSvg('F', seedFor('7F'), 'a'), growthSvg('F', seedFor('8F'), 'a'));
});

test('cada naipe cresce do seu jeito', () => {
  const veins = growthSvg('F', 1, 'a'), roots = growthSvg('G', 1, 'b'), cells = growthSvg('H', 1, 'c'), mist = growthSvg('I', 1, 'd');
  assert.match(veins, /class="lv-flow"/);   // sangue correndo
  assert.match(roots, /class="lv-flow"/);   // seiva correndo
  assert.match(cells, /class="lv-drift"/);  // células derivando
  assert.match(cells, /class="lv-jiggle"/); // núcleos tremendo
  assert.match(mist, /class="lv-wander"/);  // névoa à deriva
  assert.match(mist, /class="lv-spore"/);   // esporos subindo
});

test('os gradientes de cada carta têm id próprio (várias cartas na mesma página)', () => {
  const svg = growthSvg('I', 1, 'lv42');
  assert.match(svg, /id="lv42-mist"/);
  assert.match(svg, /url\(#lv42-mist\)/);
  assert.doesNotMatch(svg, /id="(?!lv42-)/);
});

test('nenhum naipe usa filtro SVG: com dezenas de cartas na página eles apagavam a arte', () => {
  for (const suit of ['F', 'G', 'H', 'I']) assert.doesNotMatch(growthSvg(suit, 7, 'x'), /<filter|filter="/);
});

test('cada pedaço da mutação tem um limiar de aparecimento entre 0 e o degrau máximo', () => {
  const thresholds = [...growthSvg('F', 3, 'a').matchAll(/--t:([\d.]+)/g)].map((m) => Number(m[1]));
  assert.ok(thresholds.length > 20);
  for (const t of thresholds) assert.ok(t >= 0 && t < 1.5);
  assert.ok(Math.min(...thresholds) < 0.3, 'o primeiro degrau já mostra alguma mutação');
});

test('borda-membrana fecha o contorno e traz o detalhe do naipe', () => {
  const pts = perimeter(3, 15, 120, mulberry32(1), 0.8);
  assert.equal(pts.length, 120);
  for (const [x, y] of pts) { assert.ok(x > -2 && x < 302); assert.ok(y > -2 && y < 442); }
  assert.match(rimSvg('F', 1), /rim-detail/);
  assert.match(rimSvg('G', 1), /rim-knot/);
  assert.match(rimSvg('H', 1), /rim-bead/);
  assert.match(rimSvg('I', 1), /rim-dot/);
  assert.match(membraneSvg(1), /mb-edge/);
});
