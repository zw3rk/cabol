# Senior re-review (W2 round 2, final) — CU-047-jpg-store-contracts-v3 × pascard

**VERDICT: ACCEPT** — all three round-1 corrections (mandatory (a) LIMITATIONS
position-shift entry, mandatory (b) relation-claim fixes, non-blocking (d)
tag-placement precision) are applied exactly; the artifact body stands
unchanged; all six rubric classes pass on the revised bytes. Coverage
disposition: plain **accepted** (parse clean, exit 0 reproduced — not
pending-route). **a6_confirmed: true** — every form is
route-register/authority-sanctioned (A3 by sanction, §2) and the clean parse
is reproduced and logged (§6); there is no parse failure to log. This is the
final round (campaign plan L-5: revise round 1 of ≤2); no findings remain.

- **Revised artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.pascard` — 96 lines, sha256 `f28cb23ecc335c462044e2bc6a8c01a98619f6b9d99cfbbc91d1aa1803a3f26d` (my `shasum -a 256`, §7 check 1) = the hash the ask names.
- **Round-1 dossier of record:** `lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-047-jpg-store-contracts-v3-pascard/REVIEW.md` (VERDICT REVISE, one blocking finding F-1 class 1) + its `SHA256SUMS` (pins round-1 artifact `f540df6e…b9f3`), both read in full this session; hashes in my SHA256SUMS.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/jpg-store/contracts-v3/de7365cb3f06/validators/ask.ak` — sha256 `e92f64c7ba6c062dde0a1bb54f01dfb3b23a766179e9ee5170f503c0155b1bc3` (my run, §7 check 1) = round-1 pin = SOURCE.md:9 = artifact header:7. Targeted re-reads (datum/redeemer types :10-30, spend body :40-96, fee call :80-84) plus `lib/jpg/utils.ak` :198-260 and `lib/jpg/constants.ak` :1-26 in full; round-1's full-read inventory (its §1 table) re-verified at every element the revise touched.
- **Companions audited (claims only, none credited as proof):** `SOURCE.md` (unchanged from round 1 — hash `1e2c69d0…01ed` = round-1 pin), `LIMITATIONS.md` (revised, `634a59e2…219e`), `VERIFICATION.md` (regenerated 2026-09-26, `3d9e4e64…a69f`), same directory, all read in full this session.

## Reviewer identity

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max; review provider per the user's 2026-09-24 third substitution (CLAUDE.md); date 2026-09-26; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified ancestor of HEAD via `git merge-base --is-ancestor`, §7 check 8); W2 RE-REVIEW round 2 (campaign plan L-5: revise round 1 of ≤2) — final round for this artifact.
- Reviewer is not the author and not the round-1 reviewer instance (plan I-6/L-5). The translator's self-report is not in the repo and was not requested or reconstructed (bias control, plan §9); SOURCE.md/LIMITATIONS.md were treated as claims and audited against the source, the style authorities, and the toolchain.
- Writes: ONLY this dossier directory (`…/reviews/w2-r2/CU-047-jpg-store-contracts-v3-pascard/`: `REVIEW.md`, `SHA256SUMS`). No campaign ledger, `src/`, `test/`, `examples/`, `Makefile`, migration dossier, or artifact file was created, modified, or staged. Corpus read and hashed only, never executed. No `dune build`, no `make`. One compile output went to `/tmp/cu047_r2_review_out.uplc` (outside the repo) for inspection and was deleted (§7 check 6).

## 0. Round-1 correction verification (F-1, exact prescription vs revised bytes)

