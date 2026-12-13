import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { isIgnorableBootstrapFailure, resolveBuildFile, validateBuild } from "./web_runtime_smoke.mjs";

const fixture = fs.mkdtempSync(path.join(os.tmpdir(), "cogame-web-smoke-contract-"));
try {
  for (const name of ["index.html", "index.js", "index.pck", "index.wasm", "index.audio.worklet.js", "index.audio.position.worklet.js"]) {
    fs.writeFileSync(path.join(fixture, name), "fixture\n");
  }
  assert.deepEqual(validateBuild(fixture), []);
  fs.rmSync(path.join(fixture, "index.wasm"));
  assert.deepEqual(validateBuild(fixture), ["index.wasm"]);
  fs.rmSync(path.join(fixture, "index.audio.worklet.js"));
  assert.deepEqual(validateBuild(fixture), ["index.wasm", "index.audio.worklet.js"]);
  assert.equal(resolveBuildFile(fixture, "/index.js"), path.join(fixture, "index.js"));
  assert.equal(resolveBuildFile(fixture, "/../outside.txt"), null);
  assert.equal(resolveBuildFile(fixture, "/%2e%2e/outside.txt"), null);
  assert.equal(isIgnorableBootstrapFailure("/index.wasm", "net::ERR_ABORTED"), true);
  assert.equal(isIgnorableBootstrapFailure("/index.pck", "net::ERR_ABORTED"), true);
  assert.equal(isIgnorableBootstrapFailure("/index.js", "net::ERR_ABORTED"), false);
  assert.equal(isIgnorableBootstrapFailure("/index.wasm", "net::ERR_FAILED"), false);
  console.log("WEB_RUNTIME_SMOKE_CONTRACT_OK");
} finally {
  fs.rmSync(fixture, { recursive: true, force: true });
}
