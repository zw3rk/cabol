## PasCard S-02 review verdict

The no-change `DEFERRED` result was honest under the original work order. That order forbade cap changes, while both focused suites require cap recalibration. No product commit exists to accept.

However, the manager’s source-map analysis was incomplete. It examined only public `a4g_…` names. The full decoded map adds 16 S-02-private binders.

### Cap decisions

| Gate | Old measurement/cap | S-02 measurement | Verdict | Replacement |
|---|---:|---:|---|---:|
| FC03 raw Flat | 561 / `<620` | 636 | RECALIBRATE | `<700` |
| FC03 double-CBOR | 567 / `<625` | 642 | RECALIBRATE | `<700` |
| FC05 Claim CPU | 18,316,994 / `<19,000,000` | 20,574,809 | RECALIBRATE | `<21,300,000` |
| FC05 Claim memory | 73,318 / `<75,000` | 82,445 | RECALIBRATE | `<85,000` |

The values are performance envelopes, not protocol or semantic limits. Exact retained values and strict runtime outcomes remain the stronger regression checks.

Margin derivation:

- FC03 raw: old margin `620−561=59`; new minimum `636+59=695`.
- FC03 double: old margin `625−567=58`; new minimum `642+58=700`.
- The smallest practical common round ceiling is therefore `700`.
- Claim CPU: old margin `683,006`; new minimum `21,257,815`; round to `21,300,000`.
- Claim memory: old margin `1,682`; new minimum `84,127`; round to `85,000`.

The manager’s proposed `21,000,000` CPU cap would reduce prior headroom and is too low for the same policy.

### Exact FC05 baseline replacements

Use these deterministic values:

- fingerprint: `684e6ad27d32cb264bc930c8106b19fe`
- residual mode: `Some Residual`
- pretty: `59,992`
- compact: `38,262`
- map: `22,932`
- raw, unvalidated Flat: `833`
- raw Flat SHA-256: `affd6e7116da1aa7a68736c87de47ce01ecfcd9c844b0546c7be6bb61ff07b0c`
- Claim CPU: `20,574,809`
- Claim memory: `82,445`
- Cancel CPU: `13,424,066`
- Cancel memory: `53,194`
- PluC: `0.2.0`
- validated Flat remains unavailable with the unchanged exact reason:
  `pluc flat validation failed (exit 1): Parse error: Extra data after program`

Claim accept/reject and Cancel accept/reject remained strict and stable.

### Source-map correction

Full decoded comparison:

| Class | Before | After |
|---|---:|---:|
| Named segments | 407 | 450 |
| Unique mapped names | 127 | 139 |
| Public generated `a4g_…` | 95 | 91 |
| Existing raw-private `a4gN` | 6 | 6 |
| S-02 plain-private `aN` | 0 | 16 |
| Other reviewed names | 26 | 26 |

The four removed public mappings are exactly the obsolete outer ScriptContext shape operations. The 11 pinned semantic sites remain present.

The added private names are:

```text
a0 a1 a2 a3 a4 a5 a6 a7 a8 a9
a17 a18 a19 a20 a21 a22
```

This is consistent with the shared closed S-02 gate and is not evidence of semantic loss. But the repair must classify every mapped name exhaustively. These private names must never count as public or semantic evidence.

### Runner signal isolation

The one signal-11 occurred in `test_flagship_envelope` while invoking the shell `fake_pluc.sh` fixture, not while measuring the S-02 PasCard artifact. It was outside the S-02 diff and baseline ACL.

The final full gate did not reproduce it. I independently ran the focused validated-Flat test three times; all three exited `0`. Treat it as a separate intermittent process-runner issue if it recurs, not as an S-02 baseline or real-PluC failure.

### Commit acceptance

- New PasCard baseline commit: **none**
- No-change `DEFERRED`: **honest**
- Simple numeric-only repair: **not acceptable**
- Required next candidate: baseline/cap repair plus exhaustive source-map classification and mutation controls
- Existing S-02 substrate commits remain outside this lane’s acceptance decision.

## Scoped Luna-manager → GLM repair work order