Round-1 §8 prescribed: mandatory record-only corrections (a)+(b), optional
alternative (c) (not taken — the prescription allowed either: "The lane picks
(a)+(b) or (c)"), non-blocking (d). Diff base: authoring commit `908fdbacc`
(= round-1 artifact bytes `f540df6e…b9f3`) vs revise commit `811403f23`
(= current bytes `f28cb23e…f26d`), `git diff` inspected in full (§7 check 3).

### (a) LIMITATIONS.md §pascard position-shift entry — APPLIED EXACTLY

New entry at LIMITATIONS.md:70 (§pascard), verified against my own reads and
compile:

| Prescribed element (w2-r1 REVIEW.md §8a) | In LIMITATIONS.md:70 | Verified |
|---|---|---|
| dropping the leading `payouts: List<Payout>` field (ask.ak:16) moves `owner` from source datum wire-field 1 to declared record field 0 | present verbatim | ask.ak:16 `payouts: List<Payout>,` / :19 `owner: VerificationKeyHash,` (my read); artifact:82-84 declares only `owner` at index 0 |
| route binds datum fields by 0-based declared position (`src/pascard/canonical_v2.ml:919-928`) | citation present | `canonical_v2.ml:919-928` is exactly `record_field_index` — `find 0 record.P.fields`, index = declared position (my read, §7 check 4); `lower.ml:491-494` documents the 0-based projection |
| compiled decode: `headList` directly on the datum constr's `sndPair` field list, no `tailList`, then `unBData`, site L80C5 | present, attributed "(W2-r1 senior review F-1)" | my own compile of the revised bytes (§7 check 6) shows the identical decode at site **L92C5** (the require moved from line 80 to line 92 when the banner grew): `unConstrData(datum) → sndPair → fields → headList → unBData`, zero `tailList` between the constr field list and `headList`, then `equalsByteString` against each signatory. The L80C5 token is honestly attributed to the round-1 compile of the round-1 bytes; the semantic claim is unchanged and true of the current bytes |
| against a source-shaped datum `Constr 0 [payouts, owner]` (ask.ak:13-20) the read hits the payouts List and the `unBData` errors | present verbatim | ask.ak:13-20 is the two-field Datum (my read); `unBData` on a List Data errors (Plutus builtin semantics; the decode shape above reads index 0 = the payouts position) |
| WithdrawOrUpdate leg rejects every source-shaped datum, including owner-signed ones — fail-closed on that leg, not faithful | present verbatim | consequence of the above; direction correctly stated |

### (b) Relation-claim corrections — APPLIED EXACTLY

- Artifact header:33-40 (was :29-31): "the WithdrawOrUpdate leg is faithful —
  SignedBy(Datum.owner) for the source's list.has(extra_signatories,
  datum.owner)" **replaced by** "the WithdrawOrUpdate leg is fail-closed on
  source-shaped datums, not faithful — … the leg rejects every source-shaped
  datum, including owner-signed ones" (with the full mechanism: owner binds at
  declared record field 0, route binds by 0-based declared position, signer
  read hits the payouts List and errors). Diff-verified; the old sentence is
  gone.
- Artifact header:51-55 (was :41-44): "net acceptance relation: the artifact
  is strictly WEAKER than the source — WithdrawOrUpdate matches the source
  leg exactly, Buy accepts anything the redeemer names" **replaced by** "net
  acceptance relation vs the source: neither weaker nor stronger — Buy
  accepts anything the redeemer names (strictly weaker on Buy),
  WithdrawOrUpdate rejects all source-shaped datums (fail-closed / strictly
  stronger on that leg against the source wire schema)". Diff-verified; old
  wording gone.
- LIMITATIONS.md:69 (Buy entry): "net acceptance relation strictly WEAKER
  than source (WithdrawOrUpdate leg matches exactly)" **replaced by** "Buy is
  strictly weaker than source on that leg (accepts anything the redeemer
  names)"; new LIMITATIONS.md:71 states the net relation "neither weaker nor
  stronger" with both leg directions — exactly the prescribed wording pattern
  (the unit's karda section, LIMITATIONS:59, already modeled it). Diff-verified.
- Truth of the corrected claims: Buy arm is bare `accept` (artifact:88-90) —
  weaker on Buy; WithdrawOrUpdate arm's signer reads datum index 0 (my
  compile, above) — fail-closed on source-shaped datums, stronger on that
  leg. Net "neither weaker nor stronger" is true. ✓

### (c) Optional placeholder-field alternative — NOT TAKEN (permitted)

The prescription: "(a)+(b) or (c); recording the consequence per (a) is
mandatory if the current record is kept." The record was kept
(`type AskDatum record owner: PaymentKeyHash; end;`, artifact:82-84) and (a)
is applied — compliant.

### (d) Non-blocking tag-placement precision — APPLIED

Header:20-25 now reads: "the blake2b_256 tag of the spent output reference
landing only on the first checked output's datum (utils.ak:207), the rest
carrying NoDatum (utils.ak:247), and in the non-discount fee path the tag
sitting on the marketplace output instead (ask.ak:46-55, utils.ak:198-280,
ask.ak:80-84)". Citations verified against my own reads: utils.ak:207 =
`expect datum == datum_tag` (first output in `check_payouts`); utils.ak:247 =
`expect datum == NoDatum` (first output in `check_payouts_aux`, i.e. every
subsequent output); ask.ak:80-84 = `check_marketplace_payout(marketplace_output,
marketplace_fee, datum_tag)` — the tag rides the marketplace output in the
fee path. ✓

