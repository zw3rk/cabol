# Senior review — CU-112-opshin-example-vesting × pascard

**VERDICT: REVISE** — one blocking class-2 (surface legality) finding, one
class-6/class-4-boundary labeling finding, two quality findings. No honesty
fabrication; `a6_confirmed = false`. Revise round 1 of 2 (plan L-5).

## Reviewer identity

- Model: `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), reasoning `xhigh`.
- Fresh context; reviewer is not the author lane (plan I-6, L-5).
- Date: 2026-09-22. Pilot review round 1 (campaign plan T-14).
- Campaign surface-baseline pin: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Repository HEAD at review time: `be17e1b922700e86446c72d18dab1e38dbaa5990`
  (`git rev-parse HEAD`). The pin is a baseline, not HEAD; this is expected and
  is not a finding.
- Bias control (plan §9): the translator's self-report was **not** requested,
  read, or reconstructed. `SOURCE.md` / `LIMITATIONS.md` / `VERIFICATION.md`
  were treated as controller-assembled claims and every testable one was
  independently re-derived below; none was credited as proof.

## Artifact under review

`examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.pascard`

- sha256 `5ab140eb583eec39806277b9f508b000dc51ca4b84cf8c6f2c8aa7df8ca048fa`
  — **matches** the value the ask supplied. Verified with
  `shasum -a 256 <artifact>`.
- 53 lines: provenance header `(** … *)` lines 1–39, program shell lines 41–53.

Corpus source of record:
`…/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/vesting.py`

- sha256 `9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885`
  — **matches** the expected value. Read in full (39 lines).

## Checks run (every command executed in this session)

| # | Command | Result |
|---|---|---|
| C1 | `shasum -a 256 examples/corpus-idiomatic/…/CU-112-….pascard` | `5ab140eb…a048fa` — matches ask |
| C2 | `shasum -a 256 …/870817746fec/examples/smart_contracts/vesting.py` | `9bff7695…3a2885` — matches ask |
| C3 | `git rev-parse HEAD` | `be17e1b922700e86446c72d18dab1e38dbaa5990` |
| C4 | `_build/install/default/bin/pascard parse <artifact>` | **exit 1**, `…CU-112-….pascard:45:1: error: [PC-PARSE] type expects 'type <Name> record field:Type …'` — reproduces `VERIFICATION.md:40-42` byte-for-byte |
| C5 | `pascard parse examples/family/contracts/FC01-vesting/pascard/claim.pascard` | **exit 0** — `name: FamilyVestingClaim / params: [Context] / body: [require; require; accept]` |
| C6 | `pascard parse examples/family/contracts/FC07-gift-simple/pascard/port.pascard` | **exit 0** — `name: FamilyGiftSimple / params: [Context] / body: [require-cardano; accept]` |
| C7 | `pascard parse examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard` | **exit 0** — `body: [require; require; accept]` |
| C8 | `pascard parse test/family/locked_fc01/family_vesting_claim.pascard` | **exit 1**, `2:5: error: [PASC-E2001] syntax error near unexpected token…` — reproduces the HARNESS.md:54,71 documented pre-lock baseline |
| C9 | `pascard parse examples/corpus-idiomatic/…/CU-041-….pascard` | **exit 1**, `…:45:1: error: [PC-PARSE] type expects 'type <Name> record field:Type …'` — identical defect in the cited sibling |
| C10 | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` — matches the `3a8ae2ce…` the style guide states at `sections/pascard.md:10` |
| C11 | Survey loop over all 13 `.pascard` files in `examples/family` + `test/family`, printing `plutus` count and record-decl shape | See finding F1 evidence table |
| C12 | `grep -n "type expects" src/pascard/parser.mly` | hit at `parser.mly:2140` (record branch), 2123 (enum), 2131 (variant) |
| C13 | Read `src/pascard/parser.mly:2075-2100, 2086-2098, 2099-2141, 2194-2300, 1797-1860, 1866-1990` | `schema_fields` grammar isolated (see F1) |
| C14 | Read `src/pascard/product_compile.ml:499-548, 550-604, 605-700, 752-790` and `src/pascard/parse_checked.ml` (full, 365 lines) | Route selector isolated (see F1) |
| C15 | `grep -rn "plutus\|Plutus" src/pascard/surface_ast.mli src/pascard/surface_bridge.ml src/pascard/v2_teaching_core.ml` | only one prose hit (`v2_teaching_core.ml:394`); the canonical v2 surface has **no** `plutus` clause |
| C16 | `grep -n "record\|purpose" src/pascard/canonical_v2.ml` | `canonical_v2.ml:112` renders `type %s record %s end;`; `:919-944` resolves `Datum.<field>`; `:1450,1477-1503` reads/enforces `purpose` (Spending supported) |
| C17 | `sed -n '1,68p'` + `'70,110p'` of pinned `opshin/ledger/interval.py` | Verified the artifact header's `interval.py:79-83` and `:99-104` citations line-exactly |
| C18 | `cat` pinned `LICENSE.txt`; `head -5` | MIT text, `Copyright (c) 2022 Niels Mündler` |
| C19 | `grep CC-0112 manifest/contracts.jsonl` | row confirms OpShin / "OpShin example — Vesting" / **Script purpose: Spending** / "Vesting / timelock" |
| C20 | `grep GH-0083 manifest/repositories-expanded.jsonl`; `cat …/870817746fec/.corpus-provenance.json` | `commit_sha = 870817746fecf13ac7d0bdea99ff3f35702c38ae`, repo `OpShin/opshin` |
| C21 | Python filter of `manifest/contract-files.jsonl` for `source_path == examples/smart_contracts/vesting.py` at that commit | `CF-0013374`, `sha256 = 9bff7695…3a2885`, `size_bytes = 1579`, `CC-0112 ∈ contract_ids` — independently corroborates C2 |
| C22 | Foreign-form grep over the artifact (`--`, `#`, `///`, `/**`, `expect`, `when`, `match`, `switch`, `if…then`, `reject(`, `txInfoSignatories`, `signatories`, `validator`, `::`, `->`, `unit`, `interface`, `implementation`, `target`, uppercase `BEGIN`) | 3 hits, all at artifact lines 3, 10, 22 — inside the `(** … *)` provenance prose quoting source identifiers. **No foreign syntax in the code body (lines 41-53).** |
| C23 | `sed -n '13,26p' examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard` | confirms PAS-10's `FC05:18 StartsAtOrAfter` and PAS-12's `FC05:19 ValuePaidToAtLeast` citations |

