#!/usr/bin/env bash
# Install this pi agent environment onto the current machine.
#
# Idempotent: every step is safe to re-run. Anything it overwrites is backed up
# first, under ~/.pi/agent-backups/<timestamp>/.
#
# Usage: ./install.sh [options]

set -euo pipefail

AGENT_DIR="${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}"
REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PAYLOAD="$REPO_DIR/agent"

ASSUME_YES=0
MERGE=0
KEEP_POTETO_EXPLICIT=0
PLAYWRIGHT_MODE="auto"   # auto | install | skip
CHROME_PATH=""
SKIP_PACKAGES=0
SKIP_MCP=0

usage() {
  cat <<'EOF'
Install this pi agent environment onto the current machine.

Works with any model provider. The installer never asks for a key and never
writes one to disk. It tells you the two ways to connect a provider and lets
you pick. If you already have pi authenticated, it changes nothing.

Usage: ./install.sh [options]

  -y, --yes              Never prompt. Take defaults, skip anything that needs
                         a browser download, and never ask about providers.
      --merge            Merge skills/ and agents/ into what is already there
                         instead of replacing the trees.
      --poteto-explicit  Keep `disable-model-invocation: true` on the poteto-mode
                         skill. Default strips it so the skill is model-invocable.
      --playwright MODE  auto (default) | install | skip. `install` downloads the
                         Chromium build if it is missing. `skip` never touches it
                         and leaves the playwright MCP server out.
      --chrome PATH      Use this Chromium binary for the playwright MCP server.
      --agent-dir PATH   Install into PATH instead of $PI_CODING_AGENT_DIR or
                         ~/.pi/agent.
      --no-packages      Do not run `pi install` for the four package sources.
      --no-mcp           Do not write mcp.json.
  -h, --help             Show this help.

Environment:
  PI_CODING_AGENT_DIR    Agent directory override. Same as --agent-dir.
EOF
}

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m  ok\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  !!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    -y|--yes)            ASSUME_YES=1; shift ;;
    --merge)             MERGE=1; shift ;;
    --poteto-explicit)   KEEP_POTETO_EXPLICIT=1; shift ;;
    --playwright)        PLAYWRIGHT_MODE="${2:?--playwright needs a mode}"; shift 2 ;;
    --chrome)            CHROME_PATH="${2:?--chrome needs a path}"; shift 2 ;;
    --agent-dir)         AGENT_DIR="${2:?--agent-dir needs a path}"; shift 2 ;;
    --no-packages)       SKIP_PACKAGES=1; shift ;;
    --no-mcp)            SKIP_MCP=1; shift ;;
    -h|--help)           usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

[[ -d "$PAYLOAD" ]] || die "payload directory missing: $PAYLOAD"
AGENT_DIR="${AGENT_DIR/#\~/$HOME}"

# ---------------------------------------------------------------- prerequisites

log "Checking prerequisites"

if ! command -v pi >/dev/null 2>&1; then
  warn "pi is not on PATH"
  if [[ $ASSUME_YES -eq 1 ]]; then
    command -v npm >/dev/null 2>&1 || die "neither pi nor npm is available"
    log "Installing pi via npm"
    npm install -g --ignore-scripts @earendil-works/pi-coding-agent
  else
    read -r -p "Install pi now with npm? [Y/n] " reply
    [[ "${reply:-Y}" =~ ^[Yy] ]] || die "pi is required"
    command -v npm >/dev/null 2>&1 || die "npm is not available"
    npm install -g --ignore-scripts @earendil-works/pi-coding-agent
  fi
fi
ok "pi $(pi --version 2>/dev/null || echo '(version unknown)')"

PI_MAJOR_MINOR="$(pi --version 2>/dev/null | grep -oE '^[0-9]+\.[0-9]+' || true)"
if [[ -n "$PI_MAJOR_MINOR" ]]; then
  IFS=. read -r pj pm <<<"$PI_MAJOR_MINOR"
  if (( pj < 1 )) || { (( pj == 1 )) && (( pm < 5 )); }; then
    warn "this environment was exported from pi 1.5; older versions may miss settings or frontmatter fields"
  fi
fi

command -v node >/dev/null 2>&1 && ok "node $(node --version)" || warn "node not found; pi needs Node 22.19+"
command -v git  >/dev/null 2>&1 || die "git is required (pi clones git: packages)"
command -v bun  >/dev/null 2>&1 && ok "bun $(bun --version)" \
  || warn "bun not found; the poteto-mode watch-pr/orch scripts and statechart helpers need it (curl -fsSL https://bun.sh/install | bash)"

# ---------------------------------------------------------------- provider