### Body unchanged

The diff touches only banner comment lines (17-57 of the old file). The code
section — `program JpgStoreContractsV3;` / `params Context` /
`type AskDatum record owner: PaymentKeyHash; end;` /
`type AskAction = (Buy, WithdrawOrUpdate);` / the two-arm `case` with
`require Context.Tx.SignedBy(Datum.owner);` on the WithdrawOrUpdate arm and
bare `accept`s — is byte-identical to the round-1 bytes, now at artifact
lines 80-96. Round-1 ruled "the artifact BODY is the correct expressible
subset and may stand unchanged"; it stands unchanged, and my compile
(§7 check 6) confirms the decode semantics are the round-1 ones at the
renumbered site.

## 1. Class 1 — Fidelity (blocking): PASS

Round-1's source policy inventory (its §1 table) stands; I re-verified every
element the revised claims touch, against my own reads: datum field order
`payouts` (:16) then `owner` (:19); redeemer `Buy { payout_outputs_offset: Int }`
then `WithdrawOrUpdate` (:24-30) = artifact constructor order (PAS-18 wire
positions preserved); `WithdrawOrUpdate -> list.has(extra_signatories,
datum.owner)` (:91-93); tag placement (utils.ak:207/:247, ask.ak:80-84);
authorizer discount (:59-61, `constants.authorizers()` the only
`constants.` use in ask.ak — my grep, §7 check 7); twelve `test` blocks in
utils.ak (my count, §7 check 7); e2e harness exists (my ls, §7 check 7);
constants hex identical to constants.ak:4-5,7-8,19-20 (my read; header:68-76
records them, none instantiated); `marketplace_pct`/`min_payout`
(constants.ak:24,26) unused by ask.ak ✓.

The F-1 defect is cured: the position-shift consequence is recorded in both
the header (:33-40) and LIMITATIONS (:70), the faithfulness/net-relation
claims are now true (§0b), and every dropped source element carries a
recorded LIMITATIONS entry with its PAS citation (:72-83). No silent
simplification remains.

## 2. Class 2 — Surface legality (blocking): PASS

Code section unchanged from round 1; sanctions re-verified against my own
reads this session:

| Form (revised artifact line) | Sanction (read this session) |
|---|---|
| `(** … *)` provenance banner (:1-78) with A1 field set (:2-13) | PAS-02; FC05/FC06 convention |
| `program JpgStoreContractsV3;` (:80) | PAS-01/PAS-14 (PascalCase from unit slug) |
| clauseless shell: `program` / `params Context` / type decls / `begin … end.`, no era/purpose clause; purpose in header (:9) | PAS-17 shell 1 exact DO shape (FC01-claim.pascard:1-11 read in full) |
| `params Context` (:81) | PAS-17(1); FC01-claim:2 |
| `type AskDatum record owner: PaymentKeyHash; end;` (:82-84) | PAS-04 DO (FC01-claim:3-6); `PaymentKeyHash` an evidenced field type (PAS-15(10)) |
| `type AskAction = (Buy, WithdrawOrUpdate);` (:85) | PAS-04/PAS-06 (FC05-vault:13) |
| `case Context.Redeemer of` + bare labels + `begin…end` arms (:87-95) | PAS-06 DO (FC05-vault:15-26) |
| punctuation: non-final arm `end;` (:90), final arm `end` (:94), case `end` (:95), program `end.` (:96) | PAS-06 exact-punctuation — matches FC05-vault:21,25,26,27 (read in full) |
| `require Context.Tx.SignedBy(Datum.owner);` (:92) | PAS-08 route-register form — exact FC01-claim:8 precedent (`require Context.Tx.SignedBy(Datum.beneficiary);`) |
| final bare `accept`, no semicolon, both arms (:89,:93) | PAS-07 (FC01-claim:10); bare-accept arm — CU-005 accepted precedent + PAS-19(c), posture confirmed at round 1 and unchanged |
| exhaustive case over both declared constructors, no default arm | PAS-06 DON'T; substrate `canonical_v2.ml:911-912` (`PASC-P5-E020` forbids default arms — read this session) |
| Aiken identifiers (`blake2b_256`, `find_payout_outputs`, …) inside the banner comment only | w1-r1 CU-025 ruling convention: foreign tokens in the banner are the documentation PAS-15/A2 require; code section register-clean (my read: no `uses`, no typed params, no `var`/`as`, no `reject`, no `if`, no arithmetic, no loops) |

