# Senior review (W1 round 1) — CU-021-cardano-foundation-template-htlc-aiken × cardalog

**VERDICT: REVISE** — four corrections (C1–C4), all in the *records* (artifact header
prose + the `LIMITATIONS.md` cardalog section); **none changes a single policy-bearing
line of the program** (artifact :73-118 stands as written). **a6_confirmed: true** (both
limbs, §8): every locked-surface form the artifact uses is authority-sanctioned, and the
route rejection is reproduced byte-for-byte and logged — the same route rejects the
byte-locked fixture at `1:33` with the identical `invalid character '['` token, so the
failure is pre-lock-route evidence, not a defect. **Not REJECT**: no class-4 dishonesty —
every testable claim in the three companion docs verified true (§5), and the one inverted
label (C1) is a *mislabel of a relation whose substantive facts are stated correctly in
the same sentence*, classified exactly as pilot round 1 classified CU-017 cardalog F-2
(class 1/4 boundary → REVISE with a correction, not REJECT; §4 C1 "why not REJECT").

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.clog`
  — 118 lines / 5924 bytes (`wc -l -c`), sha256 `a5089f8a51c23500a7ad207fb5944fe3bd60cd5f2ea05f3a0cc1e7f4301a4994`
  (my `shasum -a 256` run) = the hash the ask records = `coverage.jsonl` CU-021/cardalog
  `artifact_sha256` = `git show HEAD:<artifact> | shasum -a 256` (committed bytes identical
  to the worktree; `git status --porcelain` on the unit dir is clean; committed at `6697c680e`).
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/htlc/onchain/aiken/validators/htlc.ak`
  — 43 lines, read **in full** this session; sha256 `5068f8f728037e0958c3b1fdf20f51e3a55a771f33e8a42ab46acce4ab2f74ca`
  (my run) = artifact header :6 = `SOURCE.md`:9 = `catalogue-map.jsonl` CC-0021 `source_sha256`
  = `units.jsonl` CC-0021 `source_sha256` = the hash the ask records.
- **Companions audited as claims, credited as none:** `SOURCE.md` (45 lines),
  `LIMITATIONS.md` (76 lines), `VERIFICATION.md` (42 lines). Bias control (plan §9): the
  translator's self-report is not in the repo and was not requested or reconstructed.

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context, reasoning **xhigh**;
  date **2026-09-22**; reviewer lane `reviewer cu-021 x cardalog`; W1 review **round 1**
  (campaign plan T-14/T-21); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (= `campaign.lock.json:campaign_base_commit`, re-read this session = artifact header :9 =
  `VERIFICATION.md`:4 = coverage row `baseline_pin`).
- Reviewer is not the author lane (`w1-cc-0021-cardalog`, artifact header :11) — plan I-6/L-5.
- **Writes:** only this dossier directory
  (`…/reviews/w1-r1/CU-021-cardano-foundation-template-htlc-aiken-cardalog/`: `REVIEW.md`,
  `SHA256SUMS`), created with `mkdir -p`. No ledger touched (`campaign.lock.json`,
  `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`
  were read only); no `src/`, `test/`, `Makefile`, `examples/`, migration dossier, or
  `locked-surface-migration-2026-09-14/` write; artifact and unit docs unmodified; no
  corpus write; no corpus code executed; **no `dune build`, no `make`**. One scratch file
  outside the repository (`/tmp/phase8.txt`, a tag-stripped copy of the Phase 8 HTML for
  grepping) — disclosed for completeness; nothing outside this dossier was created or
  modified inside the repo or the corpus.
- **Independence note (honesty):** a repo-wide `grep -rn "w1-cc-0021"` run for the lane-id
  token (advisory O-1) surfaced two lines of the sibling dossier
  `reviews/w1-r1/CU-021-…-cabol/REVIEW.md` (its reviewer-identity paragraph and its O-3
  lane-id advisory) before I could exclude the path. I did **not** open that file. Every
  finding below was already derived from the rubric, `sections/cardalog.md`, the Phase 8
  authority, the locked fixture, the canonical FC05/FC06 sources, the corpus source, and the
  **pilot** dossiers (which I read earlier in this session: pilot-r1 CU-041 cardalog,
  pilot-r1/r2 CU-017 cardalog, pilot-r1 CU-017 cabol, pilot-t17).

---

## 1. Class 1 — Fidelity (blocking): **PASS with corrections C1, C2, C4**

Source `htlc.ak` (43 lines) is a single-`spend` Aiken validator with two redeemer arms.
Full traceability table — every policy-bearing element is either in the artifact or in a
`LIMITATIONS.md` cardalog entry:

| Source | Content | Where it lands | Verified |
|---|---|---|---|
| `htlc.ak:1` | `use aiken/crypto.{VerificationKeyHash, sha2_256}` | gap: no locked hash relation — `LIMITATIONS.md:38`; header :28-29 | ✓ grep: `sha256_eq` appears in **no** locked/canonical source except `examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog:12,23` (pre-lock), exactly as CLG-15's register row states |
| `htlc.ak:2` | `use cardano/transaction.{OutputReference, Transaction}` | `script_context/3` + `spending_script(_TxOutRef, …)` head, artifact :108-113 | ✓ fixture :11-15 |
| `htlc.ak:3` | `key_signed` (cocktail/vodka) | `tx_signer(TxInfo, Owner)`, artifact :116 | ✓ CLG-06; fixture :18 |
| `htlc.ak:4` | `valid_after, valid_before` | `tx_validity_start(TxInfo, From), From > Expiration`, artifact :117-118; `valid_before` **unused in source** → nothing added, `LIMITATIONS.md:44`, header :49-50 | ✓ I read both source arms: no upper-bound condition exists anywhere in `htlc.ak` |
| `htlc.ak:6-10` | HTLC comment; hash is a **validator parameter**, per-instance script hash | header :14-19, :56-60; relocation disclosed `LIMITATIONS.md:39` | ✓ |
| `htlc.ak:12-15` | `pub type Htlc { GUESS{answer: ByteArray}; WITHDRAW }` | tag facts `guess_tag(0).` `withdraw_tag(1).`, artifact :96-97 | ✓ declaration order; **presumption not recorded for cardalog → C4** |
| `htlc.ak:17` | `validator htlc(secret: ByteArray, expiration: Int, owner: VerificationKeyHash)` | relocated to `htlc_datum(_SecretDigest, Expiration, Owner)`, artifact :112 | ✓ CLG-19.3 default; disclosed header :52-56 + `LIMITATIONS.md:39-40`; field order = validator order = the driver's application order (`htlc.py:264-265`, read: "Parameters are applied in the order declared in the validator: secret (bytes) → expiration (int) → owner (bytes)") |
| `htlc.ak:18-23` | `spend(_datum: Option<Data>, redeemer, _utxo, tx)` | head `spending_script(_TxOutRef, just(htlc_datum(…)))`, artifact :111-112 | ✓ purpose **spending** preserved (A9), header :8; **the Just-required tightening is not recorded for cardalog → C2** |
| `htlc.ak:24` | `let Transaction { extra_signatories, validity_range, .. } = tx` | the two imported relations, artifact :116-117 | ✓ LD-D3 ("imported relations decode only the TxInfo fields they use") |
| `htlc.ak:26-29` | **GUESS** → `sha2_256(answer) == secret`; comment: no signature, no address constraint | **fail-closed**: tag fact kept, no clause selects it; header :25-34, `LIMITATIONS.md:37-38` | ✓ CU-017 pattern confirmed at `CU-017-….clog:52-64` + its `LIMITATIONS.md:42` |
| `htlc.ak:30-36` | **WITHDRAW** → `and { valid_after(validity_range, expiration), key_signed(extra_signatories, owner) }` | one clause, artifact :107-118: `selected_withdraw(Action), tx_signer(TxInfo, Owner), tx_validity_start(TxInfo, From), From > Expiration.` | ✓ **both** conjuncts present, none added, none inverted |
| `htlc.ak:40-42` | `else(_) { fail }` | head matches only `spending_script/2` → ordinary clause failure; header :22-23 | ✓ LD-D1/CLG-03 |

