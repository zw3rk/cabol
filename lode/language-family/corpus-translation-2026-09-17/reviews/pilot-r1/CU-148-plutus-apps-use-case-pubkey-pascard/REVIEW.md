# Senior review (pilot round 1, T-14) — CU-148-plutus-apps-use-case-pubkey × pascard

**VERDICT: REVISE** — **a6_confirmed: false**. Revise round 1 of ≤2 (plan L-5).
Fidelity, honesty, license/provenance and parse-evidence classes pass (with advisory
observations O-1…O-4). The blocking finding is class 2 (surface legality): the file shell
pairs `plutus v3` with untyped `params Context` and an FC01-style multi-line record — a
clause composition attested in **no** sanctioned source — and the route rejection at 42:1
stems from that unattested composition, not from a locked-surface form (rubric §5: "Never
credit an artifact whose rejection stems from an unsanctioned construct"). Two exact
corrections are prescribed in §2; **both were verified by me to parse exit 0 today** with
the artifact's full provenance header intact, so the fix is mechanical and is not a
weakening toward the pre-lock route (FC07 is current route register; rubric §5's
never-weaken clause does not apply).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.pascard` — 48 lines, sha256 `c3def1e0682d2df3c368b1f3a52e1e33703ecbc12ab986b9f834aeffcb12fe76` (my `shasum -a 256` run = the ask's pinned hash).
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/PubKey.hs` — read in full (133 lines), sha256 `c16a63c3bf74d3ac33205456e7a37bc7b8a2ec4af7e1b7b4abb0c4fe35f08188` (my run = SOURCE.md:9 = artifact header:30 = the ask's expected hash = corpus `manifest/contract-files.jsonl` row CF-0011036 `sha256` field).
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in the unit directory, all read in full this session; every testable claim checked against the source file, the corpus catalogue/manifests, the authorities, and my own command runs.
- **Authorities read this session:** `REVIEW-RUBRIC.md` (full); `sections/pascard.md` (full, 385 lines); locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard` (full; sha256 `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` = plan §5 pin, plan:180); the FC00–FC07 canonical pascard examples (all 12 files read via `cat -A` and parsed); Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = plan §5 pin, plan:46,178; FAM-1, LD-P2, LD-P3 and the PasCard locked-program text extracted and quoted in §2); campaign plan `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` (era/ABI-pin lines :54-55, :338 grepped); corpus catalogue row CC-0148 and manifest row CF-0011036 (read-only).
- **Context read after forming my own analysis (not authority):** the sibling review `reviews/pilot-r1/CU-032-cardano-foundation-template-simple-walle-pascard/REVIEW.md` (byte-isomorphic shell; same verdict reached there). My probe bisect (t1–t5), parser-mechanism reading, and attestation grep were all run **before** reading it and independently reproduce its mechanism findings; every claim cited below is my own run.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; pilot review round 1 (campaign plan T-14). Reviewer ≠ author (plan I-6/L-5); provider per the 2026-09-22 review-substitution direction in AGENTS.md.
- Bias control (plan §9): the translator's self-report is not in the repo and was not requested or reconstructed. SOURCE.md/LIMITATIONS.md are controller-assembled from that self-report; each was treated as a claim and audited, credited nowhere as proof.
- Writes: only this dossier directory (`…/reviews/pilot-r1/CU-148-plutus-apps-use-case-pubkey-pascard/`: `REVIEW.md`, `SHA256SUMS`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`), no `src/`, `test/`, `examples/`, `Makefile`, coverage/readiness file, and no locked-surface-migration dossier was created, modified, or staged. Corpus tree read and hashed only, never executed and never written. No `dune build`, no `make`, no branch switch, no `git add`/`commit`. Parse-probe files were written only under `/tmp/cu148-probe/` (outside the repo).

## 1. Fidelity (class 1) — PASS

Source read in full this session; every policy-bearing element traced:

| Source (PubKey.hs) | Artifact / record | Verdict |
|---|---|---|
| :38-39 `mkValidator pk' _ _ p = V2.txSignedBy (V2.scriptContextTxInfo p) (unPaymentPubKeyHash pk')` — the whole on-chain policy: spend admitted iff the tx carries the key's signature | artifact:46 `require Context.Tx.SignedBy(Datum.owner);` + :47 `accept` — same operator, same polarity, no extra condition | ✓ |
| :47-52 key arrives as a *validator parameter* (`typedValidator = V2.mkTypedValidatorParam @PubKeyContract …`) | moved to sole datum field `PubKeyDatum.owner` (artifact:42-44); recorded header:8-14 ("moving key selection from validator parameterization to output-datum configuration — a recorded intentional deviation") + LIMITATIONS.md pascard :54-56; **no key-hash literal invented** (artifact code :38-48 contains no string literal at all) | ✓ recorded deviation, CU-032 precedent verified (CU-032 pascard artifact is the identical shape: `owner: PaymentKeyHash` + `SignedBy(Datum.owner)`) |
| :44-45 `RedeemerType = ()`, `DatumType = ()` | redeemer unconstrained, no case dispatch (header:13-14, artifact body has no `case`); `()` datum replaced by the one-field record hosting the former parameter (LIMITATIONS:55) | ✓ recorded |
| :68-116 off-chain `pubKeyContract` driver (`mustPayToTheScriptWithDatumInTx () vl` :79, `mkTxConstraints`/`adjustUnbalancedTx`/`submitUnbalancedTx` :81-82, `awaitTxConfirmed` :84, produced-output ref filtering :85-87, error throws :90,:116) | not translated; LIMITATIONS:57 + header:15-23; PAS-15(14) cited correctly (procedures-as-effects/I-O forbidden) | ✓ honest gap (wallet/PAB host effects, not policy) |
| :119-132 `awaitChainIndexSlot` chain-index polling + :92-110 TODO block | not translated; LIMITATIONS:58 + header:17-18 | ✓ off-chain indexing workaround, not policy |
| :54-59 `PubKeyError` (`ScriptOutputMissing`, `MultipleScriptOutputs`, `PKContractError`) | not translated; LIMITATIONS:59 + header:19-21 | ✓ client error plumbing, not policy |
| no validity-interval, value, output, or mint constraint anywhere in the source | none added (header:22-23 claim verified against the single-`require` body :45-48) | ✓ |
| purpose: source declares none explicitly; it is a spending validator (`V2.TypedValidator` over `mustPayToTheScriptWithDatumInTx` script outputs :47-52,:79); catalogue row CC-0148 records `"Script purpose": "Spending"` (`catalogue/tables/contract_catalogue.jsonl`, my grep) | artifact `purpose spending` (:40) + header `purpose: spending` (:32); the lane flagged the inference in LIMITATIONS:62 uncertainties | ✓ no purpose swap (A9) |

All LIMITATIONS pascard line citations (:47-52, :68-116, :119-132, :54-59) were checked
against the source and are accurate.

**O-1 (advisory observation, not a correction item):** the source is a **Plutus V2** script
(`import Plutus.Script.Utils.V2.Typed.Scripts` :33, `Plutus.V2.Ledger.Api` :34,
`Plutus.V2.Ledger.Contexts` :35, `V2.TypedValidator` :47) while the artifact declares
`plutus v3` (:39) with no unit-level note of the era rendering. This is campaign law, not a
translation choice: the plan pins one shared ABI for all artifacts ("Shared ABI pin:
`lode/language-family/locked-surface-migration-2026-09-14/plutus-v3-abi-pin.json`, checked
by `scripts/test/family/check_plutus_v3_abi_pin.py`", plan:54-55), all ten sibling pilot
pascard artifacts declare `plutus v3` uniformly (shells read this session), the catalogue
marks the row "Legacy Plutus stack", and the sole policy (signatory membership) is
era-invariant. The era clause is not a policy-bearing literal/branch/operator, so this is
not a class-1 finding; recorded here so the deviation ledger is complete. If the controller
wants per-unit era notes for pre-V3 sources, that is a campaign-convention decision (T-16),
not a gate on this artifact.

## 2. Surface legality (class 2) — **BLOCKING FINDING F-1**

**F-1 (blocking, class 2): unsanctioned shell composition; the route rejection stems from
it, so A6 `accepted-pending-route` is unavailable.**

The artifact's code (:38-48) is:

```pascard
program PlutusAppsUseCasePubKey;
plutus v3
purpose spending
params Context
type PubKeyDatum record
  owner: PaymentKeyHash;
end;
begin
  require Context.Tx.SignedBy(Datum.owner);
  accept
end.
```

Every clause **individually** is sanctioned: header comment `(** … *)` (PAS-02, FC05/FC06
form); `program …;` (PAS-01); `plutus v3` (PAS-03; FC07:2 spelling, fixture:3 has
`plutus v3;`); `purpose spending` (PAS-03; FC07:3); `params Context` (PAS-01; FC00:2,
FC01-claim:2, FC02:2); multi-line `type … record … end;` (PAS-04 DO; FC01-claim:3-6);
`require Context.Tx.SignedBy(Datum.owner);` (PAS-05 route-register implicit single datum /
PAS-07 / PAS-08; FC01-claim:8); bare `accept` + `end.` (PAS-07/PAS-01). Program name
`PlutusAppsUseCasePubKey` = unit slug in PascalCase (PAS-14) ✓; field `owner` lowercase,
type `PubKeyDatum` PascalCase, field type `PaymentKeyHash` (one of the two evidenced field
types, PAS-04) ✓. No `reject(…)`, no `if/then/else`, no loops, no compound conditions, no
`uses` pseudo-imports, no foreign (Aiken/Haskell/Scala) forms, no embedded UPLC (A7 ✓).
The **composition**, however, is not sanctioned:

1. **Attestation grep (my run):** `grep -rn "plutus" examples/family/contracts/FC0*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard` → exactly two hits: `FC07-gift-simple/pascard/port.pascard:2` and `family_vesting_claim.pascard:3`. In **both** sanctioned sources the plutus clause co-occurs with a **typed** params clause (FC07:5 `params Context: ScriptContext of GiftDatum`; fixture:4 `params ctx: PlutusV3.ScriptContext;` — both files read in full), with a **single-line** record when any record is present (FC07:4 `type GiftDatum record beneficiary:PubKeyHash`), and PAS-01's own register note bundles "`uses` / `plutus v3` / typed-`params`" together as the locked-register header. No fixture, example, or Phase 8 text pairs a plutus clause with untyped `params Context`, and none pairs it with an FC01-style multi-line record. Phase 8's LD-P2 supplemental fragment spells records `type X = record … end;` in one Pascal type section — again a different, non-hybrid surface (and explicitly "supplemental forms", with the FC01 fixtures "locked for implementation").
2. **Mechanical consequence (reproduced this session; working-tree sources = base-pin state, `git log 2c2700dcc..HEAD -- src/pascard/` empty, tree clean):** the route selects its parser owner by token scan — `Product_compile.select_current_route` / `looks_like_script_argument_surface` (`src/pascard/product_compile.ml:499-542,617-624`; CLI entry `pascard_main.ml:120-128` → `parse_source`, `product_compile.ml:767-785`): any `PLUTUS IDENT v1|v2|v3` token sequence (`has_plutus`, :503-510, :542) sends the file to the Menhir script-record owner. That owner's record grammar (`src/pascard/parser.mly:2089-2096` `record_type_intro`, :2136-2141 record header production, :2273-2294 `schema_fields`) accepts only same-line fields — `schema_fields` has no NEWLINE production, so a newlined record body reduces to zero fields and raises `[PC-PARSE] type expects 'type <Name> record field:Type …'` (parser.mly:2140; sole producer per `grep -rn "type expects" src/pascard/`). Files **without** a plutus clause go to the canonical owner (`Route_canonical_current`), which parses the FC01-style multi-line record (FC01-claim parses exit 0 — my run). And on the script-record owner, `Datum.<field>` access requires a typed datum parameter: `[PASC-E2203]` (parser.mly:879). The artifact sits between the two owners: its `plutus v3` line switches it to the one parser that cannot read its record. Token-based route selection is precisely what Phase 8 FAM-1 forbids ("One parser and one forward surface per language; no token-based routing"; "No public compile path performs token-based route selection") and LD-P2 corrects ("declarations never select a route" — my extraction of the Phase 8 text). The rejection is therefore a pre-lock pathology *triggered by an unattested clause pairing* — not the documented locked-register baseline rejection (the fixture's own failure is `2:5 [PASC-E2001]`, reproduced by me; the artifact's is `42:1 [PC-PARSE]`).
3. **Probe bisect (all run this session, `/tmp/cu148-probe/`, command `_build/install/default/bin/pascard parse <probe>`):**
   - `t1` = FC01-claim verbatim → **exit 0**
   - `t2` = artifact shell verbatim (header stripped) → **exit 1**, `5:1 [PC-PARSE] type expects 'type <Name> record field:Type …'`
   - `t3` = artifact shell **minus** `plutus v3`/`purpose spending` → **exit 0**
   - `t4` = artifact shell with `plutus v3` only → **exit 1**, same diagnostic — the plutus clause alone causes it
   - `t5` = `purpose spending` without plutus (before params) → **exit 1**, `2:1 [PASC-P5-E010] expected params` (canonical-owner order law; purpose after params is fine — FC04:2-3 attests and my `fixb` probe below confirms)
   - `hyb1`/`hyb2` = minimal-diff hybrids (plutus v3 + untyped `params Context` + **single-line** record + `Datum.owner`, both clause orders) → **exit 1** each, `44:31 [PASC-E2203] Datum.owner needs a typed datum parameter: declare one with 'params Datum: <Record>; …'` — no minimal hybrid survives either
   - FC00, FC01 port/claim/refund, FC02, FC03, FC04, FC05 vault/claim/cancel, FC06, FC07 — **all 12 canonical examples exit 0** (my runs): the style guide's "route-register artifacts … are expected to parse" holds for every **attested** shell; locked fixture → **exit 1**, `2:5 [PASC-E2001]` (= the documented baseline, style guide parse-gate note).
4. **Register classification:** the artifact is not locked-register (no `uses`, no typed params, no `var`/`as` casts, unparenthesized `require` — none of the fixture's forms; its failure is not the fixture's `2:5` failure), and it is not a route-register artifact in the guide's operational sense ("PAS-01 minimal shell + FC00–FC07 forms … expected to parse") because it does not parse. The style-guide parse-gate note ties `accepted-pending-route` to **locked-register** rejections; rubric §5 extends credit only when "the rejected form is sanctioned" and forbids crediting rejections "stemm[ing] from an unsanctioned construct". The rejected construct here — the FC07-header + FC01-body hybrid — has no sanction in fixture, Phase 8, or style guide. → **a6_confirmed = false**; the recorded exit-1 is a defect signal, not A6 evidence.

Note for context, not as sanction: a locked-register artifact is *not reachable* for this
unit — the locked register would need `uses <datum module>` and PAS-05 forbids inventing
`uses` names (only `PlutusV3, VestingDatumV1` are sanctioned, and `VestingDatumV1` is the
wrong datum for this unit), so route-register is the correct register choice; only the
shell composition is wrong.

### Exact corrections (either one; both verified by me to parse exit 0 with the artifact's full `(** … *)` provenance header :1-36 + blank :37 retained)

- **(a) preferred — FC07-exact shell (lossless: keeps era + purpose + record + policy).** Replace artifact :38-48 with the FC07 (`examples/family/contracts/FC07-gift-simple/pascard/port.pascard:1-10`) clause set:

  ```pascard
  program PlutusAppsUseCasePubKey;
  plutus v3
  purpose spending
  type PubKeyDatum record owner:PaymentKeyHash
  params Context: ScriptContext of PubKeyDatum
  redeemer _
  begin
    require Context.Tx.SignedBy(Context.Datum.owner);
    accept
  end.
  ```

  Sanction: FC07:1-10 line-for-line (single-line record per FC07:4 / PAS-04 evidence; typed params per FC07:5 / PAS-05 "typed-context datum"; `redeemer _` per FC07:6, consistent with the source's unconstrained `()` redeemer, PubKey.hs:44; `Context.Datum.owner` access per FC07:8 / PAS-05). Field type keeps the artifact's PAS-04-sanctioned `PaymentKeyHash` (FC07's own spelling is `PubKeyHash`; both are IDENT-legal in that slot — my probes `fixa`/`fixa2` used `PaymentKeyHash` with and without the space after the colon, both exit 0). Verified: probe `fixa` = artifact header :1-37 + this shell → `name: PlutusAppsUseCasePubKey / params: [Context] / body: [require-cardano; accept]`, **exit 0**.
  **Consequential header edit under (a):** header :8 states the policy "renders here as `Context.Tx.SignedBy(Datum.owner)`" — update that spelling to `Context.Tx.SignedBy(Context.Datum.owner)` so the header stays true. (No provenance field :25-36 changes; policy semantics unchanged.)
- **(b) alternative — FC01/FC04-order shell (drops the era clause, as FC00–FC06 all do).** Replace artifact :38-48 with:

  ```pascard
  program PlutusAppsUseCasePubKey;
  params Context
  purpose spending
  type PubKeyDatum record
    owner: PaymentKeyHash;
  end;
  begin
    require Context.Tx.SignedBy(Datum.owner);
    accept
  end.
  ```

  Sanction: FC01-claim:1-11 (params + multi-line record + `Datum.owner` require) with `purpose spending` in FC04:2-3's after-params position. Verified: probe `fixb` = artifact header :1-37 + this shell → **exit 0**. `plutus v3` must not be re-added to this shell in any clause position (t4/hyb1/hyb2: the token scan is file-wide). Under (b) the header text needs no change.

Whichever option the revise lane takes: change nothing in the provenance header fields
(:25-36) or the policy semantics; the controller then re-runs the gate (expected exit 0 →
the coverage row becomes plain `accepted`, **not** `accepted-pending-route`).

## 3. Idiomaticity (class 3) — finding F-2 (quality; concrete rewrite = §2 corrections)

**F-2:** the file reads as FC01-claim with FC07's two header lines grafted on; no canonical
example reads this way, and the graft is what breaks the gate (§2). A4 asks the artifact to
"read like the FC00–FC07 canonical examples" — correction (a) makes it read exactly like
FC07, correction (b) exactly like FC01+FC04. Everything else is idiomatic and needs no
change: PascalCase program/type names and lowercase field `owner` (PAS-14; the `owner`
choice follows the verified CU-032 precedent for the identical allowed-spender role,
LIMITATIONS:62), `(** … *)` header block modeled on FC05/FC06 (PAS-02), single `require`
guard + bare `accept` (PAS-07), program name derived from the unit slug (PAS-14).

## 4. Honesty (class 4) — PASS, with advisory O-2

Every testable companion/header claim was audited; none is false:

- Header :4-6 quotes `mkValidator pk' _ _ p = txSignedBy (scriptContextTxInfo p) (unPaymentPubKeyHash pk')` — verbatim-equivalent to PubKey.hs:38-39 ✓. Header :8-14 parameter-to-datum story ✓ (:47-52, :44-45). Header :15-23 off-chain driver / error-variant / no-added-constraint claims ✓ (:68-116, :54-59; verified line-by-line in §1).
- LIMITATIONS pascard :54-60 — each entry verified against the source file in §1 (parameter gap + CU-032 precedent ✓ — CU-032's pascard artifact read this session and is the identical shape; datum-ABI deviation ✓; no key-hash literal invented ✓ — no string literal in artifact code; off-chain driver :68-116 ✓; awaitChainIndexSlot :119-132 ✓; PubKeyError :54-59 ✓; PAS-15(14) citation correct ✓).
- LIMITATIONS :60 "Parse gate `dune exec pascard -- parse` NOT run (ask forbids running parsers/compilers)" — consistent with the lane law and with VERIFICATION.md being controller-owned; no fake lane-run data anywhere ✓.
- LIMITATIONS :62 uncertainties are flagged as judgments (field name, datum-ABI double deviation, purpose inference), not asserted as facts ✓ — bias-control standard met.
- VERIFICATION.md pascard block (:37-42) is truthful: command, `exit: 1`, mechanical state, and a diagnostic that my reproduction matches **byte-for-byte** (§6). No truncation in this unit's pascard row (unlike some siblings). No fake data.
- SOURCE.md (:1-13, :39-43): row CC-0148 ✓ (= ask; = catalogue row), repo/commit/path/sha256 ✓ (= manifest CF-0011036; = my hash run), license Apache-2.0 ✓ (§5), purpose spending ✓ (catalogue `"Script purpose": "Spending"`), base commit ✓ (= ask), date ✓. "Provenance verified by lane: yes" is unverifiable as a lane action but every checkable content of the claim (the hashes, the pin, the path) is independently true from my runs.

**O-2 (advisory, not a REJECT trigger):** LIMITATIONS :60/:62 state the lane *expected* the
artifact to parse ("route-register forms … that the style guide expects to parse"), and the
gate proved otherwise. The expectation was explicitly flagged "unverified here", so this is
candor, not overstatement; but it shows the style guide's operational claim
("route-register artifacts … are expected to parse") does not hold for the pilot's uniform
unattested hybrid shell. The guide's parse-gate note (or the shell convention) should be
reconciled at T-16/style-guide v1.1 — controller-owned, noted for the record.

No overstated fidelity claim, no missing limitation, no fake verification data → REJECT is
not triggered.

## 5. License/provenance (class 5) — PASS

- A1 header fields (artifact :25-36), all present, consecutive, exact: `unit-id: CU-148-plutus-apps-use-case-pubkey` ✓ (= ask/directory), `corpus-row: CC-0148` ✓ (= ask; = catalogue/manifest rows), `source-repo: IntersectMBO/plutus-apps` ✓ (= manifest `repository_url`), `source-commit: dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` ✓ (= ask; = manifest `commit_sha`; = corpus pin directory name), `source-path: plutus-use-cases/src/Plutus/Contracts/PubKey.hs` ✓ (= manifest `source_path`; file exists there), `source-sha256: c16a63c3…` ✓ (my `shasum -a 256` of the local source file = this value = manifest `sha256`), `license: Apache-2.0` ✓ (pinned snapshot's own `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` begins "Apache License Version 2.0, January 2004" — my read; corpus `licenses/IntersectMBO/plutus-apps/dbafa0ffdc1b/` exists), `purpose: spending` ✓, `base-commit: 2c2700dcc…` ✓ (= ask; verified a real commit and ancestor of HEAD `be17e1b92` via `git cat-file`/`git merge-base --is-ancestor`), `date: 2026-09-22` ✓, `lane: pilot-cc-0148-pascard` ✓ (campaign lane-naming form), `reviewer: queued` ✓ — **correct for a first-round artifact** per the ask (reviewer id is appended only on artifacts already through an earlier review round; no prior pascard review dossier exists for this unit — my `ls` found this dossier directory empty before I wrote to it).
- A8 license hygiene: Apache-2.0 is permissive; no GPL/AGPL involvement. Header form `(** … *)` satisfies PAS-02.

## 6. Parse evidence (class 6) — PASS on the recorded data; controller-side advisories O-3/O-4

- **The check this ask names (run from `/Users/angerman/Projects/zw3rk/cabol`):**
  `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.pascard`
  → **exit 1**; stderr, complete:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.pascard:42:1: error: [PC-PARSE] type expects 'type <Name> record field:Type …'`
  — identical position, code and message to VERIFICATION.md:42 and to the ask's expected first diagnostic line. Reproduced and logged ✓ (A6 limb (b) holds; limb (a) fails per §2 → a6_confirmed false).
- **O-3 (advisory, controller-owned — VERIFICATION.md is not the lane's file):** the mechanical state `parse-rejected-route-prelock` attributes the rejection to locked-vs-pre-lock surface; for this pascard artifact the cause is the §2 hybrid composition under the FAM-1-forbidden token routing, and after the F-1 correction the expected state is **exit 0 / accepted**, not pending-route. (Same mislabel as sibling CU-032's review F-4(ii); every pilot pascard shell I read — CU-005, CU-017, CU-019, CU-029, CU-032, CU-041, CU-084, CU-112, CU-201 — shares the composition, so a coordinated revise sweep and a pascard shell-convention decision at T-16 may beat per-artifact divergence. I parsed only CU-148's artifact among the siblings; CU-032's recorded pascard diagnostic `:43:1 [PC-PARSE] type expects …` is the same class, read from its VERIFICATION.md.)
- **O-4 (advisory, environment — binary vs base pin):** `_build/install/default/bin/pascard` → `_build/default/src/pascard/pascard_main.exe`, built Sep 13 23:07 from the `parser.mly` state of commit `7a3c8fbf` (Sep 13 14:53; `_build/default/src/pascard/parser.ml` generated Sep 13 15:30). The campaign base pin `2c2700dcc` (Sep 18) is 5 commits later on `src/pascard/` (`git log 7a3c8fbf..2c2700dcc -- src/pascard/`: canonical_v2.ml +42, product_compile.ml +94/−17, flagship_envelope.ml, flagship_process.ml, measurement_tools.ml, pascard.mli), so the installed binary is **not strictly a base-pin build**, and I did not rebuild (prohibited). For this artifact the reproduction is nonetheless base-pin-faithful, established by source reading at the base-pin state (working tree == base pin: no `src/pascard` commits after base, tree clean): (i) the route selector functions `looks_like_script_argument_surface` and `select_current_route` are byte-identical between `7a3c8fbf` and `2c2700dcc` (my `git show` + function-level diff); (ii) `parser.mly`, `lexer.mll`, `parse_checked.ml`, `nongoal.ml` — the files producing this diagnostic — are unchanged in the range; (iii) the base pin's new RT-P1 precheck `looks_like_legacy_surface` (product_compile.ml:581-604) returns **false** for this shell (`program Name;` followed by `plutus`, not `begin`), so the base-pin build reaches the same selector → same Menhir owner → same `PC-PARSE` diagnostic; (iv) the changed canonical_v2.ml sits on the other route branch, unreachable for a plutus-declared file.

## 7. A6 determination

**a6_confirmed = false.** Limb (b) holds: the parse failure is reproduced by me and logged
in VERIFICATION.md (§6). Limb (a) fails: the rejection does not stem from a locked-surface
form — the artifact contains no locked-register form at all (no `uses`, no typed params, no
`var`/`as`, no parenthesized `require`) — but from the unsanctioned `plutus v3` +
untyped-`params Context` + multi-line-record composition (§2 evidence: attestation grep,
probe bisect t1–t5/hyb1/hyb2, parser mechanism at base-pin source, FAM-1/LD-P2). Rubric §5:
"Never credit an artifact whose rejection stems from an unsanctioned construct."
Accordingly the artifact may **not** be recorded `accepted-pending-route`; with the F-1
correction applied it is expected to record `accepted` on an exit-0 gate.

## 8. Checks I ran (this session, exact commands)

1. `mkdir -p` this dossier; `ls` unit directory (5 language artifacts + 3 companions present).
2. `shasum -a 256` artifact + corpus `PubKey.hs` → `c3def1e0…` and `c16a63c3…` (both = expected values from the ask/SOURCE.md/header/manifest).
3. Read in full: artifact (48 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, corpus `PubKey.hs` (133 lines), REVIEW-RUBRIC.md, `sections/pascard.md`, locked fixture pascard (20 lines).
4. **Parse gate on the artifact** (the ask's named command, from the repo root) → exit 1, `42:1 [PC-PARSE] type expects 'type <Name> record field:Type …'` (§6).
5. Parse comparisons (same binary): locked fixture → exit 1 `2:5 [PASC-E2001]` (= style-guide/HARNESS baseline); all 12 canonical pascard examples (FC00 port; FC01 port/claim/refund; FC02; FC03; FC04; FC05 vault/claim/cancel; FC06; FC07) → **exit 0 ×12**; `cat -A` dumps of FC00/FC01-claim/FC01-port/FC02/FC04/FC07 for exact clause spellings.
6. Probe bisect in `/tmp/cu148-probe/` (probes t1–t5, hyb1, hyb2, fixa, fixa2, fixb) → exits as cited in §2; fixa/fixa2/fixb embed the artifact's real header :1-37 and verify both prescribed corrections exit 0.
7. Grammar/mechanism reading: `src/pascard/parser.mly` (main/program/wirth_program :1794-1868; apply_headers/PASC-E2203 :786-900; nl/headers/record_type_intro/header :2076-2180; param_specs :2192-2200; schema_fields :2273-2294), `src/pascard/lexer.mll` (keyword table :20-106 — `owner` is not a keyword; token_mode/NEWLINE/SEMI :128-160; `let token = token_mode false` :251), `src/pascard/parse_checked.ml` (:300-360 Menhir entry + diagnostic codes), `src/pascard/product_compile.ml` (:499-542 selector, :581-604 legacy precheck, :617-624 select_current_route, :767-785 parse_source), `src/pascard/pascard_main.ml` (:120-128 cmd_parse); `grep -rn "PC-PARSE" src/pascard/`, `grep -rn "type expects" src/pascard/` (sole producer parser.mly:2140).
8. Binary/pin freshness: `ls -la` + `readlink` install symlink; mtimes of `_build/default/src/pascard/parser.ml` and exe; `git log -1 -- src/pascard/parser.mly` (7a3c8fbf, Sep 13); `git log --oneline 2c2700dcc..HEAD -- src/pascard/` (empty); `git log --oneline 7a3c8fbf..2c2700dcc -- src/pascard/` (5 commits) + `git diff --stat`/function-level `git show` diff of that range (O-4); `git cat-file -t` + `git merge-base --is-ancestor` for the base pin; `git status --porcelain src/pascard/ test/family/locked_fc01/ examples/family/contracts/` → clean.
9. Attestation grep `plutus` across all FC pascard examples + fixture → FC07:2 and fixture:3 only (§2.1).
10. Authority-chain hashes: `shasum -a 256` locked fixture (`3a8ae2ce…` = plan:180 pin) and PHASE8-DESIGN-ACTIONS.html (`454ed2ab…` = plan:46,178 pin); Phase 8 text extraction (python, read-only) → FAM-1 ("no token-based routing"; "No public compile path performs token-based route selection"), LD-P2 ("declarations never select a route"; supplemental `type … = record … end;` fragment), LD-P3, PasCard locked-program text.
11. Corpus checks (read-only): catalogue row CC-0148 (`catalogue/tables/contract_catalogue.jsonl` — "plutus-apps use case — PubKey", "Script purpose: Spending", "Plutus / era: Legacy Plutus stack"); manifest row for `plutus-use-cases/src/Plutus/Contracts/PubKey.hs` (`manifest/contract-files.jsonl` CF-0011036 — repo/commit/path/sha256 all = header/SOURCE.md); pinned snapshot `LICENSE` head → "Apache License Version 2.0"; `licenses/IntersectMBO/plutus-apps/dbafa0ffdc1b/` exists.
12. Plan greps: shared ABI pin lines (:54-55, :338) for O-1; era mentions.
13. Sibling context: program shells of CU-005/017/019/029/032/041/084/112/201 pascard artifacts (`sed -n '/^program/,/^end\./p'`); CU-032 VERIFICATION.md pascard block; CU-032 pascard REVIEW.md (read **after** my own analysis; context only, every load-bearing claim above is my own run/read).
14. `shasum -a 256` of the three companions + rubric + style guide for SHA256SUMS; wrote this REVIEW.md and SHA256SUMS (my only repo writes).

## 9. What I did NOT check

- No build of any kind (`dune build`/`make` prohibited): the parse reproduction uses the installed binary; base-pin equivalence for this file is argued from source reads (O-4), not from a base-pin build.
- No compile/UPLC emit/eval/cost measurement of the artifact (parse gate only — the ask's named check).
- No re-parse of sibling units' artifacts (only CU-148's; sibling shells were read, CU-032's recorded diagnostic read from its VERIFICATION.md).
- The other four language artifacts of CU-148 (out of scope — this review is the pascard cell).
- Lane-internal actions ("Provenance verified by lane: yes", "parse gate NOT run by lane") are unverifiable from the repo; I audited only their checkable content.
- Campaign ledgers (`campaign.lock.json`, `coverage.jsonl`, `review-log.jsonl`, `units.jsonl`, `catalogue-map.jsonl`, STATUS.md) — not read, not written (hard law); the controller owns A11/A12 booking of this verdict.
- The locked-surface migration dossier beyond `plutus-v3-abi-pin.json` (read for O-1) — not audited.
- Whether the post-migration route will accept the current hybrid shell (moot under F-1: the prescribed corrections parse on today's route).

## 10. Verdict

**REVISE** (round 1 of ≤2, plan L-5) — blocking F-1 (class 2) with the two exact,
exit-0-verified corrections of §2; quality F-2 (class 3) resolved by the same edit;
advisories O-1…O-4 for the controller. **a6_confirmed = false** — the artifact may not be
recorded `accepted-pending-route`; after correction it should gate exit 0 and record plain
`accepted`. Classes 1, 4, 5 and the recorded data of class 6 pass. A fresh revise lane
takes this REVIEW.md as its notes; the original authoring lane is never resumed (L-5).
