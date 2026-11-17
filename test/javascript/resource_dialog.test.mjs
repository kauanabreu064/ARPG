import test from 'node:test';
import assert from 'node:assert/strict';
import { parseAmount, amountLimit, clampAmount, confirmLabel, pipCells } from '../../app/javascript/resource_dialog.js';

test('a quantidade digitada aceita só dígitos e vazio vira nulo', () => {
  assert.equal(parseAmount('12'), 12);
  assert.equal(parseAmount('a3b'), 3);
  assert.equal(parseAmount(''), null);
  assert.equal(parseAmount('1234567'), 123456);
});

test('limites: gastar até o atual, recuperar até o máximo', () => {
  assert.equal(amountLimit(-1, 18, 24), 18);
  assert.equal(amountLimit(1, 18, 24), 6);
  assert.equal(amountLimit(1, 24, 24), 0);
  assert.equal(amountLimit(-1, 0, 5), 0);
  assert.equal(amountLimit(-1, NaN, 5), 0);
});

test('a quantidade nunca sai de 1 até o limite', () => {
  assert.equal(clampAmount(null, 5), 1);
  assert.equal(clampAmount(0, 5), 1);
  assert.equal(clampAmount(99, 5), 5);
  assert.equal(clampAmount(3, 5), 3);
  assert.equal(clampAmount(3, 0), 1);
});

test('o botão principal descreve a operação escolhida', () => {
  assert.equal(confirmLabel('health_points', -1, 5), 'Sofrer 5 de dano');
  assert.equal(confirmLabel('health_points', 1, 1), 'Recuperar 1 ponto');
  assert.equal(confirmLabel('determination_points', -1, 2), 'Gastar 2 pontos');
  assert.equal(confirmLabel('assimilation_points', 1, 3), 'Recuperar 3 pontos');
});

test('reserva de pontos: uma célula por ponto do Nível, com antes e depois', () => {
  const cells = pipCells('determination', 4, 2, 5, null);
  assert.equal(cells.length, 5);
  assert.deepEqual(cells.map((c) => c.cur), [1, 1, 1, 1, 0]);
  assert.deepEqual(cells.map((c) => c.tgt), [1, 1, 0, 0, 0]);
});

test('reserva de Saúde: seis níveis proporcionais aos pontos', () => {
  const cells = pipCells('health', 18, 13, 24, 4);
  assert.equal(cells.length, 6);
  assert.deepEqual(cells.map((c) => c.cur), [1, 1, 1, 1, 0.5, 0]);
  assert.deepEqual(cells.map((c) => c.tgt), [1, 1, 1, 0.25, 0, 0]);
});