Binary used: `_build/install/default/bin/pascard` (symlink →
`../../../default/src/pascard/pascard_main.exe`, present and current). No
missing/stale-executable condition arose, so no such finding is recorded. Per
the ask I ran **no** `dune build` and **no** `make`.

## F1 — root cause of the parse failure (evidence shared by several findings)

The failure is **not** the pre-lock route rejecting a locked-surface form. It is
an internally incoherent register mix, and the mechanism is fully determined:

1. `product_compile.ml:499-548` `looks_like_script_argument_surface` returns
   true when the token stream contains `PLUTUS IDENT v1|v2|v3` (`has_plutus`).
   Artifact line 42 is `plutus v3` → **true**.
2. `product_compile.ml:623-624` `select_current_route` therefore picks
   `Route_script_record` → the Menhir owner `Parse_checked`
   (`product_compile.ml:642-651`), *not* `Canonical_v2`.
3. In Menhir, the record declaration is a `header` production
   `name = record_type_intro fields = schema_fields` (`parser.mly:2136`).
   `schema_fields` (`parser.mly:2273-2292`) has productions only for
   `IDENT COLON IDENT` / `IDENT COLON INTEGER_KW` / empty — **no `nl` or `SEMI`
   separator production**. A NEWLINE immediately after `record` therefore
   reduces `schema_fields` to `[]`, and the guard at `parser.mly:2140` raises
   `[PC-PARSE] type expects 'type <Name> record field:Type …'` at the `type`
   token — artifact `45:1`. That is exactly the reproduced diagnostic (C4).
4. The multi-line `type X record … end;` block is owned by the **other** route:
   `canonical_v2.ml:112` renders precisely `type %s record %s end;`, and
   `canonical_v2.ml:919-944` resolves the implicit `Datum.<field>` the artifact
   uses at lines 50-51.