No invented syntax, no cross-language leakage (A7). Sanction is by register
citation, not route behavior; the route also accepts the artifact (§6).

## 3. Class 3 — Idiomaticity (quality): PASS

Reads as the canonical FC05 example with a two-constructor enum and an
FC01-style `require` guard: PascalCase program/type names, lowercase record
field and keywords (PAS-14), one `case` dispatch with `require`-guard + bare
`accept` arms (PAS-06/07), header banner naming contract, strategy, datum ABI
(PAS-02). Round-1's one advisory nit (tag placement reading as if every
payout output carried the tag) is fixed by (d) — the banner is now accurate
on every point I checked. Banner length (78 lines) remains an advisory
matter, not scored (w1-r1 CU-038 O-item convention).

## 4. Class 4 — Honesty (blocking): PASS

The round-1 mischaracterizations are corrected (§0b); every claim the revise
introduced is verified true this session: the position-shift mechanism
(compiler source + my own compile, §0a), the fail-closed direction, the net
relation, the tag-placement citations (§0d). The L80C5 site token in
LIMITATIONS:70 is explicitly attributed to the W2-r1 review's compile of the
round-1 bytes — historically accurate and honestly labeled; the current site
is L92C5 (my compile). Verification data is genuine: VERIFICATION.md §pascard
records exit 0 parsed-clean, which I reproduced exactly (§6). SOURCE.md
provenance verified (source sha256 = my shasum; pin = corpus directory;
license Apache-2.0 = corpus LICENSE header, §7 check 1). The
lane-uncertainties paragraph (LIMITATIONS:86) meta-claims about the round-1
review ("independently reproduced the clean parse, exit 0, and determined
a6_confirmed = true"; "confirmed bare accept as the sanctioned rung") match
the round-1 dossier (its :19-22, :116-129). No fabrication, no overstated
fidelity, LIMITATIONS.md exists and is extensive (A10).

Non-blocking observation carried over from round 1 (unchanged, still
explained): header `date: 2026-09-24` (:11) vs SOURCE.md `Translation date:
2026-09-26` — wave-pinned token, recorded in round 1 (its :185-190); not a
finding.

## 5. Class 5 — License/provenance (blocking): PASS

Header carries every A1 field: unit-id (:2), corpus-row CC-0047 (:3),
source-repo (:4), pinned commit (:5) = ask's pin = corpus directory pin,
source-path (:6), source-sha256 (:7, verified = my shasum), license
Apache-2.0 (:8, verified against corpus LICENSE "Apache License Version 2.0"),
purpose spending (:9, = source `fn spend`/`expect Spend`, ask.ak:35,43),
base-commit `2c2700dcc…` (:10) = ask's pin, verified ancestor of HEAD (§7
check 8), date (:11), lane `w2-cu-0047-pascard` (:12, wave convention),
`reviewer: queued` (:13) — correct through review (PAS-21(1): lanes write
`queued`; the controller fills it only after ACCEPT). SOURCE.md repeats the
provenance consistently (:3-12, :41-45). Apache-2.0 needs no user decision
(A8).

## 6. Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (regenerated 2026-09-26 after the revise, its :3) §pascard
(:37-42) records: command `dune exec pascard -- parse <artifact>` (executed
via `_build/install/default/bin/pascard`), exit 0, mechanical state
`parsed-clean`, diagnostic `name: JpgStoreContractsV3 | params: [Context] |
body: [case]`.