# This installer is provider-agnostic. It never asks for a key, never writes one
# anywhere, and never edits your models.json. pi already knows about its own
# providers; the only question is whether you have connected one yet.

log "Checking model provider"

# Detecting a provider has to be done from files and environment, not from
# `pi --list-models`: that command exits 0 with nothing configured, and it only
# renders its table when stdout is a TTY, so a script captures an empty string.
# These three signals are what actually let pi reach a model.
provider_configured() {
  local dir="$AGENT_DIR" v

  # 1. auth.json written by `/login`. An empty `{}` means nobody logged in.
  if [[ -s "$dir/auth.json" ]]; then
    if ! grep -qE '^[[:space:]]*\{[[:space:]]*\}[[:space:]]*$' "$dir/auth.json" \
       && grep -qE '"[^"]*"[[:space:]]*:[[:space:]]*("|\{)' "$dir/auth.json"; then
      printf 'auth.json'
      return 0
    fi
  fi

  # 2. models.json declaring a custom provider.
  if [[ -s "$dir/models.json" ]]; then
    if grep -q '"providers"' "$dir/models.json" \
       && grep -qE '"(baseUrl|models)"' "$dir/models.json"; then
      printf 'models.json'
      return 0
    fi
  fi

  # 3. A provider API key exported in the environment. pi reads about 35 of these.
  for v in ANTHROPIC_API_KEY OPENAI_API_KEY GEMINI_API_KEY DEEPSEEK_API_KEY \
           GROQ_API_KEY XAI_API_KEY MISTRAL_API_KEY OPENROUTER_API_KEY \
           TOGETHER_API_KEY FIREWORKS_API_KEY CEREBRAS_API_KEY \
           NVIDIA_API_KEY COPILOT_GITHUB_TOKEN AI_GATEWAY_API_KEY \
           ZAI_API_KEY MOONSHOT_API_KEY MINIMAX_API_KEY HF_TOKEN \
           BASETEN_API_KEY KIMI_API_KEY OPENCODE_API_KEY; do
    if [[ -n "${!v:-}" ]]; then
      printf 'env:%s' "$v"
      return 0
    fi
  done

  return 1
}

PROVIDER_READY=0
PROVIDER_SOURCE=""
if PROVIDER_SOURCE="$(provider_configured)"; then
  PROVIDER_READY=1
fi

if [[ $PROVIDER_READY -eq 1 ]]; then
  ok "provider configured ($PROVIDER_SOURCE)"
else
  warn "no model provider configured yet"
  if [[ $ASSUME_YES -eq 1 ]]; then
    printf '       --yes is set, so this is skipped. Connect one later with either:\n'
    printf '         pi  ->  /login          (OAuth or API key, saves to auth.json)\n'
    printf '         export OPENAI_API_KEY=...   (or ANTHROPIC_API_KEY, GEMINI_API_KEY, ...)\n'
  else
    printf '\n'
    printf '  Pick one after this script finishes:\n\n'
    printf '    A. Interactive login (easiest)\n'
    printf '         run: pi\n'
    printf '         then: /login\n'
    printf '       pi walks you through OAuth or asks for a key and saves it in auth.json.\n\n'
    printf '    B. An environment variable\n'
    printf '         export OPENAI_API_KEY=...\n'
    printf '       Also works: ANTHROPIC_API_KEY, GEMINI_API_KEY, DEEPSEEK_API_KEY,\n'
    printf '       GROQ_API_KEY, XAI_API_KEY, MISTRAL_API_KEY, OPENROUTER_API_KEY.\n'
    printf '       Run `pi --list-models` to see what pi knows about.\n\n'
    printf '    C. A custom OpenAI-compatible endpoint\n'
    printf '         add a provider block to %s/models.json\n' "$AGENT_DIR"
    printf '       needed fields: baseUrl, api, apiKey. See\n'
    printf '       https://docs.pi.dev/latest/custom-provider\n\n'
  fi
fi

# ---------------------------------------------------------------- chromium

detect_chrome() {
  local candidates=()
  [[ -n "$CHROME_PATH" ]] && candidates+=("$CHROME_PATH")
  local cache="$HOME/.cache/ms-playwright"
  if [[ -d "$cache" ]]; then
    # newest chromium-<rev>/chrome-linux*/chrome, then the headless shell
    while IFS= read -r p; do candidates+=("$p"); done < <(
      find "$cache" -maxdepth 3 -type f \( -name chrome -o -name 'headless_shell' \) 2>/dev/null | sort -r
    )
  fi
  candidates+=(
    "/usr/bin/google-chrome"
    "/usr/bin/google-chrome-stable"
    "/usr/bin/chromium"
    "/usr/bin/chromium-browser"
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
  )
  local c
  for c in "${candidates[@]}"; do
    [[ -n "$c" && -x "$c" ]] && { printf '%s\n' "$c"; return 0; }
  done
  return 1
}