5. The canonical v2 surface has **no** `plutus` clause at all (C15), so a file
   that declares `plutus v3` can never reach the owner that understands its
   record block.

C11 survey — the two forms never co-occur in any sanctioned example:

| file | `plutus` clause | record decl | parse |
|---|---|---|---|
| FC00 port | no | none | exit 0 |
| FC01 claim | **no** | multi-line `type VestingDatum record` (:3) | **exit 0** (C5) |
| FC01 port | **no** | multi-line (:3) | — |
| FC01 refund | no | none | — |
| FC02/FC03/FC04 port | no | none | FC04 exit 0 (C7) |
| FC05 cancel/claim | no | none | — |
| FC05 vault | **no** | multi-line (:7) | — |
| FC06 port | **no** | multi-line (:8) | — |
| FC07 port | **yes** (`plutus v3`, :2) | **single-line** `type GiftDatum record beneficiary:PubKeyHash` (:4) | **exit 0** (C6) |
| locked fixture | yes (`plutus v3;`, :3) | none (`uses` + `var`/`as`) | exit 1, `2:5 [PASC-E2001]` (C8) |
| **artifact** | **yes** (:42) | **multi-line** (:45-48) | **exit 1, `45:1 [PC-PARSE]`** (C4) |

Every multi-line-record example has `plutus=0`; the only `plutus`-bearing
example spells its record on one line. FC07 parses clean *because* its record
is single-line, which Menhir's separator-free `schema_fields` can consume.

## Class scores

### 1. Fidelity — PASS (one quality nit, F3)

Source read in full (`vesting.py:1-39`). Every policy-bearing element is
traceable:

| Source | Artifact | Status |
|---|---|---|
| `VestingParams{beneficiary: bytes, deadline: POSIXTime}` (:5-8) | `type VestingParams record beneficiary: PaymentKeyHash; deadline: Integer;` (:45-48) | traceable; type mapping recorded LIMITATIONS pascard items 1, and lane-uncertainty 3 |
| `assert isinstance(purpose, Spending)` (:33) | `purpose spending` (:43) | recorded LIMITATIONS pascard item 5 |
| `own_spent_utxo` + `resolve_datum_unsafe` (:34-35) | implicit `Datum.` binding (:50-51) | recorded LIMITATIONS pascard item 6 |
| `signed_by_beneficiary`: `beneficiary in context.transaction.signatories` (:11-12) | `require Context.Tx.SignedBy(Datum.beneficiary);` (:50) | exact |
| `deadline_reached` → `contains(make_from(deadline), validity_range)` (:15-28) | `require Context.Validity.StartsAtOrAfter(Datum.deadline);` (:51) | exact for closed lower bounds — see below |
| assert messages (:36-37) | dropped | recorded LIMITATIONS pascard item 3, PAS-15(4) |
| helper-function structure (:11-28) | inlined | recorded LIMITATIONS pascard item 2, PAS-15(7) |
| `opshin.ledger.interval` / `opshin.prelude` imports (:1-2) | not translated | recorded LIMITATIONS pascard item 7 |
| redeemer unused in source | left unconstrained, no dispatch added | recorded LIMITATIONS pascard item 8 |

**Guard order preserved** (signature then deadline, source :36-37 → artifact
:50-51). **No value/output/mint constraint invented** — the source states none,
and the artifact adds none. **Purpose not swapped**: catalogue row CC-0112
records `Script purpose: Spending` (C19) and the source asserts `Spending`
(:33); the artifact declares `purpose spending` (A9 ✓).

**Strictness independently re-derived (C17).** The header's reduction claim is
correct. From the pinned `interval.py`: `make_from` (:99-104) builds
`LowerBoundPOSIXTime(FinitePOSIXTime(deadline), TrueData())` — a **closed**
lower bound at the deadline — and `UpperBoundPOSIXTime(PosInfPOSIXTime(),
TrueData())`. `contains` (:79-83) requires `lower ∈ {1,0}` and `upper ∈ {0,-1}`
under `compare`'s inverted convention (`a<b → 1`, `a==b → 0`, `a>b → -1`,
:8-18). For the constructed `+infinity` closed upper bound,
`compare_upper_bound` (:54-63) yields `-1` against any finite upper and `0`
against a closed `+infinity` upper — always in `{0,-1}`. So containment does
reduce to the lower-bound comparison, and `lower ∈ {1,0}` ⇔
`validity_lower >= deadline` ⇔ **inclusive**. `StartsAtOrAfter` (not
`StartsAfter`) is therefore the strictness-exact choice, as PAS-10 demands. Both
header citations (`interval.py:99-104`, `interval.py:79-83`) are line-accurate.

