import assert from "node:assert/strict";
import { test } from "node:test";
import { portraitPlacement } from "../../app/javascript/portrait_crop.js";

test("portrait framing fills the 7:9 preview and clamps dragging to image edges", () => {
  const wide = portraitPlacement(1600, 900);
  assert.equal(wide.drawHeight, 1080);
  assert.ok(wide.left < 0);
  assert.equal(wide.top, 0);

  const moved = portraitPlacement(1600, 900, 1, 9999, -9999);
  assert.equal(moved.left, 0);
  assert.equal(moved.top, 0);

  const zoomed = portraitPlacement(840, 1080, 2, -9999, 9999);
  assert.equal(zoomed.left, 840 - zoomed.drawWidth);
  assert.equal(zoomed.top, 0);
});
