# Karda no-table R4 manager decision

Date: 2026-08-14

Verdict: **DEFERRED at the provider model-service boundary; no product candidate**

This file preserves the lane manager's decision and the exact bounded evidence
needed to resume the approved Karda TABLE removal. It is not a semantic or
architecture rejection.

## Repository boundary

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-no-table-r4-20260814`
- Branch: `family/karda-no-table-r4-20260814`
- Base and final tip: `659917322af849405a6c9c39b5d752c39d2c41a2`
- Tracked diff: none
- Commits: none
- Push/deploy: none
- Work order: `.glm-wo/WO-KARDA-NO-TABLE-R4.md`
  - bytes: 4,088
  - SHA-256: `36763d25a8fdfd56129152a7e08d3cd0b96f87e9cee3ced47090411ef47443f2`

The worktree remained at the exact controller-specified base. Only untracked
`.glm-wo/` and `.glm-logs/` evidence exists. No process remained active at the
stop.

## Dispatch facts

The middle-manager loaded the complete `glm-lane` skill and its two referenced
protocol files. It did not implement frontend code.

1. The normal asynchronous `glm-dispatch.sh` adapter ended with an empty
   response log and no edit.
2. The corresponding synchronous dispatcher ran under `timeout 1800`. It made
   29 requests for `zai/glm-5.2`, made no tracked edit, and exited 1. Response
   metadata reported `glm-5.3` for the first 28 requests. The final request hit
   provider code 1311:

   ```text
   Your current subscription plan does not yet include access to GLM-5.3
   Error: Turn execution failed (traceId: 9ca0dfa0-c61a-4604-ac3f-70500386a09c)
   ```

   This is not a Karda failure and is not recorded as quota exhaustion. The
   client did not select GLM-5.3. The independent review found strong evidence
   that Z.AI remapped the requested GLM-5.2 service to GLM-5.3.
3. Read-only inspection found `$HOME/.zcode/cli/config.json` explicitly pins
   `model.main` to `zai/glm-5.2`. The one materially different repair used
   direct headless ZCode with the documented `--settings` option, the same
   attached work order, `--mode yolo`, and a 1,800-second outer cap. Installed
   ZCode 0.16.3 rejected `--settings` before any model call even though its own
   help lists the option:

   ```text
   Unknown option '--settings'.
   ```

   Global user configuration was not changed.

The two authorized dispatch paths are exhausted. No further flag ordering,
session mutation, model call, or alternative frontend implementer was used.
The full independent route review is preserved verbatim in
`sol-xhigh-zcode-route-review.md`.

## Preserved raw evidence

The raw files remain in the isolated worktree. These byte counts and SHA-256
digests were recomputed by the controller.

| File | Bytes | SHA-256 |
|---|---:|---|
| `attempt1.log` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `attempt1.meta.env` | 563 | `3cf79f81a7c34a3c89e91dc56d1d0908056a2169a2ceb201c87de4c981ee2d40` |
| `attempt1.pid` | 5 | `4c4ebb9614ef823bd04e5eba65e59286a4314d3a063e2eaa221d38fc21723cea` |
| `attempt1-sync.log` | 3,060 | `e6048bb3690dcd63f4ba508f4ebf7b6918347fc911d19ec7cb1288c4673f7567` |
| `attempt1-sync.meta.env` | 603 | `7133cb10487e9ed69d9e8808002966a69033fc2d2a0b889cadf3b2c03eeec5a5` |
| `attempt2-glm52.log` | 3,520 | `61d690e085b3c72c6aac4bb18c892fc670d89ff05a08472974112038f8a9f21c` |
| `attempt2-glm52.meta.env` | 640 | `a1cdce696c08c4de38c29f433c9a28d4ec1f31d23a875090a31036a2359d34fb` |
| `manager-report.md` | 4,352 | `f39e05e836347f209e7772bdb0f3b15c89f38f737a7a21cd7288aeb53df5da3b` |
| `sol-xhigh-zcode-route-review.md` | 5,592 | `62c7aa5a05ccd6f546d57211bbd0f0fa919909356091a43d49bee8aa4d0c54bf` |

## Verification and claim boundary

- `git diff --check` exited 0.
- `git diff --name-only 65991732..HEAD` was empty.
- No ACL breach or attribution trailer exists because no tracked change or
  commit exists.
- Product and example tests were not rerun because there was no candidate.

Public TABLE syntax is **still enabled** at this tip. The tracked facade still
exports `Table` and `Array_core`, and `Surface` still accepts the tabular
grammar. No `KARD-E1900` boundary, fixture migration, installed API removal, or
native array-showcase qualification was implemented.

Resume only after response metadata qualifies an actual GLM-5.2 frontend route,
or after the user explicitly authorizes a different provider-resolved model or
frontend implementer. A client-side `ZCODE_MODEL=zai/glm-5.2` pin alone does
not qualify the served model. Do not count the deprecated TABLE examples as
accepted Karda coverage while this boundary is open.
