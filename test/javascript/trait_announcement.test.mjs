import test from "node:test";
import assert from "node:assert/strict";
import { traitAnnouncement } from "../../app/javascript/trait_announcement.js";

test("announces unlocked and locked characteristics in one sentence each", () => {
  assert.equal(traitAnnouncement([ "Piloto" ], []), "Característica disponível: Piloto.");
  assert.equal(traitAnnouncement([], [ "Ágil", "Robusto" ]), "Características indisponíveis: Ágil, Robusto.");
  assert.equal(traitAnnouncement([ "Piloto" ], [ "Ágil" ]), "Característica disponível: Piloto. Característica indisponível: Ágil.");
});

test("long lists are summarized instead of read in full", () => {
  assert.equal(traitAnnouncement([ "A", "B", "C", "D", "E" ], []), "Características disponíveis: A, B, C e mais 2.");
});

test("nothing changed means nothing to announce", () => {
  assert.equal(traitAnnouncement([], []), "");
});
