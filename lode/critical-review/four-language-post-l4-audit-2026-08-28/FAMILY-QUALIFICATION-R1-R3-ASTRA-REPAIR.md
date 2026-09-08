R1–R3 private repair checkpoint: c07456391 (2026-09-08)

The full independent report PRIVATE-QUALIFICATION-968-INDEPENDENT-ASTRA-REVIEW.md was read before repairs. Supervisor authorization for all three repairs was relayed by the controller. These are private test/checker changes, not installed API changes, artifact acceptance, final compiler qualification, or tracked evidence/document projection.

R1: the reviewer identified that independent raw snapshot/retention arguments could be relabeled as either accepted pair member. RED3a8ee8111 adds reuse-A-as-B to the real Karda FC00 selected control. Copied native RED exit1 in33.754739s: one expected failure,32skips, no timeouts/errors. GREEN64686c648 replaces those arguments with opaque generation records sealed inside publish_one while its actual accepted member, D3 publication, snapshot, retained files, compiler-before hash and actual jobs are held together. Later pairing checks member root/generation, expected publication handle/receipt identity and distinct retained/compiler invocation directories; writer also joins those publication directories to typed core provenance. Copied native GREEN exit0 in38.326795s: real A/B, reuse, swap, another independently sealed same-route C/D pair, changed expected compiler identity, and prior source/stream/output controls. This does not turn a raw root into accepted publication evidence. Evidence: family-qualification-implementation/native-generation-{red,green}/build-*.json and run-1*. Raw workspaces preserved.

R2: RED9dd925a0b confirms valid numeric syntax1e999/-1e999/nested converts to infinity despite parse_constant. GREEN6c67fe02d adds a finite-float conversion hook. Finite values, recursive arrays, named-nonfinite rejection and decoded duplicate-key checks remain.10 Python tests pass; exact red/green streams are overflow-{red,green}.{stdout,stderr}. Integer handling and all evidence/hash domains are unchanged.

R3: RED5a1fa7532 adds an isolated private writer fault seam using explicit TEST-ONLY-NOT-EVIDENCE payloads, not fabricated accepted route/review rows. The late parent-sync failure reproduces the prior exception after publication (exit1,4.276653s), with visible files retained. GREENe6cb2bb9c returns a private publication record with candidate_sha256 and Confirmed|Uncertain reason. completion.json explicitly does not assert filesystem durability; callers must consume the publisher outcome. It never raises a cleanup-ineffective postpublication failure or removes published owned evidence to hide uncertainty. c07456391 retains the actual paired return values. Filesystem-only selected GREEN exit0,2.402411s,1selected/33skip. Both destinations contain identical candidate/provenance/completion bytes. Actual returned values distinguish confirmed success and injected parent-sync uncertainty. Failure after candidate write and after provenance write removes only the owned stage; unrelated sentinel bytes survive. Evidence: native-durability-{red,green}/, including writer-outcomes.json and retained-writer-states.json. Main finish still requires all40 real route rows; the fault seam has a distinct non-evidence schema. No compiler/evaluator was run for these filesystem controls.

All native controls used bounded120s commands with copied source/native hash records. The real publication tests used the attested cached f7 compiler closure with fail-only Dune sentinel. These are bounded implementation controls only. Final qualification must use the controller's repaired compiler composition (root16ead07a...), freshly attested and reviewed. No full40 candidate or accepted metadata was emitted by these controls.

Remaining acknowledged work: final producer must persist/consume Uncertain outcomes, not ignore them; strict private envelope/checker adapter and actual53 same-compile artifact/policy sidecars; complete live40 owner integration and paired complete-output checks; frozen document/policy sequencing; independent source/composition review and separately approved exact artifact projection. Previewa14 and promotionecb are separate follow-ups beyond the original968 review. Sidecar drafts are untracked and excluded from this checkpoint.

Exact source pins and commands

- 968c5a038: 968c5a0381308788054a86ff36412b54d7f73fbc
- a14a7b1be: a14a7b1be84fb615bd637e525efcba55e3d28403
- ecb0b7027: ecb0b7027e1f1223fec561acdf0b880de791eacb
- 9dd925a0b: 9dd925a0b561907174d2317fcd314ab14d6f69b0
- 6c67fe02d: 6c67fe02d9981d3b3b7a36d0d51ed068cf4cd1f0
- 3a8ee8111: 3a8ee81117d43af6be6631c5cf24500181bb5624
- 64686c648: 64686c64828213b16634143b3ed7c847c299e83b
- 5a1fa7532: 5a1fa75322510204edfe8e9b27736f11c824eb2b
- e6cb2bb9c: e6cb2bb9c17eb635648d2251e9c767030b4a4801
- c07456391: c074563910953ca9cd130387f492e5ee89ae33b6

native-generation-red:

```text
timeout --kill-after=10s 120s /private/tmp/cabol-completion-20260908/family-qualification-implementation/native-generation-red/test_private_execution.exe -runner sequential -only-test live-d123-composition:32:private candidate exports exact accepted pair
```

Cwd `/Users/angerman/Projects/zw3rk/cabol-four-language-final-20260908`; binary SHA256 `04bd3d11aa5ea6dd457b9cb3fa82b3270237bb466769c9be4ced11e5e947a028`; exit 1; elapsed 33.754739416s.

