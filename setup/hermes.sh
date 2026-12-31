#!/usr/bin/env bash
(
  set -eu
  if ! command -v hermes >/dev/null && [[ ! -x "$HOME/.local/bin/hermes" ]]; then
    # Nous Research v1.1.1. Keep model setup and background services opt-in.
    commit=4f19896848cf7d09d934ec99c12f1c2e6c7de6ec
    installer=$(mktemp)
    trap 'rm -f "$installer"' EXIT
    curl -fsSL --proto '=https' --proto-redir '=https' "https://raw.githubusercontent.com/NousResearch/hermes-agent/$commit/scripts/install.sh" -o "$installer"
    bash "$installer" --commit "$commit" --non-interactive --skip-browser --skip-computer-use
  fi
  echo 'Open a new terminal and run: hermes model'
  echo 'Select Custom endpoint, name it Hostlinku and choose OpenAI Chat Completions.'
  echo 'Base URL: https://api.hostlinku.com/v1'
  echo 'Enter your API key only in Hermes. Select a model, for example deepseek-v4-1-flash.'
)