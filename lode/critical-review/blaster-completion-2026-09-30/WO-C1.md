# WO-C1 — common provenance v2: toolIdentity sealing, UL-evidence runner path, receipt writer v3

Incorporates `WORK-ORDER-COMMON.md` (all ten terms). The frozen shapes are in
`interfaces-freeze.md` v1.1 §1, §2, §3.1 — implement exactly those; no worker
invented formats.

- **Task ID:** C1. **Objective:** extend the common provenance boundary and
  runner so both product and UniversalLift evidence runs seal `toolIdentity`
  (+ `toolIdentityDigest` in the completion record), the UL target becomes an
  evidence-bearing path per §3.1, the receipt writer emits v3
  (`proof-run-v3`) with sealed axiom inputs, and evidence-bearing runs refuse
  `BLASTER_ALLOW_EXTRA_TARGETS=1`.
- **Worktree / branch:** `blaster/c1-20260930` @
  `~/Projects/zw3rk/cabol-blaster-c1-20260930` (base: post-B-integration HEAD
  recorded in `ledger.json` at dispatch).
- **Allowed writes:** `scripts/blaster_provenance.py`,
  `scripts/run_blaster_manifest.sh`,
  `scripts/write_blaster_evidence_receipt.py`, plus new
  `scripts/test_blaster_provenance_v2_unit.py` (hermetic, no nix).
- **Forbidden:** everything else — notably `scripts/blaster_status.py` (C2's),
  `Makefile`, `test/blaster_evidence/*`, `flake.nix`.
- **Required behavior (summary; §-refs are interfaces-freeze v1.1):**
  1. §1 `toolIdentity` block sealed by the stamp: runner+provenance
     repo-relative paths and sha256; generator executable path+sha256;
     `generatorRevision.gitRevision` + `dirty` computed per §1 (porcelain over
     `scripts src test flake.nix flake.lock`, untracked counts; no git ⇒
     `unknown`/`true`). Completion gains `toolIdentityDigest`.
  2. §3.1: evidence targets are exactly `*.Theorems` and
     `CabolBlaster.UniversalLift`; UL-evidence runs do prior-object removal of
     `UniversalLift.olean`/`.ilean`, mandatory `BLASTER_NIX_PROOF_TOOLS`
     resolution, stamp emission with the `deepPin` section
     `{bank, moduleDigests, closureDigest}` over the copied-in committed
     modules (required sets: interfaces-freeze per-bank table), completion
     with `theoremObject` = fresh UL `.olean`. `BLASTER_ALLOW_EXTRA_TARGETS=1`
     refused on any evidence-bearing run; no other target emits stamps.
  3. §2: writer emits `schemaVersion: 3 / proof-run-v3` for Valid with the
     v2 field set + `toolIdentity` + `toolIdentityDigest` + `theoremRole` +
     `axiomCheck` (sealed CLI inputs: log path, declaration-set digest, policy
     version; published once, complete — never post-edited). Failures remain
     `proof-attempt-v1` under `attempts/`.
  4. Keep stamp/completion records canonical, single-line, ≤64 KiB.
- **Failing tests (hermetic unit, no nix/Lake; fake tool paths in tmpdirs):**
  toolIdentity sealing + digest; dirty-tree detection incl. untracked file;
  UL evidence gating (stamp+completion emitted for the UL target; a
  non-evidence target emits nothing — negative); extra-target refusal
  (negative); deepPin digest over a synthetic module set incl. tampered-module
  negative; writer v3 field exactness (missing axiom input ⇒ refuse;
  mutated sealed input ⇒ refuse).
- **Bounded verification commands:** `python3
  scripts/test_blaster_provenance_v2_unit.py`; `python3 -m py_compile` on all
  three files; `bash -n scripts/run_blaster_manifest.sh`; existing hermetic
  suite `make test-blaster-evidence-freshness` (if it remains hermetic; if it
  breaks because v3 supersedes v2 expectations, update its expectations to the
  frozen v3 shapes — that is not test weakening, it is the reviewed schema
  change).
- **Non-goals:** no status classification changes (C2), no axiom policy file
  (C3), no live Lake runs, no Makefile changes.
- **Handoff:** report per WORK-ORDER-COMMON §8.