native-generation-green:

```text
timeout --kill-after=10s 120s /private/tmp/cabol-completion-20260908/family-qualification-implementation/native-generation-green/test_private_execution.exe -runner sequential -only-test live-d123-composition:32:private candidate exports exact accepted pair
```

Cwd `/Users/angerman/Projects/zw3rk/cabol-four-language-final-20260908`; binary SHA256 `fefd6b4fd539aec7e0eaad2117b937e8e4272a648768cb4fc5d65fe6f4916b33`; exit 0; elapsed 38.326795375s.

native-durability-red:

```text
timeout --kill-after=10s 120s /private/tmp/cabol-completion-20260908/family-qualification-implementation/native-durability-red/test_private_execution.exe -runner sequential -only-test live-d123-composition:33:private candidate finalization outcomes
```

Cwd `/Users/angerman/Projects/zw3rk/cabol-four-language-final-20260908`; binary SHA256 `f50f52e18a95e73d5ba2b1caffa9068a0026e015b0521cce8936fdae817fc105`; exit 1; elapsed 4.276652500s.

native-durability-green:

```text
timeout --kill-after=10s 120s /private/tmp/cabol-completion-20260908/family-qualification-implementation/native-durability-green/test_private_execution.exe -runner sequential -only-test live-d123-composition:33:private candidate finalization outcomes
```

Cwd `/Users/angerman/Projects/zw3rk/cabol-four-language-final-20260908`; binary SHA256 `74044281f57238f8e56baf3e81bbee1623edd50dc5f24524bf458b17647eca24`; exit 0; elapsed 2.402411083s.

Python exact commands (each independently bounded):

```text
timeout 120 python3 scripts/test/family/test_qualification_join.py
timeout 120 python3 scripts/test/family/test_qualification_preview.py
```

Preview a14 is a pure UNACCEPTED render adapter, not projection/acceptance: explicit proposed40rows and current source-bound53 summary; existing cell-minimum logic; census declaration slots plus21docs; unchanged R3 validation; exclusive scratch output. Six paired controls GREEN, including default renderer byte equivalence and no acceptance-loader access. Fixture summaries are in-memory only and contain no artifact/reviewer/outcome roots. Actual legacy22 stale source roots are rejected. A preliminary real53 emitter run subsequently supplied current observations, but no actual final document proposal was produced. Later final policy evidence must use exact frozen proposed SPEC bytes.

Promotion ecb follows RED5971b4520. The main promotion path now uses the validated manifest-selected source/path/stem/role rather than an independent first-name selector; rejects changed source key; reports the same unselected sources as the private route join. FC01 claim/port/refund positives and missing/duplicate/wrong-action/wrong-outcome ABI negatives run through real promotion; wrong-role RED then GREEN. Nine tests passed at ecb, ten after R2 overflow addition. Legacy support selector/cap helpers remain unchanged. No stored review root or protected expectation was refreshed.

Retained R3 raw return/visible state attestation:

```json
{
  "outcomes_path": "/private/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-live-d123-86b7e2.tmp/writer-outcomes.json",
  "outcomes": {
    "status": "TEST-ONLY-NOT-EVIDENCE",
    "confirmed": {
      "candidate_sha256": "5ecf24ac8f203655d4f8f8f6fc5d60902ecc6bce808f1d25876becd3507391c3",
      "durability": "confirmed"
    },
    "uncertain": {
      "candidate_sha256": "5ecf24ac8f203655d4f8f8f6fc5d60902ecc6bce808f1d25876becd3507391c3",
      "durability": {
        "uncertain": "fsync: injected parent sync failure"
      }
    }
  },
  "writer/sentinel": {
    "bytes": 20,
    "sha256": "aaaeb4ac066300057e738fbedce7e6b3a87721140d2501a05d63a8342047d245"
  },
  "writer/uncertain/provenance.json": {
    "bytes": 270,
    "sha256": "a5841bee833cb943555d0616ab916a201dc755f00f03b35adad93b56904134bb"
  },
  "writer/uncertain/candidate.json": {
    "bytes": 77,
    "sha256": "5ecf24ac8f203655d4f8f8f6fc5d60902ecc6bce808f1d25876becd3507391c3"
  },
  "writer/uncertain/completion.json": {
    "bytes": 380,
    "sha256": "1b8ea439d3de768702c47738658556e873eb1569fd6c7dcde17a81a3672af759"
  },
  "writer/good/provenance.json": {
    "bytes": 270,
    "sha256": "a5841bee833cb943555d0616ab916a201dc755f00f03b35adad93b56904134bb"
  },
  "writer/good/candidate.json": {
    "bytes": 77,
    "sha256": "5ecf24ac8f203655d4f8f8f6fc5d60902ecc6bce808f1d25876becd3507391c3"
  },
  "writer/good/completion.json": {
    "bytes": 380,
    "sha256": "1b8ea439d3de768702c47738658556e873eb1569fd6c7dcde17a81a3672af759"
  }
}
```

Raw states SHA256 `6e321cec82a361c19c974eeabccedbcd8dbb0575edb1cdab10f2bea29d3fd354`.
