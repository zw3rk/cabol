# Blaster completion campaign — 2026-09-30

Goal: `lode/GOAL-BLASTER-COMPLETION-GLM-WORKFLOW-2026-09-30.goal` (user-directed
2026-09-30). Plan: `lode/BLASTER_NEXT.md` (B0–B7, B8 after closure), accepted by
`lode/critical-review/blaster-plan-2026-09-29/r3-astra-review.md`.

Authority: GLM-5.3 supervisor/controller; GLM-5.3-Flash implementation workers
in isolated task-qualified worktrees; fresh Muse (max reasoning) at the six
trust-critical gates. Never push. Frozen CABOL surface. Honest counts only.

Current product state: **0/24 product-closed** (see `baseline-b0.md`).

## Dependency DAG

```
A freeze baseline + interfaces (this dossier) ── Muse G1
├─ B  fast-gate repairs (parallel lanes)         ┐
├─ C  evidence trust boundary (limited lanes)    ├ after B∪C: G2 (evidence)
│   └─ C4 mutation tests after C1+C2             │
├─ D  theorem semantics (limited lanes, after B) ┘ G3 (semantics)
├─ E  generator identity (after D; tooling from B-ID) ── G5 (repin)
├─ F  campaign driver (after C1+C2+C3)              ── G4 (driver)
└─ G  freeze proof revision (needs B,C,D,E,F all accepted) ── serial
   └─ H  proof campaign: 17 direct + 7 refinement rows (serial, bounded)
      └─ I  status regen + doc sync + final claim ── G6 (final)
```

## Lane table (first waves)

| lane | task | files (write ACL) | branch / worktree | base | model | status |
|---|---|---|---|---|---|---|
| B-SEL | strict `BLASTER_CTF_CASES` selector validation + regressions | `scripts/test_blaster_ctf_strict.sh`, `scripts/test_blaster_ctf_strict_driver.sh` | `blaster/bsel-20260930` @ `~/Projects/zw3rk/cabol-blaster-bsel-20260930` | `81e95a325` | Flash | pending |
| B-ENV | prep-CEK matrix proof-tool env handoff (`env -i` whitelist) + paired tests | `test/blaster_prep_cek/run_ctf_matrix.sh`, `scripts/test_blaster_ctf_prep_cek_matrix_unit.sh`, `test/blaster_prep_cek/fake_ctf_driver.sh` | `blaster/benv-20260930` @ `~/Projects/zw3rk/cabol-blaster-benv-20260930` | `81e95a325` | Flash | pending |
| B-HB | heartbeat + flake pin source-path repairs (facade → real sources) | `scripts/test_blaster_product_integrity_structural.sh`, `flake.nix` | `blaster/bhb-20260930` @ `~/Projects/zw3rk/cabol-blaster-bhb-20260930` | `81e95a325` | Flash | pending |
| B-CAP | direct-matrix cap enforcement + per-attempt logs/workspaces | `scripts/test_blaster_direct_matrix.sh`, new `scripts/test_blaster_direct_matrix_caps.sh` | `blaster/bcap-20260930` @ `~/Projects/zw3rk/cabol-blaster-bcap-20260930` | `81e95a325` | Flash | pending |
| B-ID | generator-identity keep/diff/baseline-reconstruct tooling | `scripts/test_blaster_generator_identity.py`, new unit test | `blaster/bid-20260930` | `81e95a325` | Flash | pending |
| B-FAST | `test-blaster-fast` aggregate + hermetic/integration split + CI | `Makefile`, `.github/workflows/ci.yml` (sole owner) | `blaster/bfast-20260930` | post-B-integration HEAD | Flash | pending |

