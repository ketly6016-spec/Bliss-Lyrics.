import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";

test("web player contains local audio and synchronized lyric controls", () => {
  const html = readFileSync(new URL("../public/index.html", import.meta.url), "utf8");
  assert.match(html, /id="audioFile"/);
  assert.match(html, /id="player"/);
  assert.match(html, /function parseLRC/);
  assert.match(html, /addEventListener\("timeupdate"/);
});

test("web frontend JavaScript parses without syntax errors", () => {
  const html = readFileSync(new URL("../public/index.html", import.meta.url), "utf8");
  const match = html.match(/<script>([\s\S]*?)<\/script>/);
  assert.ok(match, "frontend script exists");
  assert.doesNotThrow(() => new vm.Script(match[1]));
});
