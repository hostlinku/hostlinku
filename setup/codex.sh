#!/usr/bin/env bash
(
  set -eu
  if ! command -v codex >/dev/null; then
    command -v npm >/dev/null || { echo 'Install Node.js with npm first.' >&2; exit 1; }
    npm install --global @openai/codex@0.170.0
  fi
  command -v codex >/dev/null || { echo 'Codex missing from PATH. Restart your terminal and retry.' >&2; exit 1; }
  version=$(codex --version)
  if [[ ! $version =~ ^codex-cli\ ([0-9]+)\.([0-9]+)\. ]] ||
     (( BASH_REMATCH[1] == 0 && BASH_REMATCH[2] < 134 )); then
    echo 'Upgrade Codex CLI to 0.134.0 or newer first.' >&2
    exit 1
  fi
  dir=${CODEX_HOME:-"$HOME/.codex"}
  file="$dir/hostlinku.config.toml"
  profile=$(cat <<'TOML'
model = "gpt-6-3-astra"
model_provider = "hostlinku"

[model_providers.hostlinku]
name = "Hostlinku"
base_url = "https://api.hostlinku.com/v1"
env_key = "HOSTLINKU_API_KEY"
wire_api = "responses"
TOML
)
  umask 077
  mkdir -p "$dir"
  if [[ -L $file || -e $file ]]; then
    if [[ -L $file || ! -f $file || $(tr -d '\r' < "$file") != "$profile" ]]; then
      echo "Existing profile left unchanged: $file" >&2
      exit 1
    fi
  else
    set -C
    printf '%s\n' "$profile" > "$file"
  fi
  echo 'Set HOSTLINKU_API_KEY in your environment. Run: codex --profile hostlinku'
)
