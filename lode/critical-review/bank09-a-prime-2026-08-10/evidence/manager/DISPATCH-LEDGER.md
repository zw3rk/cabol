# Manager dispatch ledger

**Record date:** 2026-08-11

This is a manager reconstruction of the two exact outer dispatcher commands
from the invocation, the dispatcher `meta.env` files, and the outer start/end
receipts. It is not copied from dispatcher stderr. The dispatchers wrote their
own prompt, response, metadata, and stderr files under each `--logdir`.

## Frozen repository state

- controller: `/Users/angerman/Projects/zw3rk/cabol`
- controller branch: `audit/2026-06-17-findings`
- controller base/tip at dispatch: `84f3ec863f0c4991f04e7f795f99b743e5d7018a`
- lane: `/Users/angerman/Projects/zw3rk/cabol-bank09-a-prime`
- lane branch: `blaster/bank09-a-prime-20260810`
- lane base/tip before and after dispatch:
  `84f3ec863f0c4991f04e7f795f99b743e5d7018a`
- lane commits produced: none
- tracked lane changes produced: none
- untracked implementation paths produced:
  `scripts/run_blaster_bank09_a_prime.sh`,
  `scripts/test_blaster_bank09_a_prime.sh`,
  `test/blaster_bank09_a_prime/Common.lean`, and
  `test/blaster_bank09_a_prime/ObservationEquations.lean`
- manager-only untracked path: `.glm-wo/bank09-a-prime/`
- controller had extensive unrelated untracked scratch, frontend, log, and
  evidence residuals before dispatch. They were preserved. The preflight did
  not retain a full path snapshot, so this record does not invent one.

## Attempt 1 — preferred Copilot adapter

Exact manager command:

```bash
PATH="/etc/profiles/per-user/$USER/bin:$PATH" KICKBACKS_TMUX=1 \
timeout 1800 \
  /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-copilot.sh \
    --model gpt-5.6-luna --mode impl --effort high \
    --cwd /Users/angerman/Projects/zw3rk/cabol-bank09-a-prime \
    --prompt-file /Users/angerman/Projects/zw3rk/cabol-bank09-a-prime/.glm-wo/bank09-a-prime/WORK-ORDER.md \
    --logdir /Users/angerman/Projects/zw3rk/cabol-bank09-a-prime/.glm-wo/bank09-a-prime/luna-attempt-1-copilot
```

- start: `2026-08-11T02:54:21Z`
- end: `2026-08-11T02:54:29Z`
- outer/dispatcher exit: `1`
- model/mode/effort: `gpt-5.6-luna` / `impl` / `high`
- result: adapter returned `You have exceeded your monthly quota` followed by
  request ID `27D1:22FFFB:19F6D14:1E309C8:6A7A8EE2`
- accepted: no

## Attempt 2 — fallback Codex adapter

Exact manager command:

```bash
PATH="/etc/profiles/per-user/$USER/bin:$PATH" KICKBACKS_TMUX=1 \
timeout 1800 \
  /Users/angerman/.grok/skills/model-fleet/scripts/dispatch-codex.sh \
    --model gpt-5.6-luna --mode impl --effort high \
    --cwd /Users/angerman/Projects/zw3rk/cabol-bank09-a-prime \
    --prompt-file /Users/angerman/Projects/zw3rk/cabol-bank09-a-prime/.glm-wo/bank09-a-prime/WORK-ORDER.md \
    --logdir /Users/angerman/Projects/zw3rk/cabol-bank09-a-prime/.glm-wo/bank09-a-prime/luna-attempt-2-codex
```

- start: `2026-08-11T02:54:53Z`
- end: `2026-08-11T03:02:59Z`
- outer/dispatcher exit: `0`
- model/mode/effort: `gpt-5.6-luna` / `impl` / `high`
- accepted: no; dispatcher exit 0 was followed by independent rejection

The raw dispatcher paths were copied without editing under
`evidence/dispatcher/{copilot,codex}/`. The complete stderr streams are gzip
compressed; their decompressed SHA-256 values are recorded in the machine
receipt.