Shared-hotspot ownership: `Makefile`, `flake.nix`, `.github/workflows/ci.yml`
each have exactly one Wave-B writer (B-FAST owns Makefile+CI after B-SEL/B-ENV/
B-HB/B-CAP integrate; B-HB owns flake.nix). `scripts/blaster_status.py`,
`scripts/blaster_provenance.py`, `scripts/run_blaster_manifest.sh`,
`scripts/write_blaster_evidence_receipt.py` are Wave-C files; no Wave-B lane
writes them. `test/test_blaster_theorem.ml` is Wave-D only.

Wave C lanes (max 2–3 concurrent, trust-critical): C1 common provenance v2 +
runner binding incl. the §3.1 UL-evidence extension
(`blaster_provenance.py`, `run_blaster_manifest.sh`,
`write_blaster_evidence_receipt.py`); C2 UL receipt v2 + status v3/UL-v2
eligibility + self-test rework (isolated fixtures, accept honestly-open
registry) (`blaster_status.py`, `rebuild_blaster_universal_lift.sh`); C3 axiom
policy v2 + the §4 live-check contract (`check_blaster_axiom_allowlist.py`,
new `scripts/blaster_axiom_policy.json`,
`print_blaster_product_axioms.sh`); C4 mutation tests (new
fixtures/scripts; after C1+C2 accepted). **Integration step C-int:** after C2
integrates, the supervisor regenerates the honestly-open registry
(`make blaster-status`) and requires `--check-drift` green as a G2 entry
criterion.

Wave D lanes (after B-FAST; new test files, one dune-stanza edit each,
integrated serially): D1 `OCCURS` tails ± `ASSUME VALID LEDGER CONTEXT` +
DUMP2 removal (the DUMP2 diagnostic is formally B8 work, bundled into D1
solely because D1 already owns the scoped `test/test_blaster_theorem.ml` edit
— shared-hotspot efficiency, not scope creep); D2 partial operations vs CEK;
D3 Lean-keyword identifiers. D/E/F lane ACLs are published when their WOs are
authored; the B-ID WO is authored before Wave-C dispatch (E depends on its
tooling). Three lanes editing one dune file integrate serially.

## Muse gate schedule

| gate | subject | when | status |
|---|---|---|---|
| G1 | workflow DAG + frozen interfaces | after Stage A commit, before broad dispatch | pending |
| G2 | evidence + provenance implementation (C1–C4 accepted+integrated) | after Wave C | pending |
| G3 | theorem-semantics implementation (D1–D3) | after Wave D | pending |
| G4 | campaign driver + immutable retention (F) | after Wave F | pending |
| G5 | generator-identity delta + repin (E) | after Wave E review | pending |
| G6 | final 24-row evidence + product claim | after Wave H + status regen | pending |

Each gate: candidate committed → clean task-qualified review worktree at that
commit → bounded prompt file → new `muse exec --json --workspace … --reasoning-effort
max …` process, `pipefail` + `tee`, producer exit captured → raw output +
final review preserved verbatim under `muse/g<N>/` → explicit ACCEPT required;
REVISE → corrective WOs + fresh re-review; REJECT → stop dependent stage.

## Resource schedule

- Worker lanes run only lightweight hermetic checks (bash/python/make script
  targets, `dune -j 1` only where a lane needs an OCaml test binary); no
  Lake, no `nix build` of proof tools inside worker lanes.
- Heavyweight gates (prep-CEK qualification, identity regeneration, proof
  rows, UL rebuilds) run serially, controller-scheduled, under
  `scripts/run_lake_timeout.sh` / `BLASTER_LAKE_TIMEOUT_SECONDS`, one at a
  time, only after confirming host load has headroom; never concurrent with
  each other; logs via `tee`, never `tail`-only.
- Max 4 simultaneous writer worktrees initially; raise only with evidence of
  disjoint ACLs and host headroom.

## Status log

- 2026-09-30 Muse G1-r2 (fresh session, max reasoning, worktree at
  `b470f4a9a`): **ACCEPT** — all round-1 P1/P2 resolved; 6×P3 polish
  applied post-acceptance (base-string alignment, ledger v1.1 tag,
  --theorem qualified-id namespace fix, §3.1 placement, applied-list
  precision, Makefile added to §1 dirty paths). Gate G1 CLOSED.
  Verbatim review under `muse/g1-r2/`.

