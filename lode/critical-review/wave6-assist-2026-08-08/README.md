# Wave-6 external assist notes (2026-08-08)

Attempted parallel assists while GLM middle-managers ran S1 / freeleaf / UL.

| Lane | Result |
|------|--------|
| **Qwen 3.8-max** (Token Plan / `bl`) | Flaky: first dispatch EXIT=1 empty response; second also empty/timeout class. No durable critique landed. Do not thrash Token Plan under load — fall back to Grok or DeepSeek pro. |
| **Copilot Luna** (`gpt-5.6-luna`) | `copilot` binary exists in nix store but not on default PATH; with store PATH, **no GitHub auth** (`No authentication information found`). Need `gh auth login` / `COPILOT_GITHUB_TOKEN` for future. |
| **Codex Luna** | `codex` not on PATH this session; `dispatch-codex.sh` also hit a script quoting bug when tried earlier. |

Coordinator retained measured GLM evidence for all three lanes; assists were non-blocking.
