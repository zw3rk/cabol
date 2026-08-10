# Bank-09 B-T0-R3 prefix emitter — deferred at S1 recovery preflight

**Date:** 2026-08-10

**Classification:** `DEFERRED-MEASUREMENT`

**Controller branch:** `audit/2026-06-17-findings`

**Lane base:** `75edfa6f57a205caa20293b3fea91bdfcaf7cb93`

B-T0-R3 did not produce an accepted prefix emitter or a bank-09 artifact. The
fresh S0 architecture passed independent review. Luna attempt 1 then failed at
S1. Two charged commands exited 127 because the frozen public PATH did not
contain `lake`; no Lean process launched. The candidate also failed independent
source review. A separately reviewed recovery was permissible within the two
remaining S1 charges, but its exact non-Lean preflight failed the approved
stdout/stderr oracle. The exclusive failure receipt cannot be reset or retried.
Luna attempt 2 was therefore not dispatched.

This is a measurement and process frontier. It is not evidence against the
Lean architecture, the exact 3x2 theorem, H1, symbolic CEK, or `.prop = .exec`.
The rejected implementation remains forensic evidence only and was not added
to product code.

## S0 architecture result

The manager created a fresh isolated worktree and froze the final work order:

| item | SHA-256 |
|---|---|
| final S0 work order | `4c53d66f8df007be2431bf7f20f02dfd2f7aa8b2c319664a3ab8743b5a63e48f` |
| frozen dependency snapshot | `578a14c4b4a4d43fe643e35408f50ee1a4ffd06cbf8b85ccd8bc11fcd23f389a` |
| final Sol-xhigh response | `f2d9da21e25ad868858205e76ba8415566c8de5cb31b59b39f5c24c1ba1235ed` |
| S0 acceptance | `c849066c564ea099ded64fa8ca8e327255b175bde26d05d575e65202c821dbb5` |

Sol reviews 1–5 returned `REVISE` and found concrete trust-contract defects.
Reviews 6 and 8 timed out under 900-second caps without a verdict. Reviews 7
and 9 used the same frozen targets under 1,800-second caps. Review 9 returned
`PASS`. Every prompt, response, metadata file, timeout memo, revision map, and
compressed stderr transcript is preserved under `evidence/manager/`. Empty
timeout responses are preserved as empty files; they are not represented as
review approval.

The accepted design required an invocation-local worklist prefix, typed stop
provenance, structural expression graphs, exact returned/checked/installed
declaration identity, deterministic Python canonicalization, strict
publication receipts, and a diagnostic-only claim boundary.

## Luna attempt 1

The exact dispatcher used the operational Codex adapter with
`gpt-5.6-luna`, mode `impl`, effort `high`, and a 1,800-second outer timeout.
The response SHA-256 is
`b1e1bbae2d6c3493832170c242faca493695945387b4672469167e32641dd5a6`.
Dispatcher exit 0 was rejected as acceptance.

Attempt 1 consumed two S1 command slots:

| slot | exact inner argv | exit | ledger SHA-256 |
|---|---|---:|---|
| `s1-green` | `scripts/run_lake_timeout.sh 110 -- lake env lean scripts/cabol_prefix_obs.lean.fragment` | 127 | `797e88b4fdfd8c55a6a052023d4e57885bcf160840a8ede7d31307d29d33cd4c` |
| `s1-repair` | same unchanged argv | 127 | `c5388422d66ac16e8d5fcffe05cd2add97c18a80eefef08b51387fbfac78a04d` |

The required `s1-red` command did not run before implementation. This process
breach is permanent. It was not rewritten as successful greenfield TDD. The
public PATH did not contain `lake` or `lean`. A read-only diagnostic later
showed that `nix develop` selected both tools, but both failed charged commands
still count under the frozen law.

Independent review also rejected the candidate source:

1. the validator computed the installed-body digest from a hard-coded empty
   graph;
2. the failure receipt used the wrong public schema name;
3. the charged harness did not implement the complete atomic command, elapsed,
   oracle, and concurrency ledger;
4. the durable Make target reused the already consumed `s1-green` slot; and
5. Luna repeated an unchanged environment failure in `s1-repair`.

The complete manager review is preserved at
`evidence/manager/LUNA-ATTEMPT-1-REVIEW.md`. The full rejected diff and all new
source files are under `evidence/failed-source/`. They are evidence, not
accepted implementation.

## Independently reviewed recovery

The recovery kept the original two ledger records immutable, retained the
red-first breach, and reserved only `s1-red` and `s1-matrix`. It conservatively
charged the earlier commands at 120 seconds each and reserved 55 seconds for
each remaining command: 350 seconds total under the original 360-second S1
cap. Its only possible scoped result was `RECOVERY-S1-PASS`; it could not claim
that the initial TDD sequence occurred.

