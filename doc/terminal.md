# Terminal, Claude Code, Codex, OpenCode & Pi

> [← Documentation index](./README.md)

How the terminal (Ghostty), Claude Code, and the Codex CLI are configured, and
the keybinds and hooks that come with them.

**TL;DR**
- **Ghostty** config is ergonomics-only — no font override, no transparency. It
  adds auto light/dark theming, a quake-style quick terminal, vim split
  navigation, big scrollback, and paste safety.
- **Claude Code** shows a rich statusline via [ccstatusline](https://github.com/sirmalloc/ccstatusline)
  and runs two local hooks: a destructive-command guard and a completion sound.
- **Codex** mirrors the Claude setup: the same destructive-command guard and
  completion sound, merged into `~/.codex` without clobbering what Codex and
  Orca write there.
- **OpenCode** and **Pi** get a `litellm` provider (open-weight coding models
  on the tailnet proxy); the key is fetched from 1Password, never committed.
- Source lives at `private_Library/private_Application Support/com.mitchellh.ghostty/config`
  (plain file), `dot_claude/` (`settings.json` + `hooks/`), and `dot_codex/`.

---

## Ghostty

Source: `private_Library/private_Application Support/com.mitchellh.ghostty/config`
(deployed to `~/Library/Application Support/com.mitchellh.ghostty/config`). It is
a **plain file** — no profile templating needed. Validate edits with
`ghostty +validate-config`.

### Keybinds

| Keybind | Action |
|---|---|
| `ctrl+\`` | Toggle the quick terminal (quake mode) from any app — global; docks on the left |
| `cmd+enter` | New split to the right |
| `cmd+shift+enter` | New split below |
| `cmd+h` / `cmd+j` / `cmd+k` / `cmd+l` | Focus split left / down / up / right |
| `cmd+shift+r` | Rename the current tab |
| `cmd+k` | Clear screen (sends form-feed `\x0c`) |
| `shift+enter` | Insert a literal newline |

### Behavior

| Setting | Effect |
|---|---|
| `theme = light:Catppuccin Latte,dark:Catppuccin Mocha` + `window-theme = auto` | Follows macOS light/dark appearance |
| `quick-terminal-*` | Docks on the left (`45%` × `50%`), autohides on blur |
| `window-save-state = always`, `window-inherit-working-directory = true` | Restores windows; new splits inherit the cwd. Last `window-save-state` wins — comment `always` and uncomment `never` in the quick-terminal block to forget a saved size, then switch back. |
| `scrollback-limit = 10000000` | ~10M lines of scrollback |
| `shell-integration = detect` | Auto-detects the shell for prompt/cwd integration |
| `clipboard-paste-protection`, `clipboard-trim-trailing-spaces` | Guards against unsafe pastes |
| `macos-option-as-alt = true` | Option sends Alt escape sequences |

Intentionally **not** set: font family, `background-opacity`, `background-blur`.

---

## Claude Code

Source: `dot_claude/settings.json` (plain JSON → `~/.claude/settings.json`) and
`dot_claude/hooks/` (`executable_` scripts → `~/.claude/hooks/`).

### Statusline

`settings.json` wires [ccstatusline](https://github.com/sirmalloc/ccstatusline) as
the `statusLine` command:

```json
"statusLine": { "type": "command", "command": "bunx -y ccstatusline@latest", "padding": 0, "refreshInterval": 10 }
```

- Run via **`bunx`** (bun is in the Brewfile) — no global node/npx needed. Swap to
  `npx -y ccstatusline@latest` if bun isn't on PATH.
- `refreshInterval` requires Claude Code ≥ 2.1.97; drop it on older versions.
- It shows context %, model, git branch/worktree + file counts, and PR/CI status.
- Reconfigure the widgets with its TUI: `bunx -y ccstatusline@latest`. Those
  settings are saved to `~/.config/ccstatusline/settings.json` (not yet tracked
  here — track as `dot_config/ccstatusline/settings.json` once tuned).

### Hooks

| Hook | Script | What it does |
|---|---|---|
| `PreToolUse` (Bash) | `hooks/block-dangerous-bash.sh` | Best-effort block of `rm -r` on `/` or `$HOME` and reads of real `.env` files (`.env.example` etc. allowed). Exit 2 blocks. |
| `Stop` | `hooks/notify-stop.sh` | Plays `Glass.aiff` via `afplay` when a turn ends; no-op if `afplay` is absent. |

Both are deliberately conservative belt-and-suspenders checks on top of Claude
Code's own permissions. To disable, remove the hook from `settings.json` or edit
the script.

---

## Codex CLI

Source: `dot_codex/`. Installed by `cask "codex"` in the Brewfile. Sign in once
per machine with `codex login` — credentials live in `~/.codex/auth.json`, which
is **not** managed here and must never be added to this repo.

| Source | Target | How it is managed |
|---|---|---|
| `modify_private_config.toml.tmpl` | `~/.codex/config.toml` | **Merged.** Asserts `notify`; seeds `approval_policy = "on-request"` and `sandbox_mode = "workspace-write"` only if absent. Every other line is passed through untouched. |
| `modify_hooks.json` | `~/.codex/hooks.json` | **Merged.** Appends the `PreToolUse` guard if missing; existing entries (e.g. Orca's status hooks) keep their position. |
| `hooks/executable_block-dangerous-bash.sh.tmpl` | `~/.codex/hooks/block-dangerous-bash.sh` | Rendered from the Claude guard script — one copy of the matching logic. |
| `hooks/executable_notify-stop.sh` | `~/.codex/hooks/notify-stop.sh` | Plain script. |
| `rules/chezmoi-guard.rules.tmpl` | `~/.codex/rules/chezmoi-guard.rules` | Plain rendered file. |

`config.toml` and `hooks.json` are `modify_` scripts because Codex and Orca both
write to them at runtime: project trust (`[projects."…"]`), hook trust hashes
(`[hooks.state."…"]`), plugins, MCP servers, and Orca's own hooks. A plain file
would revert all of that on every `chezmoi apply`.

### Guard and notification

| Piece | What it does |
|---|---|
| `notify` → `hooks/notify-stop.sh` | Plays `Glass.aiff` on `agent-turn-complete` (Codex's equivalent of the Claude `Stop` hook). |
| `PreToolUse` (Bash) → `hooks/block-dangerous-bash.sh` | Same checks as the Claude hook: `rm -r` on `/` or `$HOME`, and reads of real `.env` files. Exit 2 blocks. |
| `rules/chezmoi-guard.rules` | Execpolicy `forbidden` rule for literal `rm -r /` / `rm -r $HOME`. Coarser than the hook (exact argv prefixes only), but needs no trust step. |
| `approval_policy` / `sandbox_mode` | Seeded to Codex's interactive defaults so a fresh machine starts sandboxed; a mode chosen later in Codex or Orca is kept. |

**Hooks must be trusted once.** Codex skips new or changed hooks until you
review them: run `codex`, open `/hooks`, and trust the `PreToolUse` entry. Trust
is recorded against the hook's hash, so editing the entry in
`modify_hooks.json` means trusting it again.

Check a rule with:

```sh
codex execpolicy check --pretty --rules ~/.codex/rules/chezmoi-guard.rules -- rm -rf /
```

### Under Orca

Orca does not run Codex against `~/.codex` directly — it launches workers with
its own `CODEX_HOME` and mirrors selected pieces of `~/.codex` into it. As of
this writing that covers `rules/*.rules`, the `hooks/` directory, `AGENTS.md`,
and the `model`, `approval_policy`, and `sandbox_mode` keys, but not `notify` or
your own `hooks.json` entries. So for Orca-launched Codex the rules file and the
approval/sandbox settings apply; the completion sound and the `PreToolUse` hook
apply to `codex` run from a terminal.

There is no global `AGENTS.md` here because the Claude side has no global
`CLAUDE.md` either.

---

## OpenCode & Pi (open-weight models via LiteLLM)

Source: `dot_config/opencode/`, `dot_pi/`, `dot_local/bin/`. Installed by
`brew "opencode"` and `brew "pi-coding-agent"` in the Brewfile. Both agents get
a `litellm` provider pointing at the LiteLLM proxy on the tailnet
(`http://lovelace:4000`, OpenAI-compatible) with five models: `coder-glm`,
`coder-kimi`, `coder-deepseek`, `coder-qwen`, `coder-minimax`.

| Source | Target | How it is managed |
|---|---|---|
| `dot_config/opencode/modify_opencode.json` | `~/.config/opencode/opencode.json` | **Merged.** Asserts `providers.litellm` (deep merge, repo wins); everything else passes through. |
| `dot_pi/agent/modify_models.json` | `~/.pi/agent/models.json` | **Merged.** Replaces `providers.litellm`; other providers pass through. |
| `dot_local/bin/executable_litellm-agents-key` | `~/.local/bin/litellm-agents-key` | Plain script. Fetches the API key from 1Password. |

Not managed, on purpose: OpenCode's `cli.json`, `tui.json` and `plugins/` (Orca
writes its status plugin there), `~/.local/share/opencode/auth.json` (OpenRouter
and any other `opencode auth` logins), Pi's `settings.json` and `auth.json`, and
`~/.pi/agent/extensions` + `skills` (Orca installs those).

### API key

The proxy key is **not** in this repo. It lives in 1Password on the personal
account (`op://Homelab/litellm-key-agents-macbook/credential`) and is copied once per machine
into `~/.config/litellm/agents.key` (mode `0600`):

```sh
litellm-agents-key           # fetch or refresh from 1Password
litellm-agents-key --check   # list the models the stored key can call
litellm-agents-key --remove  # delete the stored key
```

OpenCode reads the file through `{file:~/.config/litellm/agents.key}`; Pi runs
`cat` on it for each request. A file is used instead of calling `op` from the
agents because both run unattended under Orca, where a 1Password prompt per
request would stall them. Until the file exists the models are listed but every
request fails with an authentication error. After rotating the key, re-run
`litellm-agents-key`, then `opencode reload`.

### Models

Use `litellm/<model>`, e.g. `opencode run -m litellm/coder-qwen "…"` or
`pi --model litellm/coder-qwen`. No default model is set here, so OpenCode keeps
whatever was last picked (OpenRouter models stay available).

`litellm` is a provider OpenCode already knows, so with a working key it also
discovers models, limits and capabilities from the proxy; the five models are
declared anyway so they exist before discovery succeeds. Pi has no discovery:
its entries use Pi's default limits (128k context, 16k output) until tuned in
`modify_models.json`.

Use `http://lovelace:4000` directly. `llm.internal.milo.cat` is the same proxy
behind Authelia, which the agents cannot sign in to.

### Under Orca

Both run as Orca chats or terminals (`orca agent launch --agent opencode|pi
--surface chat --model litellm/coder-glm`). `orca agent models --agent pi` and
`--agent opencode` list the `litellm/…` IDs once the config is applied.

---

## Related

- [Architecture](./architecture.md) — source layout and chezmoi naming conventions
- [Profiles](./profiles.md) — `work` / `personal` selection