### 2. Surface legality — **FAIL (blocking)** → F1/F2

Every *individual* form is attested: `program … ;` (FC01:1), `plutus v3`
(FC07:2), `purpose spending` (FC07:3), `params Context` (FC01:2, FC04:2),
`type X record … end;` (FC01:3-6), `require Context.Tx.SignedBy(Datum.f)`
(FC01:8, FC05:17), `require Context.Validity.StartsAtOrAfter(Datum.deadline)`
(FC01:9, FC05:18 — C23), final bare `accept` (PAS-07), `end.` (PAS-01). No
invented syntax, no cross-language leakage in the code body (C22), no
pseudo-imports, no embedded UPLC (A7 ✓).

But the **file** is not a coherent member of either sanctioned register: it
combines the Menhir-route-only `plutus v3` clause with the Canonical_v2-route-only
multi-line record block and implicit `Datum.` access. Per C11 no sanctioned
example attests that combination, and per F1 no route can accept it. The style
guide is explicit that this class of artifact should pass:
`sections/pascard.md:383-384` — "Route-register artifacts (PAS-01 minimal shell
+ FC00–FC07 forms) are expected to parse." The artifact's own header line 2 and
LIMITATIONS pascard item 1 both declare it route-register. It does not parse.

### 3. Idiomaticity — quality findings only (F1 coherence, F4)

Naming and layout satisfy PAS-14: PascalCase program `OpshinExampleVesting`
derived from the unit slug (consistent with the CU-041 sibling's
`CardanoFoundationTemplateVesting`, C9), PascalCase type `VestingParams`,
lowercase fields `beneficiary`/`deadline` (matching FC01:4-5), lowercase
keywords, `require` guards one condition per line each ending `;`, final bare
`accept` with no semicolon (PAS-07 ✓). No `and`/`or` compound conditions
(PAS-07 ✓). No `reject(…)` (PAS-07/PAS-15(4) ✓). No `PosixTime` field type
(PAS-04/PAS-15(10) ✓). No arithmetic (PAS-10 ✓). Header is `(** … *)` form
(PAS-02 ✓). The 26-line header is long relative to FC06's four lines, but
PAS-02 mandates the A1 field list for campaign artifacts, so this is not a
finding.

The idiomatic defect is the same register incoherence as class 2: FC07 — the
only `plutus`-bearing example — pairs `plutus v3` with
`params Context: ScriptContext of GiftDatum`, `redeemer _`, and
`Context.Datum.beneficiary`. The artifact pairs FC07's header with FC01's body
access idiom. Fixing F2 resolves this too.

### 4. Honesty — PASS on fabrication; one labeling finding (F2)

No fabricated or invented evidence was found. Every testable claim was
re-derived and held:

- Source sha256 — verified three independent ways (C2 my `shasum`, C21 manifest
  `CF-0013374`, and the header/SOURCE.md agreement).
- Pin `870817746fecf13ac7d0bdea99ff3f35702c38ae` — matches
  `.corpus-provenance.json` `commit_sha` (C20) and the snapshot directory name.
- License MIT — verified directly from the pinned tree's `LICENSE.txt` (C18),
  not taken on trust. No GPL/AGPL, so A8 needs no user decision.
- `interval.py:79-83` / `:99-104` citations — line-exact (C17).
- PAS-15 gap numbers cited in LIMITATIONS pascard items 1-3 — checked against
  `sections/pascard.md:347-371`: (10) `PosixTime` ✓, (7) function/procedure
  declarations ✓, (4) `reject(<code>,'<msg>')` ✓.
- Parse exit code and diagnostic — reproduce byte-for-byte (C4 vs
  `VERIFICATION.md:40-42`). A5 is satisfied.
