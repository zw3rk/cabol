# Senior review (pilot round 1, T-14) — CU-041-cardano-foundation-template-vesting-aike × adabasic

**VERDICT: ACCEPT** — to be recorded as **`accepted-pending-route`** (rubric §5; HARNESS
"Surface-baseline caveat"): **a6_confirmed: true**; zero blocking findings in all six rubric
classes. Five advisory findings (N-1…N-5) are controller integration items, not artifact
defects; none requires a revise round. The sole parse rejection is the fixture-sanctioned
locked `TARGET PlutusV3` form, reproduced by me byte-identically to `VERIFICATION.md`.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.abas` — 45 lines (`wc -l`), sha256 `27af14d39ccf0e972eeca20011c936a6dbb22476ede134a460bef9cb210f5e35` (my `shasum -a 256` run; equals the hash named in the review ask).
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` (same directory), all read in full; every testable claim re-verified independently (§8).
- **Source of record:** corpus row CC-0041, `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `vesting/onchain/aiken/validators/vesting.ak`, sha256 `88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef` — **verified by my own `shasum -a 256` run**; file read in full (139 lines). Corpus read and hashed only, never executed.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git show -s` → "Fri Sep 18 20:58:26 2026 +0900 review(stage0): accept finite R4 exit correction"). Pilot review round 1 (plan T-14).
- The translator's L-4 self-report is not in the repo and was not requested or reconstructed (bias control, plan §9). `SOURCE.md`/`LIMITATIONS.md` were treated as controller-assembled claims and audited against reality; none was credited as proof.
- Reviewer is not the author (plan I-6/L-5). Writes confined to this dossier directory (`REVIEW.md`, `SHA256SUMS`). No campaign ledger, `src/`, `test/`, `examples/`, `Makefile`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, migration dossier, or corpus file was created, modified, or staged; ledgers (`review-log.jsonl`, `units.jsonl`, `catalogue-map.jsonl`) were **read-only grepped** where cited. No `dune build`, no `make`. Ephemeral external-source captures went to `/tmp/cu041-abas-review/` (outside the repo).

## 0. Authorities used (all read this session; hashes in SHA256SUMS)