- 2026-09-30 Stage A: baseline recorded (0/24, drift+vacuity green); dossier
  created; interfaces frozen (`interfaces-freeze.md`); Wave-B WOs authored;
  G1 queued.
- 2026-09-30 Muse G1 (muse 1.4.0, max reasoning, fresh session, worktree at
  `81e95a325`): **REVISE** — 3×P1 (UL-evidence C1/C2 split; revision/dirty
  closure eligibility; axiomCheck immutability), 7×P2, 6×P3. Raw stream +
  final review under `muse/g1/`. Amendment v1.1 applied to
  `interfaces-freeze.md`, `CAMPAIGN.md`, `ledger.json`, `baseline-b0.md`,
  `WO-B-SEL.md`, `WO-B-ENV.md`; dispatch base aligned to `81e95a325` with
  docs-only-delta proof recorded; controller pre-built `cabol.exe` in the
  benv worktree (matrix executor prerequisite); fresh G1-r2 review queued.
- Script-review gate (GLM-5.3 subagent, pre-submission law) on
  `workflows/wave-b.ts`: REVISE → 3×P1 fixed (empty second phase; branch-name
  interpolation; B-ENV gate prerequisite) + ACL/trailer controller checks
  added; delta re-review pending.

## Contended-run record (2026-09-30, Wave-B integration)

`make test-blaster-status` failed at integration: `test-blaster-evidence-freshness`
ERRORed 12/13 tests, each on `nix path-info …#blaster-proof-tools` timing out
after 30 s — nix-daemon contention from unrelated concurrent user builds
(codex rust build + darwin system rebuild), not a code regression: none of the
four integrated lanes touch provenance/status/writer imports, and
`./scripts/test_blaster_status.sh` (self-test + drift + vacuity +
anti-fake-close + registry guards) passed exit 0 standalone. Per the resource
law this run is preserved as **inconclusive due to contention**; the smallest
affected gate (`test-blaster-evidence-freshness`) is re-run before G2 entry
and at Wave-G fast-gate rerun. All other Wave-B integration checks green:
test-blaster-ctf-driver, test-blaster-ctf-prep-cek-matrix-unit,
test-blaster-product-integrity-structural, direct-matrix caps script, drift,
vacuity.

Wave-C concurrency decision: B-ID + C1 + C2 + C3 dispatch together (exactly
the 4-writer cap). The plan's "fewer simultaneous lanes" for Wave C addressed
shared trust-critical files; the lane ACLs are pairwise disjoint (verified by
the script reviewer), so the cap, not file-sharing, is the binding limit.

## Status log (cont.)

- Wave C + B-ID (dwfrun-4d4e8056): 4/4 gate-pass. Supervisor review: all
  four ACCEPT (diffs inspected, full verification reproduced per WO). One
  in-lane ACL breach (C1 touched test_blaster_evidence_freshness.py) was
  caught by the controller integrity check and repaired by the worker
  (revert + history rewrite to a clean single commit). Integrated:
  C1 0ad7d7d1f, C2 a7c809a84+ac27417d0 (worker-reported full SHAs were
  wrong beyond prefix — resolved via rev-parse), C3 7782cde34+774387828,
  B-ID d85ce9e20.
- Union defect found at integration: C2's fixture/classifier vs C1's
  integrated seal (missing toolIdentity handling). Controller made two
  one-line seam repairs (recorded); the substantive classifier defect went
  to corrective lane C-INT (WO-C-INT, dwfrun-bdcc6828): status was stripping
  toolIdentity/toolIdentityDigest as "extensions" before core validation —
  fixed in e5fe02213, integrated 945afa34a. Full union battery green
  (statusunit/selftest/provunit/drift/vacuity/status.sh all exit 0).
