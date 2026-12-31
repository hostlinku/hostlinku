const MAX_PRICE_PER_MILLION = 1_000_000;
const MAX_DISPLAY_NAME_LENGTH = 200;
const CHAT_CAPABILITIES = new Set(["text", "chat", "completion", "completions"]);
const VISION_CAPABILITIES = new Set(["vision", "image-input", "multimodal", "image"]);
const VIDEO_CAPABILITIES = new Set(["video", "video-input"]);
const REASONING_CAPABILITIES = new Set(["reasoning"]);

const validLimit = n => Number.isSafeInteger(n) && n > 0;
// Prices are USD per 1M tokens. Reject negatives, non-finite values, and
// implausibly large catalog entries instead of passing them to OpenClaw.
const validPrice = n => typeof n === "number" && Number.isFinite(n) && n >= 0 && n <= MAX_PRICE_PER_MILLION;

function normalizeCapabilities(raw) {
  const caps = new Set();
  if (!Array.isArray(raw)) return caps;
  for (const value of raw) {
    if (typeof value !== "string") continue;
    const tag = value.trim().toLowerCase();
    if (tag) caps.add(tag);
  }
  return caps;
}

function hasAny(caps, values) {
  for (const value of values) if (caps.has(value)) return true;
  return false;
}

function sanitizeDisplayName(raw, fallback) {
  if (typeof raw !== "string") return fallback;
  const cleaned = raw
    .replace(/[\u0000-\u001f\u007f-\u009f\u2028\u2029]+/g, " ")
    .replace(/\s+/g, " ")
    .trim()
    .slice(0, MAX_DISPLAY_NAME_LENGTH)
    .trim();
  return cleaned || fallback;
}

export function projectRows(rows) {
  if (!Array.isArray(rows)) return [];
  const models = new Map();
  const seenIds = new Set();
  for (const row of rows) {
    if (!row || typeof row !== "object") continue;
    const { id, display_name, capabilities: rawCapabilities, context_window, max_output_tokens, base_pricing: basePricing } = row;
    if (typeof id !== "string" || !/^[a-z0-9][a-z0-9._-]{0,127}$/i.test(id)) continue;
    const idKey = id.toLowerCase();
    if (seenIds.has(idKey) || !validLimit(context_window)) continue;

    // GET /v1/models emits max_output_tokens: null when the catalog has no
    // explicit output cap. Fall back to context_window in that case, but keep
    // rejecting present non-positive or non-integer values.
    const maxOutput = max_output_tokens == null ? context_window : max_output_tokens;
    if (!validLimit(maxOutput)) continue;

    const caps = normalizeCapabilities(rawCapabilities);
    // "streaming" is not required; chat/text capability aliases are enough.
    if (!hasAny(caps, CHAT_CAPABILITIES)) continue;

    const vendor = typeof row.vendor === "string" ? row.vendor.trim().toLowerCase() : "";
    const input = ["text"];
    if (hasAny(caps, VISION_CAPABILITIES)) input.push("image");
    if (hasAny(caps, VIDEO_CAPABILITIES)) input.push("video");
    const model = {
      id,
      name: sanitizeDisplayName(display_name, id),
      api: vendor === "openai" ? "openai-responses" : "openai-completions",
      input,
      reasoning: hasAny(caps, REASONING_CAPABILITIES),
      contextWindow: context_window,
      maxTokens: Math.min(context_window, maxOutput)
    };
    if (basePricing && typeof basePricing === "object"
        && basePricing.unit === "1M_tokens" && basePricing.currency === "USD"
        && validPrice(basePricing.input) && validPrice(basePricing.output)) {
      // OpenClaw's cost schema accepts only input/output/cacheRead/cacheWrite.
      // Use Hostlinku Base Prices only (never discounted mode pricing).
      // Missing or invalid cache rates fall back to the input rate; an explicit
      // zero cache rate is preserved.
      model.cost = {
        input: basePricing.input,
        output: basePricing.output,
        cacheRead: validPrice(basePricing.cache_read) ? basePricing.cache_read : basePricing.input,
        cacheWrite: validPrice(basePricing.cache_write) ? basePricing.cache_write : basePricing.input
      };
    }
    seenIds.add(idKey);
    models.set(id, model);
  }
  return [...models.values()];
}
