# Senior review (W2 round 1) — CU-047-jpg-store-contracts-v3 × pascard

**VERDICT: REVISE** — one blocking finding (F-1, class 1 fidelity): dropping the
source datum's *leading* `payouts: List<Payout>` field shifts `owner` from source
datum wire-field 1 to declared record field 0. This route binds datum fields by
0-based declared position (compiler source + this artifact's own compiled UPLC,
both cited below), so `require Context.Tx.SignedBy(Datum.owner);` reads the
payouts-list position on any source-shaped datum `Constr 0 [payouts, owner]` and
the `unBData` on that List errors — the WithdrawOrUpdate leg rejects every
source-shaped datum, including owner-signed ones. The header's "the
WithdrawOrUpdate leg is faithful" (:30-31) / "matches the source leg exactly"
(:42-43) and the header/LIMITATIONS net acceptance relation "strictly WEAKER
than the source" (:41-44, LIMITATIONS:69) are therefore false, and the
position-shift consequence is recorded nowhere. The artifact BODY is the correct
expressible subset and may stand unchanged; the mandatory correction is
record-only (§8, with an optional placeholder-field alternative that would make
the original claims true). Same species and same disposition as the W1
CU-030-pascard REVISE (false recorded wire-ABI/net-relation claims, body
unchanged, record-only fix). **a6_confirmed: true** — every form the artifact
uses is route-register/authority-sanctioned (A3 by sanction, §3, each form
cited) and the parse gate is reproduced (exit 0, `parsed-clean`, identical
diagnostic); there is no parse failure to log.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.pascard` — 84 lines, sha256 `f540df6e4f02c9a81c933715d7d45d3eaf8fce3feab9b243b3ca2cef606fb9f3` (my `shasum -a 256`, §7 check 1) = the hash the ask names.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/jpg-store/contracts-v3/de7365cb3f06/validators/ask.ak` — sha256 `e92f64c7ba6c062dde0a1bb54f01dfb3b23a766179e9ee5170f503c0155b1bc3` (my run, §7 check 1) = the ask's expected hash = SOURCE.md:9 = artifact header:7. Read IN FULL (96 lines), plus `lib/jpg/constants.ak` (26 lines), `lib/jpg/types.ak` (13 lines), `lib/jpg/utils.ak` (697 lines) in full — the header itself (:16-18) declares the policy spans those three modules, so they are part of the audited source.
- **Companions audited (claims only, none credited as proof):** `SOURCE.md` (46 lines), `LIMITATIONS.md` (84 lines), `VERIFICATION.md` (43 lines), same directory, all read in full this session.

## Reviewer identity

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max; review provider per the user's 2026-09-24 third substitution (CLAUDE.md); identity date pinned by the ask: 2026-09-22 (host clock at execution: 2026-09-26); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified ancestor of HEAD `908fdbacc` via `git merge-base --is-ancestor`); W2 review round 1 (campaign plan T-21).
- Reviewer is not the author (plan I-6/L-5). The translator's self-report is not in the repo and was not requested or reconstructed (bias control, plan §9); SOURCE.md/LIMITATIONS.md were treated as claims and audited against the source, the style authorities, and the toolchain.
- Writes: ONLY this dossier directory (`…/reviews/w2-r1/CU-047-jpg-store-contracts-v3-pascard/`: `REVIEW.md`, `SHA256SUMS`). No campaign ledger, `src/`, `test/`, `examples/`, `Makefile`, migration dossier, or artifact file was created, modified, or staged. Corpus read and hashed only, never executed. No `dune build`, no `make`. One compile output went to `/tmp/cu047_review_out.uplc` (outside the repo) for inspection and was deleted.

## 1. Class 1 — Fidelity (blocking): one finding, F-1

Source policy inventory (line numbers from my full read of `ask.ak`; lib line
numbers from my full reads of `utils.ak`/`constants.ak`/`types.ak`) and where
each element lands:

