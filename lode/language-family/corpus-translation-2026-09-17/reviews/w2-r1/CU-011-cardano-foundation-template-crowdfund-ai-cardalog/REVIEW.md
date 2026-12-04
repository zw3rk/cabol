# REVIEW — CU-011-cardano-foundation-template-crowdfund-ai × cardalog (W2 round 1)

**Verdict: REVISE** — one blocking class-2 (surface legality) finding F-1, one minor
class-5 (provenance) finding F-2. A6 **not** confirmed (F-1's composition is not an
authority-sanctioned form as written). Round 1 of the ≤2 revise-round law (plan L-5).

**Reviewer:** moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max — review provider per the user's 2026-09-24 third substitution
(CLAUDE.md). Review date base 2026-09-22; campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W2 review round 1 (campaign plan T-21).

**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.clog`
sha256 `b35e756ebf3df6e38c65f36bbe21a1a9a88fb97e5e927d876f73cf860e9a0b13` (verified
this session, see SHA256SUMS).

**Source of record:** `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/crowdfund/onchain/aiken/validators/crowdfund.ak`
sha256 `a2a83372428f20a4858d15f14b4ce10720770f3a9cfc73fa086e18528b7e2d31` (verified
this session; matches the artifact header and SOURCE.md). Read in full (129 lines).

---

## Findings

### F-1 (class 2, surface legality — blocking): `in`-mode deployment relation called before its argument's only binder

Artifact declarations (`CU-011-….clog:159-161`):

```prolog
:- predicate(crowdfund_beneficiary/1).
:- argument(crowdfund_beneficiary/1, 1, payment_key_hash, in).
:- determinism(crowdfund_beneficiary/1, semidet).
```

The header states the intended semantics (`:144-145`): "crowdfund_beneficiary/1 is a
signer test, so it consumes a key (in)". But the entry clause calls it with
`Beneficiary` **unbound** (`:191-193`):

```prolog
    selected_withdraw(Action),
    crowdfund_beneficiary(Beneficiary),
    tx_signer(TxInfo, Beneficiary),
```

`Beneficiary`'s only other occurrence is the `tx_signer` call at `:193`, which
follows. LD-D3 (Phase 8 authority, `PHASE8-DESIGN-ACTIONS.html` §LD-D3): "The
checker validates both declarations. It rejects unbound input, unsafe negation,
false determinism, or an enumeration without an explicit bound." The artifact's own
skeleton note (`:123-124`) says `traversal_bound(tx_signer/2, signatories_of(1))`
"is declared because the WITHDRAW clause enumerates signatories (CLG-13)" — i.e. the
lane intends `tx_signer` to *produce* `Beneficiary` by enumeration, which requires it
unbound at the `tx_signer` call and hence requires the `in`-mode
`crowdfund_beneficiary` test to come *after* it. The written order contradicts both
the declaration and the artifact's own design narrative.

The accepted corpus idiom is unambiguous and consistent — enumeration first, then the
`in`-mode deployment test:

- CU-019 cardalog (accepted W1), `…/CU-019-cardano-foundation-template-factory-aike.clog:70-72`
  declares `factory_owner/1` (`payment_key_hash, in`, semidet, clauseless) and calls
  it at `:93-95` as `selected_create_product(Action), tx_signer(TxInfo, Owner),
  factory_owner(Owner).`
- CU-039 cardalog (accepted W1), `…/CU-039-cardano-foundation-template-vault-aiken.clog:115-117`
  declares `vault_owner/1` identically ("a signer test … consumes a key: in and
  semidet", `:92-94`) and all three clauses order `tx_signer(TxInfo, Owner)` before
  `vault_owner(Owner)` (`:156-158`, `:173-175`, `:191-193`).

**Exact correction (minimal, precedent-verbatim):** swap goals 2 and 3 of the
`crowdfund_spend` body to

```prolog
    selected_withdraw(Action),
    tx_signer(TxInfo, Beneficiary),
    crowdfund_beneficiary(Beneficiary),
    crowdfund_deadline(Deadline),
    tx_validity_start(TxInfo, From),
    From > Deadline.
