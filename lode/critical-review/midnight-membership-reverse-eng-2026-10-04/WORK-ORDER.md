# WORK ORDER — Lane MRE: map-membership reverse engineering (stop-gap spike)

**Issued:** 2026-10-04, controller (kimi, pane 0:4.1) → mus (pane 0:4.2).
**Priority:** top of queue. **Type:** research spike, user-directed.

## Directive (verbatim user intent, 2026-10-04)

"We should try to reverse engineer this as a stop gap measure." — the
user explicitly overrides the standing no-private-encoding rule
(`MIDNIGHT_ZKIR_TARGET_DESIGN.md:1472-1479`) **for investigation
only**. Nothing ships as "official" from this spike without the user's
explicit sign-off after the determination; the rule stands for shipping.

## Background (controller-briefed, verified)

- Official examples (election, private-bid, fungible-token) use
  `Map.member()` / map reads via compactc and work on Midnight.
- CABOL's direct (compactc-free) route cannot officially promote map
  lookups: schema fields `membershipProof` /
  `selectedValueMembershipBinding` exist but are hardcoded unbound;
  the pinned ZKIR `Instruction` enum (26 variants,
  `zkir/src/ir.rs:204-444`) has no membership vocabulary
  (`lode/current-limitations.md` §1; audit bundle
  `implementer/midnight-r4/upstream/` — full pinned tree at
  `…/upstream/ledger/`).
- Hypothesis to test: compactc's approach is an ENVELOPE-level binding
  (value enters circuit as ordinary input; prover attaches Merkle
  proof; VM/verifier checks against the map root), needing no
  in-circuit instruction. If so, the gap is in the zkir-native PROVER
  path, not the circuit — and an emission/prover-driving stop-gap may
  exist.

## Lanes (run as a workflow with concurrent subagents)

### M1 — upstream archaeology (no compactc needed; start immediately)
In `implementer/midnight-r4/upstream/ledger/` (pinned
`b3551952593f44e82308ca4802bfb849453ea199`):
1. Trace `membershipProof` and `selectedValueMembershipBinding`:
   every definition, constructor, call site, and serialization. Where
   are they POPULATED in the compactc/ledger proving path? Where
   hardcoded unbound in the zkir-native path? Exact file:line for each.
2. Verifier side: does the on-chain VM / proof verifier enforce
   membership against the ledger map root INDEPENDENT of the prover
   envelope (e.g. the `Member` state op binding reads externally), or
   is the envelope the only guard? This is the soundness question —
   answer it with code evidence.
3. Is there ANY existing entry point / feature flag / alternate
   function in the pinned tree that populates the binding for zkir
   proofs? If yes, the stop-gap may be a driving change, not a patch.

### M2 — compactc acquisition + reference artifacts
1. Re-acquire compactc 0.31.1 (it was on this host's PATH ~2026-09-30
   for the zkir-ir20-compat run — see
   `lode/critical-review/zkir-ir20-compat-2026-09-30/EVIDENCE.md` for
   the environment then). Document the acquisition path. STOP after
   three documented failed routes (report what was tried); M1/M3
   continue regardless.
2. Author MINIMAL Compact contracts: (a) insert + lookup of a present
   key, (b) `.member()` guard, (c) absent-key read behavior. Compile
   with compactc; capture zkir JSON, keys, and — via the LOCAL
   proof-server 8.0.3 container (docker image present) — proofs and
   full transaction envelopes. LOCAL SANDBOX ONLY (images present:
   proof-server 8.0.3, midnight-node 0.22.3, indexer 4.0.1). NO
   preprod submissions.
3. Diff the membership-relevant instruction stream / envelope against
   our direct route's map artifacts (15 verified map surfaces,
   boundary metadata — controller can point at exact trees on
   request). Report the delta precisely: which bytes/fields/instructions
   carry the binding.

### M3 — determination (depends M1+M2)
Produce the three-way verdict with evidence:
- **A — emission-only stop-gap feasible:** spec the exact
  emission/prover-driving changes; soundness analysis (what the chain
  enforces); what "official" would mean for it.
- **B — feasible only with an upstream prover patch:** spec the patch
  precisely (file:line, minimal diff) — this becomes the upstream-
  contribution scope.
- **C — infeasible:** the evidence.
Include: what breaks if the pinned toolchain advances; how the
stop-gap would be feature-flagged and labeled NON-OFFICIAL in the
compiler (fail-closed by default, opt-in env var, diagnostics never
claiming official status).

## Guardrails (binding)

- READ-ONLY across `src/`, codex-owned files, and the upstream bundle
  (except decompression into scratch if needed). Write ONLY:
  this dossier dir + `SCRATCH/midnight-membership-re-2026-10-04/`.
- No preprod submissions. No git mutations (controller commits).
- Load discipline: dune build -j 1; heavy runs only when 5-min
  load < 40; docker containers stopped when idle.
- STOP conditions: (1) compactc acquisition fails 3 documented
  routes → continue M1/M3, report env gap; (2) ANY evidence the
  chain does NOT enforce the binding (i.e. empty-binding proofs would
  verify) → report IMMEDIATELY as a soundness alarm, do not build a
  demo around it; (3) the spike starts needing src/ edits to answer a
  question → report, controller decides.
- Dossier: EVIDENCE.md per lane with verbatim transcripts (commands +
  outputs) for every claim; REPORT.md synthesizing the determination.

## Definition of done

The M3 determination (A/B/C) with evidence strong enough that the
user can decide ship/no-shop of a stop-gap, or authorize an upstream
patch, from the dossier alone.

<!-- CORRECTION 2026-10-04 (final dossier review, finding 2): the
     MIDNIGHT_ZKIR_TARGET_DESIGN.md rule cited above at lines 1472-1479 has
     moved to lines 1636-1637; the quoted substance is unchanged. -->