- C-int: registry regenerated at 63d748531 — still honestly 0/24; residual
  rows now carry `universalLiftReceipt: legacy-unsealed` (digest-only UL
  receipts demoted per freeze §3).
- Wave 3 dispatched (dwfrun-24fdf58c): B-FAST (Makefile+CI aggregate; dry-run
  gate — full aggregate controller-run once nix recovers) + C4 (evidence
  mutation tests over the real writer/provenance/status stack) + F (campaign
  driver). Wave D lanes DEFERRED until the nix daemon frees up (they require
  `nix develop -c dune`); evidence-freshness recheck remains deferred for the
  same reason and is a G2 entry criterion.

- Muse G2 (fresh session, max reasoning, worktree at 10b48d366): **REVISE** —
  "the boundary is sound but the campaign cannot close a row": 4×P1
  fail-closed integration defects (status rejects honest multi-target
  completions; UL rebuild misses mandatory runner env; production UL writer
  reads toolIdentity from the wrong dict; driver deletes sealed workspaces),
  3×P2 (freshness broken at HEAD; driver trusts writer-Valid over status; UL
  skip trusts shape), 7×P3. No bad-close path found; frozen syntax untouched.
  Verbatim review under muse/g2/. Freeze amended (undeclared-extras rule;
  per-attempt durable sealed inputs) at a8df9b036. G2FIX corrective lanes
  (C-INT4/F-INT/C-FRESH) dispatched as dwfrun-ea282fa0.

- 2026-09-30 (later): nix daemon recovered; `.#blaster-proof-tools` rebuilt
  once for the post-B-HB flake state (bounded 3600s, exit 0). Deferred gates
  all green at HEAD: hermetic evidence-freshness, nix-identity script (exit
  0), `make test-blaster-status`, and the FULL `make test-blaster-fast`
  aggregate (exit 0, incl. the OCaml generator suite via `nix develop -c
  dune exec -j 1 -- test/test_blaster_theorem.exe -runner sequential`).
  G2FIX integrated (939ba9657/79b989614/1c3e19c26/d02aef2a9). Wave D
  (D1/D2/D3) dispatched as dwfrun-4c60222e. G2-r2 queued on the fixed
  implementation.

- Wave E COMPLETE: baseline verified 24/24 at 011c428e5; candidates diffed
  (r1 + post-D-INT r2 packs); every delta causally classified (D2b
  Option-totalling + ctf-08 use-site hunks + D-INT ListTail/guard + Sept
  CPS/binder fixes; manifest metric-only); Muse G5 r1 REVISE (5×P1) →
  corrections → r2 REVISE (1 remaining: a controller edit that had silently
  failed to apply — admitted and grep-verified this time) → **G5-r3
  ACCEPT**. Anchored repin executed (--emit == independent anchor table
  over the reviewed trees, 24/24; header+order preserved); identity gate
  twice from clean generation — both exit 0. Identity joined
  test-blaster-fast as a required gate. Gate scoreboard: G1-r2, G2-r3,
  G3-r2, G4-r2, G5-r3 ACCEPT; G6 pending final.
- run_blaster_prep_cek_gate.sh exits 0 despite 'dune: command not found' (qualification false-green outside devshell; found during Wave G — rerun used nix develop -c; gate must fail-closed on missing tools)

- Wave G close + Wave H smoke campaign (2026-09-30 evening): qualification
  green after exposing a prep-cek gate FALSE-GREEN defect (missing dune ⇒
  exit 0 outside the devshell — recorded; reran inside nix develop -c:
  census/semantics/mutation all exit 0). Six controller smoke-hardening
  fixes, each committed with re-freeze (live-check lake cwd; bare leanName
  ids + --module contract; product-final targets='*' with digest binding;
  nix resolution timeout 30→180s; classifier agreement check; fixture
  alignments): ctf-01 CLOSED end-to-end (Valid v3 receipt + live axiom
  check + status Valid/productClosed + ledger closed). FINAL proofRevision
  `4b4ef40689eb1928e4c5011664e6be9861a1623b`; full 24-row campaign
  launched from `~/Projects/zw3rk/cabol-blaster-proof-run` (nohup, 13h
  bound, serial rows, per-row TSV caps).

