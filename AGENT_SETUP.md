# AGENT_SETUP

You are setting up a pi agent environment on this machine from the repo you were pointed at. This file is the runbook. Follow it in order and do not improvise around the checks.

The end state: `~/.pi/agent` holds this environment, the four packages are installed, 86 skills and 28 agent definitions are on disk, the poteto playbook is reachable both as a skill and as an advertised delegate, and pi can reach a model provider.

This repo does not pick a provider for you. Which one you use, and how its key is supplied, is the one decision the setup agent must not make on the human's behalf.

## Rules for you, the setup agent

- Ask the human about a provider only if step 3 finds none configured. Never ask for a key to a provider the human has not chosen.
- Never write a credential into this repo, into a commit, into `models.json`, or into `auth.json`. If the human uses `/login`, pi owns that file and you leave it alone.
- Do not edit the payload to make it fit. If a step fails, report the failure and the exact error instead of working around it by hand-editing skills or agents.
- Everything is idempotent. A second run is safe, so prefer re-running over hand-fixing.
- Do not `git push`, do not open a PR, do not change the repo. Read it, run it.

## Step 1: confirm the repo

```bash
cd ~/pi-setup      # wherever you cloned it
ls agent/skills agent/agents install.sh verify.sh
```

You should see `install.sh`, `verify.sh`, and `agent/` with `skills/` and `agents/` inside. If `agent/` is missing, the clone is incomplete: re-clone, then continue.

## Step 2: confirm prerequisites

```bash
node --version        # needs v22.19 or newer
git --version
command -v pi || echo "PI MISSING"
command -v bun || echo "BUN MISSING"
```

- **`pi` missing**: install it with `npm install -g --ignore-scripts @earendil-works/pi-coding-agent`.
- **`bun` missing**: not fatal, but the poteto playbook scripts (`watch-pr`, `orch`) and the statechart helpers need it. Install with `curl -fsSL https://bun.sh/install | bash` and make sure `~/.bun/bin` is on PATH. Mention it in your report as a degradation if you skip it.
- **`node` too old**: stop and report. Pi will not run.

## Step 3: confirm a model provider

This environment is provider-agnostic. `settings.json` sets no default provider and no default model, so pi uses whatever the human has configured. Your job is to find out whether that is anything.

```bash
pi --list-models >/dev/null 2>&1 && echo "PROVIDER CONFIGURED" || echo "NO PROVIDER"
```

