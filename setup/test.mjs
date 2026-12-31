import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { gunzipSync } from "node:zlib";

const base = (process.env.SETUP_URL || "http://127.0.0.1:18457").replace(/\/+$/, "");

function contentType(res) {
  const value = res.headers.get("content-type");
  assert.ok(value, "missing content-type header");
  return value.split(";")[0].trim().toLowerCase();
}

function assertSecurityHeaders(res, label = "") {
  assert.equal(res.headers.get("x-content-type-options"), "nosniff", `${label} nosniff`);
  assert.equal(res.headers.get("cache-control"), "no-store", `${label} no-store`);
  const server = res.headers.get("server");
  assert.ok(server === null || server === "nginx", `${label} unexpected Server header: ${server}`);
}

function checkFile(path, file, type) {
  test(path, async () => {
    const res = await fetch(base + path, { redirect: "error" });
    assert.equal(res.status, 200);
    assert.equal(contentType(res), type);
    assertSecurityHeaders(res, path);
    const expected = await readFile(new URL(file, import.meta.url));
    assert.ok(Buffer.from(await res.arrayBuffer()).equals(expected), "unexpected response body");
  });
}

test("Root links to Getting Started", async () => {
  const res = await fetch(base + "/", { redirect: "manual" });
  assert.equal(res.status, 200);
  assert.equal(contentType(res), "text/plain");
  assertSecurityHeaders(res, "/");
  assert.equal((await res.text()).trim(), "https://docs.hostlinku.com/getting-started#tool-setup");
});

for (const slug of ["opencode", "claudecode", "codex", "openclaw", "hermes", "pi"]) {
  for (const ext of ["sh", "ps1"]) {
    const file = slug + "." + ext;
    checkFile("/" + file, file, "text/plain");
  }
}

const deniedPaths = [
  "/Dockerfile",
  "/default.conf",
  "/.env",
  "/.dockerignore",
  "/.gitattributes",
  "/README.md",
  "/missing.sh",
  "/hostlinku/",
  "/hostlinku/index.js",
  "/hostlinku/models.js",
  "/hostlinku/package.json",
  "/hostlinku/openclaw.plugin.json",
  "/openclaw.test.sh",
  "/test.mjs",
  "/catalog.test.mjs",
  "/codex.ps1.bak",
  "/Codex.sh",
  "/codex.sh/",
  "/openclaw-hostlinku.tgz/",
];
for (const path of deniedPaths) {
  test(path, async () => {
    const res = await fetch(base + path, { redirect: "manual" });
    assert.equal(res.status, 404, `${path} should be 404`);
    assertSecurityHeaders(res, path);
  });
}

test("Encoded traversal is rejected", async () => {
  for (const path of ["/..%2fDockerfile", "/%2e%2e%2fDockerfile", "/..%2fdefault.conf"]) {
    const res = await fetch(base + path, { redirect: "manual" });
    assert.ok([400, 404].includes(res.status), `${path} returned ${res.status}`);
    assertSecurityHeaders(res, path);
  }
});

test("Query strings do not bypass routing", async () => {
  const root = await fetch(base + "/?source=test", { redirect: "manual" });
  assert.equal(root.status, 200);
  assert.equal(contentType(root), "text/plain");
  assertSecurityHeaders(root, "/?source=test");
  assert.equal((await root.text()).trim(), "https://docs.hostlinku.com/getting-started#tool-setup");

  const script = await fetch(base + "/codex.sh?download=1", { redirect: "manual" });
  assert.equal(script.status, 200);
  assert.equal(contentType(script), "text/plain");
  assertSecurityHeaders(script, "/codex.sh?download=1");
  const expectedScript = await readFile(new URL("./codex.sh", import.meta.url));
  assert.ok(Buffer.from(await script.arrayBuffer()).equals(expectedScript), "unexpected script body");

  const missing = await fetch(base + "/missing.sh?download=1", { redirect: "manual" });
  assert.equal(missing.status, 404);
  assertSecurityHeaders(missing, "/missing.sh?download=1");

  const archive = await fetch(base + "/openclaw-hostlinku.tgz?download=1", { redirect: "manual" });
  assert.equal(archive.status, 200);
  assert.equal(contentType(archive), "application/gzip");
  assertSecurityHeaders(archive, "/openclaw-hostlinku.tgz?download=1");
});

