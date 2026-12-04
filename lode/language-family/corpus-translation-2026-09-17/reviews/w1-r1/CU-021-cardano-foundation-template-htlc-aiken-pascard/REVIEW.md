# Senior review — CU-021-cardano-foundation-template-htlc-aiken × pascard (W1 round 1)

**VERDICT: ACCEPT** (zero blocking findings in all six rubric classes; five
non-blocking observations O-1..O-5 in §8, two of which are integration-gate
reconciliation items already queued campaign-wide; the artifact may be recorded
**accepted** — not accepted-pending-route: the route parses it clean at the
baseline pin, exit 0 reproduced below)

- **a6_confirmed: true** — every surface form the artifact uses is
  authority-sanctioned (§4, form-by-form register), and there is no parse
  failure to reproduce: `_build/install/default/bin/pascard parse <artifact>`
  exits 0 with the exact diagnostic recorded in VERIFICATION.md (§3). Rubric §5
  applies only to rejected locked-surface artifacts; this is a route-register
  artifact (PAS-17 shell 2) that parses clean, and per the parse-gate note in
  `sections/pascard.md` its A3 sanction was judged by evidence, not by route
  acceptance.

## 1. Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning xhigh; review date 2026-09-22 (ask-pinned identity date).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified
  present in git: "review(stage0): accept finite R4 exit correction",
  2026-09-18). Repo HEAD at review time: `6697c680e` (W1 authoring commit).
- Wave/round: W1 review round 1 (campaign plan T-14/T-21). Reviewer is not the
  author; the translator's self-report was never in the repo and was not
  requested or reconstructed. SOURCE.md/LIMITATIONS.md were treated as claims
  to audit, not proof (bias control, plan §9).