```

This preserves every declaration, comment, and the header's stated semantics.
Acceptable alternative: redeclare `crowdfund_beneficiary/1` argument 1 as `out`
(matching `crowdfund_deadline/1`, `:162-164`) and keep the order, adjusting the
header sentence at `:144-145` accordingly. Either repair leaves the clause
mode-consistent under LD-D3; the first matches CU-019/CU-039 verbatim and is
preferred.

### F-2 (class 5, license/provenance — minor): header date disagrees with the unit's own SOURCE.md

Artifact header `:10`: `% date: 2026-09-24`. The unit's
`SOURCE.md:12`: "**Translation date:** 2026-09-26"; the W2 authoring commit
`908fdbacc` is dated 2026-09-26 (`git log -1 --format=%ad --date=short`). The W1
convention is that the two agree: CU-019/CU-041 headers and SOURCE.md files all carry
2026-09-22. The cardalog lane's sibling disclosed that the 2026-09-24 value was taken
verbatim from the lane ask (LIMITATIONS.md adabasic lane-uncertainties paragraph), so
this is ask-induced rather than a lane fabrication — but within one unit directory the
two provenance documents currently state two different translation dates.
**Correction:** reconcile them (align the header to 2026-09-26, or SOURCE.md to the
ask date, per controller convention).

---

## Per-class scores

### 1. Fidelity (blocking) — PASS

Full trace of `crowdfund.ak` (129 lines, read in full this session):

- **Parameters** (`crowdfund.ak:27-31`, header `:22-37`, LIMITATIONS cardalog bullet
  6): no locked validator-parameter construct (CLG-19.3). Datum relocation declined
  with a policy argument I verified: the source DONATE arm constrains only the
  `wallets` field of the rebuilt continuation datum (`crowdfund.ak:104-105` reads
  `expect CrowdfundDatum { wallets } = current_datum_data`), so relocated parameters
  would be donor-rewritable — the change-of-policy exception, consistent with the
  unit's siblings. `beneficiary`/`deadline` → clauseless deployment relations (CU-019
  posture, verified: `factory_owner/1` in CU-019 has declarations at `:70-72` and no
  fact clause); `goal` has no call site after the recorded goal-gate gap and is not
  declared (CU-025 treatment). No literals fabricated (CLG-19.3 DON'T observed).
- **Datum** (`crowdfund.ak:23-25`): `Pairs<VerificationKeyHash, Int>` ledger carried
  opaquely as `crowdfund_datum/1` via `use_module(crowdfund_datum_v1)` (`:130`),
  single field ignored as `_Wallets` (`:188`). Verified the source WITHDRAW arm binds
  but never reads the datum (`crowdfund.ak:40-50`), so the ignore is fidelity-exact,
  not a dropped policy input.
- **Redeemer** (`crowdfund.ak:17-21`): DONATE/WITHDRAW/RECLAIM = Constr 0/1/2 in
  declaration order, spelled as tag facts `donate_tag(0). withdraw_tag(1).
  reclaim_tag(2).` (`:166-168`) with the FC05/FC06 selector idiom (`:170-172`).
  Driver cross-check verified: `crowdfund.py` docstring lists "DONATE (0) … WITHDRAW
  (1) … RECLAIM (2)" at lines 8/11/13 and the classes carry `CONSTR_ID = 0/1/2` at
  `:112-128`.
- **WITHDRAW** (`crowdfund.ak:46-50`): expressible subset translated —
  `key_signed(extra_signatories, beneficiary)` → `tx_signer(TxInfo, Beneficiary)`
  over the deployed relation (CLG-06); `valid_after(validity_range, deadline)` →
  `tx_validity_start(TxInfo, From), From > Deadline` (`:195-196`) per CLG-16's pinned
  vodka STRICT reading. Grounding verified: vodka 0.1.23 pinned at
  `onchain/aiken/aiken.toml:18-21` (read this session); the repo's own driver
  schedules `validity_start = max(deadline_slot + 1, tip - 5)` at
  `offchain/pycardano/crowdfund.py:473` and `:519` (exact match to the header
  citation) — strictness stated in terms. The dropped goal gate
  `assets.lovelace_of(spent_utxo.output.value) >= goal` (`crowdfund.ak:48`) is
  recorded in the header (`:67-76`) and LIMITATIONS bullet 1 with the correct
  direction ("net weaker on this leg"), including the destination-safety argument
  (beneficiary is the driver's required signer, `crowdfund.py:483` — verified).
- **RECLAIM** (`crowdfund.ak:53-94`): fail-closed (CLG-17(b)) — `reclaim_tag(2)`
  kept, no clause selects it. Every condition is enumerated with line cites I spot-
  verified: signer-filtered ledger sum (`:56-60`), drain/partial split (`:62`),
  continuing output (`:74`), inline decode (`:76-77`), anti-replay negation
  (`:80-88`), conservation (`:89`), goal gates (`:67,91`). The posture is correct: a
  tag+clock clause would let any party drain the pot post-deadline — a transition the
  source never allows (RECLAIM pays each signer exactly their own stake).
- **DONATE** (`crowdfund.ak:100-116`): fail-closed, same pattern; conditions
  enumerated (`:101-105`, `:106-114`, `:111-113` — spot-verified).
- **Datum-less dust leg** (`crowdfund.ak:121` `None -> True`): omitted and recorded
  (header `:104-109`, LIMITATIONS bullet 4). Backend evidence verified:
  `src/cardalog/residual_sc_narrowing.ml:462-467` — "requiring an absent datum is not
  wired — the backend … cannot prove Nothing; narrow it with just(D) or leave the
  position as _". Reading `nothing` as legal vocabulary is excluded by the
  implementation itself, so omission (not an exact-fact clause) is the right call.
- **find_input** (`crowdfund.ak:42`): recorded gap (header `:111-114`, LIMITATIONS
  bullet 5); no spent-input resolution relation is attested anywhere in the locked
  surface or canonical sources.
- **else(_) fail** (`crowdfund.ak:125-127`): expressed as ordinary head-match failure
  of the `spending_script` head (header `:19-20`; CLG-03/LD-D1). Purpose preserved:
  spending (A9); catalogue row CC-0011 confirmed "Script purpose: Spending"
  (`catalogue/tables/contract_catalogue.jsonl:11`).
- **Net acceptance relation** (CLG-17): stated at header `:116-121` — WITHDRAW
  strictly wider, RECLAIM/DONATE/dust strictly narrower, overall "neither weaker nor
  stronger". Accurate against the artifact as written.

No silent simplification found: every source element is either expressed or recorded
in LIMITATIONS.md with a correct direction.

### 2. Surface legality (blocking) — ONE FINDING (F-1)

Every other form is sanctioned: `module/2` + `use_module(cardano_plutus_v3)` +
datum module + `plutus(v3)` + `export_validator/1` + `traversal_bound(tx_signer/2,
signatories_of(1))` follow the locked fixture skeleton
(`test/family/locked_fc01/family_vesting_claim.clog:1-7`, CLG-02); the
`predicate/argument/determinism` directives are the LD-D3-sanctioned Prolog-shaped
forms (CLG-12) — no Mercury syntax; tag facts + `selected_withdraw/1` are the FC05
idiom (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`,
CLG-08); the nested `script_context/spending_script/just(crowdfund_datum(_))` head is
CLG-04/fixture:10-17; named ignores `_Redeemer`, `_TxOutRef`, `_Wallets` per CLG-05;
imported `tx_signer/2`, `tx_validity_start/2` not re-declared (LD-D3); comparison
after grounding (CLG-07); strict `From > Deadline` per CLG-16 (CU-041 precedent,
`.clog:92-93`, verified this session). No cut, `->`, `;`, negation, aggregates,
fabricated `pkh/1` literals, pseudo-imports, embedded UPLC, or foreign spellings;
percent comments only (CLG-01). Hygiene: ASCII-only, no tabs/trailing whitespace,
final newline present, max line 81 (sha256 header line). F-1 (above) is the sole
unsanctioned composition.