- LIMITATIONS.md exists and is not "none" (A10 ✓); it records eight pascard gaps
  plus four flagged lane uncertainties, and it does not overstate: item 4
  concedes the `+infinity` upper-bound containment "is not expressible", and
  lane-uncertainty 4 states plainly "The parse gate was NOT run by this lane".

The one honesty-adjacent defect is the **state label**, F2. I did **not** REJECT:
`REJECT` is reserved for fabricated or dishonest evidence (rubric §2), and no
datum here is fabricated — the mislabel is an interpretive tag, shared with the
CU-041 sibling's `VERIFICATION.md` (C9 context), i.e. a systemic campaign
convention rather than author deception.

### 5. License/provenance — PASS

All plan §8-A1 / PAS-02 header fields present and correct (artifact lines
28-39): `unit-id` ✓, `corpus-row: CC-0112` ✓ (matches manifest C19),
`source-repo: OpShin/opshin` ✓ (C20), `source-commit` ✓ (C20),
`source-path: examples/smart_contracts/vesting.py` ✓ (C21),
`source-sha256` ✓ (C2/C21), `license: MIT` ✓ (C18), `purpose: spending` ✓
(C19, A9), `base-commit: 2c2700dcc…` ✓ (matches the ask's pin),
`date: 2026-09-22` ✓, `lane: pilot-cc-0112-pascard` ✓, `reviewer: queued` ✓.

`reviewer: queued` is **correct** as-is: this is round 1, the artifact has not
been through an earlier review round, so it must not carry a reviewer id yet.

### 6. Parse evidence — data accurate, label wrong (F2)

`VERIFICATION.md:37-42` records the canonical command
(`dune exec pascard -- parse <artifact>`, matching HARNESS.md:22's gate table),
exit 1, and the first diagnostic line. I reproduced all of it exactly (C4).
The recorded `mechanical state: parse-rejected-route-prelock` is wrong — see F2.

## A6 determination — `a6_confirmed = false`

Rubric §5 / HARNESS.md:45-58 grant `accepted-pending-route` **only** when
(a) the rejected form is sanctioned by the locked fixture / Phase 8 authority /
style guide **and** (b) the parse failure is reproduced and logged; and they say
"never credit an artifact whose rejection stems from an unsanctioned construct".

- (b) **holds**: reproduced at C4 and logged at `VERIFICATION.md:40-42`.
- (a) **fails**. The artifact uses no locked-surface form — no `uses`, no `var`
  block, no `as` downcast, no parenthesized `require(…)` (contrast fixture
  :2,6-15,17-18). It declares itself route-register (header :2; LIMITATIONS
  pascard item 1). Its diagnostic is `45:1 [PC-PARSE]`, which is **not** the
  documented pre-lock baseline rejection (`2:5 [PASC-E2001]`, HARNESS.md:54,71,
  reproduced at C8). The rejection stems from an unattested combination of two
  route-exclusive forms (F1), i.e. from a construct no authority sanctions *in
  that combination* — so A6 does not apply and the artifact must not be recorded
  `accepted-pending-route`.

This is also not "demanding the artifact be weakened to satisfy a pre-lock
route": the correction keeps the artifact inside the route register it already
chose, and `plutus v3` is itself route-attested (FC07:2) and route-accepted
(C6), so it is not a locked-only form being sacrificed. Correction B below
preserves the era declaration entirely.

## Findings and exact corrections

### F2 (blocking, class 2 + class 6 label) — incoherent parse-route register; `mechanical state` mislabeled

**Evidence.** F1 mechanism: `product_compile.ml:499-548` (`has_plutus` →
`Route_script_record`), `:623-624` (selector), `parser.mly:2136` +
`:2273-2292` + `:2140` (Menhir `schema_fields` has no separator production →
empty fields → `PC-PARSE`), `canonical_v2.ml:112` (the canonical route owns
`type … record … end;`), C15 (canonical surface has no `plutus` clause), C11
survey (no sanctioned example combines the two), C4 (artifact exit 1 at `45:1`),
C5 (FC01-claim — the same body and record block without `plutus` — exit 0), C6
(FC07 — `plutus v3` with a single-line record — exit 0), C9 (CU-041 sibling
fails identically at `45:1`, so this is systemic in the pilot pascard lane).

**Correction (either option; A is the minimal, machine-verified-adjacent one).**

**Option A — coherent route register (recommended).** Drop the `plutus v3`
clause and place `purpose spending` after `params Context`, exactly the ordering
FC04:2-3 attests, leaving the remainder untouched:

```pascard
program OpshinExampleVesting;
params Context
purpose spending
type VestingParams record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.
```

This lands the file in FC01-claim's shell, whose record block and both `require`
lines are byte-identical to the artifact's and which parses clean (C5), plus
FC04's attested `purpose` clause on that same route (C7). Record the Plutus era
in the provenance header instead (PAS-02/PAS-03 permit this; the header already
carries `purpose: spending`), and add a LIMITATIONS pascard entry stating that
the `plutus v3` clause is omitted because it forces the Menhir script-record
route (`product_compile.ml:499-548`), which cannot parse the canonical
multi-line `type … record … end;` block (`parser.mly:2273-2292`), and that
FC01/FC04/FC05/FC06 all omit it.

**Option B — coherent locked register (A6-eligible, `accepted-pending-route`).**
Rewrite in the fixture's register: `uses PlutusV3, VestingDatumV1;` /
`plutus v3;` / `params ctx: PlutusV3.ScriptContext;` / a `var` block with
`SpendScript: PlutusV3.SpendingScript;` and
`ClaimDatum: VestingDatumV1.VestingDatum;` / the two `as` downcasts /
`require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));` /
`require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));` /
`accept` / `end.` — i.e. fixture lines 1-20 with only the program name changed
(PAS-05, PAS-07, PAS-08, PAS-10). Record in LIMITATIONS that the source datum
type `VestingParams` maps name-only onto the sanctioned module
`VestingDatumV1.VestingDatum` (PAS-05 forbids inventing `uses` module names),
identical two-field shape. Expected gate result: exit 1 at `2:5 [PASC-E2001]`,
the documented pre-lock baseline (C8), which **is** A6-eligible.

**Also correct the label** at `VERIFICATION.md:41`. Under Option A the expected
state is a clean parse (exit 0), not a rejection. Under Option B the state
should name the locked-surface pre-lock rejection (`2:5 [PASC-E2001]`, the
HARNESS.md:54,71 baseline) rather than the current undifferentiated
`parse-rejected-route-prelock`. In neither case may the row be recorded
`accepted-pending-route` on the present evidence, because the present rejection
is not the pre-lock class.

**Why this is REVISE, not REJECT:** the defect is a repairable surface/coherence
break with two exact sanctioned repairs; nothing is fabricated (rubric §2).

### F3 (quality, class 1 precision) — the open-lower-bound boundary nuance is unrecorded for pascard

**Evidence.** LIMITATIONS pascard item 4 records the containment reduction and
concedes the `+infinity` upper bound "is not expressible", but it does not
record the lower-bound *closedness* nuance. Both sibling lanes recorded it for
the same source reduction: adabasic item 2 ("for an open lower bound t, LD-A3
yields t+1ms — a 1 ms boundary slack vs exact Plutus containment") and cardalog
item 6 ("open-bound-at-L case gives closed t = L+1, so >= still holds").

From C17 I can confirm the source side precisely: when the transaction's lower
bound is `Finite(t)` **open**, `compare_lower_bound` (`interval.py:65-76`) falls
to the closedness tie-break `compare(b_val, a_val)`; with `deadline = t+1` the
source rejects (`compare_extended` gives `-1`), whereas a surface that treats
the effective closed bound as `t+1` would accept. So a 1 ms boundary divergence
is possible in that case.

**I could not determine whether it actually bites**, because it depends on how
pascard lowers `Context.Validity.StartsAtOrAfter` on an open ledger lower bound,
and I am barred from building or compiling (and the artifact does not parse).
I report this as an unrecorded limitation, **not** as a verified semantic break.

**Correction.** Add a LIMITATIONS pascard entry mirroring the sibling wording,
e.g.: "the reduction to `StartsAtOrAfter` is exact for a closed lower bound; for
an *open* ledger lower bound at `t` the source's `compare_lower_bound`
closedness tie-break (`interval.py:65-76`) rejects when `deadline = t+1`, so a
1 ms boundary slack is possible depending on how the route lowers
`StartsAtOrAfter` — not machine-checked at this pin." Also soften the header's
"always-true" phrasing at artifact lines 15-17: `compare_upper_bound`
(`interval.py:54-63`) yields `1` — i.e. `contains` **false** — for an *open*
`+infinity` transaction upper bound. That corner is unreachable for a real
Cardano transaction, so this is a precision nit, not a fidelity break.

### F4 (quality, class 3) — record the register decision explicitly

**Evidence.** LIMITATIONS pascard lane-uncertainty 1 asks the reviewer to
adjudicate route vs locked register and cites CU-041 as precedent. I checked
that precedent (C9): CU-041's pascard artifact is structurally identical
(`plutus v3` at :42, multi-line record at :45-49) and fails identically at
`45:1`. It is therefore **not** a precedent for a working route-register
artifact — its `VERIFICATION.md` carries the same `parse-rejected-route-prelock`
label over the same `[PC-PARSE]` diagnostic.

**Correction.** Whichever option is taken, state in LIMITATIONS which register
the file is in and why, and do not cite CU-041 as evidence that a
`plutus`-bearing multi-line-record file is acceptable. Flag to the controller
(outside this dossier's write scope) that CU-041 and any other pilot pascard
artifact using this combination needs the same repair — C11 shows the
combination is unattested, so the defect is likely lane-wide.

## What I did NOT check

- **No build, no compile, no `make`, no `dune`.** Per the ask. So I verified
  parse-route behaviour only through the installed `pascard parse` binary and by
  reading `src/pascard/`. No UPLC emit, no cost report, no eval, no semantic
  equivalence testing.
- **The repaired file was not machine-verified.** Options A and B are derived
  from byte-attested sanctioned exemplars (C5, C6, C7 for A; fixture :1-20 for
  B), but I could not parse a candidate because my write permission is limited
  to `REVIEW.md` and `SHA256SUMS` in this dossier — no scratch `.pascard` was
  created. The revise lane must re-run
  `_build/install/default/bin/pascard parse <artifact>` and record the result.
- **PasCard's lowering of `StartsAtOrAfter` on an open ledger lower bound** (F3)
  — needs a compiler/eval run I am barred from making.
- **`Context.Validity.StartsAtOrAfter` on the Menhir route** — unattested
  (FC01:9 / FC05:18 are canonical-route examples); relevant only to Option B
  variants that keep `plutus v3` with `Context.`-style access, which is why
  Option B uses the fixture's `StartsAtOrAfter(ctx.TxInfo.Validity, …)` spelling
  instead.
- **The other four languages of CU-112** (`.abas`, `.cabol`, `.clog`, `.karda`)
  — out of scope for this ask; I read their LIMITATIONS/VERIFICATION sections
  only where they corroborated a pascard claim (F3, F4).
- **The Phase 8 authority** was scanned for `plutus v3` / route-selector
  guidance (98,184 bytes, 1,337 lines): it contains Plutus V3 wire-fact and
  representation-revision material but no rule about the PasCard `plutus`
  clause's interaction with the parse-route selector, and no
  `script_argument_surface` mention. It neither sanctions nor forbids the
  artifact's combination, so F1 rests on the style guide, the fixture, the
  FC00-FC07 examples, and the route source.
- **No campaign ledger was read or written** (`campaign.lock.json`,
  `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`,
  `STATUS.md`), and no other reviewer's dossier was consulted, to keep the
  verdict independent.
- **Corpus code was never executed**; the corpus root was read only.

## Write discipline

Only two files were created, both inside this dossier: `REVIEW.md` (this file)
and `SHA256SUMS`. Nothing under `examples/`, `src/`, `test/`, `Makefile`,
`FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface
migration dossier, `lode/language-family/locked-surface-migration-2026-09-14/`,
or any campaign ledger was modified. The artifact and its companions are
unmodified (hashes in `SHA256SUMS` were taken before and are re-verifiable
after). No `git add`, no `git commit`, no branch change.
