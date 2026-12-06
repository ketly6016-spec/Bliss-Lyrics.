import test from "node:test";
import assert from "node:assert/strict";
import worker from "../src/worker.js";

test("health endpoint reports honest capability state", async () => {
  const response = await worker.fetch(new Request("https://example.test/api/health"), {});
  const body = await response.json();
  assert.equal(response.status, 200);
  assert.equal(body.ok, true);
  assert.equal(body.capabilities.musicRecognition, "not-configured");
});

test("lyrics endpoint requires track and artist", async () => {
  const response = await worker.fetch(new Request("https://example.test/api/lyrics?track=Song"), {});
  assert.equal(response.status, 400);
  assert.match((await response.json()).error, /required/);
});

test("preflight responds with CORS headers", async () => {
  const response = await worker.fetch(new Request("https://example.test/api/lyrics", {method:"OPTIONS"}), {});
  assert.equal(response.status, 204);
  assert.equal(response.headers.get("Access-Control-Allow-Origin"), "*");
});
