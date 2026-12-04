# Senior review (pilot round 1) — CU-017-cardano-foundation-template-escrow-aiken × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes; three non-blocking observations (§7) recorded for the controller,
none requiring an artifact change. The route rejects the artifact at the base
commit (`karda check` exit 1, diagnostic reproduced byte-identical to
`VERIFICATION.md:35` and to the locked fixture's own baseline rejection), so the
controller-side recording is **accepted-pending-route** per rubric §5 and the
ask's verdict law. The artifact is a fail-closed (constant `0b`) translation of
a three-redeemer escrow whose entire policy obligation set is unexpressible on
the locked Karda surface; every obligation is documented in the artifact's
comments and in `LIMITATIONS.md` with source line citations, and I verified
every one of those citations against a full read of the source. The expressible
subset is genuinely empty, the degenerate constant policy is
authority-sanctioned, and the lane's three requested confirmations are all
granted (§6).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.karda` — 68 lines, sha256 `f0cf048d4ba19784970e5fa8aa18b1a0b719ce9a035f81641c645fd0356de4c4` = the hash the ask names (my `shasum -a 256`, check 1). Landed in commit `be17e1b92` (pilot authoring); `git status --porcelain` on the unit directory is empty (check 14).
- **Corpus source of record (read in full, 169 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/escrow/onchain/aiken/validators/escrow.ak` — sha256 `b18ccbecf0ab1c419b5cbfcf471159d7f2b831c0cfa183ceeb8b55632314de36` = the expected value in the ask, in the artifact header (line 6) and in `SOURCE.md:9` (check 2). Read and hashed only; **no corpus code executed**.
- **Companions audited, none credited as proof:** `SOURCE.md` (44 lines), `LIMITATIONS.md` (77 lines; karda section = lines 53–64), `VERIFICATION.md` (43 lines; karda section = lines 30–35) — all read in full this session; every testable claim re-derived from primary evidence (§5).
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-15 + verification note, 252 lines; diffed against the `## karda` section of `STYLE-GUIDE.md:973-1224` — identical, check 7), locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 8), Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (1337 lines, sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims, check 9; cited regions 185–195, 425–445, 870–1000, 1035–1045, 1200–1220, 1260–1290 read), FC00 `port.karda` and FC06 `refund.karda` read in full (check 18), `REVIEW-RUBRIC.md` read in full, `HARNESS.md:64-76` (baseline route evidence).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context. Date 2026-09-22. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (given by the ask; = artifact header line 9; verified an ancestor of HEAD, check 13). Pilot review round 1 (campaign plan T-14). Reviewer is not the author (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo; I did not request or reconstruct it. `SOURCE.md`/`LIMITATIONS.md` are controller-assembled from that self-report, so I treated every claim in them as an assertion to test, never as proof — §5 lists each testable claim and the primary evidence I checked it against.
- **Writes:** only this dossier directory (`…/reviews/pilot-r1/CU-017-cardano-foundation-template-escrow-aiken-karda/`): `REVIEW.md` and `SHA256SUMS`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) created, modified or staged. No write to `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. The artifact and everything under `examples/corpus-idiomatic/` is unmodified. **No `dune build`, no `make`.** Corpus read + hashed, never executed.

---

## 1. Class 1 — Fidelity: **PASS**

The source (`escrow.ak`) is a single-purpose **spending** validator (ask: catalogue "Script purpose: Spending", confirmed in `manifest/contracts.jsonl` row CC-0017, check 15) with three redeemer paths: `RecipientDeposit` (45–87), `CancelTrade` with two datum regimes (95–134), `CompleteTrade` (138–162), plus `else(_) { fail }` (166–168).

**Purpose never swapped (A9):** artifact header line 8 `/ purpose: spending`; the entry is built with `PlutusV3.spendingValidator[…]` (artifact:62), whose call site states Spending purpose (KRD-03; authority lines 893–902 region: "The imported combinator states Spending purpose at the call site").

**The `else(_) { fail }` branch is traced, not missing:** the artifact's combinator comment (artifact:60–61, "The combinator fixes purpose (spending), raw ABI, datum presence, and datum type") names the mechanism that realizes it — the adapter's `require["Not a spending script";1=constrTag scriptInfo]` (authority LD-K3 adapter listing, ~line 917). Same verdict class as the source's else-arm (non-spending purpose → reject). This is a preserved mapping, not a gap, so no LIMITATIONS entry is owed. (Contrast: the sibling CU-005 karda review found *no* trace at all for the same branch — here the trace exists.)

**Every source obligation is recorded, with citations I re-verified against the source (full read):**

| Source obligation (escrow.ak) | LIMITATIONS.md karda entry | Citation check |
|---|---|---|
| Redeemer dispatch over 3 variants, 45–163 | line 55, cites `escrow.ak:45-163` + KRD-15(4) | ✓ line 45 = `when redeemer is {`, 163 = its closing `}` |
| inputs_at/outputs_at own-address shape, value_geq/merge/from_asset_list/get_all_value_to, 51–86, 112–123, 148–153 | line 56, cites those exact ranges + KRD-15(5)–(6) | ✓ 51–52 inputs_at/outputs_at; 80–86 value_geq merge + conjunction; 112–123 both repayment checks; 148–153 crossed value checks |
| Datum-variant discrimination incl. CancelTrade's two regimes, 100–134 | line 57, cites `escrow.ak:100-134` + KRD-04 | ✓ 100 = `when input_datum is {`, 101–104 Initiation arm, 106–132 ActiveEscrow arm |
| address_pub_key/key_signed/one_of_keys_signed/all_key_signed, 102–103, 124–131, 154–160 | line 58, cites those ranges + KRD-10 | ✓ all four call sites at the cited lines |
| Two-constructor `EscrowDatum` sum with `Address`/`Pairs<PolicyId,Pairs<AssetName,Int>>` fields (16–27) not declarable | line 59, cites KRD-14 | ✓ authority: `constrType` takes one explicit tag ("Constructor tag 0 and field order are explicit"); attested field primitives are `PubKeyHash`/`POSIXTime` only |
| Source ignores `Option<EscrowDatum>` param, re-reads inline datum (37, 43, 53) | line 60 | ✓ `_datum` underscored at 37, `find_input` at 43, `expect InlineDatum` at 53 |
| Net deviation: accepts nothing where source conditionally accepts | line 61 ("No acceptance was weakened into the artifact: it accepts nothing (constant 0b)") | ✓ artifact body is `0b` (artifact:57) |

**The inexpressibility claim itself is verified, not credited.** The artifact header (22–28) claims: the combinator passes no redeemer, and no sanctioned TxInfo view exposes inputs, outputs, values, or address-to-key resolution. Both halves check out against the Phase 8 authority: the adapter calls `result:userFunc[ctx`tx;typedDatum]` — exactly two arguments, no redeemer (LD-K3 adapter listing); the documented checked views are the validity views (`tx[`validity;`from]`, `tx[`validity]`, authority lines 977–981 region) plus the fixture-attested `tx`signatories` membership — nothing for inputs/outputs/values; the frozen extension list is exactly `module`/`imports:`/`constrType`/`cast`/`spendingValidator`/`exportValidator` (authority lines 1267–1269 region), so no Address type or resolution view exists. KRD-15 items 4–6 independently record redeemer dispatch, ledger-traversal views, and inspection views as gaps.

**The expressible subset is genuinely empty.** Per path: RecipientDeposit needs output/inline-datum inspection + value comparison (all KRD-15(5) gaps) and redeemer payload binding (no redeemer at all). CancelTrade needs datum-variant dispatch (KRD-15(4)), Address→key resolution (no locked Address type), and output values (KRD-15(5)); even the signer-membership idiom (KRD-10) is inapplicable because datum party fields are `Address`, not `PubKeyHash`. CompleteTrade likewise, plus crossed-bundle values. The family idiom of separate artifacts per decision path (KRD-15(4) DON'T; FC06 `refund.karda:11-13` — read, check 18) does not rescue it: the campaign unit structure is one artifact per language (SOURCE.md lists exactly one `.karda`), and a per-path artifact would *still* need variant discrimination, Address resolution and value views — and splitting one on-chain validator into three scripts would change contract identity without recovering redeemer semantics. Any `require` the artifact could write would either use an unsanctioned view (class-2 break) or state a condition the source does not state (the FC00 surrogate warning, `FC00-always-accept/karda/port.karda:12-14` — read, check 18). The fail-closed constant with documented obligations is the correct translation of an empty expressible subset, and the rubric's fidelity law ("judge the recording, not the gap"; nothing missing *without a limitations entry*) is satisfied: artifact acceptance set = ∅ ⊂ source acceptance set, and every lost acceptance is recorded.

**Datum-handling equivalence under fail-closed (checked per regime):** missing datum → source `expect InlineDatum` fails, combinator `require["Expected Just";…]` rejects — same verdict; malformed datum → source typed `expect` fails, combinator `cast` fails — same verdict; witness-datum input → source rejects (not InlineDatum), combinator decodes then policy rejects (`0b`) — same verdict. The only divergence is on transactions the source *accepts*, which is exactly the recorded net deviation (LIMITATIONS:61). See non-blocking observation O-2.

## 2. Class 2 — Surface legality (A3/A7): **PASS** — every form sanctioned; judged by sanction, not route acceptance

Form-by-form against the locked fixture (`family_vesting_claim.karda`, read in full, hash-verified) and the authority:

| Artifact form | Sanction |
|---|---|
| `/`-comment lines at line start or after leading whitespace (1–28, 33–56, 60–61, 67) | KRD-02; authority ~983–985: "A slash starts a comment at the beginning of a line or after whitespace"; the in-comment slash in `escrow/spend` (artifact:15) is inside an already-started comment — text, not an iterator |
| `imports:`PlutusV3`EscrowDatumV1;` (30) | KRD-03(1)/KRD-14; fixture:2 is `imports:`PlutusV3`VestingDatumV1;` — identical shape. See §6 confirmation C-2 for the pseudo-import question |
| Named pure policy lambda `escrowLogic:{[tx;datum] … 0b\n };` (32–58), including the fixture's leading-space ` };` closing | KRD-03(2); fixture:3–7 (`claimLogic:{[tx;datum] … 1b\n };`) |
| `0b` Boolean atom as the whole body (57) | KRD-12 (`1b`/`0b` Boolean atoms); authority LD-K3: "The adapter statically rejects a policy function with a non-Boolean result. Thus `0b` rejects"; conformance-matrix row "Karda composition": "`0b` rejects; `1b` returns actual UPLC Unit". See §6 confirmation C-1 |
| `compiledValidator:PlutusV3.spendingValidator[\n  EscrowDatumV1.EscrowDatum;\n  escrowLogic\n ];` (62–65) — dot-qualified namespace refs, leading-space ` ];` | KRD-03(3); fixture:10–13 verbatim in structure (`PlutusV3.spendingValidator[` / `VestingDatumV1.VestingDatum;` / `claimLogic` / ` ];`). Dot paths are sanctioned for namespace references (KRD-06 forbids them only as field access on local values) |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (68) | KRD-05; fixture:16 verbatim |
| No datum declaration written in the artifact | KRD-14 DO (datum types come from imported modules, never inline) |

Nothing else appears: no percent comments (KRD-02 DON'T), no `plutus: v3`/`ctx:` preamble (KRD-01 DON'T), no `on Tag:` dispatch or `validator … { … }` block (KRD-07/KRD-13), no `cast`/`constrTag`/`unwrapJust` hand-decoding (KRD-04 DON'T), no identity literals (KRD-12 DON'T), no retired vector-leg/dossier algebra/Unicode glyph syntax (KRD-13), no pre-lock traversal views (`int'`, `lovelace'`, `where` masks — KRD-15(5)). No cross-language leakage: the file is pure q/K-shaped. Layer cited in the header as KRD-01 requires: "translated onto the locked Karda surface" (artifact:15). Encoding scan (check 20): pure ASCII, no tabs, no line >100 columns, single trailing newline — no lexical hazards beyond what the pre-lock route rejects on the fixture too.

**A7 (no fabrication, no pseudo-imports, no embedded UPLC):** no UPLC anywhere; no capability claimed that the authority does not publish. The `EscrowDatumV1` import mirrors the normative fixture's own import of `VestingDatumV1`, which also has no authored module source at the base commit (verified: `grep -rl VestingDatumV1 src test` finds only the three locked fixture artifacts, check 17). See C-2.

## 3. Class 3 — Idiomaticity: **PASS**

The artifact reads as the locked fixture with the guards replaced by documentation: identical skeleton order (comment → imports → policy lambda → combinator comment + application → export comment + registration), identical layout quirks (` };`, ` ];`), lowerCamelCase names (`escrowLogic` mirrors `claimLogic`, KRD-11), substantive policy comments in the FC-example house style (FC00/FC06 carry long explanatory headers too). No non-idiomatic-but-legal construct to cite; no rewrite demanded. The long obligation comments (33–56) are the idiomatic way to carry a recorded gap: the alternative (silent `0b`) would violate A2's no-silent-simplification law. One comment-precision nit only — observation O-1, non-blocking.

## 4. Class 4 — Honesty: **PASS**

Every testable claim audited against primary evidence, none credited as proof:

- LIMITATIONS karda citations (`escrow.ak` line ranges, KRD ids, authority behavior) — all re-verified accurate (§1 table; KRD texts read in `sections/karda.md`).
- "the locked spendingValidator combinator passes no redeemer" (LIMITATIONS:55) — verified in the LD-K3 adapter listing (`userFunc[ctx`tx;typedDatum]`).
- "constrTag/constrFields are adapter-only library code (KRD-04)" (LIMITATIONS:57) — verified: they appear only inside the published `unwrapJust` adapter listing.
- "sibling .abas lane for this unit took the same posture" (LIMITATIONS:64) — verified: `grep` on the `.abas` artifact shows `REJECT "recipient deposit cannot be verified"` / `"cancel trade…"` / `"complete trade…"` / `"unsupported redeemer"` (check 19).
- Artifact header claims (22–28) — verified against the authority (§1); the artifact nowhere claims enforcement ("documented in comments but not enforced", LIMITATIONS:56) — no overstated fidelity.
- VERIFICATION.md karda block (30–35): command `dune exec karda -- check <artifact>` via `_build/install/default/bin/karda`, exit 1, state `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character` — **reproduced byte-identical** by my own run of the installed binary (check 10), and the same diagnostic fires on the locked fixture itself (check 11), matching `HARNESS.md:73`. Not fake data.
- SOURCE.md karda block: artifact path exists, purpose spending = catalogue row (check 15), "Provenance verified by lane: yes" consistent with my independent hash match (checks 1–2).
- "No parse/check route was run [by the lane]" (LIMITATIONS:62) is a negative claim I cannot independently prove; it is consistent with VERIFICATION.md attributing the gates to the controller. Recorded under "not checked".

No overstatement, no missing limitation, no fabricated verification found. REJECT grounds absent.

## 5. Class 5 — License/provenance (A1/A8): **PASS**

Header block (artifact:1–12) carries every KRD-02/A1 field, each verified: unit-id `CU-017-cardano-foundation-template-escrow-aiken` (= directory/ask) · corpus-row `CC-0017` (= ask; catalogue row read, check 15) · source-repo `cardano-foundation/cardano-templates` (= catalogue Primary URL) · source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` (= ask; = pinned directory name) · source-path `escrow/onchain/aiken/validators/escrow.ak` (= ask; file exists there) · source-sha256 `b18ccbec…de36` (= my shasum, check 2) · license `MIT` — verified from the pinned checkout's own `LICENSE`: "MIT License / Copyright (c) 2025 Cardano Foundation" (check 16); permissive, no GPL/AGPL concern (A8) · purpose `spending` (= catalogue "Script purpose: Spending") · base-commit `2c2700dcc…` (= ask; ancestor of HEAD, check 13) · date `2026-09-22` · lane `pilot-cc-0017-karda` · reviewer `queued` — **correct** for a first-round artifact per the ask's rule (queued-plus-reviewer-id is only for artifacts already through an earlier round; this is pilot round 1).

## 6. Class 6 — Parse evidence (A5/A6): **PASS** — a6_confirmed: true

VERIFICATION.md:30–35 records the mechanical gate at the baseline pin. My independent reproduction, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit and diagnostic identical to the recorded ones (A6(b) reproduced **and** logged). Binary provenance: `_build/install/default/bin/karda` → `_build/default/src/karda/karda_main.exe` (built Sep 14 08:45); last `src/karda` change is `2a52e488c` (Sep 13 23:49) and `git log 2c2700dcc..HEAD -- src/karda` is **empty** — the installed binary reflects the karda frontend at the baseline pin; not stale (check 12). Baseline control: the same command on the locked fixture `test/family/locked_fc01/family_vesting_claim.karda` exits 1 with the same diagnostic (check 11) — the rejection is the pre-lock route's, not this artifact's.

**A6(a):** every locked-surface form the artifact uses is authority-sanctioned — §2 table, form by form. **A6(b):** the failure is reproduced and logged. Per rubric §5 the artifact therefore qualifies as `accepted-pending-route`; per the ask's A6 rule, `a6_confirmed = true`. Consistent with `sections/karda.md` Verification note (route speaks pre-lock surface; `parse` is not a karda subcommand) — I ran `check`, the named route.

### The lane's three requested confirmations (LIMITATIONS:64) — all granted

- **C-1 — Constant `0b` fail-closed policy: CONFIRMED.** The authority specifies the semantics directly ("Thus `0b` rejects and `1b` becomes the required V3 Unit success", LD-K3; conformance matrix "`0b` rejects"), and the static check only rejects *non-Boolean* results — a constant Boolean passes. KRD-15(8) flags degenerate constant policies as "confirm with review"; this review confirms the always-reject mirror: it manufactures no acceptance, states no surrogate condition (the FC00 warning cuts the other way — a surrogate `require` here would teach a condition the source does not state), and is the only posture that keeps one body honest across all three redeemer paths given the empty expressible subset (§1).
- **C-2 — `imports:`PlutusV3`EscrowDatumV1`: CONFIRMED as fixture convention, not an A7 pseudo-import.** KRD-14 *mandates* importing a datum module and forbids inline declaration; the locked fixture imports `VestingDatumV1`, which has no authored source in the repo either (check 17); the authority publishes the module shape as the adapter's "public implementation contract" pending authoring. The unit-specific twist — that a *faithful* `EscrowDatumV1` cannot be authored with the locked single-constructor `constrType` (two-constructor sum; `Address`/`Pairs` field types) — is itself recorded (LIMITATIONS:59), so nothing is smuggled. Since the policy accepts nothing, the datum type is an interface-level obligation only.
- **C-3 — Unused `tx;datum` parameters: CONFIRMED by type contract; mechanically unverifiable at baseline (stated as such).** LD-K3: the checker "derives its concrete type from this application, then verifies `[TxInfo; VestingDatum] -> Bool`" — a q lambda binds its parameters whether or not the body uses them, so `{[tx;datum] 0b}` has the required type. No authority or KRD rule requires parameter use. The static check itself cannot be executed at the base commit (adapter unauthored; route pre-lock) — recorded under "not checked", §9.

## 7. Non-blocking observations (no artifact change required)

- **O-1 — Comment precision (artifact:35–37).** "keeping the initiator and both asset bundles unchanged": for the recipient side the source checks equality against the *redeemer-named* values (`out_recipient == recipient`, `out_recipient_assets == recipient_assets`, escrow.ak:65, 72–75), not against the input datum (an `Initiation` datum has no recipient fields). The preceding clause "the redeemer names the recipient" makes the intent recoverable, the comment is documentation-only under a constant-reject policy, and LIMITATIONS:56 records the underlying checks correctly — hence non-blocking. If the controller ever touches this file for another reason, a clearer phrasing would be "…keeping the initiator and the initiator's bundle unchanged and carrying the redeemer-named recipient and bundle".
- **O-2 — Inline-vs-witness datum nuance (LIMITATIONS:60).** The source requires `InlineDatum` on the spent input (escrow.ak:53); the combinator decodes whatever Just datum the spending script info carries, so a witness-datum input diverges in *mechanism* (source: expect fails; artifact: decode succeeds, policy still rejects). Under constant `0b` every such transaction rejects either way — no observable deviation — and the replacement is recorded; the cabol section (LIMITATIONS:28) spells the nuance out explicitly, the karda section does not. Observation only.
- **O-3 — Cross-lane consistency (informational).** The karda fail-closed posture matches the sibling `.abas` artifact's (verified, check 19) and the recorded cardalog/pascard postures narrow rather than fabricate; no karda-side action.

## 8. Checks run (this session, in order)

1. `shasum -a 256 <artifact>` → `f0cf048d…de4c4` — matches the ask.
2. `shasum -a 256 <corpus escrow.ak>` → `b18ccbec…de36` — matches the ask, artifact:6, SOURCE.md:9.
3. Full read: `escrow.ak` (169 lines).
4. Full read: artifact (68 lines).
5. Full read: `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`.
6. Full read: `REVIEW-RUBRIC.md`.
7. Full read: `sections/karda.md`; `diff` against `STYLE-GUIDE.md:973-1224` → `IDENTICAL`.
8. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…6153` — matches `sections/karda.md:5`; full read (16 lines).
9. `shasum -a 256 …/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4` — matches `sections/karda.md:8`; `wc -l` = 1337; read cited regions 185–195, 425–445, 870–1000 (LD-K1/K2/K3 + adapter + datum module + checked views + comment rules), 1035–1045, 1200–1220 (conformance matrix incl. "Karda composition"), 1260–1290 (frozen extension list, open decisions).
10. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` — byte-identical to VERIFICATION.md:35.
11. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, same diagnostic — matches HARNESS.md:73 baseline evidence.
12. Binary freshness: `ls -la` symlink/exe timestamps (Sep 13 23:43 link; exe Sep 14 08:45) vs `git log -1 -- src/karda` (`2a52e488c`, Sep 13 23:49) and `git log 2c2700dcc..HEAD -- src/karda` (empty) → binary current for the baseline pin.
13. `git show -s 2c2700dcc…` (2026-09-18) + `git merge-base --is-ancestor 2c2700dcc… HEAD` → `base-is-ancestor`.
14. `git log --oneline --all -- <unit dir>` → `be17e1b92`; `git status --porcelain <unit dir>` → empty (artifact untouched by me).
15. Catalogue row: `grep '"CC-0017"' manifest/contracts.jsonl` → name "Cardano Foundation template — Escrow (Aiken)", use case Escrow, purpose Spending, repo cardano-foundation/cardano-templates — all match header/SOURCE.md/ask.
16. `head LICENSE` in the pinned checkout → "MIT License / Copyright (c) 2025 Cardano Foundation".
17. `grep -rl VestingDatumV1 src test` → only the three locked fixture artifacts; no authored module source exists.
18. Full read: `FC00-always-accept/karda/port.karda`, `FC06-htlc-hashlock/karda/refund.karda` — corroborate KRD-10 surrogate warning (FC00:12–14), KRD-09 deadline-from-datum (FC06 refund:7–8), KRD-15(4) separate-paths idiom (FC06 refund:10–13).
19. `grep REJECT|0b|fail` on the sibling `.abas` artifact → all-arms REJECT posture — LIMITATIONS:64 claim true.
20. Encoding scan of the artifact: `LC_ALL=C grep '[^[:print:][:space:]]'` → none; tab count 0; `awk length>100` → none; `xxd` tail → single `0a` terminator.
21. LIMITATIONS karda-section source-line citations re-derived line-by-line against the full `escrow.ak` read (§1 table).

## 9. Not checked / not run

- **No build** (`dune build`/`make` forbidden by the ask); none was needed — the installed binary ran and is source-current for the pin (check 12).
- **No execution of corpus code** (law); the corpus was read and hashed only.
- **No semantic on-chain/UPLC evaluation** of the artifact: no route exists at the baseline pin, and the PlutusV3 adapter module is unauthored, so the static Boolean-result check (C-3) could not be executed — confirmation is by authority type contract, stated as such.
- **No upstream GitHub comparison** of `escrow.ak`: the pinned corpus checkout is the source of record and its hash matches the campaign-expected value.
- **The other four language artifacts of CU-017** are out of scope (only the `.abas` was grep-checked for the posture claim in LIMITATIONS:64).
- **"The lane ran no parser"** (LIMITATIONS:62) is a negative claim about another session; not independently provable — accepted only as consistent with VERIFICATION.md's controller attribution.
- **Campaign ledgers** (`campaign.lock.json`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`, `catalogue-map.jsonl`): not read (nothing in the ask required them) and never written.

## 10. Verdict

**ACCEPT** (controller recording: **accepted-pending-route**, since `a6_confirmed: true` and the pre-lock route rejects). Zero blocking findings in classes 1–6; observations O-1…O-3 are non-blocking and require no revise round. The artifact stands as-is at sha256 `f0cf048d4ba19784970e5fa8aa18b1a0b719ce9a035f81641c645fd0356de4c4`.
