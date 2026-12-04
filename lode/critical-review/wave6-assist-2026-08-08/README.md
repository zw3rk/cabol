# Wave-6 external assist notes (2026-08-08)

Attempted parallel assists while GLM middle-managers ran S1 / freeleaf / UL.

## During wave-6 run

| Lane | Result |
|------|--------|
| **Qwen 3.8-max** (Token Plan / `bl`) | Flaky: first dispatch EXIT=1 empty response; second also empty/timeout class. No durable critique landed. Do not thrash Token Plan under load — fall back to Grok or DeepSeek pro. |
| **Copilot Luna** (`gpt-5.6-luna`) | During wave: agent `env -i` PATH omitted Home Manager (`/etc/profiles/per-user/angerman/bin`), so `copilot`/`gh`/`codex` looked “missing”; plus GitHub auth was incomplete. |
| **Codex Luna** | Same PATH issue; plus `dispatch-codex.sh` had a corrupted `usage()` (stray `}//'`) → parse error. |

## Post-auth verification (same day, after `gh auth login`)

Login-shell / HM profile PATH:

- `gh` → `/etc/profiles/per-user/angerman/bin/gh` — **authenticated** as `angerman`
- `copilot` → same profile — smoke **`COPILOT_LUNA_OK`**
- `codex` → same profile (`codex-cli 0.146.0`) — direct `command codex exec` **`CODEX_LUNA_OK`**
- Fixed `~/.grok/skills/model-fleet/scripts/dispatch-codex.sh` `usage()` corruption

**Agent rule:** bare `env -i` must include `/etc/profiles/per-user/$USER/bin` (and prefer `KICKBACKS_TMUX=1` so codex does not open a tmux TUI).

Coordinator retained measured GLM evidence for all three lanes; assists were non-blocking during the run.
