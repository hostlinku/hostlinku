#!/usr/bin/env bash
(
  set -eu
  if ! command -v claude >/dev/null; then
    command -v npm >/dev/null || { echo 'Install Node.js with npm first.' >&2; exit 1; }
    npm install --global @anthropic-ai/claude-code@2.1.318 --allow-scripts=@anthropic-ai/claude-code
  fi
  command -v claude >/dev/null || { echo 'Claude Code missing from PATH. Restart your terminal and retry.' >&2; exit 1; }
  claude --version
  file="$HOME/.hostlinku/claude"
  launcher=$(cat <<'BASH'
#!/usr/bin/env bash
set -eu
: "${HOSTLINKU_API_KEY:?Set HOSTLINKU_API_KEY before launching Claude Code}"
unset ANTHROPIC_API_KEY CLAUDE_CODE_OAUTH_TOKEN CLAUDE_CODE_USE_BEDROCK CLAUDE_CODE_USE_VERTEX CLAUDE_CODE_USE_FOUNDRY
export ANTHROPIC_BASE_URL=https://api.hostlinku.com
export ANTHROPIC_AUTH_TOKEN="$HOSTLINKU_API_KEY"
export ANTHROPIC_DEFAULT_OPUS_MODEL=claude-opus-5-5
export ANTHROPIC_DEFAULT_SONNET_MODEL=claude-sonnet-5-5
export ANTHROPIC_DEFAULT_HAIKU_MODEL=claude-haiku-5-5
exec claude --setting-sources "" --model sonnet "$@"
BASH
)
  umask 077
  mkdir -p "$HOME/.hostlinku"
  if [[ -L $file || -e $file ]]; then
    if [[ -L $file || ! -f $file || $(cat "$file") != "$launcher" ]]; then
      echo "Existing launcher left unchanged: $file" >&2
      exit 1
    fi
  else
    set -C
    printf '%s\n' "$launcher" > "$file"
  fi
  chmod 700 "$file"
  echo 'Set HOSTLINKU_API_KEY in your environment. Run: ~/.hostlinku/claude'
)