```markdown
# WORK ORDER — PasCard S-02 baseline and envelope repair

Base: ec69dc4b12c4da4b2279d768524f404c568cc2fa
Branch/worktree:
  family/pascard-s02-baselines-20260813
  /Users/angerman/Projects/zw3rk/cabol-pascard-s02-baselines-20260813

Process:
- Luna is the middle-manager.
- Luna must read and follow glm-lane/SKILL.md fully.
- Luna dispatches one actual GLM implementer, waits, reviews its complete
  response/diff/commit, and independently reruns all gates.
- Luna must not implement the frontend/test changes itself.
- One GLM attempt plus at most one narrowly diagnosed repair.
- No push and no attribution trailers.

Write ACL only:
- test/pascard/test_threshold_v2.ml
- test/pascard/test_recovery_vault_v2.ml

No compiler, evaluator, backend, source, example, Makefile, status, or
documentation changes.

1. FC03 retained envelope
- Pin the exact S-02 tuple:
  pretty=51149, compact=34613, map=19243,
  raw Flat=636, double-CBOR=642.
- Recalibrate only raw Flat and double-CBOR caps to strict `<700`.
- Label Flat as raw external-tool output, not validated Flat.
- Preserve the existing pretty/compact/map/CPU/memory caps.
- Preserve strict accept and reject classification.
- Add mutation-sensitive checks:
  stale tuple; ±1 exact fields; old 620/625 caps; and any approved-cap
  mutation away from exactly 700 must reject.
- No dynamic expected values.

2. FC05 retained evidence
Update exactly:
- fingerprint 684e6ad27d32cb264bc930c8106b19fe
- residual Some Residual
- pretty 59992
- compact 38262
- map 22932
- raw unvalidated Flat 833
- raw Flat SHA-256
  affd6e7116da1aa7a68736c87de47ce01ecfcd9c844b0546c7be6bb61ff07b0c
- Claim CPU 20574809, memory 82445
- Cancel CPU 13424066, memory 53194
- PluC 0.2.0
- exact unchanged validated-Flat failure reason.

Recalibrate only Claim caps:
- CPU `<21_300_000`
- memory `<85_000`

Keep Cancel caps `<19_000_000` and `<75_000`.
Keep pretty/compact/map caps unchanged.

3. Exhaustive Source Map v3 evidence
Decode the live artifact and partition every mapped name into:
- exact public generated `a4g_…` set;
- exact existing raw-private set:
  a4g0,a4g2,a4g4,a4g6,a4g7,a4g8;
- exact S-02 gate-private set:
  a0-a9,a17-a22;
- exact reviewed non-generated names.

Reject every unclassified name.

Pin:
- named segments=450;
- unique names=139;
- public=91;
- raw-private=6;
- S-02 private=16;
- other=26.

Require the four retired ScriptContext shape mappings to be absent.
Require all 11 semantic mappings and exact spans to remain present.
Private names must never count as public or semantic evidence.

Runtime-produced/in-memory negatives:
- add unclassified a10;
- rename a private binder into public namespace;
- remove one S-02 private binder;
- restore one retired shape mapping;
- remove one semantic mapping;
- same-count replace one public mapping.

4. Actual S-02 semantic controls
Using the retained FC05 artifact, require strict failure for:
- wrong ScriptInfo tag;
- ScriptInfo arities 0, 1, and 3;
- non-constructor ScriptInfo.

Retain strict Claim accept/reject, Cancel accept/reject, unknown-action
rejection, and exact Uncosted reasons. Unsupported must never count as reject.

5. TDD and measurements
- Demonstrate old baselines/caps red before repair.
- Demonstrate stale and ±1 mutations red.
- Run three clean serial measurements and the existing parallel determinism
  test.
- Record exact fingerprints, sizes, costs, outcomes, PluC version, source-map
  partition, and validated/unvalidated Flat distinction.
- Make one focused commit only after green.

6. Independent bounded acceptance
timeout 1200 nix develop -c make test-pascard
timeout 1200 nix develop -c make examples-pascard
timeout 1200 nix develop -c make test-family-portfolio
timeout 1200 nix develop -c make test-family-native-identity
git diff --check ec69dc4b1..HEAD

Also verify:
- exact ACL;
- no weakened/soft/dynamic assertions;
- no skips or xfails;
- no prohibited trailers;
- no product source changes;
- no residual product dirt.

The earlier fake-PluC signal-11 is not an S-02 baseline failure. If it recurs,
record it separately and do not edit its out-of-ACL runner in this lane.

Final report:
PASS/FAIL/DEFERRED; base/tip; dispatcher command/log/meta/exit; commit and
paths; exact measurements and cap math; full source-map partition; every gate
and exit; residual dirt; no-push confirmation.

Claim boundary:
This qualifies PasCard’s post-S-02 test baselines and performance envelopes
only. It does not claim P0/P1, sample parity, public-cell promotion,
validated Flat, deployment readiness, or four-language completion.
```
