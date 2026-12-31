# Hostlinku Setup

Public installer sources for using Hostlinku with OpenCode, Claude Code, Codex, OpenClaw, Hermes Agent, and Pi.

The scripts are served from **[setup.hostlinku.com](https://setup.hostlinku.com/)**. You do not need to clone this repository to install a tool.

## Install

Review the script before running it. You can open the corresponding URL in a browser or download it first.

| Tool | Bash / macOS / Linux | PowerShell / Windows |
| --- | --- | --- |
| OpenCode | `curl -fsSL https://setup.hostlinku.com/opencode.sh \| bash` | `irm https://setup.hostlinku.com/opencode.ps1 \| iex` |
| Claude Code | `curl -fsSL https://setup.hostlinku.com/claudecode.sh \| bash` | `irm https://setup.hostlinku.com/claudecode.ps1 \| iex` |
| Codex | `curl -fsSL https://setup.hostlinku.com/codex.sh \| bash` | `irm https://setup.hostlinku.com/codex.ps1 \| iex` |
| OpenClaw | `curl -fsSL https://setup.hostlinku.com/openclaw.sh \| bash` | `irm https://setup.hostlinku.com/openclaw.ps1 \| iex` |
| Hermes Agent | `curl -fsSL https://setup.hostlinku.com/hermes.sh \| bash` | `irm https://setup.hostlinku.com/hermes.ps1 \| iex` |
| Pi | `curl -fsSL https://setup.hostlinku.com/pi.sh \| bash` | `irm https://setup.hostlinku.com/pi.ps1 \| iex` |

To review a script before execution, download it instead of piping it directly to a shell:

```sh
curl -fsSLO https://setup.hostlinku.com/opencode.sh
less opencode.sh
bash opencode.sh
```

```powershell
Invoke-WebRequest https://setup.hostlinku.com/opencode.ps1 -OutFile opencode.ps1
notepad opencode.ps1
.\opencode.ps1
```

See the [Getting Started guide](https://docs.hostlinku.com/getting-started#tool-setup) for authentication and tool-specific instructions.

## Model pricing metadata

OpenCode, OpenClaw, and Pi model cost metadata uses **Hostlinku Base Prices** for every model:

- OpenCode is pinned to [`hostlinku-opencode-starter` `v0.1.4`](https://github.com/hostlinku/hostlinku-opencode-starter/releases/tag/v0.1.4), which reads `base_pricing` from `GET /v1/models`.
- OpenClaw reads `base_pricing` for all catalog models and omits cost metadata when it is unavailable or invalid.
- Pi's static `deepseek-v4-1-flash` metadata is aligned with Base Prices.

Discounted mode prices in `pricing` are never used as a fallback for cost metadata. Priority pricing shown in the UI and charged by billing is unchanged.

Claude Code, Codex, and Hermes Agent do not define model cost metadata in their installers.

## Repository contents

- `*.sh` and `*.ps1` — installers for the six supported tools.
- `hostlinku/` — OpenClaw provider plugin source.
- `Dockerfile` and `default.conf` — static nginx distribution image.
- `catalog.test.mjs` — OpenClaw catalog projection tests.
- `test.mjs` — HTTP and OpenClaw archive integration tests.
- `openclaw.test.sh` — end-to-end OpenClaw installer test.

## Local verification

Requires Node.js 22 or newer.

```sh
node --test catalog.test.mjs
bash -n opencode.sh claudecode.sh codex.sh openclaw.sh hermes.sh pi.sh openclaw.test.sh
```

Build and test the distribution image:

```sh
docker build -t hostlinku-setup .
docker run --rm -d --name hostlinku-setup-test -p 127.0.0.1:18457:80 hostlinku-setup
SETUP_URL=http://127.0.0.1:18457 node --test test.mjs
docker stop hostlinku-setup-test
```

## Security

Do not commit API keys, `.env` files, credentials, or deployment configuration. The public scripts and image contain no Hostlinku credentials. Report security concerns through [Hostlinku security guidance](https://docs.hostlinku.com/legals/security).

## Links

[Website](https://hostlinku.com/) · [Documentation](https://docs.hostlinku.com/) · [Models](https://hostlinku.com/pricing) · [Console](https://console.hostlinku.cloud/) · [Status](https://status.hostlinku.com/)

## License

[MIT](LICENSE)
