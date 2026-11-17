import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const source = readFileSync(new URL('../../app/javascript/aptitude_panel.js', import.meta.url), 'utf8');
const { buildAptitudePanel, kindFor } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

function node(tag) {
  return {
    tag, className: '', textContent: '', dataset: {}, attrs: {}, children: [],
    setAttribute(k, v) { this.attrs[k] = v; },
    append(...items) { for (const item of items) this.children.push(typeof item === 'string' ? { tag: '#text', textContent: item, children: [] } : item); },
  };
}
const doc = { createElement: node, createTextNode: (text) => ({ tag: '#text', textContent: text, children: [] }) };
const flat = (n) => [n, ...n.children.flatMap(flat)];
const text = (n) => flat(n).map((x) => x.textContent).join(' | ');

const instinct = { name: 'Percepção', page: 48, description: 'Rege a capacidade sensorial.', levels: ['Distraída', 'Atenta', 'Aguçada', 'Sutil', 'Onisciente'], instinct: true, current: 3, explanations: ['a', 'b', 'c', 'd', 'e'] };
const learned = { name: 'Erudição', page: 50, description: 'História e cultura.', levels: ['Leiga', 'Informada', 'Estudante', 'Erudita', 'Mentora', 'Mestra'], instinct: false, current: 2 };

test('o painel do Instinto mostra tipo, d6, nível atual e a escala de 1 a 5', () => {
  const { dialog } = buildAptitudePanel(doc, instinct, 'instinct');
  assert.equal(dialog.dataset.kind, 'instinct');
  assert.match(text(dialog), /Instinto · d6/);
  assert.match(text(dialog), /Percepção/);
  const levels = flat(dialog).filter((n) => (n.className || '').split(' ')[0] === 'apt-level');
  assert.equal(levels.length, 5);
  assert.equal(levels.filter((n) => (n.className || '').includes('is-current')).length, 1);
  assert.equal(flat(dialog).filter((n) => n.className === 'apt-level-num').map((n) => n.textContent).join(''), '12345');
  assert.equal(flat(dialog).filter((n) => (n.className || '').includes('apt-evolve')).length, 0);
});

test('Conhecimentos e Práticas usam d10, escala de 0 a 5 e mostram o custo de evolução', () => {
  const { dialog } = buildAptitudePanel(doc, learned, 'knowledge');
  assert.match(text(dialog), /Conhecimento · d10/);
  assert.equal(flat(dialog).filter((n) => n.className === 'apt-level-num').map((n) => n.textContent).join(''), '012345');
  assert.match(text(dialog), /nível 3 custa 6 XP/);
  const maxed = buildAptitudePanel(doc, { ...learned, current: 5 }, 'practice').dialog;
  assert.match(text(maxed), /Prática · d10/);
  assert.match(text(maxed), /Nível máximo alcançado/);
});

test('kindFor lê a categoria da coluna e cai em Instinto quando desconhecida', () => {
  const trigger = (color) => ({ closest: () => ({ dataset: { aptitudeColor: color } }) });
  assert.equal(kindFor(trigger('practice')), 'practice');
  assert.equal(kindFor(trigger('outra')), 'instinct');
  assert.equal(kindFor({ closest: () => null }), 'instinct');
});