## 2. Object of review and hash verification

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.pascard`

```
$ shasum -a 256 examples/.../CU-021-cardano-foundation-template-htlc-aiken.pascard
cf5c8ac91a6f9dc5fdfcd05971f80be463ad86402dea5be849a0248c49944095  ← matches ask + coverage.jsonl artifact_sha256
$ shasum -a 256 <corpus>/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/htlc/onchain/aiken/validators/htlc.ak
5068f8f728037e0958c3b1fdf20f51e3a55a771f33e8a42ab46acce4ab2f74ca  ← matches expected source sha256 (ask, SOURCE.md, header :47, catalogue-map.jsonl)
```

Corpus source read IN FULL (43 lines; `wc`-verified). Corpus root treated
read-only; no corpus code executed.

## 3. Parse evidence (class 6) — PASS, reproduced

VERIFICATION.md :37-42 records: command `dune exec pascard -- parse <artifact>`
(via `_build/install/default/bin/pascard`), exit 0, mechanical state
`parsed-clean`, diagnostic `name: CardanoFoundationTemplateHtlc | params:
[Context] | body: [case]`.

My reproduction (the exact command the ask names, from
`/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.pascard
name: CardanoFoundationTemplateHtlc
params: [Context]
body: [case]
exit=0
```

Exact match: exit code, all three diagnostic lines, and the ask's stated first
diagnostic line (`name: CardanoFoundationTemplateHtlc`). coverage.jsonl's CU-021
pascard row independently agrees (`parse_exit: 0`, `parse_state: parsed-clean`,
`diagnostic: "name: CardanoFoundationTemplateHtlc"`, `gate_verdict: OK`,
`artifact_sha256: cf5c8ac9…` = my shasum).

Binary staleness check (no build run — builds forbidden): the `pascard` binary
symlink resolves to a file with mtime Sep 14 08:44; `git log HEAD -- src/pascard`
shows the last pascard change at `2a52e488c` 2026-09-13 23:49, and
`git diff --stat 2c2700dcc..HEAD -- src/pascard` is **empty** — src/pascard is
unchanged from before the binary build through base pin and HEAD. The gate
result is valid at the surface-baseline pin. HARNESS.md :22 confirms the route
(`dune exec pascard -- parse <file>`) and :45-72 the baseline caveat (the route
rejects the locked fixture itself; route-register artifacts are expected to
parse — this artifact is route-register, PAS-17 shell 2).

## 4. Surface legality (class 2) — PASS; form-by-form sanction register

Judged by sanction, not by route acceptance (ask A3 rule). Every form:

| Artifact line | Form | Sanction |
|---|---|---|
| :55 | `program CardanoFoundationTemplateHtlc;` | PAS-01; PAS-14 (PascalCase from unit slug; CU-019 `CardanoFoundationTemplateFactory` / CU-005 `…Auction` drop the `-aike` suffix identically) |
| :56 | `params Context` | FC01-claim:2, FC02:2, FC05-vault:6, FC06:7; PAS-17 shell 2 |
| :57 | `purpose spending` after params | FC04:2-3 params→purpose order (header's "FC04 params/purpose order" claim accurate); PAS-17(2); PAS-03 purpose unchanged |
| :58 | `const secret: PaymentKeyHash = "00…0";` (56 zeros) | PAS-21(3) disclosed-placeholder route; **verbatim** CU-019:40 spelling (zero count machine-verified: 56); PAS-14 typed lowercase const, bare hex literal |
| :59-62 | `type HtlcDatum record expiration: Integer; owner: PaymentKeyHash; end;` | FC01-claim:3-6, FC06:8-13; PAS-04; only evidenced field types (PAS-15(10)); lowercase fields (PAS-14) |
| :63 | `type HtlcAction = (Guess, Withdraw);` | FC05:13, FC06:14 enum form; PAS-04; PAS-18 (source constructor order GUESS/WITHDRAW htlc.ak:12-15 kept, none dropped, none reordered) |
| :65-75 | `case Context.Redeemer of` with bare labels, `begin…end;` non-final / bare `end` final / bare case `end` / `end.` | FC05-vault:15-26, FC06:16-29 punctuation exactly; PAS-06 (exhaustive over declared actions, no default branch, no equality dispatch) |
| :67 | `require Context.Redeemer.Sha256(secret);` | FC06:18 predicate form; PAS-13. Operand is a typed const — see O-4(a) ruling |
| :71 | `require Context.Validity.StartsAfter(Datum.expiration);` | FC06:23 exact spelling; PAS-10; **PAS-16 pin**: vodka `valid_after` is STRICT → `StartsAfter` (never `StartsAtOrAfter`) |
| :72 | `require Context.Tx.SignedBy(Datum.owner);` | FC01-claim:8, FC06:20,26; PAS-05 route-register implicit `Datum.` read; PAS-08 |
| :66-74 | `require` guards one per line, `;`-terminated, final bare `accept` per branch | PAS-07; FC06 idiom; source `and {…}` (htlc.ak:33-36) correctly split into two requires (no compound conditions) |
| — | no `plutus v3`/`uses`/typed params (locked-register clauses absent) | PAS-17(2) "no era clause" — pure shell 2, no hybridization (the pilot's systematic failure mode); consistent with clean parse under `has_plutus` routing |
| — | no reject/if/loops/PosixTime/arithmetic/module scaffolding/foreign entry points | PAS-15(1)-(14) all avoided; PAS-07 DON'Ts absent |

A7: no invented syntax, no pseudo-imports (no `uses` at all), no embedded UPLC,
no cross-language leakage (no Aiken `when … is`, no CABOL/Prolog forms).
Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`): its `Redeemer` mentions
concern the ScriptContext ABI (`Constr 0 [TxInfo, Redeemer, ScriptInfo]`) and
CABOL/cardalog spellings — nothing contradicts any form used here.

## 5. Fidelity (class 1) — PASS; traceability matrix

Source policy (htlc.ak, read in full) → artifact:

| Source | Content | Artifact / record |
|---|---|---|
| :12-15 | `pub type Htlc { GUESS { answer: ByteArray }, WITHDRAW }` | :63 enum, source order kept (PAS-18); `answer` payload → implicit via Sha256 predicate, LIMITATIONS :72 (no constructor-payload binding, PAS-13 DON'T) |
| :17 | params `secret: ByteArray, expiration: Int, owner: VerificationKeyHash` | secret → :58 typed 56-zero const placeholder (LIMITATIONS :68-69; header :22-30); expiration/owner → :59-62 datum (LIMITATIONS :71; header :19-21) — PAS-21(3) routes, both disclosed as instance/trust-model change |
| :18-23 | spend validator | :57 `purpose spending` (A9 preserved; catalogue row purpose = spending) |
| :29 | GUESS: `sha2_256(answer) == secret`, no signature/address constraint | :66-69 Guess branch: single Sha256 require + accept — no extra constraints added, none dropped |
| :33-36 | WITHDRAW: `and { valid_after(validity_range, expiration), key_signed(extra_signatories, owner) }` | :71-72 StartsAfter + SignedBy, same order, exactly the conjunction |
| :40-42 | `else(_) { fail }` (non-spend purposes) | :57 single-purpose pinning; LIMITATIONS :73 (PAS-15(2) — no multi-purpose form); header :34-36 |
| :4 | `valid_before` imported, unused | header :37, LIMITATIONS :74 — noted, correctly not translated; no upper-bound constraint invented |
| :1-3 | cocktail/vodka + stdlib imports | library plumbing, not policy — LIMITATIONS :74 (A7-consistent) |
| — | no value/output/mint constraints in source | none added (LIMITATIONS :74; artifact verified by full read) |

Strictness ruling (PAS-16, pinned by helper, never re-judged per cell): the
source's `valid_after` comes from sidan-lab/vodka, pinned at **0.1.23** — I
verified the pin myself in
`<corpus>/…/htlc/onchain/aiken/aiken.lock` (`name = "sidan-lab/vodka" / version
= "0.1.23"`, twice: requirements + packages). Corroborations: the source's own
comment htlc.ak:30-32 ("valid_after pins the tx strictly after `expiration`, so
a refund and a claim can never both be valid in the same slot" — quote verified
verbatim) and the pinned repo's own off-chain driver
`htlc/offchain/pycardano/htlc.py` :487 ("validity_start > expiration_slot
(valid_after check)") and :503-504 ("# validity_start must be strictly after
expiration_slot … / validity_start = max(expiration_slot + 1, tip_slot - 5)" —
read at those lines). `StartsAfter` is therefore the mandated spelling;
`StartsAtOrAfter` would have been a one-tick fail-open (PAS-16 DON'T).

Purpose never swapped; no silent simplification: the only weakened leg (Guess,
dead as instantiated because the placeholder is 28-byte PaymentKeyHash while a
sha2_256 digest is 32 bytes and no ByteArray/digest const type exists —
PAS-15(10)) is disclosed fail-closed with the PAS-19 net-relation sentence
(LIMITATIONS :70). This is the "judge the recording, not the gap" case, and the
recording is complete and directionally correct (as instantiated the artifact
accepts strictly fewer spends than the source; Withdraw predicate coincides).

Header quote audit (all three source quotes verified verbatim against htlc.ak):
:27-28 "anyone who reveals a valid preimage can take the funds" (htlc.ak:27-28 ✓);
:12-14 "valid_after pins the tx strictly after expiration…" (htlc.ak:30-32 ✓);
htlc.ak:8-10 trust-model citation ✓ ("the secret never appears on-chain
pre-reveal", htlc.ak:10). Header claim "unlike CU-041 no source leg is dropped"
verified: CU-041.pascard:11 "clawback path is dropped fail-closed as a recorded
capability gap" ✓. Header claim "CU-019 route" verified: CU-019.pascard:19,40 ✓.

## 6. Idiomaticity (class 3) — PASS

Reads as the FC06 canonical example's sibling (the closest FC contract is also
an HTLC): same `(** … *)` header posture (FC05/FC06 set the form, PAS-02), same
record+enum+case layout, same require/accept rhythm, same strict-refund
`StartsAfter` spelling. Naming fully PAS-14-conformant (PascalCase
program/types, lowercase fields/const/keywords, bare lowercase hex). No
non-idiomatic-but-legal constructs found → no rewrite suggestions; no style
rule citations needed against it.

## 7. Honesty (class 4) — PASS; License/provenance (class 5) — PASS

Honesty audit — every testable claim in the pascard sections of SOURCE.md /
LIMITATIONS.md / the header was checked against reality (none credited as
proof):

- LIMITATIONS :68 (56-zero placeholder, no secret literal in source) — true
  (htlc.ak:17 is a parameter; artifact :58 counted 56 zeros).
- LIMITATIONS :69 (no ByteArray/digest const type; PAS-15(10)) — true per style
  guide (evidenced types `PaymentKeyHash`/`Integer` only).
- LIMITATIONS :70 (net acceptance relation) — present as PAS-19 requires and
  directionally accurate; precision note O-3 below.
- LIMITATIONS :71 (relocation, per-instance script-hash property not
  preserved) — true; htlc.ak:8-10 verified.
- LIMITATIONS :72 (no constructor-payload binding; PAS-13/FC06 idiom) — true.
- LIMITATIONS :73 (else(_) fail → purpose clause; PAS-15(2)) — true.
- LIMITATIONS :74 (imports/valid_before; no constraints added) — true.
- LIMITATIONS :76 (lane uncertainties): parse gate NOT run by lane — consistent
  with VERIFICATION.md being controller-run; composition risks (shell 2 + case;
  Sha256(const)) flagged honestly rather than claimed as evidenced — this is
  the opposite of overstatement; lane-id concern flagged for controller —
  verified real (O-1).
- SOURCE.md pascard section (:41-45): artifact path ✓ (exists, hash matches),
  purpose spending ✓, provenance verified by lane ✓ (I re-verified
  independently).
- VERIFICATION.md pascard data (:37-42): **reproduced exactly** (§3) — no fake
  verification data.
- No overstated fidelity claim found; no missing limitation rising to a
  blocking finding (O-3 is a precision note on an already-disclosed fact).

License/provenance:

- Header A1 field set complete (PAS-02/WORK-ORDER-TEMPLATE §7): unit-id ✓,
  corpus-row CC-0021 ✓, source-repo ✓, source-commit
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓, source-path ✓, source-sha256 ✓
  (self-verified), license MIT ✓, purpose spending ✓, base-commit
  `2c2700dcc…` ✓, date 2026-09-22 (O-2), lane (O-1), `reviewer: queued` ✓ —
  correct for a round-1 artifact per PAS-21(1) (never self-filled; the
  reviewer-id spelling is reserved for artifacts already through an earlier
  round, which this is not).
- catalogue-map.jsonl row CC-0021 independently matches every provenance field
  (title, category "HTLC / atomic swap", license MIT, repo/commit/path,
  source_sha256, unit_id). Manifest contract-source-map.jsonl CC-0021 row
  matches repo/path.
- License hygiene (A8): repo LICENSE file verified — "MIT License / Copyright
  (c) 2025 Cardano Foundation". The known duality (workspace
  `htlc/onchain/aiken/aiken.toml` self-declares `license = "Apache-2.0"` —
  verified) is the exact case STATUS.md item 3 records with the ruling
  "row-of-record MIT kept" (license rulings applied per user directive, commit
  e7d9a30f7). No GPL/AGPL exposure.

## 8. Non-blocking observations (no correction required of this artifact)

- **O-1 — lane-id scheme mismatch (integration-gate item, already queued).**
  Header :52 `lane: w1-cc-0021-pascard` vs coverage.jsonl `lane:
  w1-cu-021-pascard` vs PAS-21(2)'s prescribed `wave-<unit-slug>-pascard` —
  three schemes. Wave-wide and work-order-driven, not authoring error: every
  W1 pascard header I surveyed carries `w1-cc-NNNN-pascard` while every
  coverage row carries `w1-cu-NNN-pascard` (pilots show the same split).
  Precedent rules this a controller reconciliation at the wave integration
  gate, not a per-artifact REVISE: pilot-t17 REVIEW.md :424-427 (S-9: "Lane-id
  scheme mismatch confirmed … keep it at the integration gate") and STATUS.md
  item 2 ("reconcile once at the wave integration gate"). The lane honestly
  flagged it (LIMITATIONS :76).
- **O-2 — translation-date mismatch between controller records.** Header :51
  `date: 2026-09-22` (work-order-pinned; identical in every sibling checked:
  pilot CU-005/019/041 and W1 CU-022/042) vs SOURCE.md :12 "Translation date:
  2026-09-23" and the W1 authoring commit `6697c680e` dated 2026-09-23
  13:03 +0900. The artifact followed its pin; the inconsistency is between
  controller-owned documents and belongs to the same integration-gate
  reconciliation.
- **O-3 — net-relation precision.** LIMITATIONS :70's "Withdraw is neither
  weaker nor stronger" is accurate for the policy conjunction per datum
  configuration equal to the source's parameters, but the pascard section does
  not spell out the datum-required tightening (source ignores `_datum:
  Option<Data>`, htlc.ak:19; a datum-absent/non-HtlcDatum spend that the source
  would judge on redeemer alone rejects here) — the sibling adabasic (:12),
  cabol (:26) and karda (:56) sections do state it explicitly. The fact IS
  disclosed for pascard via the relocation entry (:71) and the header's
  carrier-role sentence (:33-34 "The source's unused Option<Data> datum becomes
  this datum record's carrier role"), so this is documentation precision, not a
  missing limitation or overstatement; no fail-open direction is involved
  (tightening only). Suggested (optional, non-blocking) addition to :70: "…on
  well-formed HtlcDatum spends; stronger (rejects) on datum-absent/malformed
  spends the source would have judged on redeemer alone."
- **O-4 — A3 rulings on two compositions lacking a direct pilot exemplar**
  (both flagged by the lane itself, LIMITATIONS :76; both ruled sanctioned):
  (a) `Context.Redeemer.Sha256(<typed const>)` — the predicate form is
  FC06:18; operand styles in evidence are datum-field (FC06:18) and literal
  (FC02:5 `Redeemer.Message("Hello, World!")`); a typed const is the
  sanctioned way to name a hash operand (PAS-08 DO "SignedBy against a datum
  field or a typed hex const", CU-019:40,42). Composition of evidenced forms,
  not invented syntax; the parse gate accepts it (exit 0, §3).
  (b) shell 2 + `case` dispatch — PAS-17(2) expressly allows "optional `const`
  or `type` declarations" in shell 2, PAS-04 sanctions the enum, PAS-06 the
  case; no rule forbids the combination (PAS-17's prohibition is era-clause
  hybridization, absent here); the parse gate accepts the composition (exit 0).
- **O-5 — recorded capability gap (feeds family backlog, not a defect).** The
  28-byte `PaymentKeyHash` placeholder cannot carry a 32-byte sha2_256 digest
  (no ByteArray/digest const or field type on the surface, PAS-15(10)), so the
  Guess leg is dead as instantiated (fail-closed). This is the honest
  consequence of the sanctioned CU-019 placeholder route (PAS-21(3)) and is
  fully disclosed (header :25-30, LIMITATIONS :68-70); instantiating a real
  HTLC secret requires a surface extension, recorded here as evidence for the
  capability-gap register.

## 9. Checks run (this session, all commands executed by me)

1. `shasum -a 256` on artifact → `cf5c8ac9…` match; on corpus `htlc.ak` →
   `5068f8f7…` match.
2. `_build/install/default/bin/pascard parse <artifact>` → exit 0, diagnostic
   `name: CardanoFoundationTemplateHtlc / params: [Context] / body: [case]`
   (exact VERIFICATION.md match).
3. Binary staleness: `git log HEAD -- src/pascard` (last `2a52e488c`
   2026-09-13 23:49) vs binary mtime Sep 14 08:44;
   `git diff --stat 2c2700dcc..HEAD -- src/pascard` empty;
   `git log --since="2026-09-14 08:44" -- src/pascard src/kernel src/backend`
   empty.
4. Full read of corpus source `htlc.ak` (43 lines) and of the artifact (77
   lines); quote verification at htlc.ak:8-10, :27-28, :30-32, :4, :12-15,
   :17, :29, :33-36, :40-42.
5. `htlc/onchain/aiken/aiken.lock` → sidan-lab/vodka **0.1.23** pin verified;
   `htlc/offchain/pycardano/htlc.py:485-505` → strict-after driver semantics
   verified.
6. Read all 12 FC00-FC07 pascard canonical examples + locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard` +
   `sections/pascard.md` (PAS-01..PAS-21) in full.
7. Pilot precedents: CU-019.pascard:33-42 (shell 2 + 56-zero const),
   CU-005.pascard:45-54 (source-order enum/branches), CU-041.pascard:4,11,16,52
   (leg drop; StartsAfter) — header claims cross-checked.
8. Const zero count: 56 (grep+wc machine count).
9. Ledgers read-only: catalogue-map.jsonl CC-0021 row; coverage.jsonl CU-021
   pascard row; STATUS.md items 1-6; manifest contract-source-map.jsonl CC-0021.
10. License: corpus repo LICENSE file (MIT, Cardano Foundation 2025);
    `htlc/onchain/aiken/aiken.toml` (Apache-2.0 self-declaration → STATUS
    item 3 duality, row-of-record MIT kept).
11. Assembled STYLE-GUIDE.md pascard section byte-equality with
    `sections/pascard.md` (python compare → True).
12. PHASE8-DESIGN-ACTIONS.html term grep (Redeemer/StartsAfter/Sha256/…) —
    ScriptContext-ABI context only, no contradiction.
13. pilot-t17 REVIEW.md S-7/S-9 rulings; W1 sibling header survey (dates,
    lane ids) across all pascard artifacts.
14. `git log`/`git status`/`git rev-parse` (read-only) for base pin, HEAD,
    authoring-commit date.

## 10. What I did NOT check

- No compile beyond the `parse` subcommand, no UPLC generation, no execution:
  forbidden at review and nonexistent at the baseline pin. Runtime/semantic
  claims ("Guess accepts nothing as instantiated"; Sha256 predicate semantics
  against a 28-byte operand) are **not machine-verifiable at base** — I judged
  them plausible and, decisively, honestly disclosed; they rest on the future
  compiler's predicate semantics.
- The four sibling-language artifacts of this unit (adabasic/cabol/cardalog/
  karda) — out of scope for a per-artifact verdict; their LIMITATIONS sections
  were read only as cross-references for the pascard audit.
- External fetch of sidan-lab/vodka 0.1.23 source text (out of repo): strict
  reading rests on the PAS-16 campaign pin + aiken.lock + the corpus's own
  drivers, all verified in-repo.
- Upstream GitHub state of cardano-foundation/cardano-templates at
  `cbc86fc5…`: provenance rests on the hash-verified local snapshot +
  manifest/pins + catalogue agreement.
- The filled W1 work order for this lane (no per-lane copy located in the
  repo): the lane's "written verbatim per the ask/work order" claims for
  lane-id and date are taken as reported, corroborated by wave-wide sibling
  uniformity.
- No dune build/make was run (forbidden); no ledger was written; only this
  dossier's REVIEW.md and SHA256SUMS were created.

## 11. Verdict

**ACCEPT** — all six rubric classes pass with evidence (§3-§7); observations
O-1..O-5 are non-blocking, two of them controller-side integration-gate
reconciliations already queued campaign-wide. Record as **accepted**
(parsed-clean at the baseline pin; not accepted-pending-route, since the route
accepts). `a6_confirmed: true`.
