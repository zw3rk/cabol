# Inventory verification — midnight-membership-re-2026-10-04

Reviewer: hash-verifier (fresh context, independent). Date: 2026-10-04.
Scope: `SCRATCH/midnight-membership-re-2026-10-04/` artifact-pack integrity per the
three-point ask. Nothing outside `reviews/` was written; no artifact was modified.

## Check 1 — re-hash every INVENTORY.sha256 entry

Command (run from the pack root):

```
cd SCRATCH/midnight-membership-re-2026-10-04 && shasum -a 256 -c INVENTORY.sha256
```

Decisive output: exit code 0; `grep -c ': OK'` = **168 of 168** lines OK;
`grep -vc ': OK'` = **0** (no FAILED, no missing-file diagnostics).
Every file listed in `INVENTORY.sha256` (168 entries) re-hashes to its recorded SHA-256.

## Check 2 — inventory covers the capture-time tree

Command:

```
find . -name node_modules -prune -o -name .zcode -prune -o -name reviews -prune -o \
  -type f ! -name INVENTORY.sha256 ! -name runA-m2-capture.workflow.ts \
  ! -name runB-m2-verify.workflow.ts -print | sed 's|^\./||' | sort
```

compared (two-way `comm`) against `awk '{print $2}' INVENTORY.sha256 | sort`.
Fresh find = 165 files; inventory entries inside the compared scope = 164
(168 total minus the 4 ask-excluded entries).

- **On-disk-only: `smoke/decode-c2.mjs`** — the single file on disk absent from the
  inventory. Not a pre-capture omission: `/usr/bin/stat` gives its mtime as
  2026-10-04 13:54:04 vs INVENTORY.sha256 mtime 2026-10-04 13:52:14, i.e. it was
  created ~2 min *after* the inventory was written (and it was not created by this
  verification run, which began after 14:00). Per the ask's criterion ("only
  pre-capture omissions count as discrepancies") this is **not** a discrepancy, but
  it is reported as an observation: the live tree currently holds exactly one
  post-capture, un-inventoried file.
- **Inventory-only:** exactly the four entries the ask excludes from the find —
  `.zcode/workflow-runs/.gitignore`, `.zcode/workflow-runs/dwfeval-5105ce55-….mjs`,
  `runA-m2-capture.workflow.ts`, `runB-m2-verify.workflow.ts` — all of which
  re-hashed OK in Check 1.
- `reviews/` contains only sibling-verifier outputs (verify-op-tables.*,
  14:00–14:04) — expected post-capture, excluded per the ask.

**Result: no pre-capture omissions. Coverage confirmed** (with the decode-c2.mjs
post-capture observation above).

## Check 3 — M2 evidence-pack presence

Per-item `test -f` loop run over the pack; also cross-checked against Check 1
(a passing `shasum -c` proves existence of every inventory entry) and a fresh
`find contracts -type f`.

Present — confirmed:
- `contracts/*/src` (4): c0_scalar_control / c1_map_rw / c2_member_guard /
  c3_absent_read `.compact` sources all present.
- `contracts/compile-attempts.log`: present.
- `contracts/*/out` trees ×4: each has `out/zkir/*.zkir` + `*.bzkir`,
  `out/keys/*.prover` + `*.verifier`, `out/contract/index.js` (+ `index.d.ts`,
  `index.js.map`), `out/compiler/contract-info.json`.
- `analysis/` (7/7): op-tables.json, op-tables.md, ir-inventory.md, info-diff.md,
  ir-diff-C1-C0.md, ir-diff-C2-C0.md, ir-diff-C3-C0.md.
- `proofs/`: 14 resp files (7 check-resp + 7 prove-resp pairs), http-log.txt,
  decode.txt, envelope-hexdump.txt, sizes.txt (plus container-note.txt, extra).
- `scenarios/` gather.log: all six s1..s6 present.
- transcripts + input-output.json: s1, s2, s3, s6 present.
- replay-controls.log: s2, s3 present; absent in s1 and s6 (consistent with
  "only s2/s3/s5").

Absent vs the ask's stated pack contents — discrepancies:
1. `scenarios/s4-c2-guarded-insert-present/` — no `transcript.json`, no
   `input-output.json` (only driver.mjs + gather.log). Cause is inside the
   evidence itself: the gather aborted with `CompactError: failed assert: key
   exists` (s4 gather.log:9–16), so no transcript exists to package.
2. `scenarios/s5-c3-read-absent-fresh/` — no `transcript.json`, no
   `input-output.json`, and no `replay-controls.log` even though the ask names
   s5 among its holders ("replay-controls.log only s2/s3/s5"). The gather
   aborted with `CompactError: Error: expected a cell, received null`
   (s5 gather.log), and the pack documents the replay control as impossible:
   "The s5 replay control ('vs a state where k3 was seeded') is likewise
   impossible: there is no completed read_absent transcript to replay."
   (`scenarios/s5-s6-ABSENT-SEMANTICS.md:52-53`).

These absences are internally consistent (the aborted gathers cannot yield
transcripts), but they do not match the evidence-pack itemization in the ask,
so they are reported as discrepancies rather than silently accepted.

## Verdict

- Check 1: PASS (168/168 hashes match, exit 0).
- Check 2: PASS (no pre-capture omissions; one post-capture un-inventoried file,
  `smoke/decode-c2.mjs`, mtime 13:54:04 > inventory 13:52:14).
- Check 3: PARTIAL — contracts/analysis/proofs items all present; scenarios s4
  and s5 lack transcripts + input-output.json, and s5 lacks the replay-controls.log
  the ask enumerates (documented-impossible in the pack itself).

Overall: **discrepancies-found** (check 3 scenario items only; hash integrity and
capture-time coverage are clean).