**Time-fence direction (the highest-risk fidelity item) is correct.** `htlc.ak:34` calls
`cocktail/vodka_validity_range.valid_after`; CLG-16 pins that helper (sidan-lab/vodka
**0.1.23**) as **STRICT** on the effective lower bound and mandates `From > …` over
`tx_validity_start/2` — its DO is literally CU-041 `.clog:92-93`
(`tx_validity_start(TxInfo, From),` / `From > LockUntil.`), which I read, and its DON'T is
`>=` ("one tick fail-open on the closed-bound class"). Artifact :117-118 is `From > Expiration` ✓.
The pin citation checks out in-snapshot: `htlc/onchain/aiken/aiken.toml:19-20` =
`name = "sidan-lab/vodka"` / `version = "0.1.23"` (header :41), and `aiken.lock:10-11`
carries the same pin. The three driver citations that operationalize "strictly after" are
verbatim-accurate (I read each line): `htlc/offchain/meshjs/htlc.ts:222` "// WITHDRAW requires
`valid_after expiration` — invalidBefore must be strictly past expirationSlot.";
`htlc/offchain/pycardano/htlc.py:503-504` "# validity_start must be strictly after
expiration_slot for valid_after to pass" / "validity_start = max(expiration_slot + 1,
tip_slot - 5)".

**Boundary-equivalence hand evaluation** (no machine route exists at base): CLG-16's
reduction table for vodka 0.1.23 `valid_after` is closed arm `b > t`, open arm `b >= t`
⇔ `b+1 > t`, non-finite → False. LD-D1/CLG-16 give `tx_validity_start/2` the closed lower
bound `t` (open bound `L` → `L+1`). So: closed → `From = t`, `t > Expiration` = vodka ✓;
open → `From = L+1`, `L+1 > Expiration` ⇔ `L >= Expiration` = vodka ✓; non-finite lower
bound → the relation yields no binding and the clause fails = vodka's False ✓. The WITHDRAW
arm is therefore **neither weaker nor stronger** than the source, exactly as header :66-67
claims (scoped "for an output whose datum carries the applied instance values"). The clause
is also **semidet** as LD-D1 requires of the exported entry: one clause, no disjunction,
`selected_withdraw/1` semidet, `tx_signer/2` called with `Owner` already bound from the head
(a membership test, at most one solution), `tx_validity_start/2` semidet, one comparison.

**Re-adjudication the lane asked for (`LIMITATIONS.md:47`): fail-closed on GUESS is upheld.**
The alternative — a pending-route GUESS leg — would need **two** CLG-15 gap-register
constructs at once: a hash-equality relation (`sha256_eq/2`, register row: "pre-lock FC06
surface only") **and** a redeemer-payload binding (register row: "redeemer-pattern clause
heads (policy-bearing redeemer)"; the pre-lock spelling is FC06 `dispatch.clog:9,23`
`claim_preimage(Preimage)` + `sha256_eq(Preimage, Hashlock)`). Neither is locked-surface
attested, CLG-15's imperative is "Never introduce syntax to close a gap", CLG-01/plan §2.2
direct lanes to author to the locked stratum and "never downgrade … to satisfy today's
route", and CLG-09's "separate programs" shape would additionally put a second module in a
second file against a coverage row that records one `.clog` (CLG-02: one module per file).
A tag-only GUESS clause (the third option) would accept any Constr-0 spend with no preimage
knowledge — CLG-17(b)'s trigger verbatim ("accepting would authorize unverified state
transitions"), and header :30-32 says so in those terms. The posture taken is the accepted
CU-017 cardalog RecipientDeposit shape (tag fact kept, no clause selects it), ACCEPTed at
pilot round 2. Leg **not dropped** for A2/CLG-09 purposes: it appears as `guess_tag(0).`
plus 10 lines of header record plus two LIMITATIONS entries.

**Relocation choice (CLG-19.3) upheld.** Relocation is the rule's default; the
disclosed-placeholder alternative ("the clauseless deployment fact", CU-019) applies "where
datum relocation would change the policy" — here it would not: the WITHDRAW policy is a
conjunction over two datum-carried values and cannot be stated at all as a clauseless fact.
The required disclosure (provenance block **and** LIMITATIONS, as an instance/trust-model
change) is present in both places (header :52-62; `LIMITATIONS.md:39-40`).

---

## 2. Class 2 — Surface legality (blocking): **PASS, zero findings**

Form-by-form sanction check of every construct in the file (this is the A6 limb (a) work):

