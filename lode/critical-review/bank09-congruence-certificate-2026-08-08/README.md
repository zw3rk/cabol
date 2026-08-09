# Bank-09 Wave-9 congruence certificate — Deferred evidence closeout

**Date:** 2026-08-08
**Classification:** **DEFERRED**
**Branch:** `blaster/harden-w9-deferred-evidence`
**Lane base:** `82501a5305edacb296f3a7e3594b3796ccb38015`
**A/B controller starting base:** `6984c3546e354defd1b0c06e8d995979a062532d`

This is an evidence-only closeout after Lane A/B failed actual interface
acceptance. It makes no Lane C claim and does not create or imply a
certificate proof.

## Decision

The exact classification is **DEFERRED**, neither `Valid` nor `Falsified`;
`newValidOrFalsifiedClaim=false`. Lane C was not created because the goal
requires reviewed `PASS` results for both Lane A and Lane B.

Lane A's generic structural core initially passed its manager's checks. Fresh
review makes Lane A **PARTIAL**, while the actual A/B/C interface acceptance is
**FAIL**: the actual
`accountInputBalance` and `accountOutputBalance` observations are
`Option Integer`, while A provides only `Integer`/`Bool` values and treats all
observations as `Integer`. It therefore cannot consume B's option-integer
schema or express the real nine-field semantics. The generic core is
recoverable utility only and was not merged in this Wave-9 result.

Fresh xhigh Lane A audit findings:

- The checker verifies that all nine observation bindings exist, but its root
  reachability check covers only branch nodes; it does not prove that
  observation/binding values are dependencies of the root.
- The synthetic positive leaves most observations unused.
- The evaluator-agreement result compares two internal evaluator definitions
  only; it does not use certificate validity to connect CABOL, CEK, or the real
  product semantics.

Lane A tips were `566919c1` (initial) and `ba4a6387` (corrective), both with
exit 0. Lane B's initial run exited 143 after its manager stopped a recursive
node-ceiling generator at approximately 5.5 GB RSS. Corrective tip `be690522`
exited 0. Its advertised corrected suite exited 0 in 1.04 seconds with maximum
RSS 24,494,080 bytes, but that is not interface acceptance.

The independent exact Lane B negative swaps accept/reject terminal meanings
or then/else semantics while recomputing local identities. The extractor still
exits 0, reports `rootRepresentation=c31`, and leaves the canonical
`sourceIdentity.trace.sha256` unchanged. The advertised edge negative changes
reachability/count and therefore misses this control. The alpha test renames
nodes but does not reorder them. Production mode honestly rejects because no
genuine structured CEK residual trace emitter/artifact exists.

The positive and swapped manager output digests are, respectively,
`c67114dd21a1b544df2a15ddf07bea34584b5c7b3e918db0b1ea121efdbdb4c0` and
`ca4e520af9fc4eab2ea43b3ed0bad7c7de1395cd2d7e1d52838ab762886fd5e1`.
The fresh review showed the canonical trace digest only as the abbreviated
value `8382b063...86683ad`; the omitted hex is not reconstructed here.

## Baseline boundary

`make test-blaster-bank09-congruence-probe` exited 0. The proof-clean
`ObsCongruenceProbeBase` plus `bank09_obs_eq_3x2_witness` built with exit 0
under a 300-second cap. The semantic probe was intentionally capped at
1 second and timed out with exit 124; this is known unresolved context, not
fresh failure evidence.

## Smallest measured frontiers

The frontiers are ordered:

1. Typed `Option Integer` observation/value/equality support in the checker
   interface.
2. Content-stable transitive committed-root representation and an exact,
   locally recomputed swap control in the extractor.
3. A genuine normalized structured CEK residual trace emitter/artifact.
4. Only then, semantic connection to the actual product and Lane C.

## Evidence integrity

The following files are exact committed copies of the supplied raw logs.
`rawLogPreserved=true` is limited to these copies, whose byte counts and
SHA-256 values are recorded in `evidence/DIGESTS.txt`.

| Evidence path | Bytes | SHA-256 |
|---|---:|---|
| `lode/critical-review/bank09-congruence-certificate-2026-08-08/evidence/lane-a-independent-review.log` | 4746 | `ddab89dff13a583d2968003340837ca7b75ae6bc394c01351989cdc5fbe4ad29` |
| `lode/critical-review/bank09-congruence-certificate-2026-08-08/evidence/lane-b-manager-test-timed.log` | 2678 | `439f9d910c4e421356ad889b05950056caa46beda67bf210dab098613d234aff` |
| `lode/critical-review/bank09-congruence-certificate-2026-08-08/evidence/lane-b-root-swap-review.log` | 288 | `972312b5aa294b24de9d70a5a4767ce44950ab6f15d4c8ba6183f258c78e4b13` |

These raw logs are command output, not model response files. No model response
file is treated as formal evidence.

## Explicitly absent and skipped

There is no certificate artifact, certificate hash, olean, root proof, or
genuine structured CEK residual trace artifact in this closeout. The final
certificate targets are **SKIPPED** precisely because Lane C was correctly not
created:

- `make test-blaster-bank09-congruence-certificate` — SKIPPED
- `make test-blaster-bank09-certificate-axioms` — SKIPPED
- `make test-blaster-bank09-certificate-evidence` — SKIPPED

No target was added to provide those names.

## Claim boundary

- `productClosed`: `24/24 unchanged`
- `universalLiftRebuild`: `6/7 unchanged`
- `bank09UniversalLift`: `trusted-digest-only`
- `freeLeaf`: `hard-deferred-by-proof`
- `newValidOrFalsifiedClaim`: `false`

This closeout is not free-leaf progress or UniversalLift progress.
