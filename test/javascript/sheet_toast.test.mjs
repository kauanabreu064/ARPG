import test from 'node:test';
import assert from 'node:assert/strict';
import { toastDuration } from '../../app/javascript/sheet_toast.js';

test('avisos de erro ficam mais tempo que os informativos e o tempo cresce com o texto', () => {
  assert.ok(toastDuration('alert', 'x') > toastDuration('notice', 'x'));
  assert.ok(toastDuration('notice', 'a'.repeat(100)) > toastDuration('notice', 'a'));
  assert.ok(toastDuration('notice', 'a'.repeat(1000)) <= 5000 + 160 * 20);
});