- Wave-H first pass (proofRevision 4b4ef4068, attempts now superseded):
  ctf-01 CLOSED end-to-end; ctf-02/03/04 TIMED OUT mid-proof at the 1200s
  caps; ctf-05's live axiom listing wraps lines (parser defect). Campaign
  stopped; two measured amendments applied (wrapped-listing join; uniform
  3600s caps per freeze §6) with every frozen table/pin re-pinned — nine
  suites green. PROCESS NOTE (honest): re-creating the proof worktree for
  the new revision removed the first pass's attempt directories before
  archiving them out-of-tree; those attempts belonged to the superseded
  revision and no current claim rests on them (all failed; none closed at
  any live revision), but the destruction-before-archive is recorded as a
  process defect — future revision bumps archive `campaign-2026-09-30/`
  first. proofRevision now `dc754017c`; campaign relaunched fresh.

## PAUSE RECORD — 2026-10-05 (user-directed)

Campaign PAUSED by user direction mid Wave-H pass 5 (a resumable retry at
the frozen proofRevision `5da5f524c8c7e27f073639ccbe8bf21c9cc6db79`).

- **Honest current count: 5/24 closed** with complete sealed v3 evidence:
  ctf-01-sell-nft, ctf-03-multisig-treasury, ctf-05-purchase-offer,
  ctf-09-multisig-treasury-v3, bank-03-increase-balance. Canonical receipts
  live in the proof worktree's `test/blaster_evidence/`; ledger snapshot +
  attempt logs archived at `wave-h-attempts/pass-5-pause-5da5f524c/`.
- 19 rows open, all wall-clock timeouts at the frozen 3600s caps on the
  shared host (load swings ~6-45 from unrelated concurrent builds); 2 rows
  (bank-08, bank-10 — refinement) were mid-flight at pause; their partial
  attempt state is preserved.
- Gates: G1-r2/G2-r3/G3-r2/G4-r2/G5-r3 all ACCEPT; G6 (final claim) not
  run — it belongs to Wave I, which resumes after the proof campaign.
- Registry remains honestly 0/24 in the committed tree (it regenerates only
  at Wave I from the worktree receipts; the 5 Valid receipts are worktree
  state until then).

### Resume procedure (exact)

The proof worktree `~/Projects/zw3rk/cabol-blaster-proof-run` (detached at
`5da5f524c…`, ledger self-consistent) is preserved AS-IS — do not remove it;
it carries every sealed receipt, attempt tree, and the row ledger. To resume
proof passes on a quiet host:

    TOOLS=$(nix build .#blaster-proof-tools --no-link --print-out-paths)
    cd ~/Projects/zw3rk/cabol-blaster-proof-run
    nohup timeout 86400 nix develop -c env \
      BLASTER_NIX_PROOF_TOOLS="$TOOLS" \
      python3 scripts/blaster_campaign.py > /tmp/wave-h-resume.log 2>&1 &

Closed rows revalidate and skip; timed-out rows retry with fresh immutable
attempts; nothing invalidates. Then Wave I: `make blaster-status` from the
worktree (registry), the final gate battery (drift/vacuity/anti-fake-close/
freshness/identity/axiom + `make test-blaster-fast`), doc reconciliation
(STATE/GAPS/ROADMAP/corpus writeup), fresh Muse G6, and the exact-count
claim. If the worktree were ever lost: recreate it at `5da5f524c`, restore
`ledger.json` + `test/blaster_evidence/` receipts from
`wave-h-attempts/pass-5-pause-5da5f524c/` (receipts archive also under
`test/blaster_evidence/archive/` inside the snapshot), and re-run —
closed-row revalidation will confirm them.
