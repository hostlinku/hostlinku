import assert from "node:assert/strict";
import test from "node:test";
import { projectRows } from "./hostlinku/models.js";

const row = {
  id: "example-v1", display_name: "Example V1", vendor: "OpenAI",
  context_window: 8000, max_output_tokens: 16000,
  capabilities: ["text", "streaming", "vision", "reasoning"],
  base_pricing: { currency: "USD", unit: "1M_tokens", input: 1, output: 4, cache_read: 0.05, cache_write: 1.25 },
  pricing: { currency: "USD", unit: "1M_tokens", input: 0.5, output: 2, cache_read: 0.025, cache_write: 0.625 }
};

const single = overrides => projectRows([{ ...row, ...overrides }])[0];
const without = key => {
  const copy = { ...row };
  delete copy[key];
  return copy;
};

test("maps limits, pricing in USD per million, reasoning and vision", () => {
  assert.deepEqual(projectRows([row]), [{
    id: row.id, name: "Example V1", api: "openai-responses", input: ["text", "image"],
    contextWindow: 8000, maxTokens: 8000, reasoning: true,
    cost: { input: 1, output: 4, cacheRead: 0.05, cacheWrite: 1.25 }
  }]);
});

test("uses Hostlinku Base Prices for cost and ignores discounted mode pricing", () => {
  const model = single({
    id: "deepseek-v4-1-flash-hyper",
    display_name: "DeepSeek V4.1 Flash Hyper",
    vendor: "DeepSeek",
    capabilities: ["text", "streaming", "vision", "reasoning"],
    base_pricing: {
      currency: "USD", unit: "1M_tokens",
      input: 0.42, output: 1.65, cache_read: 0.0083
    },
    pricing: {
      currency: "USD", unit: "1M_tokens",
      input: 0.21, output: 0.83, cache_read: 0.0042
    }
  });
  assert.deepEqual(model.cost, { input: 0.42, output: 1.65, cacheRead: 0.0083, cacheWrite: 0.42 });
});

test("maps GLM-5.3 Flash Hyper Fast video and video-input capabilities", () => {
  for (const videoTag of ["video", "video-input"]) {
    const model = single({
      id: "glm-5-3-flash-hyper",
      display_name: "GLM-5.3 Flash Hyper Fast",
      vendor: "Zhipu",
      capabilities: ["text", "streaming", "vision", videoTag, "reasoning"]
    });
    assert.deepEqual(model.input, ["text", "image", "video"]);
  }
  assert.deepEqual(single({ capabilities: ["text", "streaming", "vision"] }).input, ["text", "image"]);
});

test("new catalog replaces old results without assuming vision or reasoning", () => {
  const next = { ...row, id: "new", display_name: "", vendor: "Other", capabilities: ["text", "streaming"], base_pricing: null };
  assert.equal(projectRows([row, next]).length, 2);
  assert.deepEqual(projectRows([next]), [{
    id: "new", name: "new", api: "openai-completions", input: ["text"],
    contextWindow: 8000, maxTokens: 8000, reasoning: false
  }]);
});

test("rejects malformed rows and duplicate IDs", () => {
  assert.deepEqual(projectRows([null, {}, ...[
    { id: "../bad" }, { id: "bad/name" }, { capabilities: [] },
    { context_window: 0 }, { max_output_tokens: -1 }
  ].map(o => ({ ...row, ...o })), row, row]), projectRows([row]));
});

test("falls back to context window when max_output_tokens is null or absent", () => {
  assert.equal(single({ max_output_tokens: null }).maxTokens, 8000);
  assert.equal(projectRows([without("max_output_tokens")])[0].maxTokens, 8000);
  assert.equal(single({ max_output_tokens: 16000 }).maxTokens, 8000);
  assert.deepEqual(projectRows([
    { ...row, max_output_tokens: 0 },
    { ...row, max_output_tokens: -5 },
    { ...row, max_output_tokens: 1.5 },
    { ...row, max_output_tokens: "100" }
  ]), []);
});

test("accepts chat/text capability aliases without streaming and normalizes case", () => {
  for (const capabilities of [["text"], ["chat"], ["completion"], ["TEXT", "Vision", "Reasoning"], [" Chat ", "VISION"]]) {
    const model = single({ capabilities });
    assert.ok(model, `expected ${JSON.stringify(capabilities)} to be accepted`);
    assert.equal(model.api, "openai-responses");
  }
  const mixed = single({ capabilities: ["TEXT", "VISION", "REASONING"] });
  assert.deepEqual(mixed.input, ["text", "image"]);
  assert.equal(mixed.reasoning, true);
  const chat = single({ capabilities: ["Chat"] });
  assert.deepEqual(chat.input, ["text"]);
  assert.equal(chat.reasoning, false);
  assert.deepEqual(projectRows([
    { ...row, id: "stream-only", capabilities: ["streaming"] },
    { ...row, id: "null-caps", capabilities: null },
    { ...row, id: "string-caps", capabilities: "text" },
    { ...row, id: "object-caps", capabilities: { 0: "text" } },
    { ...row, id: "mixed-values", capabilities: ["text", null, 42] }
  ]).map(model => model.id), ["mixed-values"]);
});

