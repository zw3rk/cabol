## ZCode / GLM-5.2 route review

Verdict: **client-side GLM-5.2 selection is qualified, but actual GLM-5.2 service is not qualified. Do not start Karda R5 under the current hard GLM-5.2 rule.**

### What R4 actually ran

The CLI selected and requested `zai/glm-5.2`. Z.AI returned `glm-5.3`.

Authoritative evidence:

- `/Users/angerman/.zcode/cli/config.json`, lines 24–26:
  `model.main = zai/glm-5.2`.
- `/Users/angerman/.zcode/cli/rollout/model-io-sess_6b502bc5-d585-4864-9bd7-60ae55561ec2.jsonl`:
  - lines 1–28: source `config`, selected model `glm-5.2`, request body model `glm-5.2`, response model `glm-5.3`;
  - line 29: selected/requested `glm-5.2`, followed by provider error 1311 about unavailable GLM-5.3.
- `/Users/angerman/Projects/zw3rk/cabol-karda-no-table-r4-20260814/.glm-logs/karda-no-table-r4-attempt1-sync-20260814-163000/karda-no-table-r4-attempt1-sync.log`, lines 1 and 12–17: Z.AI reports the GLM-5.3 plan error.
- Prior R3 evidence proves this changed during the day:
  - `~/.zcode/cli/rollout/model-io-sess_6ab71ab1-a31f-43ba-a541-4bdaf12956cc.jsonl`, lines 1–17: request and response are both GLM-5.2.
  - `~/.zcode/cli/rollout/model-io-sess_8c0877fc-9e92-4323-9d2f-19db3a970544.jsonl`, lines 1–14: request and response are both GLM-5.2.

Verified fact: the client did not select GLM-5.3.

Strong inference: Z.AI remapped the unchanged `glm-5.2` request to GLM-5.3 at the service boundary between R3 and R4.

The R4 dossier at `lode/critical-review/karda-no-table-r4-2026-08-14/README.md`, lines 32–58, should later be corrected. The synchronous run made 29 model requests; it was not rejected before its first model turn.

### Why `--settings` fails

Installed ZCode 0.16.3 contains inconsistent help and parser code:

- `/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs`, line 3176: help advertises `--settings`.
- The same file, line 3612: the strict global argument parser omits `settings`.
- Therefore `--settings` always fails before configuration loading. Flag ordering cannot repair it.

### Safe client-side pin

ZCode supports an environment override:

- `zcode.cjs`, line 2067: `ZCODE_MODEL` maps to `model.main`.
- Environment configuration has higher priority than user and project configuration.

Exact launch form:

```bash
timeout 1800 env \
  ZCODE_MODEL=zai/glm-5.2 \
  ELECTRON_RUN_AS_NODE=1 \
  /Applications/ZCode.app/Contents/MacOS/ZCode \
  /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs \
  --cwd /Users/angerman/Projects/zw3rk/cabol-karda-no-table-r5-20260814 \
  --mode yolo \
  --attach /absolute/path/to/WO-KARDA-NO-TABLE-R5.md \
  --prompt 'Execute the attached bounded work order. Respect its ACL and commit only when green.'
```

The existing manager adapter also inherits this variable:

```bash
timeout 1800 env ZCODE_MODEL=zai/glm-5.2 \
  "$HOME/.grok/skills/glm-lane/scripts/glm-dispatch.sh" \
  --sync \
  --cwd "$R5_WORKTREE" \
  --lane karda-no-table-r5 \
  --wo "$R5_WORKTREE/.glm-wo/WO-KARDA-NO-TABLE-R5.md" \
  --logdir "$R5_LOGDIR"
```

### No-model-call preflight

This preflight asks ZCode’s temporary workspace app for its resolved model. The installed temporary adapter explicitly rejects model requests at `zcode.cjs`, line 3509.

```bash
lane=/Users/angerman/Projects/zw3rk/cabol-karda-no-table-r5-20260814

request='{"id":"preflight-1","method":"workspace/readState","params":{"workspace":{"workspacePath":"'"$lane"'","workspaceKey":"karda-r5-preflight"},"preferWorkspaceDefaults":true}}'

printf '%s\n' "$request" |
  timeout 20 env \
    ZCODE_MODEL=zai/glm-5.2 \
    ELECTRON_RUN_AS_NODE=1 \
    /Applications/ZCode.app/Contents/MacOS/ZCode \
    /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs \
    app-server --cwd "$lane" --no-color |
  jq -e '
    select(.id == "preflight-1") |
    .result.settings.model.selected ==
      {"modelId":"glm-5.2","providerId":"zai"}
  '
```

I ran this preflight successfully. It resolved:

```json
{"modelId":"glm-5.2","providerId":"zai"}
```

This proves the client request selection. It cannot prove which model Z.AI will serve.

### Unsafe or ineffective routes

- `--settings`: advertised but unimplemented.
- Project-local `zcode.json`: can override the client request, but cannot stop provider remapping.
- `ZCODE_STORAGE_DIR` with copied configuration: creates extra state and does not solve remapping.
- `/model`, `--resume`, or TUI selection: mutates session state and still cannot control the server.
- Patching the installed bundle: unsafe and unnecessary.
- `builtin:zai-coding-plan/GLM-5.2`: uses the same Z.AI Anthropic endpoint. It is not independently qualified against the current remap.
- Reinstalling the older CLI: the observed change is after request transmission, so an older parser does not establish actual GLM-5.2.

### Recommended next action

Do not spend another Karda implementation attempt yet.

Choose one boundary:

1. Keep the hard actual-GLM-5.2 rule. Wait for Z.AI to restore it or qualify another endpoint whose response metadata says GLM-5.2.
2. Explicitly authorize provider-resolved GLM-5.3 for frontend work. Then start a clean R5 lane with `ZCODE_MODEL=zai/glm-5.2`, preserve request and response model identities, and describe the worker honestly as GLM-5.3.
3. Redefine the law as “client requests GLM-5.2.” This would qualify the launch technically, but it would knowingly allow GLM-5.3 execution and is therefore a governance change, not a diagnostic fix.

No repository, configuration, or session state was intentionally modified. No provider/model call was made during this review.