### 3. Idiomaticity (quality) — PASS apart from F-1

Reads like the locked fixture plus the FC05 dispatch idiom: skeleton order, snake_case
policy-descriptive names (`donate_tag`, `selected_withdraw`, `crowdfund_beneficiary`,
`crowdfund_deadline`, `crowdfund_spend`), uppercase meaningful variables, one comment
form, per-leg comment blocks naming source lines. The only deviation from the corpus
idiom is F-1's goal order (CU-019/CU-039 write producer-before-test); the correction
above doubles as the idiom fix. No additional class-3 findings.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header that I
checked verified against reality: source sha256 (own `shasum -a 256`, exact match);
all cited `crowdfund.ak` line ranges (17-21, 23-25, 27-31, 40-42, 46-50, 53-94,
100-116, 119-121, 125-127, and the parameter comment at `:15`); vodka 0.1.23 pin at
`aiken.toml:18-21` (exact); driver citations `crowdfund.py:257-267` (the
`apply_crowdfund_params` body with docstring "Apply (beneficiary, goal, deadline)."
at `:263` and three `uplc_apply` calls at `:265-267`), `:473`, `:483`
(`required_signers = [ben_addr.payment_part]`), `:519`, and the tag docstring at
`:8-13`; `residual_sc_narrowing.ml:461-473` (the "cannot prove Nothing" error spans
`:462-467`); precedents CU-019 (clauseless `factory_owner/1`), CU-039 (deployment
relation modes and order), CU-041 (`From >` strict spelling), CU-017 (tag-fact
ladder with no selecting clause — declarations verified at `:36-44`, facts at
`:52-54`). LIMITATIONS carries the CLG-17 net-relation sentence with the correct
directions, and discloses its lane uncertainties (including the pascard sibling's
divergent fail-open posture, flagged for controller reconciliation per CLG-18).
VERIFICATION.md's cardalog row matches my own reproduction exactly (below). No
overstated fidelity, no missing limitation I could identify, no fake verification
data.

### 5. License/provenance (blocking) — PASS apart from F-2 (minor)