CHROME_BIN=""
if [[ $SKIP_MCP -eq 0 && "$PLAYWRIGHT_MODE" != "skip" ]]; then
  log "Locating a Chromium for the playwright MCP server"
  if CHROME_BIN="$(detect_chrome)" && [[ -n "$CHROME_BIN" ]]; then
    ok "using $CHROME_BIN"
  elif [[ "$PLAYWRIGHT_MODE" == "install" ]]; then
    command -v npx >/dev/null 2>&1 || die "--playwright install needs npx"
    log "Downloading Chromium via playwright"
    npx -y playwright@1.56.0 install chromium
    CHROME_BIN="$(detect_chrome || true)"
    [[ -n "$CHROME_BIN" ]] && ok "using $CHROME_BIN" || die "Chromium still not found after install; re-run with --chrome PATH"
  else
    warn "no Chromium found; the playwright MCP server will be left out of mcp.json"
    warn "add it later with: $0 --playwright install   (or --chrome PATH)"
  fi
fi

# ---------------------------------------------------------------- backup

STAMP="$(date +%Y%m%d-%H%M%S)-$$"
BACKUP="$(dirname -- "$AGENT_DIR")/agent-backups/$STAMP"
if [[ -d "$AGENT_DIR" ]] && [[ -n "$(ls -A "$AGENT_DIR" 2>/dev/null || true)" ]]; then
  log "Backing up the current agent directory"
  mkdir -p "$BACKUP"
  for item in settings.json models.json mcp.json APPEND_SYSTEM.md pstack-models.md skills agents extensions; do
    # auth.json is deliberately absent: it holds the user's provider credentials,
    # which this installer neither reads, backs up, nor overwrites.
    if [[ -e "$AGENT_DIR/$item" ]]; then cp -a "$AGENT_DIR/$item" "$BACKUP/"; fi
  done
  ok "$BACKUP"
fi

# ---------------------------------------------------------------- payload

log "Installing payload into $AGENT_DIR"
mkdir -p "$AGENT_DIR"

install_file() {
  local name="$1"
  cp "$PAYLOAD/$name" "$AGENT_DIR/$name"
  ok "$name"
}

install_file settings.json
install_file APPEND_SYSTEM.md
install_file pstack-models.md
install_file SKILLS.md

if [[ $MERGE -eq 1 ]]; then
  log "Merging skills, agents, and extensions (existing files not in this repo are kept)"
  mkdir -p "$AGENT_DIR/skills" "$AGENT_DIR/agents" "$AGENT_DIR/extensions"
  cp -a "$PAYLOAD/skills/." "$AGENT_DIR/skills/"
  cp -a "$PAYLOAD/agents/." "$AGENT_DIR/agents/"
  [[ -d "$PAYLOAD/extensions" ]] && cp -a "$PAYLOAD/extensions/." "$AGENT_DIR/extensions/"
else
  rm -rf "$AGENT_DIR/skills" "$AGENT_DIR/agents"
  cp -a "$PAYLOAD/skills" "$AGENT_DIR/skills"
  cp -a "$PAYLOAD/agents"  "$AGENT_DIR/agents"
  if [[ -d "$PAYLOAD/extensions" ]]; then
    rm -rf "$AGENT_DIR/extensions"
    cp -a "$PAYLOAD/extensions" "$AGENT_DIR/extensions"
  fi
fi
ok "skills/ ($(find "$AGENT_DIR/skills" -name SKILL.md | wc -l | tr -d ' ') skills)"
ok "agents/ ($(find "$AGENT_DIR/agents" -name '*.md' ! -name CONVENTIONS.md | wc -l | tr -d ' ') agent definitions)"
if [[ -d "$AGENT_DIR/extensions" ]]; then
  ok "extensions/ ($(find "$AGENT_DIR/extensions" -maxdepth 1 -mindepth 1 -type d | wc -l | tr -d ' ') extension packages)"
fi
ok "$(grep -rl '^advertise: true' "$AGENT_DIR/agents" 2>/dev/null | wc -l | tr -d ' ') advertised in the parent catalog"

# poteto-mode frontmatter. The skill ships command-only on purpose; the agents
# are what make it agentic, so either way it stays launchable as a delegate.
POTETO_SKILL="$AGENT_DIR/skills/pstack/poteto-mode/SKILL.md"
if [[ -f "$POTETO_SKILL" ]]; then
  if [[ $KEEP_POTETO_EXPLICIT -eq 1 ]]; then
    ok "poteto-mode skill left command-only (/skill:poteto-mode)"
  else
    python3 - "$POTETO_SKILL" <<'PY'
