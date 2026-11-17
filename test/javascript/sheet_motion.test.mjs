import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const source = readFileSync(new URL('../../app/javascript/sheet_motion.js', import.meta.url), 'utf8');
const { parseState, diffState, pressureTier } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

const base = { level: '5', detLevel: '3', assimLevel: '5', pressure: '2', health: '2', hp: '10', hpMarks: '5,5,0,0,0,0', xp: '8', aptitudes: '1,2,3,0,1', mutations: '2F:1', inventory: '1:1:a:9|2:3:b:7' };
const s = (over = {}) => parseState({ ...base, ...over });

test('sem mudança real não há efeito (dados atualizados iguais)', () => {
  assert.deepEqual(diffState(s(), s()), {});
});

test('Cabo de Guerra reage a mudança de Nível, nunca a gasto de pontos', () => {
  assert.deepEqual(diffState(s(), s({ assimLevel: '6', level: '6' })).tug, { det: null, assim: 'up', level: 'up' });
  assert.equal(diffState(s(), s({ detLevel: '2' })).tug.det, 'down');
  assert.equal(diffState(s(), s({ hp: '9', xp: '6' })).tug, undefined);
});

test('Pressão e Saúde indicam direção; Saúde marca só os níveis alterados', () => {
  assert.equal(diffState(s(), s({ pressure: '5' })).pressure, 'up');
  assert.equal(diffState(s(), s({ pressure: '0' })).pressure, 'down');
  const hit = diffState(s(), s({ hp: '7', hpMarks: '5,2,0,0,0,0' })).health;
  assert.equal(hit.dir, 'down');
  assert.deepEqual(hit.marks, [false, true, false, false, false, false]);
  assert.equal(diffState(s(), s({ hp: '12', hpMarks: '5,5,2,0,0,0' })).health.dir, 'up');
});

test('XP e evolução: só aptidões que subiram acendem', () => {
  const d = diffState(s(), s({ aptitudes: '1,3,3,0,1', xp: '6' }));
  assert.deepEqual(d.aptitudes, [1]);
  assert.equal(d.xp, 'down');
  assert.equal(diffState(s(), s({ aptitudes: '0,2,3,0,1' })).aptitudes, undefined);
});

test('mutação nova só aparece quando a lista cresce', () => {
  assert.deepEqual(diffState(s(), s({ mutations: '2F:1,3G:1' })).mutations, ['3G:1']);
  assert.equal(diffState(s(), s()).mutations, undefined);
  assert.equal(diffState(s({ mutations: '' }), s({ mutations: '' })).mutations, undefined);
});

test('inventário distingue adicionar, editar e remover', () => {
  const d = diffState(s(), s({ inventory: '2:4:b:7|3:1:c:1' })).inventory;
  assert.deepEqual(d, { added: ['3'], removed: ['1'], changed: ['2'] });
});

test('faixas de Pressão: 0–3, 4–6, 7–9 e 10', () => {
  assert.deepEqual([0, 3, 4, 6, 7, 9, 10].map(pressureTier), [1, 1, 2, 2, 3, 3, 4]);
});

test('sem retrato anterior não há diferença', () => {
  assert.deepEqual(diffState(null, s()), {});
});