test("maps vendor case-insensitively and sanitizes display names", () => {
  for (const vendor of ["openai", "OpenAI", " OPENAI "]) {
    assert.equal(single({ vendor }).api, "openai-responses");
  }
  for (const vendor of ["Other", "openai-compatible", "", null, 123]) {
    assert.equal(single({ vendor }).api, "openai-completions");
  }
  assert.equal(single({ display_name: "  Foo\u0000\n\tBar  " }).name, "Foo Bar");
  const longName = single({ display_name: "A".repeat(250) }).name;
  assert.equal(longName.length, 200);
  assert.equal(longName, "A".repeat(200));
  assert.equal(single({ display_name: "\n\t\u0007" }).name, row.id);
  assert.equal(single({ display_name: 42 }).name, row.id);
});

test("validates pricing bounds, preserves zero cache rates, and falls back cache rates", () => {
  const zeroCache = single({ base_pricing: { ...row.base_pricing, cache_read: 0, cache_write: 0 } });
  assert.deepEqual(zeroCache.cost, { input: 1, output: 4, cacheRead: 0, cacheWrite: 0 });

  const fallback = single({ base_pricing: { unit: "1M_tokens", currency: "USD", input: 2, output: 6 } });
  assert.deepEqual(fallback.cost, { input: 2, output: 6, cacheRead: 2, cacheWrite: 2 });

  const nulls = single({
    base_pricing: { unit: "1M_tokens", currency: "USD", input: 2, output: 6, cache_read: null, cache_write: null }
  });
  assert.deepEqual(nulls.cost, { input: 2, output: 6, cacheRead: 2, cacheWrite: 2 });

  const invalidCache = single({ base_pricing: { ...row.base_pricing, cache_read: -1, cache_write: Infinity } });
  assert.deepEqual(invalidCache.cost, { input: 1, output: 4, cacheRead: 1, cacheWrite: 1 });

  const hugeCache = single({ base_pricing: { ...row.base_pricing, cache_read: 1_000_001, cache_write: "0.5" } });
  assert.deepEqual(hugeCache.cost, { input: 1, output: 4, cacheRead: 1, cacheWrite: 1 });

  const maxBoundary = single({
    base_pricing: {
      unit: "1M_tokens", currency: "USD", input: 1_000_000, output: 0,
      cache_read: 1_000_000, cache_write: 0
    }
  });
  assert.deepEqual(maxBoundary.cost, {
    input: 1_000_000, output: 0, cacheRead: 1_000_000, cacheWrite: 0
  });
});

test("omits cost for unsupported units/currencies and invalid prices", () => {
  const noCost = overrides => {
    const model = single(overrides);
    assert.ok(model);
    assert.equal("cost" in model, false);
  };
  noCost({ base_pricing: { ...row.base_pricing, unit: "1K_tokens" } });
  noCost({ base_pricing: { ...row.base_pricing, currency: "IDR" } });
  noCost({ base_pricing: { ...row.base_pricing, input: -1 } });
  noCost({ base_pricing: { ...row.base_pricing, input: Infinity } });
  noCost({ base_pricing: { ...row.base_pricing, input: 1_000_001 } });
  noCost({ base_pricing: { ...row.base_pricing, output: NaN } });
  noCost({ base_pricing: { ...row.base_pricing, output: "4" } });
  noCost({ base_pricing: null });
  noCost({ base_pricing: "invalid" });
  // Discounted mode pricing must never be used as cost when Base Prices absent.
  noCost({ base_pricing: null, pricing: row.pricing });
});

test("rejects case-insensitive duplicate IDs while keeping the first original ID", () => {
  const rows = [
    { ...row, id: "Dup-Model", display_name: "First" },
    { ...row, id: "dup-model", display_name: "Second" },
    { ...row, id: "DUP-MODEL", display_name: "Third" }
  ];
  assert.deepEqual(projectRows(rows).map(model => [model.id, model.name]), [["Dup-Model", "First"]]);

  const retry = projectRows([
    { ...row, id: "retry", capabilities: ["streaming"] },
    { ...row, id: "retry", display_name: "Valid" }
  ]);
  assert.deepEqual(retry.map(model => model.name), ["Valid"]);
});

test("returns an empty catalog for non-array rows input", () => {
  for (const input of [undefined, null, "rows", 42, {}, { length: 1, 0: row }]) {
    assert.deepEqual(projectRows(input), []);
  }
});
