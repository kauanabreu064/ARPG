import test from 'node:test';
import assert from 'node:assert/strict';
import { campSkeletonHtml, historySkeletonHtml, errorHtml, diffReserves, readReserves } from '../../app/javascript/camp_motion.js';

test('o esqueleto do Acampamento segue a estrutura real: refúgio, 12 reservas, anotações e habitantes', () => {
  const html = campSkeletonHtml();
  assert.match(html, /camp-base-overview/);
  assert.equal((html.match(/class="camp-reserve"/g) || []).length, 12);
  assert.match(html, /camp-shared-notes/);
  assert.match(html, /camp-inhabitants/);
  assert.match(html, /role="status"/);
  assert.doesNotMatch(html, /Preparando/);
});

test('o esqueleto do Histórico é só placeholder: sem texto de registros inventados', () => {
  const html = historySkeletonHtml();
  assert.match(html, /history-entry/);
  assert.equal(html.replace(/<[^>]+>/g, '').trim(), '');
});

test('erros oferecem tentar novamente com o gancho certo para cada tela', () => {
  assert.match(errorHtml('camp'), /data-camp-retry/);
  assert.match(errorHtml('history'), /data-history-retry/);
  assert.match(errorHtml('camp'), /role="alert"/);
});

test('só reservas que realmente mudaram recebem destaque, com a direção certa', () => {
  const before = { water: 3, food: 5, fuel: 2 };
  assert.deepEqual(diffReserves(before, { water: 4, food: 5, fuel: 1 }), { water: 'up', fuel: 'down' });
  assert.deepEqual(diffReserves(before, { ...before }), {});
  assert.deepEqual(diffReserves({}, { water: 4 }), {});
});

test('readReserves lê inputs ou texto', () => {
  const tile = (key, value, asInput) => ({ dataset: { campResource: key }, querySelector: (s) => (s === 'input' ? (asInput ? { value } : null) : { textContent: ` ${value} ` }) });
  const root = { querySelectorAll: () => [tile('water', '7', true), tile('food', '2', false)] };
  assert.deepEqual(readReserves(root), { water: 7, food: 2 });
});