Four fresh Sol-xhigh reviews are preserved verbatim. Reviews 1–3 returned
`REVISE`; review 4 returned `PASS / No blocker remains`. Key hashes:

| item | SHA-256 |
|---|---|
| accepted recovery work order | `184be433b85907d054f465d4eb6881c368ae7dbe1e8c7578ede347a75f6077fd` |
| connected red oracle | `7c6a9bda3582cd926804362750939672036169ede2c0d96899fb902fb708435d` |
| final recovery review | `2b38625a6600ffc7b6830dba3c2ec3d2e2d6f8078aa5a14ded894105736d66dd` |
| recovery architecture acceptance | `0fffb67f9f36972600ffbd387b2efa02cdcdeba855920a1026c439610b6dfb16` |

## Exact recovery frontier

The manager ran the approved non-Lean preflight once:

```text
/etc/profiles/per-user/angerman/bin/timeout 120 \
  /usr/bin/python3 \
  /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/
    .glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT.py
```

The top-level exit was 2. The inner `nix develop --command` exited 0 and found
the exact expected paths:

```text
elan=/nix/store/csjjw37irpwbs3am2nz75kxbz3kdjd28-elan-4.1.1/bin/elan
lake-proxy=/nix/store/csjjw37irpwbs3am2nz75kxbz3kdjd28-elan-4.1.1/bin/lake
lean-proxy=/nix/store/csjjw37irpwbs3am2nz75kxbz3kdjd28-elan-4.1.1/bin/lean
lake-selected=/Users/angerman/.elan/toolchains/leanprover--lean4---v4.24.0/bin/lake
lean-selected=/Users/angerman/.elan/toolchains/leanprover--lean4---v4.24.0/bin/lean
```

The exact oracle nevertheless failed. The flake shell hook wrote the CABOL
development banner to stdout, and Nix wrote the expected dirty-tree warning to
stderr. The approved oracle allowed only the five path lines on stdout and
required empty stderr.

The exclusive receipt is 2,527 bytes with SHA-256
`506672a748e1bc667a441d9969f93fdaad34554878794e384f20719347d00726`.
It records inner exit 0, `invokedLean=false`, and `oracleMatch=false`. The
failure memo SHA-256 is
`81c62c35b55c905bd7ef544b64b49c9d22cd8a027ed46910e7b831785f93caa3`.
The accepted recovery law forbids deleting, replacing, or rewriting this
receipt. No remaining S1 charge was consumed.

## What did not run

- Luna attempt 2: not dispatched
- `s1-red` and `s1-matrix`: absent
- Lean/Lake in recovery: not invoked
- S2, S3, S4, and S5: not started
- compiled fixture: absent
- canonical prefix artifact and receipt: absent
- exact bank-09 replay: not started
- product commit: absent
- push or deployment: none

## A-prime decoupling

B-T0 is diagnostic and is not a formal premise of the A-prime theorem chain.
The paste-ready A-prime prompt now starts from the weaker sufficient boundary:

1. independently revalidate the exact imported product declaration, type,
   module, safe status, pins, source/build provenance, body byte count, and body
   digest;
2. derive the named RHS from the imported `DefinitionVal.value`; and
3. kernel-check a copy-then-`rfl` root-exposure theorem with the untouched
   imported product anchor on the LHS.

The diagnostic trace, JSON, hashes, and failed emitter are outside that proof
trust base. A-prime may start without retrying T0.

## Claim boundary

- B-T0-R3: `DEFERRED-MEASUREMENT` at S1 recovery preflight
- prefix emitter/artifact: not accepted / absent
- Wave-9/H1: `DEFERRED`, not falsified
- Lane C/B-C1: incomplete
- symbolic CEK: not started
- `.prop`/`.exec`: absent
- `productClosed`: `24/24` unchanged
- Universal Lift: `6/7` unchanged
- bank-09 Universal Lift: `trusted-digest-only`
- free leaf: `hard-deferred-by-proof`
- new Valid/Falsified semantic claim: none
- no push or deployment

The fresh cleared-context final Sol-xhigh review returned `PASS`. Its verbatim
response is 1,286 bytes with SHA-256
`8dd1d4f8384a926549ed778ef796f279f5e30eec1532ac6f8839f4be5a0ff3ad`.

## Evidence layout

- `evidence/manager/`: frozen work orders, every Sol review, revision maps,
  dispatcher prompt/response/metadata, compressed stderr, recovery scripts,
  preflight receipt, and acceptance/failure memos
- `evidence/ledger/`: immutable `s1-green` and `s1-repair` records
- `evidence/failed-source/`: rejected Luna source and tracked diff
- `evidence/DIGESTS.txt`: SHA-256 for the immutable 86-file evidence payload;
  the manifest excludes itself and the post-manifest
  `evidence/manager/FINAL-CLOSEOUT-SOL-REVIEW.md`. The final review remains
  preserved verbatim with its separate SHA-256 stated above.