| Authority | Path | Note |
|---|---|---|
| Rubric | `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` | six classes, verdict rules, §5 A6 caveat |
| Style guide (adabasic) | `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` | ABA-01…ABA-20; fixture reproduced verbatim |
| Locked fixture | `test/family/locked_fc01/family_vesting_claim.abas` | sha256 `964b9604…f649d9` — **matches the style guide's stated hash** (my run) |
| Phase 8 authority | `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | LD-A2/LD-A3/LD-A4/FAM-1/FAM-2 extracted and read |
| FC00–FC07 examples | `examples/family/contracts/FC0*/adabasic/*.abas` | FC00, FC01 `claim.abas`, FC03 `port.abas`, FC05 `claim.abas` read; pre-lock surface (naming/layout/idiom only) |

## 1. Class 1 — Fidelity: PASS (one advisory note, N-1)

Source policy (vesting.ak, read in full): `spend` with `expect Some(datum)` (:29), policy
`or { key_signed(tx.extra_signatories, datum.owner), and { key_signed(tx.extra_signatories,
datum.beneficiary), valid_after(tx.validity_range, datum.lock_until) } }` (:32-38), redeemer
and input ignored (:25-26), `else(_) { fail }` for non-spend purposes (:41-43), datum
`{lock_until: Int (POSIX ms), owner: ByteArray, beneficiary: ByteArray}` (:13-20), five
mocktail tests + helpers (:46-139).

Trace, item by item (artifact line refs):

| Source | Artifact | Verdict |
|---|---|---|
| `validator vesting { spend(...) }` — purpose spending | `' purpose: spending` (:8); `VALIDATOR Vesting` + `SPENDING CONTEXT Ctx` (:17-18) | ✓ purpose never swapped (A9) |
| `expect Some(datum_opt)` (:29) | `DIM ClaimDatum AS VestingDatum = Ctx.Datum` (:19); LD-A3: "Nothing, a malformed datum, an unresolved type … rejects at the DIM statement. No partly decoded datum reaches the following policy statements" | ✓ (artifact comment :21-26 states exactly this) |
| `key_signed(tx.extra_signatories, datum.owner)` (:33) | `IF ClaimDatum.Owner IN Ctx.Signers THEN ACCEPT` (:35-36) | ✓ owner clawback path |
| `and { key_signed(...beneficiary), valid_after(...lock_until) }` (:34-37) | `ELSE REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers` (:40) + `REQUIRE Ctx.ValidityStart >= ClaimDatum.LockUntil` (:41) + `ACCEPT` (:42) | ✓ beneficiary leg; boundary operator see N-1 |
| boolean `or` of the two legs (:32) | IF/ELSE spelling: owner → accept outright; else both REQUIREs | ✓ `or(A, and(B,C)) ≡ IF A THEN accept ELSE (B∧C)` — identical accept/reject set (LIMITATIONS.md:9 claim verified by truth-table check) |
| `_redeemer: Data` ignored (:25) | no `SELECT CASE`; comment :23-25 explains | ✓ no fabricated redeemer ABI |
| `else(_) { fail }` (:41-43) | covered by the `SPENDING CONTEXT` purpose constraint; LD-A3: "A wrong purpose rejects at SPENDING CONTEXT" | ✓ recorded (LIMITATIONS.md:11; ABA-20 non-spending-purposes gap) |
| datum fields (:13-20) | `USES VestingDatumV1` (:15) + PascalCase fields `LockUntil/Owner/Beneficiary`; types PosixTime/PaymentKeyHash | ✓ recorded (LIMITATIONS.md:12; ABA-20 in-file-TYPE gap; ABA-16 — no identity literals anywhere, identities all from the decoded datum) |
| five mocktail tests (:46-139) | not translated | ✓ recorded (LIMITATIONS.md:13); line span and count "46-139, 5 tests" verified against the source (tests at :71, :85, :99, :113, :127; helpers :46-69) — off-chain host scaffolding, A7 |

**N-1 (advisory, controller integration — boundary operator, now externally resolved).**
Artifact:41 uses `>=`. I verified the pinned dependency's actual semantics myself (the lane
could not — see below): `sidan-lab/vodka` tag `0.1.23`, `lib/cocktail/vodka_validity_range.ak`
(fetched 2026-09-22 via `curl` from `raw.githubusercontent.com`, capture
`/tmp/cu041-abas-review/vodka_validity_range.ak`, sha256 `fa539455…f1519` in SHA256SUMS):

```aiken
when (bound_type, is_inclusive) is {
  (Finite(lower_bound), True) -> lower_bound > required_timestamp
  (Finite(lower_bound), False) -> lower_bound >= required_timestamp
  _ -> False
}
```

Under LD-A3's `Ctx.ValidityStart` normalization (closed bound `t` → `t`; open bound → `t+1ms`;
non-finite → rejects when evaluated), `Ctx.ValidityStart > ClaimDatum.LockUntil` is **exactly**
equivalent to vodka `valid_after` in all three cases; the artifact's `>=` accepts transactions
whose normalized lower bound equals `LockUntil` — a 1 ms relaxation vs the source. Why this is
advisory, not blocking: (a) the deviation is **recorded and honest** (LIMITATIONS.md:10) —
rubric class 1 blocks *unrecorded* alterations; (b) the lane's stated premise is verified true:
vodka is **not vendored** in the corpus snapshot (my `find … -iname '*vodka*'` over the whole
snapshot returned nothing; `aiken.lock` pins `sidan-lab/vodka 0.1.23`, read verbatim) — the
semantics were genuinely unreadable locally; (c) the fixture-instanced locked spelling for a
deadline compare is `>=` (fixture:11; ABA-14 DO) — **no locked exemplar instantiates a strict
`>`**, so the lane chose the only attested spelling and disclosed the doubt; (d) the source's
own off-chain sets the lower bound to `lock_until + 1` (`vesting/offchain/meshjs/vesting.ts:217-219`
in the snapshot: "invalidBefore strictly after lockShortSlot", `invalidBeforeSlot: lockShortSlot + 1`),
and all five source tests pass under either reading (verified analytically: passing tests use
lower bound `1672843961001` = `lock_until+1`; failing tests leave the bound non-finite, where
both vodka `False` and LD-A3 reject-on-evaluation are fail-closed); (e) same-unit precedent:
the CABOL CU-041 artifact was ACCEPTed (smoke r2, a6 confirmed) with the inclusive
`IS AT OR AFTER` locked spelling and the vodka question expressly carried to the wave gate
(smoke-cu041-r2 dossier, carried item F-5 "vodka `key_signed`/`valid_after` semantics
unreadable in snapshot → re-verify at the wave integration gate").
**Controller integration item (resolves carried F-5 with hard evidence):** at the wave gate,
rule whether strict `>` is locked-surface adabasic (LD-A3 "policy uses typed BASIC
expressions" plausibly covers it; sibling CU-005 `.abas:43` already spells the same vodka
helper as `REQUIRE Ctx.ValidityStart > AuctionState.Expiration` — line confirmed by my
`grep -n`), and normalize the
`valid_after` boundary reading across all five languages of this unit (adabasic `>=` here;
cabol `AT OR AFTER` accepted r2; cardalog/pascard sections of the same LIMITATIONS.md claim
strict readings) — if `>` is confirmed sanctioned, fix artifact:41 and the cabol twin by
controller direction rather than consuming revise rounds one artifact at a time.

Also verified for the signer mapping: vodka `key_signed` is pure list membership
(`list.has(extra_signatories, key)`; capture `/tmp/cu041-abas-review/vodka_extra_signatories.ak`),
and aiken stdlib v3.1.0 (the `aiken.lock` pin) `Transaction` carries
`extra_signatories: List<VerificationKeyHash>` (capture
`/tmp/cu041-abas-review/stdlib_v3.1.0_cardano_transaction.ak`, fetched via `gh api
repos/aiken-lang/stdlib/contents/lib/cardano/transaction.ak?ref=v3.1.0`). `IN Ctx.Signers`
is the authority-mandated translation (ABA-15; LD-A3: "`IN` is the ordinary typed membership
operator"; `Ctx.Signers` is "the target-declared projection of `TxInfo.signatories`", typed
`LIST OF PaymentKeyHash`). Note for the authority chain: LD-A3 names the V3 field
"signatories" while stdlib v3.1.0 calls it `extra_signatories` — same required-signers list;
the equivalence rests on LD-A3, which is the sanctioned basis. ✓

## 2. Class 2 — Surface legality: PASS (advisory N-2); A3 judged by sanction, not by route

Form-by-form inventory (A3 = fixture/Phase 8/style-guide sanction; route behavior is *not*
the legality test — at base `2c2700dcc` the pre-lock route rejects even the locked fixture,
which I reproduced: §8 check 5):

| Artifact form (lines) | Sanction |
|---|---|
| `'` comment header + body comments (:1-12, :21-34, :38-39) | LD-A3 "AdaBasic comments start with apostrophe or REM"; ABA-02/ABA-18; fixture:9 |
| `CONTRACT FamilyVesting` … `END CONTRACT` (:13, :45) | ABA-01; fixture:1,15 |
| `TARGET PlutusV3` (:14) | ABA-03 DO; LD-A3 table row 1; fixture:2. (The dotted `TARGET Cardano.PlutusV3` is the **pre-lock** form — FC00 `port.abas`:2; this is precisely what today's route demands and what the artifact must NOT do.) |
| `USES VestingDatumV1` (:15) | ABA-03; LD-A3 "one module name per line"; fixture:3 |
| `VALIDATOR Vesting` (:17) | ABA-04; LD-A3 "The name has no effect on its purpose or ABI"; fixture:5 |
| `SPENDING CONTEXT Ctx` (:18) | ABA-04; LD-A3 (wrong purpose rejects here); fixture:6 |
| `DIM ClaimDatum AS VestingDatum = Ctx.Datum` (:19) | ABA-07; LD-A3 general typed-local form; fixture:7 |
| `IF <expr> THEN … ELSE … END IF` (:35-43) | ABA-11 (skeleton; `END IF` mandatory, `ELSE` present); LD-A4 supplemental example `IF PAID_AMOUNT >= MINIMUM_PAID THEN … END IF` ("The compiler never manufactures a branch"); FC05 `claim.abas:9-13` house shape |
| `ClaimDatum.Owner IN Ctx.Signers` **as IF condition** (:35) | **Confirmed sanctioned** — the lane flagged this composition for senior review (LIMITATIONS.md:14, :17). LD-A3 is explicit: "`IN` is the ordinary typed membership operator **and is not recognized only for this statement shape**"; LD-A4 sanctions IF over a typed Boolean expression; ABA-15 sanctions the membership operands (`ClaimDatum.<Field>`, `Ctx.Signers`); ABA-09 field access via the decoded local |
| `ACCEPT` (:36, :42) | ABA-05; fixture:13; every path terminates explicitly |
| `REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers` (:40) | fixture:10 verbatim shape (ABA-15) |
| `REQUIRE Ctx.ValidityStart >= ClaimDatum.LockUntil` (:41) | fixture:11 shape (ABA-14); only sanctioned context projections used (ABA-08) |
| `END VALIDATOR` (:44) | ABA-04; fixture:14 |

No pre-lock or foreign forms anywhere: no `WITH … AS`, no `TRANSACTION_*` builtins, no
`MATCH/WHEN`, no `CONST`, no `FOR EACH`, no in-file `TYPE`, no dotted TARGET, no `*>`/`//`
comments, no boolean `AND`/`OR` operators (the ABA-20 boolean gap is correctly avoided via
IF/ELSE, not via the pre-lock FC03 spelling), no pseudo-imports, no embedded UPLC (A7),
one surface throughout (ABA-19). ASCII, no tabs, no trailing whitespace, no CR, four-space
indent per level, one statement per line (ABA-18; §8 check 10).

**N-2 (advisory, controller item — schema-module collision).** `USES VestingDatumV1` (:15)
with `DIM … AS VestingDatum` (:19) needs a module exporting a **three-field** `VestingDatum`
(`LockUntil`, `Owner`, `Beneficiary`). The only real `VestingDatumV1` at base is the locked
FC01 schema product, whose `VestingDatum` is two-field (`beneficiary`, `deadline` —
`src/kernel/sc_fixture.ml:64` "VestingDatum product", `src/adabasic/residual_sc_legs.ml:33`
`DATUM TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME`). The requirement is
recorded (LIMITATIONS.md:12 "fields mirroring the source datum (LockUntil as PosixTime,
Owner/Beneficiary as PaymentKeyHash)"), the collision is explicitly named in the same file's
karda section (:40), and in-file `TYPE` is an ABA-20 gap, so the artifact has no sanctioned
alternative; the name collision is incidental (the Aiken source type is literally
`pub type VestingDatum`, and the batch convention is `<SourceTypeName>V1` — cf. CU-005's
`USES AuctionDatumV1`). Not an artifact defect; the schema product decision (extend the module
vs. per-unit module name vs. a second exported type) belongs to the route/schema backlog and
should be resolved before any post-lock checker lands, since a single two-field
`VestingDatumV1` cannot serve both the locked fixture and this artifact.

## 3. Class 3 — Idiomaticity: PASS (advisory N-3)

The artifact reads like the locked fixture extended minimally: identical skeleton
(CONTRACT/TARGET/USES → VALIDATOR/SPENDING CONTEXT/DIM → policy → ACCEPT → ENDs), same
`REQUIRE`/`IN`/`>=` statement spellings as fixture:10-11, apostrophe rationale comments in
fixture voice, PascalCase names, uppercase keywords, four-space indent, no packing. The
IF/ELSE disjunction spelling matches the LD-A4/FC05 house shape. Comments explain source
correspondence ("Aiken: expect Some(datum)", "Aiken: valid_after on the tx validity range")
— exactly the ABA-10 "rationale comment when intent is not obvious" idiom.

**N-3 (advisory).** `VALIDATOR Vesting` (:17) mirrors the source validator name rather than a
role/action name like the fixture's `Claim` (ABA-17). Legal and harmless (LD-A3: the name has
no ABI effect) and consistent with the batch (CU-005 uses `VALIDATOR Auction`); a role name
such as `Claim` (or `Unlock`) would hew closer to ABA-17's letter. No change required.

## 4. Class 4 — Honesty: PASS (advisory N-4); no REJECT trigger

Every testable claim in `SOURCE.md`/`LIMITATIONS.md` (adabasic sections) was independently
audited — results: source sha256 ✓ (my run); repo/commit/path ✓ (corpus tree + ledgers,
read-only); license MIT ✓ (snapshot `LICENSE` = "MIT License / Copyright (c) 2025 Cardano
Foundation"); purpose spending ✓; vodka pinned 0.1.23 ✓ (`aiken.lock` read verbatim); vodka
not vendored ✓ (snapshot-wide `find` empty); "5 tests, vesting.ak:46-139" ✓; "same
accept/reject set" for the IF/ELSE spelling ✓ (truth table); "source tests pass under either
inclusive or strict reading" ✓ (analyzed, §1 N-1(d)); "TYPE declarations are pre-lock only" ✓
(ABA-20 table; FC01/FC05/FC06 pre-lock examples); "ABA-20 gap: boolean OR unattested" ✓
(ABA-20 table; FC03 is pre-lock); "parse route not run per lane law — controller verifies" ✓
(`VERIFICATION.md` carries the controller run, which I reproduced byte-identically);
"identities come from the decoded datum, no identity-literal gap" ✓ (no literals in artifact;
ABA-16/FAM-2). The lane's two flagged uncertainties (vodka inclusivity; IF-composition) are
both resolved in this review: inclusivity — strict, see N-1; composition — sanctioned, see §2.
No overstated fidelity claim, no missing limitation for any deviation I could find, no fake
verification data.

**N-4 (advisory, phrasing).** LIMITATIONS.md:15 "artifact stands accepted-pending-route per
style-guide A5/A6" pre-states a disposition that is "conferred only by senior review"
(VERIFICATION.md:6-7 law line; rubric §5). Batch-wide phrasing (karda :37 similar); harmless
in substance because the lane truthfully states it ran no parse and cites the correct
mechanism — and now moot: this review confers the disposition. Controller may tighten the
template wording for future waves.

## 5. Class 5 — License/provenance: PASS (advisory N-5)

Artifact header (:1-12) carries every A1 field with correct values (all cross-verified):
unit-id ✓, corpus-row CC-0041 ✓ (= `units.jsonl`/`catalogue-map.jsonl` row, read-only),
source-repo ✓, source-commit `cbc86fc5…` ✓ (= snapshot directory pin), source-path ✓,
source-sha256 ✓ (= my hash of the corpus file), license MIT ✓ (snapshot LICENSE; catalogue
row; no GPL/AGPL — A8 clean), purpose spending ✓ (A9), base-commit `2c2700dcc…` ✓,
date 2026-09-22 ✓, lane `pilot-cc-0041-adabasic` ✓ (matches sibling convention
`pilot-cc-0005-adabasic`), **reviewer: queued ✓ correct** — this artifact has had no earlier
review round: `review-log.jsonl` (read-only) contains exactly two CU-041 entries
(`smoke-cu041-qwen38-2026-09-22` REVISE, `smoke-cu041-r2-qwen38-2026-09-22` ACCEPT) and both
name the **CABOL** artifact (`.cabol`, pre-revision sha `4d70be0c…`); the `.cabol` header's
filled reviewer field (`qwen3.8-max/smoke-cu041-r2-…`) shows the post-acceptance convention
this artifact will follow at A11/A12 integration. `SOURCE.md` header block: row, repo, pin,
path, sha256, license, base commit, date all present and correct; adabasic section names the
artifact path, source purpose, "Provenance verified by lane: yes" — consistent with the
header's self-identical hashes.

**N-5 (advisory, controller assembly).** (a) Header key spellings are lowercase-dash
(`unit-id`, `base-commit`, `date`, `lane`, `reviewer`) vs ABA-02's illustrative keys
(`Unit-ID`, `Campaign-Base`, `Translated`, `Author-Lane`, `Reviewer`); all A1 *content* is
present, ABA-02 itself calls the keys "campaign metadata convention … not language syntax",
and the spelling is uniform across the pilot batch (CU-005 `.abas:1-12` identical keys) and
the already-ACCEPTed CABOL smoke artifact — recommend the controller pin the canonical key
list in the style guide to close the ambiguity. (b) `SOURCE.md` has no `## cabol` section
although the unit directory ships a `.cabol` artifact (CU-005's SOURCE.md has all five
sections); the cabol provenance lives completely in its own header + smoke dossiers, so
nothing is lost, but the assembly is asymmetric. (c) Lineage note already carried from cabol
r2 (F-4): `vesting/onchain/aiken/aiken.toml` declares `license = "Apache-2.0"` /
`repository meshjs/vesting` (template boilerplate) while the repo LICENSE is MIT — both
permissive; the MIT attribution in header/SOURCE.md follows the repo LICENSE and the corpus
catalogue row, which I verified.

## 6. Class 6 — Parse evidence: PASS; A6 determination

`VERIFICATION.md` (adabasic section) records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.abas:14:1: [ABAS-E2101] TARGET requires a dotted target nam`.

**My reproduction (from `/Users/angerman/Projects/zw3rk/cabol`):**
`_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.abas`
→ **exit 1**, stdout:
`examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name`
— identical to the logged diagnostic (the log's truncated final word "nam" is a capture
artifact; content matches). Line 14 col 1 is `TARGET PlutusV3` — the fixture-sanctioned locked
spelling (fixture:2; ABA-03 DO); the route demands the pre-lock dotted `Cardano.PlutusV3`
(FC00:2). Corroboration: the locked fixture itself fails the same route with the same
diagnostic code at its own TARGET line (`…family_vesting_claim.abas:2:1: [ABAS-E2101]…`,
exit 1 — my run), exactly as sections/adabasic.md:29-33 states for the base commit.

Binary currency (no stale-executable finding): `_build/default/src/adabasic/adabasic_main.exe`
mtime Sep 14 08:45; `git log -1 -- src/adabasic` → `a9e0cadcf` Sep 13 14:35 (last change
before the build); `git diff --stat 2c2700dcc..HEAD -- src/adabasic` → **empty**; working tree
clean for `src/adabasic`. The installed binary therefore reflects base-pin `src/adabasic`.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (§2 inventory, including the IF∘IN composition confirmed against LD-A3/LD-A4);
the rejection stems solely from the locked `TARGET PlutusV3` form the pre-lock route cannot
accept — not from any unsanctioned construct. (b) The parse failure is reproduced (above) and
logged (`VERIFICATION.md`, matching). Per rubric §5 the artifact qualifies for
`accepted-pending-route`; per the same §5 it must **not** be weakened (e.g. dotted TARGET) to
satisfy the pre-lock route.

## 7. Findings summary

Blocking findings: **none** in classes 1-6.
Advisory (no verdict impact; controller integration items):

- **N-1** Boundary operator: artifact:41 `>=` is a recorded, honest 1 ms relaxation vs vodka 0.1.23 `valid_after` (strict; verified externally this session, captures hashed). Wave-gate item: confirm strict `>` as locked-surface adabasic, then normalize this unit's boundary reading across all five languages (resolves cabol-r2 carried F-5 with evidence). §1.
- **N-2** `VestingDatumV1` schema collision: artifact needs a three-field `VestingDatum`; the base's real module exports the fixture's two-field type. Recorded; resolve in the schema-product backlog before post-lock checking. §2.
- **N-3** `VALIDATOR Vesting` mirrors the source name; ABA-17 prefers a role/action name (e.g. `Claim`). Legal; batch-consistent. §3.
- **N-4** LIMITATIONS.md:15 "stands accepted-pending-route" pre-states a reviewer-conferred disposition; batch-wide template phrasing; tighten for future waves. §4.
- **N-5** Header key spellings vs ABA-02 illustrative keys (batch-wide convention; pin canonically); SOURCE.md missing `## cabol` section; aiken.toml Apache-2.0/meshjs lineage note (carried from cabol r2 F-4). §5.

## 8. Checks run (all executed this session, in this order)

1. `shasum -a 256 <artifact>` → `27af14d3…f5e35` = ask's hash ✓
2. `shasum -a 256 <corpus vesting.ak>` → `88fa5bb1…54ef` = SOURCE.md/header/ask ✓; source read in full (139 lines)
3. Read in full: artifact (45 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md, fixture, FC00/FC01/FC03/FC05 adabasic examples
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, `…abas:14:1: [ABAS-E2101] TARGET requires a dotted target name` — matches VERIFICATION.md ✓
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…49d9` = style-guide-stated hash ✓; `_build/install/default/bin/adabasic parse <fixture>` → exit 1, `…abas:2:1: [ABAS-E2101]…` (route rejects the locked fixture — baseline corroboration) ✓
6. `git show -s 2c2700dcc…` (Sep 18 2026); `git log -1 -- src/adabasic` (`a9e0cadcf`, Sep 13); `git diff --stat 2c2700dcc..HEAD -- src/adabasic` (empty); `git status --porcelain src/adabasic` (clean); exe mtime Sep 14 08:45 → binary current for the base pin ✓
7. Phase 8 HTML: extracted and read LD-A2/LD-A3 (full checked-meaning table incl. `IN` "not recognized only for this statement shape", ValidityStart normalization, DIM/purpose semantics), LD-A4 (ELSE optional / END IF mandatory / supplemental IF example), FAM-1, FAM-2 (via python3 tag-strip)
8. Corpus (read-only, never executed): `aiken.lock` (vodka 0.1.23 pin ✓), `aiken.toml` (Apache-2.0 boilerplate note), snapshot-wide `find -iname '*vodka*'` → empty (not vendored ✓), repo `LICENSE` → MIT ✓, `vesting/offchain/meshjs/vesting.ts` grep (:130 `mConStr0([lockUntilMs, ownerVkh, beneficiaryVkh])`, :217-219 lower bound = lock+1 "strictly after") ✓, catalogue `contract_catalogue.jsonl` row CC-0041 (category "Time-locked payment", purpose Spending) ✓
9. External dependency verification: `curl` vodka 0.1.23 `vodka_validity_range.ak` + `vodka_extra_signatories.ak` (raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/…), `gh api` aiken-lang/stdlib `lib/cardano/transaction.ak@v3.1.0` (`extra_signatories: List<VerificationKeyHash>`) — captures in `/tmp/cu041-abas-review/`, hashed in SHA256SUMS
10. Artifact hygiene: `wc -l` 45; `file` ASCII text; BSD-grep tab check → none; `grep -nE ' +$'` → none; CR count 0 ✓
11. Ledgers **read-only**: `review-log.jsonl` (5 entries; CU-041 entries target the CABOL artifact only → `reviewer: queued` correct for this `.abas`), `units.jsonl` + `catalogue-map.jsonl` CU-041 rows (CC-0041 ↔ CU-041, MIT, sha256 match) ✓
12. Sibling/convention reads: CU-041 `.cabol` header (post-acceptance reviewer-field convention), CU-005 `.abas` (header keys, `VALIDATOR Auction`, strict `>` at :43, `USES AuctionDatumV1`), CU-005 `SOURCE.md` (five language sections), smoke-cu041 r1/r2 dossiers (scope = CABOL artifact; carried items F-4/F-5), sections/cabol.md grep (CBL-18 `IS AFTER` vs locked `IS AT OR AFTER` spellings)
13. Truth-table equivalence of `or(A, and(B,C))` vs the IF/ELSE spelling; boundary-case analysis of `>=` vs `>` under LD-A3 normalization against vodka's three cases; five-source-test pass/fail analysis under both readings
14. `mkdir -p` this dossier; wrote `REVIEW.md` + generated `SHA256SUMS` (`shasum -a 256` over all cited repo/corpus/tmp evidence files) — my only writes

## 9. What I did NOT check

- No `dune build` / `make` (ask prohibition); the installed binary was used as-is (currency established via git evidence, check 6 — not via a rebuild).
- No execution of corpus code, aiken tests, or mocktail scaffolding; corpus files were read and hashed only.
- The pre-lock route halts at the first diagnostic (line 14); checker behavior on the remainder of the artifact is **not mechanically observable** at base — surface legality of lines 15-45 was judged from the authority chain (A3 by sanction), not from any parser run.
- The other four CU-041 artifacts (cabol/cardalog/karda/pascard) are out of scope; their LIMITATIONS sections were read only as claims to cross-check this artifact's context, never credited as proof.
- Sibling pilot-r1 `REVIEW.md` verdicts (CU-005/017/019/029/032 dossiers) were deliberately **not** read — reviewer independence; CU-005's *artifact* was consulted solely as batch-convention evidence.
- Vodka/stdlib semantics rest on upstream GitHub at the pinned tags fetched this session (hashes recorded); I did not audit those libraries beyond the two helpers used by the source.
- No verification of the meshjs/pycardano/scalus off-chain stacks beyond the cited `vesting.ts` lines; no UPLC-level or execution-unit measurement (no compiling route exists at base for the locked surface).
- Campaign ledgers were read-only grepped for named cross-checks only; I did not audit ledger integrity, coverage states, or STATUS.md (outside this ask; write-prohibited regardless).

## 10. Disposition

ACCEPT — controller may record this artifact as **`accepted-pending-route`** (a6_confirmed
true; route rejection is baseline evidence, reproduced and logged), fill the header reviewer
field per A11/A12 at integration, and carry N-1…N-5 as integration items (N-1 folds into the
already-carried wave-gate vodka re-verification, now evidenced).
