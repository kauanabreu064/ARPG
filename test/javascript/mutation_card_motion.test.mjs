import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const source = readFileSync(new URL('../../app/javascript/mutation_card_motion.js', import.meta.url), 'utf8');
const { installMutationCardMotion } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));
function fixture() {
  const handlers = {};
  const properties = new Map();
  const card = { dataset: {mutationPalette: "113 166 125"}, style: { setProperty: (k,v) => properties.set(k,v), removeProperty: k => properties.delete(k) },
    closest: () => card, contains: target => target === card || target?.parent === card,
    getBoundingClientRect: () => ({left:0,top:0,width:300,height:500}) };
  const pageProperties = new Map();
  const body = {dataset: {}, style: {setProperty: (k,v) => pageProperties.set(k,v)}};
  installMutationCardMotion({ body, addEventListener: (type, handler) => { handlers[type] = handler; } });
  return { card, handlers, properties, body, pageProperties };
}
test('mouse entry lifts, pointer position tilts, and leaving removes all motion state', () => {
  const { card, handlers, properties, body, pageProperties } = fixture();
  handlers.pointerover({target:card,pointerType:'mouse',relatedTarget:null});
  assert.equal(card.dataset.cardRaised, 'true');
  assert.equal(body.dataset.mutationAtmosphere, 'true');
  assert.equal(pageProperties.get('--active-mutation-rgb'), '113 166 125');
  handlers.pointermove({target:card,pointerType:'mouse',clientX:300,clientY:0});
  assert.equal(properties.get('--card-tilt-x'), '10.00deg');
  assert.equal(properties.get('--card-tilt-y'), '7.00deg');
  assert.equal(properties.get('--glare-x'), '100.0%');
  assert.equal(properties.get('--glare-y'), '0.0%');
  assert.equal(properties.get('--shadow-x'), '-16.0px');
  assert.equal(properties.get('--shadow-y'), '8.0px');
  handlers.pointerout({target:card,relatedTarget:null});
  assert.equal(card.dataset.cardRaised, undefined);
  assert.equal(properties.size, 0);
  assert.equal(body.dataset.mutationAtmosphere, undefined);
});
test('moving between children does not lower the card and touch does not stick hover', () => {
  const { card, handlers } = fixture();
  handlers.pointerover({target:card,pointerType:'touch',relatedTarget:null});
  assert.equal(card.dataset.cardRaised, undefined);
  handlers.pointerover({target:card,pointerType:'mouse',relatedTarget:null});
  handlers.pointerout({target:card,relatedTarget:{parent:card}});
  assert.equal(card.dataset.cardRaised, 'true');
  handlers.pointercancel({target:card});
  assert.equal(card.dataset.cardRaised, undefined);
});

test('keyboard focus illuminates the page and leaving the card restores it', () => {
  const { card, handlers, body } = fixture();
  handlers.focusin({target:card});
  assert.equal(body.dataset.mutationAtmosphere, 'true');
  handlers.focusout({target:card, relatedTarget:null});
  assert.equal(body.dataset.mutationAtmosphere, undefined);
});
