import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const source = readFileSync(new URL('../../app/javascript/draft_purposes.js', import.meta.url), 'utf8');
const { matchDraftPurposes } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

test('textarea newlines retain their saved IDs across multipart normalization', () => {
  const matches = matchDraftPurposes([{ description: 'Abrigo\nseguro\n' }], [{ id: 3, description: 'Abrigo\r\nseguro\r\n' }]);
  assert.equal(matches[0].id, 3);
});
test('existing IDs take priority even when descriptions change or repeat', () => {
  const matches = matchDraftPurposes([{ description: 'Abrigo' }, { id: 3, description: 'Abrigo' }], [
    { id: 3, description: 'Abrigo' }, { id: 4, description: 'Abrigo' }
  ]);
  assert.deepEqual(matches.map(p => p.id), [4, 3]);
});
test('unsaved error records never become identities and equal purposes keep distinct IDs', () => {
  assert.deepEqual(matchDraftPurposes([{ description: 'A' }, { description: 'A' }], [
    { id: 3, description: 'A' }, { id: 4, description: 'A' }, { id: null, description: 'A' }
  ]).map(p => p.id), [3, 4]);
  assert.deepEqual(matchDraftPurposes([{ description: '' }], []), [null]);
});
