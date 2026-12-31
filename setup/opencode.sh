#!/usr/bin/env bash
(
  set -eu
  command -v git >/dev/null || { echo 'Install Git first.' >&2; exit 1; }
  if ! command -v opencode >/dev/null; then
    command -v npm >/dev/null || { echo 'Install Node.js with npm first.' >&2; exit 1; }
    prefix=$(npm prefix -g)
    if [[ -x "$HOME/.local/bin/opencode" || ! -w "$prefix/lib/node_modules" ]]; then
      export npm_config_prefix="$HOME/.local"
      export PATH="$HOME/.local/bin:$PATH"
      echo 'For future terminal sessions, add $HOME/.local/bin to PATH.'
    fi
    if ! command -v opencode >/dev/null; then
      npm install --global @opencode/cli@2.6.7 --allow-scripts=@opencode/cli
    fi
  fi
  command -v opencode >/dev/null || { echo 'OpenCode missing from PATH. Restart your terminal or add the npm global bin directory to PATH and retry.' >&2; exit 1; }
  version=$(opencode --version)
  case "$version" in
    "opencode v2."*|2.*) ;;
    *) echo 'OpenCode 2 required. Upgrade OpenCode before retrying.' >&2; exit 1 ;;
  esac
  opencode plugin add 'github:hostlinku/hostlinku-opencode-starter#v0.1.4'
  echo 'Open or restart OpenCode. Use /connect > Hostlinku to enter your API key, then /models.'
)
