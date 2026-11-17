import test from 'node:test';
import assert from 'node:assert/strict';
import { firstNumber, changeKind, pressureTier } from '../../app/javascript/session_bar_logic.js';

test('lê o primeiro número do valor exibido', () => {
  assert.equal(firstNumber('18 / 24'), 18);
  assert.equal(firstNumber('— / 5'), 5);
  assert.equal(firstNumber('—'), null);
});

test('só há reação quando o valor realmente muda; a primeira leitura nunca anima', () => {
  assert.equal(changeKind(undefined, 5), null);
  assert.equal(changeKind(5, 5), null);
  assert.equal(changeKind(5, 4), 'down');
  assert.equal(changeKind(4, 5), 'up');
  assert.equal(changeKind(null, 3), null);
});

test('faixas da Pressão para o destaque proporcional', () => {
  assert.deepEqual([0, 3, 4, 6, 7, 9, 10, 12].map(pressureTier), [1, 1, 2, 2, 3, 3, 4, 4]);
});
