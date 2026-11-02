import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const source = readFileSync(new URL('../../app/javascript/submission_guard.js', import.meta.url), 'utf8');
const { installSubmissionGuard } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));

function fixture(method = 'post') {
  const callbacks = new Map();
  const win = { addEventListener(type, handler, capture = false) {
    const list = callbacks.get(type) || [];
    list.push({ handler, capture }); callbacks.set(type, list);
  } };
  const doc = { addEventListener: win.addEventListener, createElement() {
    return { remove() { this.parent.hidden = this.parent.hidden.filter(x => x !== this); } };
  } };
  const submitter = { tagName: 'BUTTON', disabled: false, name: 'complete', value: 'true', innerHTML: '<span>Concluir criação</span>' };
  const alreadyDisabled = { tagName: 'INPUT', disabled: true };
  const form = { tagName: 'FORM', method, hidden: [], attrs: new Map(), classList: { add() {}, remove() {} },
    querySelectorAll: () => [submitter, alreadyDisabled],
    append(field) { field.parent = this; this.hidden.push(field); },
    setAttribute(key, value) { this.attrs.set(key, value); }, removeAttribute(key) { this.attrs.delete(key); } };
  function emit(type, prevented = false) {
    const event = { target: form, submitter, defaultPrevented: prevented,
      preventDefault() { this.defaultPrevented = true; }, stopImmediatePropagation() { this.stopped = true; } };
    for (const { handler } of (callbacks.get(type) || []).toSorted((a, b) => Number(b.capture) - Number(a.capture))) {
      handler(event); if (event.stopped) break;
    }
    return event;
  }
  installSubmissionGuard(doc, win);
  return { form, submitter, alreadyDisabled, emit };
}

test('rapid repeated submission is blocked before another handler can send it', () => {
  const f = fixture();
  assert.equal(f.emit('submit').defaultPrevented, false);
  assert.equal(f.submitter.disabled, true);
  assert.equal(f.form.attrs.get('aria-busy'), 'true');
  const duplicate = f.emit('submit');
  assert.equal(duplicate.defaultPrevented, true);
  assert.equal(duplicate.stopped, true);
  assert.equal(f.form.hidden.length, 1);
});

test('selected action is preserved even though native submission omits disabled controls', () => {
  const f = fixture(); f.emit('submit');
  assert.equal(f.form.hidden[0].name, 'complete');
  assert.equal(f.form.hidden[0].value, 'true');
});

test('going back restores buttons and removes the temporary action field', () => {
  const f = fixture(); f.emit('submit'); f.emit('pageshow');
  assert.equal(f.submitter.disabled, false);
  assert.equal(f.alreadyDisabled.disabled, true);
  assert.equal(f.submitter.innerHTML, '<span>Concluir criação</span>');
  assert.equal(f.form.attrs.has('aria-busy'), false);
  assert.equal(f.form.hidden.length, 0);
  assert.equal(f.emit('submit').defaultPrevented, false);
});

test('GET forms and AJAX or validation-cancelled forms retain their own behavior', () => {
  const get = fixture('get'); get.emit('submit'); get.emit('submit');
  assert.equal(get.submitter.disabled, false);
  const ajax = fixture(); ajax.emit('submit', true);
  assert.equal(ajax.submitter.disabled, false);
  assert.equal(ajax.form.hidden.length, 0);
  assert.equal(ajax.emit('submit').defaultPrevented, false);
});