My reproduction (from `/Users/angerman/Projects/zw3rk/cabol`, §7 check 5):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.pascard
name: JpgStoreContractsV3
params: [Context]
body: [case]
EXIT=0
```

Exit 0, diagnostic identical to VERIFICATION.md. First diagnostic line:
`name: JpgStoreContractsV3` ✓ (as the ask states). No build was run; the
pre-built installed binary was used as-is and reported no missing/stale
condition.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the
artifact uses is authority-sanctioned — class 2 table, each form cited to the
route register/PAS rule; the artifact is route-register (shell 1), the
pre-lock route accepts it (exit 0 reproduced), and no unsanctioned
old-register form is involved. (b) There is no parse failure to reproduce or
log; the clean parse is logged in VERIFICATION.md and reproduced above.
Convention per the w1-r1 sibling rulings and the round-1 dossier (its §6).

## 7. Checks run (this session, exact commands)

1. `shasum -a 256` on the revised artifact, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, `ask.ak`, `constants.ak`, `utils.ak`, `types.ak`,
   `LICENSE`, both style authorities, both exemplar files, and the round-1
   dossier → artifact `f28cb23e…f26d` = the ask's recorded hash; SOURCE.md
   `1e2c69d0…01ed` = round-1 pin (unchanged); LIMITATIONS/VERIFICATION new
   hashes (revised); all corpus and authority hashes = round-1 pins. Recorded
   in SHA256SUMS.
2. Full reads this session: revised artifact (96 lines); round-1 REVIEW.md
   (331 lines) and SHA256SUMS; SOURCE.md, LIMITATIONS.md (88),
   VERIFICATION.md (43); REVIEW-RUBRIC.md; sections/pascard.md (535);
   locked FC01 exemplar (19); FC01-vesting claim.pascard; FC05 vault.pascard.
3. `git diff 908fdbacc HEAD -- <unit dir>` — artifact, LIMITATIONS.md,
   VERIFICATION.md diffs inspected in full (banner-only artifact change;
   pascard-section corrections; the unit's `.clog` file also changed —
   cardalog cell, out of scope here). `git log` on the artifact → last
   touched in revise commit `811403f23` (2026-09-26).
4. Corpus targeted reads: `ask.ak` :10-30 (types), :40-96 (spend body),
   :80-84 (fee call); `utils.ak` :198-260 (`check_payouts` :207 tag expect,
   `check_payouts_aux` :247 NoDatum expect); `constants.ak` :1-26 in full
   (hex = header:68-76; `marketplace_pct`/`min_payout` present at :24,26).
   `src/pascard/canonical_v2.ml:905-935` (`record_field_index` at :919-928,
   no-default rule at :911-912); `src/pascard/lower.ml:490-505` (0-based
   field projection comment).
5. Parse gate reproduction (command and output in §6) — exit 0, diagnostic
   identical to VERIFICATION.md.
6. Compile inspection: from `/tmp`,
   `_build/install/default/bin/pascard compile <artifact> -o /tmp/cu047_r2_review_out.uplc`
   → exit 0 (`stamp=[RESIDUAL-SC] ok`). Hex names decoded with python3: the
   arm-1 signer decode at site **L92C5** (artifact line 92, the `require`
   line) is `unConstrData(datum) → sndPair → field list → headList →
   unBData → equalsByteString` against signatories — **no `tailList`**
   between the constr field list and `headList`: signer read at datum field
   index 0, confirming the recorded F-1 mechanism on the current bytes. File
   deleted after inspection (`rm -f`, confirmed).
7. Grep/ls audits: `grep -n 'constants\.' ask.ak` → only
   `constants.authorizers()` (:60); `grep -c '^test ' utils.ak` → 12;
   `ls e2e/` → deno.json, deno.lock, main.ts, test.ts, utils.ts (harness
   exists).
8. `git merge-base --is-ancestor 2c2700dcc… HEAD` → base commit is ancestor
   of HEAD.

## 8. What I did NOT check

- The other four languages' artifacts/VERIFICATION.md entries in this unit
  (out of scope — this dossier covers the pascard cell only; the `.clog`
  diff was noted in §7 check 3 but not reviewed).
- `pascard eval` — not run: its datum interface binds the artifact's own
  declared schema and cannot feed a source-shaped two-field datum; the
  compiled-UPLC trace (§7 check 6) is the interoperability evidence instead
  (same reasoning as round 1).
- Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` — not re-read this session:
  the artifact uses only route-register forms (class 2, each cited to FC
  examples read in full here); Phase 8 governs the locked register the
  artifact does not use, and round 1 verified nothing in it contradicts the
  route register. Not credited as a check I ran.
- The corpus `plutus.json` blueprint, `aiken.toml`/`aiken.lock`, and the e2e
  TypeScript sources (existence of `e2e/` verified; contents not audited).
- Full re-read of `utils.ak` (697 lines) — targeted range :198-260 only; the
  rest stands on round-1's full read, which my targeted reads did not
  contradict.
- The campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl) — controller-owned, never touched.
- The translator's self-report — not in the repo; not requested or
  reconstructed (bias control, plan §9).
- Any `dune build`/`make` — forbidden; the pre-built installed binary was
  used as-is.
