#!/usr/bin/env bash
# Run under Linux with util-linux script to exercise curl | bash with a TTY.
set -eu
cd "$(dirname "$0")"
if ! command -v script >/dev/null; then
  echo 'This test requires util-linux script (for example: apt-get install util-linux).' >&2
  exit 1
fi
if ! script --version 2>/dev/null | grep -q util-linux; then
  echo 'This test requires util-linux script; the available script command is not util-linux.' >&2
  exit 1
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export PATH="$tmp:$PATH" EVENTS="$tmp/events"
cat > "$tmp/openclaw" <<'MOCK'
#!/usr/bin/env bash
echo "$*" >> "$EVENTS"
case "$*" in
  '--version') printf '%s\n' "${OPENCLAW_VERSION:-openclaw 2026.12.20}" ;;
  'config get models.providers.hostlinku.baseUrl --json')
    [[ -n ${URL:-} ]] || exit 1
    printf '"%s"\n' "$URL" ;;
  'config get plugins.entries.hostlinku.enabled --json') [[ -n ${ENABLED:-} ]] || exit 1; echo "$ENABLED" ;;
  'config get auth.profiles.hostlinku:manual.mode --json') [[ -n ${SAVED:-} ]] ;;
  'plugins install '*) [[ -t 0 && -s $3 && -z ${DECLINE:-} ]] ;;
  'config get agents.defaults.model --json') [[ -n ${URL:-} ]] ;;
  'config set '*--expect-current-absent) ;;
  'models auth paste-api-key --provider hostlinku') [[ -t 0 && -z ${CANCEL:-} ]] ;;
  *) exit 2 ;;
esac
MOCK
cat > "$tmp/curl" <<'MOCK'
#!/usr/bin/env bash
set -eu
url= out= proto= proto_redir= location=0
while (($#)); do
  case "$1" in
    -o)
      (($# >= 2)) || exit 64
      out=$2
      shift 2
      ;;
    --proto)
      (($# >= 2)) || exit 64
      proto=$2
      shift 2
      ;;
    --proto-redir)
      (($# >= 2)) || exit 64
      proto_redir=$2
      shift 2
      ;;
    -*)
      flags=${1#-}
      [[ $flags != *[!fSsL]* ]] || exit 64
      case "$flags" in
        *L*) location=1 ;;
      esac
      shift
      ;;
    *)
      [[ -z $url ]] || exit 64
      url=$1
      shift
      ;;
  esac
done
[[ $location == 1 && $proto == '=https' && $proto_redir == '=https' ]] || exit 1
[[ $url == 'https://setup.hostlinku.com/openclaw-hostlinku.tgz' ]] || exit 1
[[ -n $out && $out != -* ]] || exit 1
printf 'fixture' > "$out"
MOCK
chmod +x "$tmp/openclaw" "$tmp/curl"
run() {
  : > "$EVENTS"
  script -qec 'cat openclaw.sh | bash' /dev/null </dev/null
}
run
grep -q '^--version$' "$EVENTS"
grep -q '^config set models.providers.hostlinku .*https://api.hostlinku.com/v1' "$EVENTS"
grep -q '^models auth paste-api-key --provider hostlinku$' "$EVENTS"
grep -q '^config set agents.defaults.model hostlinku/deepseek-v4-1-flash' "$EVENTS"
URL=https://api.hostlinku.com/v1 run
grep -q '^models auth' "$EVENTS"
if grep -q '^config set' "$EVENTS"; then exit 1; fi
if out=$(URL=https://example.org run 2>&1); then exit 1; fi
printf '%s\n' "$out" | grep -q 'Existing Hostlinku endpoint differs'
grep -q '^config get models.providers.hostlinku.baseUrl --json$' "$EVENTS"
if grep -Eq '^(config set models\.providers|models auth|plugins install)' "$EVENTS"; then exit 1; fi
if out=$(CANCEL=1 run 2>&1); then exit 1; fi
printf '%s\n' "$out" | grep -q 'Enter your Hostlinku API key at the OpenClaw prompt.'
grep -q '^models auth paste-api-key --provider hostlinku$' "$EVENTS"
if grep -q '^config set agents' "$EVENTS"; then exit 1; fi
SAVED=1 URL=https://api.hostlinku.com/v1 run
grep -q '^plugins install ' "$EVENTS"
if grep -q '^models auth' "$EVENTS"; then exit 1; fi
SAVED=1 ENABLED=true URL=https://api.hostlinku.com/v1 run
if grep -Eq '^(plugins install|models auth|config set)' "$EVENTS"; then exit 1; fi
if out=$(DECLINE=1 run 2>&1); then exit 1; fi
grep -q '^config set models.providers.hostlinku ' "$EVENTS"
grep -q '^plugins install ' "$EVENTS"
if grep -q '^models auth' "$EVENTS"; then exit 1; fi
if out=$(ENABLED=false run 2>&1); then exit 1; fi
printf '%s\n' "$out" | grep -q 'Enable the Hostlinku plugin in OpenClaw first.'
if grep -q '^plugins install' "$EVENTS"; then exit 1; fi
if out=$(OPENCLAW_VERSION='openclaw 2026.12.19' run 2>&1); then exit 1; fi
printf '%s\n' "$out" | grep -q '2026.12.20 or newer required'
if grep -q '^config get ' "$EVENTS"; then exit 1; fi
if out=$(OPENCLAW_VERSION='not-a-version' run 2>&1); then exit 1; fi
printf '%s\n' "$out" | grep -q '2026.12.20 or newer required'
if grep -q '^config get ' "$EVENTS"; then exit 1; fi