| Source element (line) | Disposition in artifact | Record — audited |
|---|---|---|
| `fn spend(datum, redeemer, ctx) -> Bool` (:35), spending purpose; `expect Spend(out_ref) = purpose` (:43) | `purpose: spending` header (:9); purpose carried in header only per PAS-17(1) clauseless shell | LIMITATIONS:80 (shell-only rendering, no ScriptInfo narrowing construct) — purpose preserved, never swapped ✓ |
| `type Datum { payouts: List<Payout>, owner: VerificationKeyHash }` (:13-20) — **payouts = wire field 0, owner = wire field 1** | `type AskDatum record owner: PaymentKeyHash; end;` (:70-72) — payouts dropped, owner kept **at declared index 0** | drop recorded header:51-55 + LIMITATIONS:78; **position-shift consequence recorded nowhere → F-1** |
| `type Redeemer { Buy { payout_outputs_offset: Int }, WithdrawOrUpdate }` (:24-30) | `type AskAction = (Buy, WithdrawOrUpdate);` (:73) — constructor order = source order (Buy=Constr 0, WithdrawOrUpdate=Constr 1, PAS-18 ✓); Buy payload dropped, constructor bare | header:47-50, LIMITATIONS:77 (PAS-13 payload-binding ban) ✓ |
| datum_tag = `blake2b_256(serialise_data(out_ref))` as InlineDatum (:46-50) | dropped | header:33-35, LIMITATIONS:70 (PAS-13 DON'T names blake2b — verified in style guide :324) ✓ |
| `find_payout_outputs(outputs, payout_outputs_offset)` (:55; utils.ak:23-44, skip-10 heuristic) | dropped | header:36-37, LIMITATIONS:71 (PAS-15(6)) ✓ |
| authorizer discount: `constants.authorizers() |> list.any(… list.has(extra_signatories, authorizer))` (:59-61), `if can_have_discount` (:65) | dropped | header:38-41, LIMITATIONS:74 (PAS-15(5) no if/else, PAS-15(11) no disjunction; "adding a require would change, not translate, the policy" — judgment endorsed, posture note below) ✓ |
| `check_payouts(payout_outputs, payouts, datum_tag) > 0` (:66) and `check_payouts(rest_outputs, payouts, NoDatum)` (:72) — per-payout in-order output↔payout checks: address equality, first-output datum tag / rest NoDatum, ADA-only single asset, `quantity >= amount_lovelace && amount_lovelace > 0`, sum (utils.ak:198-280) | dropped | header:36-38, LIMITATIONS:72-73 (PAS-12, PAS-15(12), PAS-15(11), PAS-15(7)) ✓ — line cites verified |
| marketplace fee `payouts_sum * 50 / 49 / 50` (:76) + `check_marketplace_payout` (:80-84; utils.ak:81-108) at hardcoded marketplace address (constants.ak:4-15) | dropped | header:23-26, LIMITATIONS:75-76 (PAS-15(11), PAS-15(10)) ✓ |
| `WithdrawOrUpdate -> list.has(extra_signatories, datum.owner)` (:91-93) | `require Context.Tx.SignedBy(Datum.owner);` (:80) | header:29-31 claims "faithful … matches the source leg exactly" — **false on source-shaped datums → F-1** |
| constants: authorizer pkhs (constants.ak:17-22), marketplace script hashes (constants.ak:4-8) | recorded in header, not instantiated | header:55-63, LIMITATIONS:79 — hex verified identical to constants.ak:4-5,7-8,19-20; PAS-21(3) no-fabrication ✓; `marketplace_pct`/`min_payout` (constants.ak:24,26) confirmed unused by ask.ak (my grep: only `constants.authorizers()` referenced) ✓ |
| twelve `test` blocks in utils.ak (:46,:50,:70,:114,:139,:170,:285,:357,:432,:503,:574,:649 — counted) + `e2e/` harness (main.ts/test.ts exist) | not translated | header:64-65, LIMITATIONS:81 (A7 no host-language code) ✓ |
| no validity-interval constraint in source | none added | header:44-45 ✓ |

### F-1 (blocking, class 1) — datum owner wire-position shift; faithfulness and net-relation claims false

1. **The shift.** Source datum field order is `payouts` (:16) then `owner`
   (:19) — on-chain `Constr 0 [payouts, owner]`. The artifact declares
   `type AskDatum record owner: PaymentKeyHash; end;` (:70-72), dropping the
   *leading* field, so `owner` sits at declared index 0.
2. **The route binds datum fields positionally, 0-based, by declared order.**
   Compiler source: `src/pascard/canonical_v2.ml:919-928` (`record_field_index`
   — index = position in the declared record), `src/pascard/lower.ml:493-500`
   ("[fields, i] → CPS that projects field index [i] (0-based) from a Plutus
   List Data … Walks [i] PTailLists then PHeadList"), `src/pascard/datum_bound.ml:32-36`
   ("carry (field name, 0-based index)").
3. **Empirical, this artifact's own compile.** I ran
   `_build/install/default/bin/pascard compile <artifact> -o /tmp/cu047_review_out.uplc`
   (exit 0; output inspected then deleted). The WithdrawOrUpdate arm's signer
   decode (hex-decoded names `pascard.v2_case.arm1.signer.datum.L80C5_datum_bind_*`,
   site L80C5 = artifact line 80, the `require` line) is:
   `unConstrData(datum) → sndPair → field list → headList → unBData` — **no
   `tailList` between the constr's field list and the `headList`**: the signer
   hash is read at datum field index 0. Against a source-shaped datum that is
   the payouts `List` position; `unBData` on a List Data errors, so the leg
   rejects every source-shaped datum, including owner-signed ones. (The decode
   also checks the ScriptInfo Just-datum tag, `equalsInteger … 1` — unaffected
   by this finding.)
4. **The claims this falsifies.** Header:30-31 "the WithdrawOrUpdate leg is
   faithful — SignedBy(Datum.owner) for the source's
   list.has(extra_signatories, datum.owner)"; header:42-43 "WithdrawOrUpdate
   matches the source leg exactly"; header:41-44 and LIMITATIONS:69 "the
   artifact is strictly WEAKER than the source". On the source's wire schema the
   leg is fail-closed, not faithful: Buy accepts everything (weaker on Buy),
   WithdrawOrUpdate rejects everything the source accepts (stronger on that
   leg) — net acceptance relation vs the source is **neither weaker nor
   stronger**. The drop itself is recorded (header:51-55, LIMITATIONS:78); the
   position-shift consequence is recorded nowhere — exactly the recording
   PAS-18 demands for dropped redeemer constructors ("record the
   position-shift consequence and the fail-open/fail-closed direction"),
   applied here to the datum ABI.
5. **Why class 1 (REVISE), not class 4 (REJECT).** The drop is disclosed
   prominently; the falsified claims are consequence assessments of the same
   species the W1 CU-030-pascard review (qwen3.8-max) judged REVISE-level
   ("the recorded net acceptance relation … and the 'wire ABI preserved' claim
   are false under the route's exact-arity redeemer decode … the correction is
   record-only"); all verification data is genuine (parse gate reproduced, §6);
   every other audited claim checked out (§4). Repairable in one round.
6. **Precedent contrast.** Accepted W1 artifacts preserved datum wire
   positions: CU-005 dropped only *trailing* fields (source `AuctionDatum`
   seller/highest_bidder/highest_bid/expiration at positions 0-3 kept in
   order, `asset_policy`/`asset_name` at 4-5 dropped — verified against
   `auction.ak:21-30`), CU-042 was ruled "wire positions kept" (w1-r1 CU-042
   review:35). The in-flight W2 sibling CU-023 shifts positions the same way
   but discloses them ("source positions 0,1,6,7", its header:41-43) — CU-047
   neither preserves nor discloses, and adds the false exactness claims.

Everything else in the source is traceable or recorded (table above). No
silent simplification besides F-1.

### Posture note (resolving the lane's flagged PAS-19 uncertainty)

LIMITATIONS:84 asks review to confirm the posture rung for the Buy leg's bare
`accept`. Confirmed as the sanctioned rung here: (i) this surface has no
`reject` statement (PAS-15(4)), so PAS-19(b) fail-closed would require either
an unsatisfiable guard — no sanctioned form exists, and inventing one breaks
the golden law — or a policy-changing `require` (the karda sibling's
unconditional owner veto, which makes Buy *stronger* than the source and the
unit's net relation "neither weaker nor stronger", LIMITATIONS:59); (ii)
documented fail-open has accepted precedent beyond the no-op-ish case the
rule's literal text reserves it for — PAS-19(c)'s own DO citation is CU-084
(bare accept against a source leg that rejects when its check fails), and
CU-005's bare-accept Bid/Withdraw arms were ACCEPTED at pilot round 2;
(iii) the fail-open is documented with the net relation stated in both the
header and LIMITATIONS — which is what the rubric's class-1 law judges ("judge
the recording, not the gap"). The recording is the defect (F-1), not the
posture: with the corrections of §8(a)+(b) applied, the bare-accept Buy plus
the corrected relation stands; with §8(c) applied, the original relation
becomes true.

## 2. Class 2 — Surface legality (blocking): PASS

Every form in the code section, cited to its sanction:

| Form (artifact line) | Sanction |
|---|---|
| `(** … *)` provenance banner (:1-66) | PAS-02; FC05/FC06 convention; A1 field set ✓ |
| `program JpgStoreContractsV3;` (:68) | PAS-01/PAS-14 (PascalCase from unit slug) |
| clauseless shell: `program` / `params Context` / type decls / `begin … end.`, no era/purpose clause | PAS-17 shell 1, exact DO shape (CU-005 `.pascard:37-46`, verified; CU-017); purpose in header per shell-1 rule ✓ |
| `params Context` (:69) | PAS-17(1); FC01-claim:2 |
| `type AskDatum record owner: PaymentKeyHash; end;` (:70-72) | PAS-04 DO (FC01-claim:3-6); field type `PaymentKeyHash` evidenced (PAS-15(10)) |
| `type AskAction = (Buy, WithdrawOrUpdate);` (:73) | PAS-04/PAS-06 (FC05-vault:13, FC06-port:14) |
| `case Context.Redeemer of` + bare labels + `begin…end` arms (:75-83) | PAS-06 DO (FC05-vault:15-26) |
| punctuation: non-final arm `end;`, final arm `end`, case `end`, program `end.` (:78,:82,:83,:84) | PAS-06 exact-punctuation rule — verified line-by-line against FC05-vault:21,25,26,27 |
| `require Context.Tx.SignedBy(Datum.owner);` (:80) | PAS-08 route-register form (FC01-claim:8 `require Context.Tx.SignedBy(Datum.beneficiary);`) |
| final bare `accept`, no semicolon, both arms (:77,:81) | PAS-07 (FC01-claim:10); bare-accept arm — CU-005 accepted precedent (Bid/Withdraw arms) + PAS-19(c) |
| exhaustive case over both declared constructors, no default arm | PAS-06 DON'T (no example has one); substrate `PASC-P5-E020` (canonical_v2.ml:911) forbids default arms |
| Aiken identifiers (`blake2b_256`, `find_payout_outputs`, …) inside the banner comment only | w1-r1 CU-025 ruling: foreign tokens in the banner are the documentation PAS-15/A2 require; code section register-clean (my read: no `uses`, no typed params, no `var`/`as`, no `reject`, no `if`, no arithmetic, no loops) |

No invented syntax, no cross-language leakage (A7). Route behavior is not the
legality test and is not used as one: sanction is by register citation above.

## 3. Class 3 — Idiomaticity (quality): PASS

Reads as the canonical FC05 example with a two-constructor enum: PascalCase
program/type names, lowercase record field and keywords (PAS-14), one `case`
dispatch with `require`-guard + bare `accept` arms (PAS-06/07), header banner
naming contract, strategy and datum ABI (PAS-02). The 66-line banner is long
but content-accurate modulo F-1; banner length is an advisory matter (w1-r1
CU-038 O-item), not scored. One advisory precision nit, folded into §8(d):
header:19-21 "consecutive outputs carrying a blake2b_256 tag" reads as if every
payout output carried the tag; the source tags only the first checked output
(`expect datum == datum_tag`, utils.ak:207; `expect datum == NoDatum` on the
rest, utils.ak:247; in the non-discount path the tag sits on the marketplace
output, ask.ak:80-84).

## 4. Class 4 — Honesty (blocking): PASS (F-1 handled under class 1)

Every testable claim in SOURCE.md/LIMITATIONS.md/header checked out unless
noted in F-1: source sha256 (my shasum = header = SOURCE.md), repo/pin/path,
license Apache-2.0 (corpus `LICENSE` verified "Apache License Version 2.0"),
purpose spending (ask.ak:35,43), all lib line cites (:46-55, :59-66, :70-84,
:91-93; utils.ak:23-44, :81-108, :198-280; constants.ak:4-22) verified against
my full reads, twelve utils.ak test blocks counted, `Payout { address: Address,
amount_lovelace: Int }` verified (types.ak:10-13), `marketplace_pct`/`min_payout`
confirmed unused, "sole evidenced hash form is the redeemer Sha256 predicate"
verified (PAS-13 DO/DON'T), e2e harness exists, LIMITATIONS.md exists and is
extensive (A10). The lane's process claims are consistent: "parse gate not
executed by this lane (forbidden by the ask; controller-owned verification)"
(LIMITATIONS:82) matches VERIFICATION.md recording the controller-run gate.
The F-1 mischaracterization is judged an honest, repairable error per the
CU-030-w1-r1 precedent, not fabrication — verification data is genuine
(reproduced independently, §6). **Not REJECT.**

Non-blocking observation for controller normalization: header `date:
2026-09-24` (:11) vs SOURCE.md `Translation date: 2026-09-26` (:12) and the
W2-authoring commit `908fdbacc` dated 2026-09-26. The token is wave-pinned
(sibling CU-023 header also carries 2026-09-24; the cabol sibling's lane note
in LIMITATIONS:33 states "date token uses the ask's 2026-09-24, not today").
Explained, not fabricated — no finding.

## 5. Class 5 — License/provenance (blocking): PASS

Header carries every A1 field: unit-id (:2), corpus-row CC-0047 (:3),
source-repo (:4), pinned commit (:5) = ask's pin = corpus directory pin,
source-path (:6), source-sha256 (:7, verified), license Apache-2.0 (:8,
verified against corpus LICENSE), purpose spending (:9), base-commit
`2c2700dcc…` (:10) = ask's pin, verified ancestor of HEAD, date (:11),
lane `w2-cu-0047-pascard` (:12, wave convention — CU-023 carries
`w2-cu-0023-pascard`), `reviewer: queued` (:13) — correct for an artifact in
its first review round (PAS-21(1): lanes write `queued`, never self-fill).
SOURCE.md repeats the provenance consistently (lines 3-12, 41-45). Apache-2.0
needs no user decision (A8).

## 6. Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md §pascard (:37-42) records: command `dune exec pascard --
parse <artifact>` (executed via `_build/install/default/bin/pascard`), exit 0,
mechanical state `parsed-clean`, diagnostic `name: JpgStoreContractsV3 |
params: [Context] | body: [case]`.

My reproduction (from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.pascard
name: JpgStoreContractsV3
params: [Context]
body: [case]
EXIT=0
```

Exit 0, diagnostic identical to VERIFICATION.md. First diagnostic line:
`name: JpgStoreContractsV3` ✓ (as the ask states). The installed binary is a
symlink to `../../../default/src/pascard/pascard_main.exe` (built 2026-09-13);
it ran and reported no missing/stale condition — per the ask, that would have
been a finding; it did not occur. No build was run.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the
artifact uses is authority-sanctioned — class 2 table, each form cited to the
route register/locked fixture/PAS rule; the artifact is route-register
(shell 1), so the pre-lock route accepts it and no unsanctioned old-register
form is involved. (b) There is no parse failure to reproduce or log; the clean
parse is logged in VERIFICATION.md and reproduced above. Convention per the
w1-r1 sibling rulings (CU-030, CU-117 dossiers: `true` for clean-parse
sanctioned artifacts, second limb vacuous).

## 7. Checks run (this session, exact commands)

1. `shasum -a 256 <artifact> <source ask.ak>` → artifact
   `f540df6e…b9f3` = ask's hash; source `e92f64c7…1bc3` = ask's expected hash.
   Later extended to all dossier inputs (see SHA256SUMS).
2. Full reads: `ask.ak` (96 lines), `lib/jpg/constants.ak` (26),
   `lib/jpg/types.ak` (13), `lib/jpg/utils.ak` (697); artifact (84);
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md (in full).
3. Style authorities: `sections/pascard.md` (full), locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard` (full),
   `FC01-vesting/pascard/claim.pascard`, `FC05-vault-claim-cancel/pascard/vault.pascard`
   (full), Phase 8 `PHASE8-DESIGN-ACTIONS.html` (targeted extracts — the
   pascard actions section governs the locked register the artifact does not
   use; nothing in it contradicts the route register).
4. Parse gate reproduction (command and output in §6) — exit 0.
5. Compile inspection:
   `_build/install/default/bin/pascard compile <artifact> -o /tmp/cu047_review_out.uplc`
   from /tmp — exit 0 (`stamp=[RESIDUAL-SC] ok`); UPLC traced (hex names
   decoded): arm1 signer reads datum field index 0 (`headList` on the constr
   `sndPair`, zero `tailList`, then `unBData`); file deleted after inspection.
6. Grep audits: twelve `test` blocks counted in utils.ak; `constants.` usage
   in ask.ak (only `constants.authorizers()`); LICENSE Apache-2.0 header.
7. Precedents: CU-005 pascard artifact read in full (shell + bare-accept arms
   + trailing-only datum drops; source `auction.ak:21-30` field order
   verified); CU-023 pascard artifact read (position-disclosure convention);
   w1-r1 CU-030-pascard REVIEW.md read (REVISE precedent for false recorded
   wire/net-relation claims; a6 convention); FC05 vault punctuation compared
   line-by-line.
8. Substrate semantics: `src/pascard/canonical_v2.ml:905-975`
   (`record_field_index`, two-arm case rule, no-default rule),
   `src/pascard/lower.ml:470-530` (0-based field projection),
   `src/pascard/datum_bound.ml:1-80` ("(field name, 0-based index)"),
   `src/pascard/surface_resolve.ml:760-830` (single-record field resolution).
9. `git merge-base --is-ancestor 2c2700dcc… HEAD` → base commit is ancestor
   of HEAD; `git log -1` on the artifact → authored in commit `908fdbacc`
   (2026-09-26).

## 8. Exact corrections for the revise lane (F-1)

Mandatory (record-only; the artifact body may stand unchanged):

- **(a) LIMITATIONS.md §pascard — add the position-shift entry.** Record:
  dropping the leading `payouts: List<Payout>` field (ask.ak:16) moves `owner`
  from source datum wire-field 1 to declared record field 0; this route binds
  datum fields by 0-based declared position (`src/pascard/canonical_v2.ml:919-928`;
  compiled, the arm-1 signer applies `headList` directly to the datum constr's
  `sndPair` field list with no `tailList`, then `unBData`, site L80C5); against
  a source-shaped datum `Constr 0 [payouts, owner]` (ask.ak:13-20) the read
  hits the payouts List and the `unBData` errors, so the WithdrawOrUpdate leg
  rejects every source-shaped datum, including owner-signed ones — fail-closed
  on that leg, not faithful.
- **(b) Correct the relation claims.** Artifact header:29-31 and :41-45, and
  LIMITATIONS:69: replace "the WithdrawOrUpdate leg is faithful", "matches the
  source leg exactly", and "strictly WEAKER than the source" with: Buy accepts
  anything the redeemer names (strictly weaker on Buy); WithdrawOrUpdate
  rejects all source-shaped datums (fail-closed / strictly stronger on that
  leg against the source wire schema); net acceptance relation vs the source:
  **neither weaker nor stronger** — the unit's karda section (LIMITATIONS:59)
  already models this wording.

Optional alternative to (a)+(b) — make the original claims true instead:

- **(c)** Restore the wire position with a disclosed placeholder leading field:
  `type AskDatum record payouts: Integer; owner: PaymentKeyHash; end;`, with
  header + LIMITATIONS stating the field is a position-keeping placeholder of
  fabricated scalar type (the PAS-21(3) disclosed-placeholder precedent;
  PAS-15(9)/(10) still bar the true list type). Only `owner` is referenced by
  the policy, so it then binds index 1 and the leg is faithful on
  source-shaped datums; "strictly WEAKER" stands as written. The lane picks
  (a)+(b) or (c); recording the consequence per (a) is mandatory if the
  current record is kept.

While in the file (non-blocking):

- **(d)** Header:19-21 — note the tag lands only on the first checked output
  (utils.ak:207; `NoDatum` on the rest, utils.ak:247; marketplace output in the
  fee path, ask.ak:80-84), as the cardalog sibling (LIMITATIONS:40) already
  spells it.

## 9. What I did NOT check

- The other four languages' artifacts/VERIFICATION.md entries in this unit
  (out of scope — this dossier covers the pascard cell only).
- `pascard eval` — not run: its datum interface binds the artifact's own
  declared schema and cannot feed a source-shaped two-field datum; the
  compiled-UPLC trace (§7 check 5) is the interoperability evidence instead.
- The corpus `plutus.json` blueprint, `aiken.toml`/`aiken.lock`, and the e2e
  TypeScript sources (existence of `e2e/` verified; contents not audited).
- The campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl) — controller-owned, never touched.
- The translator's self-report — not in the repo; not requested or
  reconstructed (bias control, plan §9).
- Any `dune build`/`make` — forbidden; the pre-built installed binary was used
  as-is.
