# pi-setup

An installer that reproduces a full [pi](https://pi.dev) agent environment: 61 skills, 20 agent definitions, a delegate extension, four packages, and an MCP browser. It works with whichever model provider you already use.

```bash
git clone https://github.com/haojun-mah/pi-setup ~/pi-setup
~/pi-setup/install.sh
```

The installer does not ask for an API key and does not write one to disk. If pi is already authenticated on this machine, it leaves that alone.

## Connecting a provider

You need one provider before pi can answer anything. Pick whichever fits.

**Log in through pi.** Run `pi`, then `/login`. Pi handles OAuth or asks for a key and stores it in `auth.json`. This is the shortest path.

**Set an environment variable.** Pi reads the usual names:

```bash
export ANTHROPIC_API_KEY=...
export OPENAI_API_KEY=...
export GEMINI_API_KEY=...
```

DeepSeek, Groq, xAI, Mistral, OpenRouter, Together and Cerebras work the same way. Run `pi --list-models` to see what's recognised.

**Point it at your own endpoint.** If you run an OpenAI-compatible server, add a provider block to `~/.pi/agent/models.json` with `baseUrl`, `api`, and `apiKey`. See [custom providers](https://docs.pi.dev/latest/custom-provider).

That covers a local llama.cpp, a vLLM box, a company gateway, or anything else that speaks the OpenAI or Anthropic wire format.

## What you get

Everything lands in `~/.pi/agent`, or `$PI_CODING_AGENT_DIR` if you set it.

| Path | What it is |
| --- | --- |
| `settings.json` | Compaction on, four package sources, thinking block hidden |
| `pstack-models.md` | Per-role model table. Every role defaults to `inherit-parent`, so it works out of the box |
| `SKILLS.md` | Which skill set to reach for, and when |
| `mcp.json` | Playwright MCP server, headless, with the Chromium path resolved at install time |
| `APPEND_SYSTEM.md` | One line appended to the system prompt |
| `skills/pstack/` | 47 skills for running an existing codebase at scale |
| `skills/mattpocock/` | 13 skills for going from an idea to working code |
| `skills/reverse-engineer-anything/` | Reads a codebase you didn't write |
| `agents/pstack/` | 20 delegate definitions, 11 advertised to the parent catalog |
| `extensions/poteto-delegate/` | The tool that launches those delegate definitions |

`SKILLS.md` in the agent directory explains the split. Short version: the mattpocock set asks you questions and waits, and suits work whose shape isn't settled. The pstack set spawns subagents and checks them, and suits work you understand but can't hold in one pass. Almost everything under `pstack/` carries `disable-model-invocation: true`, so it loads by name rather than by advertisement.

## The four packages

`install.sh` runs `pi install` for each:

- `git:github.com/1broseidon/ketch` for web research
- `npm:billion-context` for context compression
- `npm:@quintinshaw/pi-dynamic-workflows` for scripted subagent workflows
- `git:github.com/haojun-mah/pi-computer-use` for a headed browser with a visible cursor and a live view

The last one and the Playwright MCP server both drive a browser, and they do different jobs. Playwright runs headless with nothing on screen, which is what you want when nobody is watching. `pi-computer-use` opens a real window so you can watch the agent work or take over by hand.

## Installing without an agent

Two paths, both idempotent.

**Let pi do it.** Install pi, start it anywhere, and paste:

```text
Clone https://github.com/haojun-mah/pi-setup to ~/pi-setup, read AGENT_SETUP.md there, and set up the pi environment end to end.
```

It reads `AGENT_SETUP.md`, runs the installer, runs the checks, and reports.

**Run it yourself.**

```bash
git clone https://github.com/haojun-mah/pi-setup ~/pi-setup
~/pi-setup/install.sh --yes
```

`--yes` never prompts. Prerequisites it can install, it installs. The Playwright browser it can't, so it skips that and says so.

## Checking the install

```bash
~/pi-setup/verify.sh
```

It checks pi and bun, the payload files, the skill and agent counts, that no path placeholder survived, that every package resolves, and that your provider answers a live request. `--no-ping` skips the request.

If no provider is connected yet, that check reports SKIP instead of FAIL, so you can install the environment first and connect a provider after. Either order works.

## Updating

`install.sh` backs up `settings.json`, `mcp.json`, `APPEND_SYSTEM.md`, `pstack-models.md`, `SKILLS.md`, `skills/`, and `agents/` to `~/.pi/agent-backups/<timestamp>/` before writing. Re-run it after pulling.

`auth.json` and `models.json` are never touched. They hold your credentials and your custom providers, and the installer has no business rewriting either.

Use `--merge` to keep skills and agents that aren't in this repo instead of replacing the trees.

To rebuild this repo from a live machine, run `export.sh` there. It copies the payload, turns absolute paths back into placeholders, strips machine-local noise, and refuses to write if it finds a credential or a stray home path.

## Layout

```text
pi-setup/
├── README.md
├── AGENT_SETUP.md      runbook the agent follows
├── install.sh          idempotent installer
├── verify.sh           health checks
├── export.sh           regenerate this repo from a live agent dir
└── agent/              the payload, copied into ~/.pi/agent
```

## Credit

The `mattpocock/` skills are [Matt Pocock's](https://github.com/mattpocock/skills), MIT licensed, vendored here unmodified apart from the name-collision renames noted above. The `pstack/` skills are the poteto/pstack set.
