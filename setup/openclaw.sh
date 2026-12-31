#!/usr/bin/env bash
(
  set -eu
  if ! command -v openclaw >/dev/null; then
    command -v npm >/dev/null || { echo 'Install the latest Node.js 24 LTS with npm first.' >&2; exit 1; }
    npm install --global --engine-strict openclaw@2026.12.20 --allow-scripts=openclaw
  fi
  command -v openclaw >/dev/null || { echo 'OpenClaw missing from PATH. Restart your terminal and try again.' >&2; exit 1; }
  version=$(openclaw --version) || version=
  if [[ ! $version =~ (^|[^0-9])([0-9]{4})\.([0-9]{1,2})\.([0-9]{1,2})([^0-9]|$) ]] ||
     (( 10#${BASH_REMATCH[2]} < 2026 ||
        (10#${BASH_REMATCH[2]} == 2026 &&
         (10#${BASH_REMATCH[3]} < 12 ||
          (10#${BASH_REMATCH[3]} == 12 && 10#${BASH_REMATCH[4]} < 20))) )); then
    echo 'OpenClaw 2026.12.20 or newer required. Upgrade or reinstall with: npm install --global --engine-strict openclaw@2026.12.20 --allow-scripts=openclaw' >&2
    exit 1
  fi
  # curl | bash supplies the script on stdin. Give OpenClaw the terminal instead.
  if ! (: </dev/tty) 2>/dev/null; then
    echo 'OpenClaw setup requires an interactive terminal. Run this installer from a terminal with a controlling TTY.' >&2
    exit 1
  fi
  exec </dev/tty
  path=models.providers.hostlinku
  if url=$(openclaw config get "$path.baseUrl" --json); then
    if [[ $url != '"https://api.hostlinku.com/v1"' ]]; then
      echo 'Existing Hostlinku endpoint differs. No key requested. Check your OpenClaw configuration.' >&2
      exit 1
    fi
  else
    openclaw config set "$path" "{baseUrl:'https://api.hostlinku.com/v1',api:'openai-completions',models:[{id:'deepseek-v4-1-flash',name:'DeepSeek V4.1 Flash',input:['text','image'],reasoning:true,contextWindow:1048576,maxTokens:393216}]}" --expect-current-absent
  fi

  if enabled=$(openclaw config get plugins.entries.hostlinku.enabled --json); then
    [[ $enabled == true ]] || { echo 'Enable the Hostlinku plugin in OpenClaw first.' >&2; exit 1; }
  else
    tmp=$(mktemp -d)
    trap 'rm -f "$tmp/hostlinku.tgz"; rmdir "$tmp"' EXIT
    curl -fsSL --proto '=https' --proto-redir '=https' https://setup.hostlinku.com/openclaw-hostlinku.tgz -o "$tmp/hostlinku.tgz"
    openclaw plugins install "$tmp/hostlinku.tgz"
  fi
  if ! openclaw config get auth.profiles.hostlinku:manual.mode --json >/dev/null; then
    echo 'Enter your Hostlinku API key at the OpenClaw prompt.'
    openclaw models auth paste-api-key --provider hostlinku
  fi
  if ! openclaw config get agents.defaults.model --json >/dev/null; then
    openclaw config set agents.defaults.model hostlinku/deepseek-v4-1-flash --expect-current-absent
  fi
  echo 'Refresh OpenClaw. Model: hostlinku/deepseek-v4-1-flash'
)
