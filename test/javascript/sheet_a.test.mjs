import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const source = readFileSync(new URL('../../app/javascript/sheet_a.js', import.meta.url), 'utf8');
const { installSheetA, readLevel } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

function fixture({ level = '5' } = {}) {
  const handlers = {};
  const props = new Map();
  const main = { dataset: { level }, offsetWidth: 0, style: { setProperty: (k, v) => props.set(k, v) } };
  const marker = { current: null };
  const doc = {
    location: { pathname: '/ficha' },
    getElementById: (id) => (id === 'ficha' ? main : null),
    querySelector: () => marker.current,
    addEventListener: (type, handler) => { handlers[type] = handler; },
  };
  installSheetA(doc);
  return { doc, handlers, main, marker, props };
}

test('carregar a ficha nunca dispara a reação, mesmo que o nível tenha mudado desde a última visita', () => {
  assert.equal(fixture({ level: '5' }).main.dataset.shift, undefined);
  assert.equal(fixture({ level: '9' }).main.dataset.shift, undefined);
});

test('subir ou descer de nível dispara a reação certa; mesmo nível não dispara', () => {
  for (const [from, to, expected] of [['4', '5', 'up'], ['5', '6', 'up'], ['8', '9', 'up'], ['9', '8', 'down']]) {
    const { handlers, main, marker } = fixture({ level: from });
    marker.current = { dataset: { level: to, health: '3', pressure: '2' } };
    handlers['sheet:state-updated']();
    assert.equal(main.dataset.shift, expected, `${from}→${to}`);
  }
  const { handlers, main, marker } = fixture({ level: '5' });
  marker.current = { dataset: { level: '5', health: '3', pressure: '2' } };
  handlers['sheet:state-updated']();
  assert.equal(main.dataset.shift, undefined);
});

test('atualização inline copia o novo nível para a página e reage à queda', () => {
  const { handlers, main, marker, props } = fixture({ level: '8' });
  marker.current = { dataset: { level: '6', health: '3', pressure: '2' } };
  handlers['sheet:state-updated']();
  assert.equal(main.dataset.level, '6');
  assert.equal(main.dataset.health, '3');
  assert.equal(props.get('--lv'), '6');
  assert.equal(main.dataset.shift, 'down');
});

test('readLevel ignora marcadores inválidos', () => {
  assert.equal(readLevel({ querySelector: () => null }), null);
  assert.equal(readLevel({ querySelector: () => ({ dataset: { level: 'x' } }) }), null);
});

const { installMotionToggle } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

function motionFixture({ reduced, saved }) {
  const root = { dataset: {} };
  const handlers = {};
  const attrs = {};
  const button = { hidden: true, setAttribute: (k, v) => { attrs[k] = v; }, addEventListener: (type, fn) => { handlers[type] = fn; } };
  const store = new Map(saved ? [['arpg-motion', saved]] : []);
  const doc = { documentElement: root, querySelector: () => button };
  installMotionToggle(doc, { matchMedia: () => ({ matches: reduced }) }, { getItem: (k) => store.get(k) ?? null, setItem: (k, v) => store.set(k, v) });
  return { root, button, handlers, attrs, store };
}

test('o botão de movimento só aparece quando o sistema pede movimento reduzido', () => {
  assert.equal(motionFixture({ reduced: false }).button.hidden, true);
  assert.equal(motionFixture({ reduced: true }).button.hidden, false);
});

test('ligar o movimento completo é lembrado e pode ser desligado', () => {
  const { root, handlers, attrs, store } = motionFixture({ reduced: true });
  handlers.click();
  assert.equal(root.dataset.motion, 'full');
  assert.equal(attrs['aria-pressed'], 'true');
  assert.equal(store.get('arpg-motion'), 'full');
  handlers.click();
  assert.equal(root.dataset.motion, undefined);
  assert.equal(store.get('arpg-motion'), 'auto');
});

test('a escolha salva é aplicada logo ao abrir a ficha', () => {
  assert.equal(motionFixture({ reduced: true, saved: 'full' }).root.dataset.motion, 'full');
});