- **Configured**: continue to step 4. Do not ask the human anything.
- **No provider**: the human has one of three routes. Ask which they want, once, and do not pick for them:

  1. **Log in interactively.** They run `pi`, then `/login`. Pi handles OAuth or prompts for a key and stores it in `auth.json`. Say this and stop asking; it is the shortest path and you do not need their key.
  2. **Environment variable.** They export the variable for their provider (`ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, `DEEPSEEK_API_KEY`, `GROQ_API_KEY`, `XAI_API_KEY`, `MISTRAL_API_KEY`, `OPENROUTER_API_KEY`, and others). Pi finds it on the next run.
  3. **Custom endpoint.** They add a provider block to `~/.pi/agent/models.json` with `baseUrl`, `api`, and `apiKey`. Point them at <https://docs.pi.dev/latest/custom-provider>.

- **The human has no provider and wants none right now**: install anyway. The environment is useful on disk before it is connected, and `verify.sh` reports the provider check as SKIP. Do not invent a key and do not treat this as a failed install.

Never ask for a key, and never take one if offered in chat. If they paste one, tell them to rotate it and use `/login` instead.

## Step 4: install

```bash
./install.sh --yes
```

Add flags only for a reason named here:

| Situation | Flag |
| --- | --- |
| The human has other skills or agents in `~/.pi/agent` they want kept | `--merge` |
| They want `poteto-mode` to stay command-only (`/skill:poteto-mode`) | `--poteto-explicit` |
| Playwright's Chromium is missing and they are fine with a download | `--playwright install` |
| They have their own browser binary | `--chrome PATH` |
| They use a non-default agent dir | `--agent-dir PATH` or `PI_CODING_AGENT_DIR` |

There is no key flag. The installer has no credential path at all.

What the script does, in order: checks prerequisites, checks whether a provider is configured and prints the three routes if not, finds a Chromium for the playwright MCP server (and drops that server from `mcp.json` if there is none), backs up the existing `~/.pi/agent` to `~/.pi/agent-backups/<timestamp>/`, copies the payload, makes the poteto-mode skill model-invocable unless `--poteto-explicit`, renders the two path placeholders against this machine, runs `pi install` for each of the four package sources, and prints the summary.

It never reads, writes, backs up, or overwrites `auth.json` or `models.json`. Those hold the human's credentials and their custom providers.

Read its output. Any `!!` line is a degradation you must report.

## Step 5: verify

```bash
./verify.sh
```

This checks pi and bun, the payload files, the skill and agent counts, that exactly 13 agents are advertised, that `poteto-mode` and `poteto-agent` exist as definitions and the skill resolves, that no placeholder or stale home path survived, that all four packages resolve, and that the configured provider answers a live request.

`--no-ping` skips the live request, which is the only check that costs tokens.

Exit 0 is the bar. A SKIP on the provider check is not a failure; it means nothing is connected yet. On a real failure, the message names the file or check; re-run `install.sh` for anything about a missing file or placeholder, `pi update --extensions` for a package that does not resolve, and report a live-request failure with the error text rather than retrying it repeatedly.

## Step 6: prove the poteto wiring

```bash
grep -l '^advertise: true' ~/.pi/agent/agents/pstack/*.md | xargs -n1 basename
ls ~/.pi/agent/skills/
```

The first must list 13 files including `poteto-mode.md`, `poteto-agent.md`, `comment-sicko.md`, and the advertised `pstack-*` procedures. The second must show `pstack`, `mattpocock`, and `reverse-engineer-anything`.

Then one end-to-end smoke test, in a scratch directory. This one needs a working provider:

```bash
mkdir -p /tmp/pi-setup-smoke && cd /tmp/pi-setup-smoke
pi -p "Name the agents you have available whose description mentions poteto, in one line."
```

An answer that names `poteto-mode` and `poteto-agent` proves the advertisement reached the parent prompt: the catalog is injected from the agent files, not from the skill.

If no provider is connected, skip the smoke test and say so. Do not report it as passed.

## Step 7: report

Report in this shape, and keep it short:

- **Installed**: agent dir, pi version, skill count, agent count, advertised count.
- **Provider**: configured or not, and which of the three routes the human took. Never print a key, and never print the contents of `auth.json`.
- **Degradations**: every `!!` from `install.sh`, any skipped verification check, and whether bun or Chromium is missing.
- **Verification**: pass or skip per check, and the exact error for any failure.
- **Next**: that `pi` is ready, and that `install.sh` can be re-run after a pull.

If something failed and you could not fix it, say which step and paste the error. An honest partial install beats a claim that everything worked.

## Reference: what is in the payload

`settings.json` sets compaction on, hides the thinking block, and lists the four package sources (`git:github.com/1broseidon/ketch`, `npm:billion-context`, `npm:@quintinshaw/pi-dynamic-workflows`, `git:github.com/haojun-mah/pi-computer-use`). It deliberately carries no `defaultProvider` and no `defaultModel`, so pi uses whatever the human configured.

`pstack-models.md` is pstack's per-role model table, read by the pstack skills at an absolute path. Every role ships as `inherit-parent`, which means the role runs on the human's default chat model. That makes the table work with an empty provider setup; pinning a specific model is an edit the human makes once they know what they have.

`SKILLS.md` explains the three skill sets and when to reach for each. The short version: `mattpocock/` covers going from an idea to working code and asks questions along the way, `pstack/` covers running a codebase you already understand at a scale one pass cannot hold, and `reverse-engineer-anything/` bridges them.

`skills/pstack/` holds 58 skills. `poteto-mode` carries 23 playbooks, `references/bugbot-triage.md`, and the `scripts/` tooling (`watch-pr`, `orch`, `check-plan.mjs`) which bootstraps its own dependencies through bun from a checked-in `bun.lock`. The 22 `principle-*` leaves are what poteto mode cites. `arena`, `architect`, `swarm`, `interrogate`, `how`, `why`, `recall`, `reflect`, `pstack-teach`, `blast-radius`, `statechart`, `pstack-tdd`, `correct`, `unslop`, `no-comments`, and `setup-pstack` round it out.

`skills/mattpocock/` holds 27 vendored skills from [Matt Pocock's repo](https://github.com/mattpocock/skills) (MIT). They are unmodified apart from two renames: `tdd` and `teach` collide with pstack's skills of the same name, and pi resolves skills by frontmatter `name`, so a duplicate would shadow one of them. Pstack's are now `pstack-tdd` and `pstack-teach`, and every cross-reference inside `pstack/` was updated to match.

`agents/pstack/` holds 28 poteto agent definitions. 13 carry `advertise: true`, which is the whole advertisement budget (16 entries, 12 KiB). Each wraps one skill with the launch contract, and `CONVENTIONS.md` holds the Cursor-to-pi translation the skills are read against. `_generate.py` regenerates them from a table and is not loaded as an agent.

`extensions/poteto-delegate/` is what makes those files callable. It registers `poteto_delegate`, `poteto_delegate_wait`, and `poteto_delegate_cancel`; `poteto_delegate` reads every `.md` under `agents/`, then spawns a `pi` child with that file's body as an appended system prompt and its `tools:` line as the child's `--tools` allowlist. Async by default, so the result arrives as a follow-up; `async: false` blocks for it. `pi-subagents` is not involved and not required.

Two behaviours worth knowing, both verified against this pi:

- A child inherits `BILLION_CONTEXT_PROXY`. When billion-context runs inline that value is the sentinel `http://billion-context.inline`, which a child process can never reach, so its ACP tools silently fail to register. The extension drops that variable for the child, which then arms its own lane.
- `--tools` is an allowlist, so naming tools drops the four ACP compression tools. The extension appends `compress`, `decompress`, `search_context`, and `acp_status` to every child's list.

Read-only is enforced by tool removal, not by policy: an agent with `acceptanceRole: read-only` never receives `edit` or `write`. It can still write through `bash` if its `tools:` line includes `bash`, which is the same limitation billion-context's restricted roles have.

`mcp.json` adds the `playwright` MCP server, headless, 1280x720, isolated profile, with the absolute Chromium path rendered at install time. It is the accessibility-tree driver: fast, silent, and invisible, with nothing drawn on screen and no window opened.

`git:github.com/haojun-mah/pi-computer-use` is the visible counterpart, and the two coexist by design. It runs a headed Chromium in a detached daemon with an animated ghost cursor, click ripples and action labels drawn into the page, and streams the session to a local viewer you open yourself. Use it when a human wants to watch or take over; use the Playwright MCP when nobody does. Both need the same Chromium, and both are absent if it was not found.

`APPEND_SYSTEM.md` is one line: `Always respond in English.`

## Reference: what is not in the payload, and why

`models.json` is absent from this repo. A custom provider block is the human's to add, and shipping one would tie the repo to a single provider again.

`sessions/` (tens of MB of transcripts), `npm/` and `git/` (package clones, re-fetched by `pi install`), `bin/fd` and `bin/rg` (5 MB ELF binaries pi re-downloads on demand), `auth.json` (holds the human's provider credentials and is never read, written, or backed up), `missions/` (run journals), `*.bak`, `pi-debug.log`, and `models-store.json`. Nothing that is machine-local, secret, or reproducible belongs in the repo.