import sys
p = sys.argv[1]
lines = open(p, encoding="utf-8").read().split("\n")
if lines and lines[0].strip() == "---":
    for i in range(1, len(lines)):
        if lines[i].strip() == "---":
            break
        if lines[i].startswith("disable-model-invocation:"):
            del lines[i]
            break
open(p, "w", encoding="utf-8").write("\n".join(lines))
PY
    ok "poteto-mode skill made model-invocable (--poteto-explicit reverts)"
  fi
fi

# ---------------------------------------------------------------- mcp

if [[ $SKIP_MCP -eq 0 && -n "$CHROME_BIN" ]]; then
  log "Writing mcp.json"
  python3 - "$REPO_DIR/agent/mcp.json.tmpl" "$AGENT_DIR/mcp.json" "$CHROME_BIN" <<'PY'
import json, sys
tmpl, out, chrome = sys.argv[1:4]
cfg = json.loads(open(tmpl, encoding="utf-8").read().replace("__PLAYWRIGHT_CHROME__", chrome))
open(out, "w", encoding="utf-8").write(json.dumps(cfg, indent=2) + "\n")
PY
  ok "mcp.json (playwright -> $CHROME_BIN)"
else
  [[ -f "$AGENT_DIR/mcp.json" ]] && { warn "mcp.json left untouched"; } || true
fi

# ---------------------------------------------------------------- templating

log "Rendering agent-directory paths"
python3 - "$AGENT_DIR" <<'PY'
import os, sys
root = sys.argv[1]
token = "__PI_AGENT_DIR__"
skip = {"sessions", "npm", "git", "missions", "node_modules", ".git"}
changed = 0
for base, dirs, files in os.walk(root):
    dirs[:] = [d for d in dirs if d not in skip]
    if any(f"{os.sep}{s}{os.sep}" in base + os.sep for s in skip):
        continue
    for name in files:
        if not name.endswith((".md", ".py", ".json", ".sh", ".ts", ".mjs")):
            continue
        p = os.path.join(base, name)
        try:
            s = open(p, encoding="utf-8").read()
        except (UnicodeDecodeError, OSError):
            continue
        if token not in s:
            continue
        open(p, "w", encoding="utf-8").write(s.replace(token, root))
        changed += 1
print(f"  ok rendered paths in {changed} files -> {root}")
PY

LEFTOVER="$(grep -rl --exclude-dir=sessions --exclude-dir=npm --exclude-dir=git \
  --exclude-dir=missions --exclude-dir=node_modules \
  '__PI_AGENT_DIR__\|__PLAYWRIGHT_CHROME__' "$AGENT_DIR" 2>/dev/null | head -5 || true)"
[[ -z "$LEFTOVER" ]] || die "placeholders survived rendering in: $(tr '\n' ' ' <<<"$LEFTOVER")"
ok "no placeholders left"

# ---------------------------------------------------------------- packages

if [[ $SKIP_PACKAGES -eq 0 ]]; then
  log "Installing pi packages"
  while IFS= read -r src; do
    [[ -n "$src" ]] || continue
    if pi install "$src" >/tmp/pi-setup-install.log 2>&1; then
      ok "$src"
    else
      warn "failed: $src"
      sed 's/^/      /' /tmp/pi-setup-install.log | tail -5 >&2
    fi
  done < <(python3 -c '
import json, os, sys
p = os.path.join(sys.argv[1], "settings.json")
for s in json.load(open(p)).get("packages", []):
    print(s if isinstance(s, str) else s.get("source", ""))
' "$AGENT_DIR")
fi

# ---------------------------------------------------------------- done

printf '\n\033[1;32mInstalled.\033[0m\n\n'
printf '  agent dir      %s\n' "$AGENT_DIR"
[[ -d "$BACKUP" ]] && printf '  backup         %s\n' "${BACKUP/#$HOME/~}"
printf '  provider       %s\n\n' "$([[ $PROVIDER_READY -eq 1 ]] && printf '%s' "$PROVIDER_SOURCE" || echo 'not configured yet')"
printf 'Next:\n'
printf '  1. %s/verify.sh\n' "$REPO_DIR"
if [[ $PROVIDER_READY -eq 0 ]]; then
  printf '  2. connect a provider:  pi  ->  /login\n'
  printf '     or:                  export OPENAI_API_KEY=...  (any supported provider)\n'
  printf '  3. pi\n\n'
else
  printf '  2. pi\n\n'
fi
printf 'Re-run this script after pulling; it backs up before overwriting.\n'