function cString(block, offset, length) {
  const slice = block.subarray(offset, offset + length);
  const end = slice.indexOf(0);
  return slice.subarray(0, end === -1 ? slice.length : end).toString("utf8");
}

function parseOctal(block, offset, length) {
  const text = cString(block, offset, length).trim();
  assert.match(text, /^[0-7]*$/, `invalid tar octal field: ${JSON.stringify(text)}`);
  return text ? parseInt(text, 8) : 0;
}

function parseTar(buffer) {
  const entries = [];
  let offset = 0;
  while (offset + 512 <= buffer.length) {
    const header = buffer.subarray(offset, offset + 512);
    if (header.every((byte) => byte === 0)) break;

    const storedChecksum = parseOctal(header, 148, 8);
    let checksum = 0;
    for (let i = 0; i < 512; i += 1) {
      checksum += i >= 148 && i < 156 ? 0x20 : header[i];
    }
    assert.equal(checksum, storedChecksum, "invalid tar header checksum");

    const name = cString(header, 0, 100);
    const prefix = cString(header, 345, 500);
    const fullName = prefix ? `${prefix}/${name}` : name;
    const size = parseOctal(header, 124, 12);
    const typeByte = header[156];
    const type = typeByte === 0 || typeByte === 0x30 ? "file" : typeByte === 0x35 ? "dir" : String.fromCharCode(typeByte);
    const dataStart = offset + 512;
    assert.ok(dataStart + size <= buffer.length, `truncated tar entry: ${fullName}`);
    entries.push({
      name: fullName,
      type,
      mode: parseOctal(header, 100, 8),
      uid: parseOctal(header, 108, 8),
      gid: parseOctal(header, 116, 8),
      mtime: parseOctal(header, 136, 12),
      data: Buffer.from(buffer.subarray(dataStart, dataStart + size)),
    });
    offset = dataStart + Math.ceil(size / 512) * 512;
  }
  return entries;
}

test("OpenClaw provider archive", async () => {
  const res = await fetch(base + "/openclaw-hostlinku.tgz", { redirect: "error" });
  assert.equal(res.status, 200);
  assert.equal(contentType(res), "application/gzip");
  assertSecurityHeaders(res, "/openclaw-hostlinku.tgz");

  const entries = parseTar(gunzipSync(Buffer.from(await res.arrayBuffer())));
  const expectedFiles = ["index.js", "models.js", "package.json", "openclaw.plugin.json"];
  const expectedNames = ["hostlinku/", ...expectedFiles.map((file) => "hostlinku/" + file)].sort();
  const actualNames = entries.map((entry) => entry.name);
  assert.equal(actualNames.length, new Set(actualNames).size, "duplicate tar members");
  assert.deepEqual([...actualNames].sort(), expectedNames);

  const dir = entries.find((entry) => entry.name === "hostlinku/");
  assert.equal(dir.type, "dir");
  assert.equal(dir.mode, 0o755);
  assert.equal(dir.uid, 0);
  assert.equal(dir.gid, 0);

  for (const file of expectedFiles) {
    const entry = entries.find((item) => item.name === "hostlinku/" + file);
    assert.ok(entry, `missing tar member: ${file}`);
    assert.equal(entry.type, "file");
    assert.equal(entry.mode, 0o644);
    assert.equal(entry.uid, 0);
    assert.equal(entry.gid, 0);
    assert.equal(entry.mtime, 1577836800, `non-deterministic mtime: ${file}`);
    const expected = await readFile(new URL("./hostlinku/" + file, import.meta.url));
    assert.ok(entry.data.equals(expected), `unexpected archive bytes: ${file}`);
  }
});