| Artifact | Form | Sanction |
|---|---|---|
| :1-71 | `%` line comments only; no `/* */`, `#`, q-slash | CLG-01; authority §cardalog ("percent comments") |
| :73 | `:- module(cu021_cardano_foundation_template_htlc_aiken, [htlc_redeem/1]).` | fixture :1 verbatim shape; CLG-02 (module name = the unit's lowercase snake identifier — cf. `cu017_…`, `cu041_…`) |
| :74 | `:- use_module(cardano_plutus_v3).` | fixture :2; CLG-02 |
| :75 | `:- use_module(htlc_datum_v1).` | fixture :3 shape; CLG-02 ("then the contract's datum module"); sibling `<contract>_datum_v1` convention (`escrow_datum_v1`, `vesting_datum_v1`, `auction_datum_v1`) |
| :77 | `:- plutus(v3).` | fixture :5 |
| :78 | `:- export_validator(htlc_redeem/1).` | fixture :6; CLG-03; LD-D1 |
| :79 | `:- traversal_bound(tx_signer/2, signatories_of(1)).` | fixture :7 verbatim; CLG-13; **used** at :116 (LD-D2 rejects unused bounds) |
| :86-94 | `:- predicate/1`, `:- argument/3` (types `integer`; modes `in`/`out`), `:- determinism/2` (`semidet`) | LD-D3 directive forms verbatim (authority: "Use Prolog-shaped directives. Do not import Mercury declaration syntax"); **accepted precedent byte-shape**: `CU-017-….clog:36-50` uses `integer` + `in`/`semidet` for tag facts and `integer` + `out`/`semidet` for the selectors; pre-lock canonical `FC05 dispatch.clog:6-13`, `FC06 dispatch.clog:6-14` declare the same relations `integer::in`/`integer::out` semidet |
| :96-97 | `guess_tag(0).` `withdraw_tag(1).` | CLG-08 DO (`claim_tag(0). cancel_tag(1).`); FC05 `dispatch.clog:17-18`; CU-017 :52-54 |
| :99-101 | `selected_withdraw(Action) :- tx_redeemer_constr(Action), withdraw_tag(Action).` | CLG-08 DO; FC05 `dispatch.clog:21`; FC06 `dispatch.clog:22`; CU-017 :56-57 |
| :107-114 | `htlc_redeem(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(htlc_datum(_SecretDigest, Expiration, Owner))))) :-` | CLG-04 DO / fixture :10-17 (same nesting, same 4-space continuation alignment); schema tags/arities per LD-D1 (context 0/3, Spending 1/2, Just 0/1) |
| :116 | `tx_signer(TxInfo, Owner)` | CLG-06 DO / fixture :18 |
| :117-118 | `tx_validity_start(TxInfo, From), From > Expiration.` | CLG-07 DO / fixture :19-20 shape, with CLG-16's vodka-mandated `>`; comparison **after** both sides are ground (CLG-07's located-error ban) |

- **No invented syntax.** Nothing in the file is absent from the fixture / LD-D1–LD-D4 /
  CLG-01..CLG-19 / the accepted CU-017+CU-041 cardalog cells.
- **No cross-language leakage.** A character scan of all 118 lines found **zero** non-ASCII
  code points (no em-dash, no `→`, no PasCard/BASIC/COBOL/q spelling); the file uses plain
  `-` in comment prose. No host-language `import`, no `:- import/1`/`include/1`/`uses/1`/
  `purpose/1` (CLG-02's DON'T list), no embedded UPLC, no expected-answer table (A7).
- **No banned control form:** no `->`, `;`, `!`, `once/1`, `findall/3`, `forall/2`, `not/1`,
  `\+`, `assert/retract`, `call/1`, `=..`, no aggregate (`count/2`/`sum/3` unused), no
  dossier draft form (`within N`, `closure …`, comprehension, `value_sum{}`), no inline
  schema declaration (CLG-08/CLG-11/CLG-15).