Header block complete (A1): unit-id, corpus-row CC-0011, source-repo, pinned commit
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, source path, source sha256 (verified),
license MIT, purpose spending, base commit, date, lane `w2-cu-0011-cardalog`
(wave-prefixed unit-based per CLG-19.2; four-digit `cu-0011` matches the accepted
`pilot-cu-0019`/`pilot-cu-0041` pattern), reviewer `queued` (correct for a first
review round per CLG-19.1 and the ask). License verified independently:
`licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` is the MIT
License, Copyright (c) 2025 Cardano Foundation. (The `aiken.toml:5` package metadata
field says "Apache-2.0"; the repository LICENSE file and the corpus row are MIT, and
the header/SOURCE.md carry MIT — the corpus's recorded license is the repo LICENSE,
so this is consistent.) F-2 above is the only provenance nit.

### 6. Parse evidence (blocking) — PASS (reproduced); A6 not confirmed

VERIFICATION.md cardalog row records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. My own reproduction this session:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.clog:128:59-128:59: invalid character '['
EXIT=1
```

Byte-identical diagnostic and exit to VERIFICATION.md. The rejection is the pre-lock
route register, not an artifact defect: the byte-locked fixture itself fails the same
route the same way —

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

— both reject at the locked `module/2` export-list `[` (style guide §"two surface
strata", HARNESS.md baseline). Per the ask's A6 criterion, `a6_confirmed` requires
every locked-surface form used to be authority-sanctioned AND the parse failure
reproduced and logged. The parse failure is reproduced and logged; but F-1's
mode-inconsistent composition is not sanctioned as written (LD-D3 rejects unbound
input), so **a6_confirmed = false**. With F-1 repaired, every remaining form is
authority-sanctioned and the artifact would stand accepted-pending-route.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact> <corpus source>` — artifact
   `b35e756ebf3df6e38c65f36bbe21a1a9a88fb97e5e927d876f73cf860e9a0b13` (matches ask);
   source `a2a83372428f20a4858d15f14b4ce10720770f3a9cfc73fa086e18528b7e2d31`
   (matches ask, header, SOURCE.md).
2. `_build/install/default/bin/cardalog check <artifact>` — exit 1, diagnostic
   `CLOG-LC2-E-PARSE …:128:59-128:59: invalid character '['` (matches VERIFICATION.md).
3. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   — exit 1, same error class at `:1:33` (pre-lock route register confirmed).
4. Full read: rubric, artifact (203 lines), corpus source (129 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, cardalog style guide (CLG-01..CLG-19 incl. v1.1),
   locked fixture, FC05 dispatch.clog.
5. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` — LD-D1..LD-D4 text extracted and
   read (directive forms, "rejects unbound input", traversal-bound law).
6. Corpus side (read-only): catalogue row CC-0011 (Spending);
   `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` (MIT);
   `onchain/aiken/aiken.toml` (vodka 0.1.23 at :18-21);
   `offchain/pycardano/crowdfund.py` (apply at :263-267; strict validity_start at
   :473/:519; required signer at :483; Action CONSTR_IDs 0/1/2 at :112-128; tag
   docstring at :8-13).
7. Precedent artifacts (read): CU-019 `.clog` (clauseless `factory_owner/1`,
   in/semidet, called after `tx_signer` at :93-95); CU-039 `.clog` (same pattern in
   three clauses); CU-041 `.clog` (`From > LockUntil` at :92-93); CU-017 `.clog`
   (tag-fact ladder, no selecting clause).
8. `src/cardalog/residual_sc_narrowing.ml:450-484` — "cannot prove Nothing" error at
   :462-467 verified.
9. W1/W2 date-convention check: CU-019/CU-041 headers and SOURCE.md all 2026-09-22;
   W2 authoring commit `908fdbacc` dated 2026-09-26; CU-011 header 2026-09-24 vs
   SOURCE.md 2026-09-26 (F-2).
10. Hygiene (perl): no non-ASCII, no tabs, no trailing whitespace, final newline
    present; max line length 81 (line 6, sha256 header).

## What I did NOT check

- I did not build or run `dune build`/`make` (prohibited by the ask); the parse check
  used the prebuilt `_build/install/default/bin/cardalog`, which existed and ran.
- I did not execute any corpus code (read-only inspection of driver/TOML/LICENSE).
- I did not audit sibling languages' LIMITATIONS sections line-by-line (per-artifact
  review; I read them for unit context and found nothing bearing on the cardalog
  artifact beyond the disclosed cross-language posture divergence).
- I did not verify campaign ledger rows (coverage.jsonl etc.) — forbidden to modify,
  and not needed for the verdict; lane-id convention was checked against accepted W1
  artifact headers instead.
- The mode-checker behavior behind LD-D3's "rejects unbound input" is not executable
  at the base commit (route is pre-lock); F-1 is judged on the authority text and the
  accepted corpus idiom, not on a run.
