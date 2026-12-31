#!/usr/bin/env bash
(
  set -eu
  if ! command -v pi >/dev/null; then
    command -v npm >/dev/null || { echo 'Install Node.js 22.19+ with npm first.' >&2; exit 1; }
    npm install --global --engine-strict --ignore-scripts @earendil-works/pi-coding-agent@1.11.0
  fi
  command -v pi >/dev/null || { echo 'Pi missing from PATH. Restart your terminal and try again.' >&2; exit 1; }
  version=$(pi --version)
  if [[ ! $version =~ ^1\.([0-9]+)\. ]] || (( BASH_REMATCH[1] < 11 )); then
    echo 'Pi coding agent 1.11 or later in the 1.x series required.' >&2
    exit 1
  fi
  dir=${PI_CODING_AGENT_DIR:-"$HOME/.pi/agent"}/extensions
  file="$dir/hostlinku.ts"
  extension=$(cat <<'TS'
export default function (pi) {
  pi.registerProvider("hostlinku", {
    name: "Hostlinku",
    baseUrl: "https://api.hostlinku.com/v1",
    api: "openai-completions",
    apiKey: "$HOSTLINKU_API_KEY",
    models: [{
      type: "chat", id: "deepseek-v4-1-flash", name: "DeepSeek V4.1 Flash",
      reasoning: true, input: ["text", "image"], contextWindow: 1048576, maxTokens: 393216,
      cost: { input: 0.15, output: 0.6, cacheRead: 0.003, cacheWrite: 0 }
    }]
  })
}
TS
)
  umask 077
  mkdir -p "$dir"
  if [[ -L $file || -e $file ]]; then
    if [[ -L $file || ! -f $file || $(cat "$file") != "$extension" ]]; then
      echo "Existing Pi extension left unchanged: $file" >&2
      exit 1
    fi
  else
    set -C
    printf '%s\n' "$extension" > "$file"
  fi
  echo 'Open or restart Pi. Use /login > Hostlinku to enter your API key, then /model.'
)