- **Unresolvable imports are disclosed, not fabricated:** `cardano_plutus_v3` and
  `htlc_datum_v1` are CLG-15 register rows ("named as locked-surface imports but not yet
  resolvable product libraries at the campaign base commit → A6 accepted-pending-route"),
  and `LIMITATIONS.md:42` records exactly that. This is the fixture's own situation
  (`vesting_datum_v1`), not a pseudo-import invented to make the file look complete.
- **`out`+`semidet` on `selected_withdraw/1` needs no `traversal_bound`** (the one place a
  strict LD-D2/LD-D3 reading could bite): it reads a single context field, it does not
  enumerate a collection, and the accepted precedent declares it identically with only the
  `tx_signer/2` bound present (CU-017 :45-50 + :20). Recorded here so the controller does
  not have to re-derive it.
- **`_SecretDigest` (an underscore on policy-bearing data) is correct here**, because the
  only clause is WITHDRAW, which does not consult the commitment (header :61-62 says so);
  CLG-05's ban is on binding data *the clause uses*. CU-041 :76 does the same with
  `_LockUntil`/`_Beneficiary` in the owner-clawback clause. If a future round ever adds a
  GUESS leg it must bind this field.

---

## 3. Class 3 — Idiomaticity (quality): **PASS, zero findings**

Read against the accepted cardalog cells (CU-017 r2 ACCEPT, CU-041 r1 ACCEPT) and the locked
fixture, this file is idiomatic: locked directive skeleton in the locked order; the long
technical `%` block in the provenance header (CU-041 :13-58 model) with the short
clause-adjacent comments at :81-85 and :103-106 (fixture :9 model); 4-space body
indentation; lowercase snake_case predicates/atoms, meaning-carrying uppercase variables
(`TxInfo`, `Expiration`, `Owner`, `From`), `name/arity` indicators everywhere (CLG-14);
signer-then-time body order as in the fixture; no name-driven semantics (the entry is
selected only by `export_validator/1`). The multi-line spelling of `selected_withdraw/1`
(:99-101) differs from CU-017's one-liner (:56) and matches the fixture's clause layout —
both are sanctioned; no change requested. The entry atom `htlc_redeem/1` is free per
CLG-03 and describes the policy; the lane flagged it for controller rename
(`LIMITATIONS.md:47`) — **no change required**, noted only so the controller sees it was
considered.

---

## 4. Findings and exact corrections

### C1 — BLOCKING (class 1, on the class-1/4 boundary): the net-acceptance-relation **direction label is inverted**

**Cells:** artifact header :64-68 — "Net acceptance relation (CLG-17): **weaker than the
source** - every GUESS claim the source conditionally accepts (a valid preimage) is rejected
here …"; `LIMITATIONS.md:37` — "… this program rejects every GUESS redeemer - **net
acceptance weaker than source**."

**Why it is wrong.** In this campaign's pinned vocabulary *weaker = accepts more than the
source; stronger = accepts fewer*. Four independent records fix that direction:

1. `reviews/pilot-t17/REVIEW.md:93` — "`>=` ⇔ F ≥ t, one tick **weaker** than vodka's
   `F > t`" (`>=` accepts strictly more).
2. `CU-017-…/LIMITATIONS.md:24` (cabol, the disclosure style pilot round 1 named "the
   model") — "Value policy is NOT enforced (**strictly weaker, never stronger**)" (checks
   dropped ⇒ accepts more).
3. `reviews/pilot-r1/CU-017-…-cabol/REVIEW.md:168` — "**No silent strengthening** — each arm
   is **weaker-than-or-equal** to the source … Nothing **adds** a signer, a deadline or an
   amount the source does not require."
4. **This unit's own sibling sections**: cabol `LIMITATIONS.md:28` "**stronger (rejects)** on
   datum-absent/malformed attempts"; karda `LIMITATIONS.md:53` "Net acceptance relation:
   **strictly stronger** than the source — … every acceptance is a source WITHDRAW
   acceptance, and nothing the source rejects is accepted"; adabasic `LIMITATIONS.md:13`
   "the artifact **accepts strictly fewer spends** than the source".

The cardalog artifact accepts a **strict subset** of the source's accept set: it rejects
every GUESS the source conditionally accepts (:29 of the source), it rejects datum-absent
spends the source would judge on the redeemer alone (C2), and it accepts **nothing** the
source rejects (§1 hand evaluation: WITHDRAW is exactly the source conjunction; non-spending
purposes reject in both). So the correct label is **strictly stronger / a narrowing**, which
is what the karda cell of the same unit says about the same relation. As written the cell
contradicts its own sentence, its three siblings, and CLG-17's model sentence
(`CU-017 cardalog LIMITATIONS.md:48`, "neither weaker nor stronger … Rejects where the source
conditionally accepts … Accepts where the source rejects" — *both* directions present, hence
"neither"; here only one direction is present, hence not "weaker"). It is also materially
misleading to an integrator: "weaker than the source" advertises a permissive widening to
hunt for, when the real risk to flag is the opposite (a legitimate preimage holder can no
longer claim; a lock created the way the repo's own driver creates it can no longer be
spent at all — C2). CLG-17's DON'T is precisely "leave a leg's direction implicit, or claim
fail-closed without the net relation sentence".

**Why this is not a class-4 REJECT.** Rubric §2 makes REJECT mandatory for a class-4 finding
("overstated fidelity claims, missing limitations, fake verification data"). None is
present: (i) the verification data is real — I reproduced the exit and the diagnostic
byte-for-byte (§8); (ii) no limitation is missing in the sense of an unrecorded *drop* —
every dropped source condition has its own entry with accurate source lines (§1 table);
(iii) the fidelity claim is not overstated in the self-serving direction — the mislabel
*understates* the artifact's restrictiveness, and the true facts are stated in the same
sentence ("every GUESS claim the source conditionally accepts … is rejected here"). This is
the same classification pilot round 1 reached for CU-017 cardalog F-2 ("class 1/4 boundary
… I record F-2 as a correction that rides with F-1 rather than as a REJECT trigger, and I
flag it explicitly so the controller can see the classification was deliberate, not
lenient" — `reviews/pilot-r1/CU-017-…-cardalog/REVIEW.md:133,169`). I flag the
classification as deliberate here too.

**Correction (both cells; wording may vary, the direction and the witnesses may not).**
Artifact header, replacing :64-68:

```
% Net acceptance relation (CLG-17): STRICTLY STRONGER than the source - a
% narrowing only, never a widening. Every GUESS claim the source
% conditionally accepts (a valid preimage) is rejected here, and a spend
% whose output carries no decodable htlc_datum is rejected here though the
% source ignores its _datum (htlc.ak:19; the repo's own driver locks and
% refunds with no datum, pycardano/htlc.py:402,510). Nothing this program
% accepts is rejected by the source: the WITHDRAW arm is neither weaker nor
% stronger than the source for an output whose datum carries the applied
% instance values, and non-spending purposes reject in both.
```

`LIMITATIONS.md` cardalog, replacing the tail of :37:

```
- GUESS leg fail-closed (CLG-17b): source conditionally accepts on sha2_256(answer)==secret
  (htlc.ak:29); this program rejects every GUESS redeemer. Net acceptance relation: STRICTLY
  STRONGER than the source (narrowing only) - in the campaign's pinned vocabulary "weaker"
  means accepts-more (pilot-t17 REVIEW.md:93; CU-017 LIMITATIONS:24; this unit's cabol :28
  "stronger (rejects)" and karda :53 "strictly stronger"); no spend this program accepts is
  one the source rejects.
```

### C2 — BLOCKING (class 1 / A2): the datum-required tightening is not recorded in the cardalog section

**Cells:** `LIMITATIONS.md:35-47` (cardalog section — no such entry); artifact header :56-60
(discloses the trust-model change but not the rejection of datum-absent spends);
`LIMITATIONS.md:37` / header :64-68 (the net-relation sentence, which must name this witness).

**Evidence.** The source ignores its datum: `htlc.ak:19` `_datum: Option<Data>`, and its
spend body never mentions it. The repo's own pinned driver therefore locks **with no datum**
and refunds **with no datum** — I read both lines: `htlc/offchain/pycardano/htlc.py:402`
"No datum is used — the validator's `_datum` arg is `Option<Data>` and is ignored.";
`htlc.py:510` `datum=None,  # no datum was attached at lock time`. The artifact's head
(:111-112) requires `just(htlc_datum(_SecretDigest, Expiration, Owner))`, so a Nothing or
non-conforming datum fails the head match and the spend **rejects** (CLG-03: "A non-Spending
purpose or a `Nothing` datum fails the head match"). That is a real acceptance narrowing
against the source's actual usage pattern, and it is forced by the sanctioned locked form
(fixture :14-15 `just(vesting_datum(…))`) — i.e. legitimate, but it must be a recorded
deviation, not an inference.

All three sibling cells record it explicitly: adabasic `LIMITATIONS.md:12` ("the artifact
requires and decodes a well-formed HtlcDatum - fail-closed tightening (CU-029 precedent)");
cabol `LIMITATIONS.md:26` ("Datum now REQUIRED: … a datum-absent spending tx the source would
judge on redeemer alone rejects here"); karda `LIMITATIONS.md:56` ("Required-Just datum
forced … a spend here must carry a decodable HtlcDatum"). The cardalog section mentions only
that the source "ignores its datum (Option<Data>)" inside the relocation entry (:39), and the
net-relation sentence hints at it with the qualifier "for an output whose datum carries the
applied instance values" (header :66-67). Under A2 ("every intentional deviation is a
documented `LIMITATIONS.md` entry, never a silent simplification") that is not enough.

**Correction.** Add to the cardalog section:

```
- Datum now REQUIRED (fail-closed tightening): the source ignores its _datum (Option<Data>,
  htlc.ak:19) and the repo's own driver locks and refunds with no datum at all
  (pycardano/htlc.py:402 "No datum is used", :510 datum=None), so the source judges such a
  spend on the redeemer alone; this program's head requires just(htlc_datum/3) (fixture :14-15
  shape, CLG-03/CLG-04), so a Nothing or non-conforming datum rejects - CU-029 precedent, as
  the adabasic/cabol/karda sections of this unit record.
```

and name the same witness inside the corrected C1 sentence (already included in the C1 text).

### C3 — class 1/2 documentation (CLG-12's explicit note requirement): the directive forms are used but not noted as authority-sanctioned-non-fixture-attested

**Cells:** artifact :86-94 (`:- predicate/1`, `:- argument/3`, `:- determinism/2` × 3
relations); `LIMITATIONS.md:35-47` (no such note).

**Evidence.** CLG-12 sanctions the forms (LD-D3) but requires a record: "No canonical `.clog`
uses the directive forms yet (repo grep) — they are authority-sanctioned supplemental forms,
not fixture-attested; **note that in `LIMITATIONS.md` when used**." I confirmed both halves:
no `.clog` under `examples/family/contracts/` uses `:-` directive declaration forms (FC02/03/05/06
use the pre-lock Mercury `pred … is …` spelling, e.g. `FC05 dispatch.clog:5-15`), and the
locked fixture (`test/family/locked_fc01/family_vesting_claim.clog`, 20 lines, digest
`a806be07…` = `campaign.lock.json:locked_fixture_digests.family_vesting_claim.clog`) contains
none. The accepted model carries the note: `CU-017-…/LIMITATIONS.md:40` "… the CLG-12
`predicate/argument/determinism` directive forms used for the new relations are
authority-sanctioned supplemental forms, also not fixture-attested" — text pilot round 1
forced in (F-1). CU-021's cardalog section notes the pending-route status of
`tx_redeemer_constr` (:41) and of the schema modules (:42) but not the directive forms.

**Correction.** Append to `LIMITATIONS.md:41` (or add a sibling entry):

```
  The CLG-12 `:- predicate/1` / `:- argument/3` / `:- determinism/2` forms used for
  guess_tag/1, withdraw_tag/1 and selected_withdraw/1 (artifact :86-94) are LD-D3
  authority-sanctioned supplemental forms, not fixture-attested (CU-017 LIMITATIONS:40
  precedent); the `integer` type name and the `out`+`semidet` selector shape follow
  CU-017 :36-50 and the pre-lock FC05/FC06 dispatch declarations.
```

### C4 — class 1 / A2: the Constr-index presumption is stated as fact in the header and not recorded as a presumption for cardalog

**Cells:** artifact header :20-21 ("GUESS{answer: ByteArray} = Constr 0 or WITHDRAW = Constr 1
(declaration order, source lines 12-15)"); artifact :96-97 (`guess_tag(0).` `withdraw_tag(1).`);
`LIMITATIONS.md:35-47` (no entry).

**Evidence.** The tag values are policy-bearing: they decide which redeemer selects the only
accepting clause. They rest on Aiken's declaration-order convention, and nothing in the
pinned snapshot can confirm them — `find` over
`…/cbc86fc5d5a2/htlc/onchain/aiken/` lists only `aiken.lock`, `aiken.toml`, `README.md`,
`validators/htlc.ak`; there is **no compiled blueprint**, although the repo's own driver
expects one (`htlc/offchain/meshjs/htlc.ts:18-20` resolves `PLUTUS_JSON` ??
`../../onchain/aiken/plutus.json`). The accepted model records exactly this:
`CU-017-…/LIMITATIONS.md:41` "EscrowRedeemer Constr indices are presumed from declaration
order … no compiled blueprint exists in the snapshot to confirm them"; and this unit's own
cabol section records it (`LIMITATIONS.md:33` "Aiken constructor tags assumed to follow
declaration order (GUESS=0, WITHDRAW=1)") while adabasic declares the question out of scope
for its surface (`:15`). The cardalog cell — the one language whose artifact encodes the
integers as facts — is the only one silent.

**Correction.** Add to the cardalog section:

```
- Constr indices GUESS=0 / WITHDRAW=1 (artifact :96-97) are presumed from Aiken declaration
  order (htlc.ak:12-15); no compiled blueprint exists in the pinned snapshot to confirm them
  (htlc/onchain/aiken/ holds only aiken.lock, aiken.toml, README.md, validators/htlc.ak;
  meshjs/htlc.ts:18-20 expects a plutus.json that is absent) - CU-017 LIMITATIONS:41
  precedent, and this unit's cabol section records the same assumption.
```

### C5 — controller discretion, **not** a required lane correction: header `reviewer:` token

Artifact :12 reads `% reviewer: queued (a senior review is pending; you never self-accept)`.
`WORK-ORDER-TEMPLATE.md:112,122-123` and CLG-19.1 prescribe the literal `reviewer: queued`,
which 26 of the 34 `.clog` headers carry; 8 W1 cells (CU-021, CU-025, CU-026, CU-042, CU-061,
CU-117, CU-164, CU-204, CU-207, CU-211 — `grep -rn "^% reviewer:"` over
`examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog`) carry an annotated variant. The
**required datum is correct**: the token is `queued`, no reviewer id is self-filled (this is
round 1, so `queued` is right; the reviewer-id-bearing form appears only on already-reviewed
artifacts). The parenthetical asserts nothing false. I therefore record it as wave-wide
template drift for the controller to normalize in one pass (all W1 headers) or accept
wave-wide — a single-cell edit here would only add intra-wave variance. **C1 already forces
the header to change**, so if the controller wants the literal form, the revise lane should
apply it in the same pass; that is the only circumstance in which this becomes a lane
correction.

### Controller-side follow-on for C1 (mechanical, not a judgment)

C1 edits artifact bytes ⇒ the artifact sha256 changes ⇒ the controller must re-run the
mechanical gate (`cardalog check`) on the revised file and refresh the `coverage.jsonl`
CU-021/cardalog row (`artifact_sha256`, `diagnostic`, `parse_exit`, `parse_state`) and
`VERIFICATION.md`'s `## cardalog` block, then re-verify A5/A6 at the wave integration gate
(plan A6: "These rows re-verify at each wave's integration gate"). The diagnostic will be
unchanged in kind and position (the first locked form in the file is still the `module/2`
export-list bracket at :73:57) unless the header edit shifts line numbers — the C1 text
above adds 3 lines to the header, so the expected diagnostic becomes `:76:57-:76:57`.

---

## 5. Class 4 — Honesty (blocking): **PASS**; every testable claim audited

| Claim (cell) | My test | Result |
|---|---|---|
| Source sha256 (header :6, `SOURCE.md`:9) | `shasum -a 256` on the corpus file | ✓ `5068f8f7…f74ca`, also = catalogue + units ledgers |
| Artifact sha256 (`coverage.jsonl`) | `shasum -a 256` + `git show HEAD:<artifact>` | ✓ `a5089f8a…4994` both |
| "source lines 6-10 / 12-15 / 26-29 / 30-36 / 40-42 / line 4 / lines 8-10 / :17 / :19" (header, LIMITATIONS) | read `htlc.ak` in full (43 lines) | ✓ every line reference lands on the content claimed |
| "sidan-lab/vodka 0.1.23 pin (htlc/onchain/aiken/aiken.toml:19-20)" (header :40-41) | read the file | ✓ :19 `name = "sidan-lab/vodka"`, :20 `version = "0.1.23"`; `aiken.lock:10-11` same |
| "as the repo's own drivers state them (pycardano/htlc.py:8-11, meshjs/htlc.ts:23)" (header :18-19) | read both | ✓ `htlc.py:8-11` "The validator has three parameters (baked in at lock time): secret … expiration … owner"; `htlc.ts:23` "parameterized validator (secret_hash, expiration_ms, owner_vkh) with GUESS / WITHDRAW" |
| "no signature, no time fence (pycardano/htlc.py:428)" (header :26-27) | read :417-435 | ✓ :428 "The validator checks: sha2_256(answer) == secret"; the no-signature fact is the source's own comment (`htlc.ak:26-28`) |
| "application order secret → expiration → owner (pycardano/htlc.py:264-265)" (header :54-55) | read :255-275 | ✓ verbatim |
| "the source ignores its _datum entirely (Option<Data>, pycardano/htlc.py:402)" (header :57-58) | read :395-414 | ✓ verbatim |
| "invalidBefore must be strictly past expirationSlot (meshjs/htlc.ts:222)" (header :42-43) | read :212-230 | ✓ verbatim quote |
| "validity_start must be strictly after expiration_slot … max(expiration_slot + 1, …) (pycardano/htlc.py:503-504)" (header :43-45) | read :480-510 | ✓ verbatim (and :487 "validity_start > expiration_slot", which the adabasic cell cites) |
| "The cocktail wrapper sources … are absent from the pinned snapshot - my find/grep over the corpus tree located no such files" (`LIMITATIONS.md:47`) | my own `find` over the corpus (70 repository dirs) | ✓ **true**: zero files named `*vodka*` or `*cocktail*` anywhere in the snapshot; no `sidan-lab` checkout. `pilot-t17 REVIEW.md:184-185` independently records vodka 0.1.23 as "not vendored in the corpus" (adjudicated by external fetch). This cell is *more* careful than the CU-041 precedent, whose header :25-27 quotes the helper's own `.ak` text |
| "sha256_eq/2 is pre-lock FC06 surface only" (header :29, `LIMITATIONS.md:38`) | repo-wide grep over `*.clog` | ✓ only `FC06-htlc-hashlock/cardalog/dispatch.clog:12,23` |
| "the CU-017 RecipientDeposit pattern: the tag fact is kept, no clause selects it" (header :32-34) | read `CU-017-….clog:36-64` + its `LIMITATIONS.md:40-42` | ✓ exact precedent, ACCEPTed pilot round 2 |
| "From > Expiration, as accepted in CU-041" (header :47) | read `CU-041-….clog:92-93`; `coverage.jsonl` CU-041/cardalog `review` | ✓ `From > LockUntil.`, review = "ACCEPT (pilot round 1)" |
| "Tag dispatch … follows the FC05/FC06 idiom (CLG-08, CLG-09)" (header :68-70) | read `FC05 dispatch.clog:17-21`, `FC06 dispatch.clog:18-22` | ✓ |
| "Imported schema modules … are not resolvable products at the base commit - accepted-pending-route" (`LIMITATIONS.md:42`) | no `cardano_plutus_v3` / `htlc_datum_v1` product exists; CLG-15 register row | ✓ honest, and it is the fixture's own status |
| "Artifact not machine-checked: the check route still rejects locked forms" (`LIMITATIONS.md:45`) | I ran the route on the locked fixture | ✓ `cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['` = `HARNESS.md:74` baseline = `campaign.lock.json` cardalog baseline |
| "The time-fence reading is pinned per helper (CLG-16)" (header :39) | read `sections/cardalog.md:359-389` | ✓ CLG-16 exists and pins vodka `valid_after` STRICT with CU-041 as its DO |
| `SOURCE.md` cardalog block (artifact path, purpose spending, "Provenance verified by lane: yes") | filesystem + ledger + source read | ✓ path exists and is the file I hashed; purpose **spending** is correct on the source's own evidence (`htlc.ak:18` `spend(…)`, `:40` `else(_) { fail }`); "verified by lane: yes" is a private process claim I cannot replay — the recorded **values** are all independently correct, which is the testable substance |
| `VERIFICATION.md` cardalog block | my own run (§8) | ✓ exit 1 and diagnostic **byte-identical** |

**No overstated fidelity claim, no missing limitation in the drop direction, no fake
verification data.** The three C1–C4 corrections are record-completeness/direction defects,
not fabrication: in each case the underlying fact is stated somewhere in the unit (header
prose or a sibling section) and only the cardalog *record* is incomplete or mislabelled.
C1 is the one inverted statement, and it inverts a label against the artifact's own interest
(claiming permissiveness it does not have) — the opposite of an overstated fidelity claim.

---

## 6. Class 5 — License / provenance (blocking): **PASS**; advisories O-1…O-4

**A1 header block** (artifact :1-12) — all twelve template keys (`WORK-ORDER-TEMPLATE.md:101-112`),
consecutive, exact order, `%`-prefixed, none omitted, none invented: `unit-id` ✓,
`corpus-row: CC-0021` ✓ (= catalogue row id), `source-repo` ✓, `source-commit: cbc86fc5…` ✓
(= catalogue `source.commit`), `source-path` ✓ (= catalogue `source.path`, file exists),
`source-sha256` ✓ (recomputed), `license: MIT` ✓, `purpose: spending` ✓ (never swapped, A9),
`base-commit: 2c2700dcc…` ✓ (= `campaign.lock.json:campaign_base_commit`), `date: 2026-09-22` ✓
(work-order pin; uniform across all 34 `.clog` headers), `lane: w1-cc-0021-cardalog` (O-1),
`reviewer: queued …` (C5).

**A8 license hygiene: clean.** Row license MIT in `catalogue-map.jsonl` and `units.jsonl`;
the upstream LICENSE is MIT and I hashed **two independent copies** of it: the in-tree
`…/cbc86fc5d5a2/LICENSE` and the corpus license record
`…/licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` — both
`8e789817006c6ed96b9ab25040a16e2335322bb5f193d3f96a5956a104fb678f`, first line "MIT License",
"Copyright (c) 2025 Cardano Foundation". No GPL/AGPL: `campaign.lock.json:user_decisions`
lists the only GPL rows as CC-0081 and CC-0128, and CC-0021 is not among the 24 promoted rows
(it needed no ruling). `SOURCE.md` and the header agree with the row.

**Wave membership:** `waves/W1-selection.md:62` lists CU-021 in W1 (row 7, MIT,
`cardano-foundation/cardano-templates :: htlc/onchain/aiken/validators/htlc.ak`) ✓, matching
`SOURCE.md`:14's claim.

- **O-1 (advisory, controller-owned):** header lane `w1-cc-0021-cardalog` vs `coverage.jsonl`
  CU-021/cardalog `"lane": "w1-cu-021-cardalog"`. CLG-19.2 requires unit-based ids "matching
  coverage.jsonl" and retires CC-row-based header ids. This is **systemic and wave-wide**
  (all 24 W1 `.clog` headers are `w1-cc-NNNN-cardalog`; all 24 ledger rows are
  `w1-cu-NNN-cardalog`; the pilot had the same divergence). Precedent rulings:
  `reviews/pilot-r1/CU-041-…-cardalog/REVIEW.md:137` "reconcile the lane-id spelling in the
  ledger (controller-owned; I did not touch it)"; `reviews/pilot-r2/CU-017-…-cardalog/REVIEW.md:92`
  "not lane corrections … **systemic**". The lane disclosed it (`LIMITATIONS.md:47`). I did not
  touch any ledger.
- **O-2 (advisory):** the sub-project self-declares a different license than the row:
  `htlc/onchain/aiken/aiken.toml:5` `license = "Apache-2.0"` (file sha
  `d0ed4d5717978988af25ca92be45e02d8f5297b31c588e2898a40a8b5527dafd`) while the repo LICENSE
  and the corpus row are MIT. Both are permissive; A8 is satisfied and no user decision is
  required. Same divergence as the pilot's CC-0041 advisory (`pilot-r1 CU-041 REVIEW.md:137`).
- **O-3 (advisory):** three different dates for one cell — header :10 `2026-09-22` (work-order
  pin), `SOURCE.md`:12 "Translation date: **2026-09-23**", `coverage.jsonl` `"date":
  "**2026-09-23**"`, `VERIFICATION.md`:3 `2026-09-23 (W1 authoring gate)`. The header is
  uniform with all 34 siblings and was accepted as ✓ in the pilot
  (`pilot-r1 CU-041 REVIEW.md:127`); the spread is a controller-side assembly artifact.
- **O-4 (advisory):** `SOURCE.md` carries no `lane` field — its template has none
  (`CU-041-…/SOURCE.md`, accepted in the pilot, is field-identical), so the A1 lane datum is
  carried by the artifact header alone. Also `SOURCE.md`:38 (karda) states a prose purpose
  paragraph where the other four language sections state `spending`; no effect on this
  artifact, flagged for the unit's cross-language consistency owner.

---

## 7. Class 6 — Parse evidence: see §8. **PASS.**

`VERIFICATION.md` records for cardalog: command `dune exec cardalog -- check <artifact>`
(executed via `_build/install/default/bin/cardalog`), `exit: 1`, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line — all four confirmed by my own
run (§8), and the file also states the mechanical-state law (:5-7) that nonzero exit on
locked-surface forms is recorded evidence and that `accepted-pending-route` is conferred only
by senior review. Nothing is missing, nothing is invented, no failure is unlogged.

---

## 8. Parse evidence — my own run, and the A6 determination

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.clog:73:57-73:57: invalid character '['
EXIT=1
```

**Byte-identical** to `VERIFICATION.md:28` (and to the diagnostic the ask records, and to
`coverage.jsonl` CU-021/cardalog `diagnostic`); `exit 1` = the recorded `parse_exit`.

Position independently confirmed: artifact line 73 is
`:- module(cu021_cardano_foundation_template_htlc_aiken, [htlc_redeem/1]).` (73 chars) and
character 57 is `[` — the `module/2` export-list bracket, i.e. **the first locked-surface
form in the file**.

Baseline reproduced with the same binary:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
FIXTURE_EXIT=1
```

The byte-locked fixture is rejected by the same route, with the same error code and the same
token, at the **same construct** — fixture line 1 is `:- module(family_vesting_claim,
[claim/1]).` and character 33 is its `[`. So the artifact's rejection is the pre-lock route
refusing the locked `module/2` spelling (`HARNESS.md:74`, `campaign.lock.json`
`route_baseline_observation.per_language.cardalog`), not an unsanctioned form in this
artifact. Fixture integrity confirmed first: `shasum -a 256` →
`a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` =
`campaign.lock.json:locked_fixture_digests.family_vesting_claim.clog` =
`sections/cardalog.md:7`.

**Executable currency (ask: record a missing or stale executable rather than build).** I did
not build. `_build/install/default/bin/cardalog` → `../../../default/src/cardalog/cardalog_main.exe`
(mtime Sep 14 08:45). `find src -type f -newer <exe>` returns exactly three files —
`src/parser/parse.ml`, `src/parser/parser.mly`, `src/parser/syntax_helper.ml` (last touched by
`76ceb999c`, 2026-09-14 09:59) — and `cabol.parser` is **not** in cardalog's dependency
closure: `src/cardalog/dune:8,19` list `cabol.cardalog cabol.backend cabol.common cabol.kernel
cabol.family_evidence` (+`unix yojson`), and `grep -c cabol.parser` is 0 in the dune files of
`cardalog`, `backend`, `cps`, `common`, `kernel`, `validation`, `uplc`, `family_evidence` (the
one `cabol.parser` reference in `src/cps/dune:30` belongs to the separate `test_cps`
executable stanza, not the `cabol.cps` library at :1-25). No file under `src/cardalog/` is
newer than the exe (`git log -1 -- src/cardalog` = `c2303a46e`, 2026-09-13 23:46). So the
binary is not stale with respect to its own sources; I could not verify the gate against a
from-HEAD build, and I say so rather than claim it.

**A6 determination: `a6_confirmed = true`.**
- Limb (a) — *the rejected forms are sanctioned*: §2's table maps **every** construct in the
  file to the locked fixture, LD-D1–LD-D4, CLG-01…CLG-19, or an ACCEPTed cardalog cell
  (CU-017 r2, CU-041 r1). The rejected token is the fixture's own `module/2` bracket. No
  unsanctioned construct exists in the artifact, so nothing here is "an unsanctioned
  construct's rejection" (the case the rubric forbids crediting, and the case that forced
  `a6_confirmed: false` in `pilot-r1 CU-017-…-cabol REVIEW.md:22`).
- Limb (b) — *the failure is reproduced and logged*: reproduced above; logged at
  `VERIFICATION.md:23-28` with command, exit, mechanical state and diagnostic.

**Consequence, stated carefully so it is not misread:** `a6_confirmed = true` certifies the
*surface-legality* question only. Because the verdict is **REVISE**, nothing may be recorded
accepted yet. Once C1–C4 land and the controller re-runs the gate on the revised bytes, the
correct coverage state is **`accepted-pending-route`** (A6), not plain `accepted` — the route
will still reject the locked `module/2` form. `parse_clean_confirmed: false`.

---

## 9. Checks run this session (all executed by me, in this ask)

1. `git log -1 --format='%H %ci %s'`; `git status --short` — HEAD `6697c680e`, worktree clean
   for the unit dir; `git log -1 -- <unit dir>` = `6697c680e`; `git show HEAD:<artifact> |
   shasum -a 256` = worktree hash.
2. `shasum -a 256` on: the corpus `htlc.ak`; the artifact `.clog`; the locked fixture
   `.clog`; `…/cbc86fc5d5a2/LICENSE`; `…/licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE`;
   `…/htlc/onchain/aiken/aiken.toml`. All recorded above; all match their expected values.
3. Read in full: `htlc.ak` (43 lines); the artifact `.clog` (118 lines); `SOURCE.md`;
   `LIMITATIONS.md`; `VERIFICATION.md`; `REVIEW-RUBRIC.md`; `sections/cardalog.md` (444 lines);
   `test/family/locked_fc01/family_vesting_claim.clog`; `HARNESS.md`;
   `WORK-ORDER-TEMPLATE.md:95-154`; `FC05-vault-claim-cancel/cardalog/{claim,cancel,dispatch}.clog`;
   `FC06-htlc-hashlock/cardalog/{claim,dispatch,port,refund}.clog`;
   `CU-017-….clog` (128 lines) and `CU-041-….clog` (93 lines); `campaign.lock.json`;
   `waves/W1-selection.md` (CU-021 rows).
4. Phase 8 authority: tag-stripped `PHASE8-DESIGN-ACTIONS.html` to `/tmp/phase8.txt` (scratch,
   outside the repo) and read the CardaLog actions LD-D1–LD-D4 in full.
5. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic recorded (§8).
6. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `1:33 invalid character '['` (§8).
7. Python character scan of the artifact: line 73 length 73, char 57 = `[`; **zero** non-ASCII
   code points in all 118 lines.
8. Ledger reads (read-only): `catalogue-map.jsonl` CC-0021 row; `units.jsonl` CU-021 row;
   `coverage.jsonl` (170 rows; all 34 cardalog rows: `lane`, `parse_state`, `review`; the
   CU-021/cardalog row in full).
9. Greps: `^% reviewer:` / `^% lane:` / `^% date:` over all 34 `.clog` headers; `sha256_eq`
   over all `*.clog`; `tx_redeemer_constr` over all `*.clog`; `weaker|stronger` over
   `STYLE-GUIDE.md`, `pilot-t17/REVIEW.md`, `pilot-r1|pilot-r2` CU-017 cardalog + cabol
   dossiers, and CU-017's `LIMITATIONS.md`; `w1-cc-0021` repo-wide.
10. Corpus reads for the citation audit: `htlc/onchain/aiken/aiken.toml` (full),
    `aiken.lock:1-25`, `htlc/offchain/pycardano/htlc.py:1-20, 255-275, 395-435, 480-510`,
    `htlc/offchain/meshjs/htlc.ts:15-30, 212-230`.
11. `find` over the corpus snapshot: the `htlc` tree (24 files), and repo-wide
    `-iname '*vodka*' -o -iname '*cocktail*'` across all 70 repository directories → zero hits.
12. Executable-currency check: `find src -type f -newer <exe>`; `cat src/cardalog/dune`,
    `src/cps/dune`; `grep -n libraries src/{backend,common,kernel,family_evidence,validation,uplc}/dune`;
    `grep -c cabol.parser src/*/dune`.

## 10. What I did NOT check (stated, not guessed)

- **No build, no `dune exec`, no `make`** (ask law). I ran the prebuilt binary directly — the
  same executable `dune exec cardalog --` would run — and audited its staleness against
  `src/` instead of rebuilding (§8). I could not confirm the gate against a from-HEAD build.
- **No semantic machine check.** Nothing was compiled to UPLC or executed; the WITHDRAW
  equivalence and the semidet argument in §1 are hand evaluations against CLG-16's reduction
  table and LD-D1's closed-lower-bound reading. No route exists at base for the locked surface.
- **Future schema products unverified.** `cardano_plutus_v3` and `htlc_datum_v1` do not exist
  at the base commit, so the signatures/modes/determinism of `tx_signer/2`,
  `tx_validity_start/2`, `tx_redeemer_constr/1`, and the `htlc_datum/3` field types and order
  are unverifiable here (CLG-15 register row; `LIMITATIONS.md:42` says the same). My §1/§2
  judgments on those rest on the style guide, LD-D1/LD-D3 and the accepted precedents.
- **vodka 0.1.23 helper text not read.** Not vendored in the corpus (my `find`: zero hits);
  I relied on CLG-16's adjudicated pin, `pilot-t17 REVIEW.md:184-185`, and the in-snapshot
  drivers — the same basis the lane disclosed. I did not fetch the network.
- **Corpus code never executed** (plan I-5): read + `shasum`/`find`/`grep` only.
- **Sibling languages not reviewed.** The `.abas`, `.cabol`, `.karda`, `.pascard` cells of
  CU-021 are other reviewers' asks; I read only their `SOURCE.md`/`LIMITATIONS.md` sections
  where they bear on this artifact's claims or on the unit's internal consistency
  (C1, C2, C4, O-4).
- **Private lane-process claims not replayable.** "Provenance verified by lane: yes"
  (`SOURCE.md`:33) and "Artifact not machine-checked" (`LIMITATIONS.md:45`) describe actions I
  cannot observe; I audited their recorded **outputs**, which are all independently correct.
- **Translator self-report** never requested or reconstructed (bias control, plan §9); the
  sibling `w1-r1/…-cabol` dossier was not opened (§ Reviewer identity).
- **Ledgers not written.** `review-log.jsonl`, `coverage.jsonl`, `units.jsonl`,
  `catalogue-map.jsonl`, `campaign.lock.json`, `STATUS.md` were read only; recording the
  verdict, the coverage state and the post-revise sha256 is the controller's (A11/A12).

## 11. Six-class score summary

| Class | Score | Blocking findings |
|---|---|---|
| 1 Fidelity | PASS with corrections | **C1** (relation direction inverted), **C2** (datum-required tightening unrecorded), **C4** (Constr-index presumption unrecorded) — all repairable record corrections; no policy line changes; no structural/unrepairable break ⇒ not REJECT |
| 2 Surface legality | PASS | none (C3 is CLG-12's *note* requirement, not an illegal form) |
| 3 Idiomaticity | PASS | none |
| 4 Honesty | PASS | none — every testable claim verified true (§5); C1 classified as class-1 repairable, with reasons (§4 C1) |
| 5 License/provenance | PASS | none blocking; advisories O-1…O-4, optional C5 |
| 6 Parse evidence | PASS | none — reproduced byte-for-byte (§8) |

**Verdict: REVISE** (rubric §2: REVISE for repairable class-1 findings; class-3 findings
would need rewrite suggestions — there are none). **a6_confirmed: true**. Revise round 1 of
a maximum 2 (rubric §4): C1–C4 go to a **fresh** worker lane with these notes attached; the
authoring lane `w1-cc-0021-cardalog` is never resumed. C1–C4 are records-only, so the
program text at artifact :73-118 should survive the revision byte-identical apart from the
header prose; the controller re-runs the gate and refreshes `coverage.jsonl`/`VERIFICATION.md`
afterwards (§4 follow-on).
