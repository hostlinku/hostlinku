# Hostlinku

**A faster inference stack for the agentic era.**

OpenAI- and Anthropic-compatible inference APIs for coding agents and production workloads.

[Website](https://hostlinku.com/) · [Models & Pricing](https://hostlinku.com/pricing) · [Documentation](https://docs.hostlinku.com/) · [Console](https://console.hostlinku.cloud/) · [Status](https://status.hostlinku.com/)

## One API, three service modes

- **Priority** — high-throughput GPU inference for latency-sensitive coding and agentic workflows.
- **Performance** — resilient inference with automatic failover for production workloads.
- **Serverless** — on-demand capacity for variable traffic and background jobs.

Use one Hostlinku API key and choose from the models returned by `/v1/models`. The selected model determines its available service mode.

## Quickstart

Set your API key locally:

```sh
export HOSTLINKU_API_KEY="your_api_key"
```

Send an OpenAI-compatible Chat Completions request:

```sh
curl https://api.hostlinku.com/v1/chat/completions \
  -H "Authorization: Bearer $HOSTLINKU_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "deepseek-v4-1-flash-hyper",
    "messages": [{"role": "user", "content": "Hello from Hostlinku"}]
  }'
```

Hostlinku also supports Anthropic Messages and Responses API workflows. See the [API documentation](https://docs.hostlinku.com/) for endpoints, capabilities, and integration guides.

## Built for agentic workflows

- Drop-in endpoints for Claude Code, Codex CLI, OpenCode, Cursor, Cline, and Roo Code.
- Reasoning, tool calling, prompt caching, structured output, and multimodal input where supported by the selected model.
- Prepaid, pay-as-you-go billing with no monthly commitment.

## Open-source resources

| Repository | Purpose |
| --- | --- |
| [Setup installers](./setup) | Public installers for OpenCode, Claude Code, Codex, OpenClaw, Hermes Agent, and Pi. |
| [OpenCode starter](https://github.com/hostlinku/hostlinku-opencode-starter) | OpenCode plugin and configuration generator using Hostlinku Base Prices. |
| [Model catalog CLI](https://github.com/hostlinku/hostlinku-model-catalog) | Compare live pricing, capabilities, and limits across all service modes without an API key. |
| [Python quickstart](https://github.com/hostlinku/hostlinku-python-quickstart) | List models and send your first API request using only the Python standard library. |
| [Streaming chat demo](https://github.com/hostlinku/hostlinku-streaming-chat) | Minimal Node.js SSE chat example with server-side API key handling. |
| [Prompt cache lab](https://github.com/hostlinku/hostlinku-prompt-cache-lab) | Inspect prompt-cache usage across Chat Completions, Responses, and Anthropic Messages. |

## Connect

Follow Hostlinku on [X](https://x.com/Hostlinku), [LinkedIn](https://www.linkedin.com/company/hostlinku), [Instagram](https://www.instagram.com/hostlinku/), or join the [Discord community](https://discord.gg/CgBrKrBxHU).
