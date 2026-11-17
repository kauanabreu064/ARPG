import test from "node:test";
import assert from "node:assert/strict";
import { matches, normalize } from "../../app/javascript/list_filter.js";

test("normalize removes accents and case", () => {
  assert.equal(normalize("  Lança de SUCATA "), "lanca de sucata");
});

test("matches filters by every word, ignoring accents", () => {
  assert.equal(matches("Lança de sucata — Artefato", "pending", "lanca artefato", "all"), true);
  assert.equal(matches("Lança de sucata", "pending", "faca", "all"), false);
});

test("matches filters by status", () => {
  assert.equal(matches("Faca", "approved", "", "pending"), false);
  assert.equal(matches("Faca", "pending", "", "pending"), true);
  assert.equal(matches("Faca", "approved", "", "all"), true);
});
