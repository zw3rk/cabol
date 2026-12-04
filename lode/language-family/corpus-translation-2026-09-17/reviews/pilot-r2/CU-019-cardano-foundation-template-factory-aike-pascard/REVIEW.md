# Senior re-review (pilot round 2, FINAL) — CU-019-cardano-foundation-template-factory-aike × pascard

**VERDICT: ACCEPT** — **a6_confirmed: false** (A6 not engaged: the gate is clean),
**parse_clean_confirmed: true**. Coverage is to be recorded as plain **`accepted`**
(route-clean, not `accepted-pending-route`).

All six round-1 corrections (F-1…F-6) are applied — F-1/F-2 exactly as prescribed
(the revised program text is byte-identical to the round-1 dossier's T3-verified
target), F-3 re-recorded truthfully by the controller, F-4/F-5/F-6 folded in with
accurate wording and citations. All six rubric classes pass on the revised bytes.
Nothing is fabricated or overstated; no REJECT or last-round-REVISE trigger fires.

## 1. Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh,
  fresh context; date 2026-09-23; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified this session:
  `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` field
  `campaign_base_commit`, file sha `14fea174…` = round-1 pin).
- Pilot **re-review round 2** (campaign plan L-5: revise round 1 of ≤2 consumed;
  this is the final round for this artifact). Reviewer is not the author (plan I-6/L-5);
  the round-1 reviewer was a different spawn (its dossier is an input, not my work).
- Bias control: the translator's self-report was not requested or reconstructed.
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as claims against the
  pinned corpus source and the route; none was credited as proof.
- Repo state during review: HEAD `1554b07912d4543483148e340ef2c6b3c948974e`;
  `git status --porcelain examples/corpus-idiomatic src/pascard` → empty (clean).
- Writes: only this dossier directory (`REVIEW.md`, `SHA256SUMS`). No ledger, `src/`,
  `test/`, `examples/`, `Makefile`, migration-dossier, or corpus file was created,
  modified, or staged. Corpus read and hashed only, never executed. No `dune build`,
  no `make`; all parse runs used the pre-existing `_build/install/default/bin/pascard`
  (sha `23f1a433…` = the same binary round 1 pinned). The round-1 artifact bytes were
  extracted with read-only `git show` into `/tmp` for diffing (outside the repo).

## 2. Inputs (all hashed in SHA256SUMS)

- **Revised artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.pascard`
  — 45 lines; my `shasum -a 256` = `f989ee7b42fda580ac03e040358a78c5be7a44ebfe067ae99a1fa936c91948f4`
  = the ask's recorded value. Revised by commit `2a316f449` ("pilot revise round 1
  (L-5)"); `git log` on the file shows exactly two commits (authoring `be17e1b92`,
  revise `2a316f449`).
- **Round-1 dossier:** `reviews/pilot-r1/CU-019-…-pascard/REVIEW.md` (read in full;
  sha `ed8f3df8…`) and its SHA256SUMS pins; round-1 artifact bytes recovered via
  `git show be17e1b92:<path>` — sha `3aeb209a…` = the round-1 pin (diff basis, §3).
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/onchain/aiken/validators/factory.ak`
  — read in full (68 lines); my sha = `da24a7a4…` = artifact header `source-sha256`
  = round-1 pin. Also re-hashed and read: `tests/factory_test.ak` (`cf92647f…`),
  `aiken.toml` (`d0ed4d57…`), repo-root `LICENSE` (`8e789817…`).
- **Companions audited:** unit `SOURCE.md` (unchanged since round 1: sha `ae50eb28…`
  = round-1 pin), `LIMITATIONS.md` (revised: `385d53d9…`), `VERIFICATION.md`
  (regenerated 2026-09-23: `f6ffe7b5…`).
- **Authorities (all sha-identical to round-1 pins — unchanged since):**
  `sections/pascard.md` (PAS-01…PAS-15 + parse-gate note), `REVIEW-RUBRIC.md`,
  `WORK-ORDER-TEMPLATE.md` §7 (header keys/order; `reviewer: queued` lane law),
  `HARNESS.md` (gate command + fixture baseline `pascard :2:5 [PASC-E2001]`),
  locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard`, canonical
  examples FC02/FC04/FC07 (read in full; the three that attest every form the revised
  artifact uses), Phase 8 `PHASE8-DESIGN-ACTIONS.html` (hash-verified unchanged;
  round 1's FAM-2/LD-P3 analysis of the const spelling stands on an identical file),
  campaign plan `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` (A1 field list
  :271-273, L-5 :253-256, T-15 :379-381).

## 3. Round-1 correction audit (each blocking/advisory finding vs the revised bytes)

Diff basis: `git show be17e1b92:<artifact>` (sha `3aeb209a…` = round-1 pin) vs the
revised file (sha `f989ee7b…`). The diff touches only (a) the header prose and
(b) the program block; the twelve header keys are unchanged.

**F-1 (blocking, register-mixed header) — APPLIED EXACTLY.**
The `plutus v3` clause is deleted; `params Context` now precedes `purpose spending`
(artifact:38-39 — the attested FC04:2-3 order); the era moved into provenance prose
("Plutus V3 era", artifact:2), which F-1 explicitly allowed and which the pinned
`aiken.toml:4` (`plutus = "v3"`) attests. The revised program block (artifact:37-45)
is **byte-identical to the round-1 dossier's T3-verified corrected text** (r1 §6).
Mechanical confirmation: parse exit 0 (§5).

**F-2 (blocking, single-constructor enum + case) — APPLIED EXACTLY.**
`type FactoryAction = (CreateProduct);` and the `case Context.Redeemer of /
CreateProduct: begin … end / end` wrapper are gone; the policy is the two direct
`require` guards (artifact:42-43 — the attested FC02/FC04 shape). The prescribed new
LIMITATIONS entry exists at LIMITATIONS.md:85 with every prescribed element:
≥2-constructor rule (PASC-P5-E016), no sanctioned tag-predicate form (PAS-13 attests
only Sha256/Message), CreateProduct tag check dropped with source citations
(factory.ak:17-19, :30 — both verified against the source), "the artifact discriminates
no redeemer shape". The mechanically-false header claim ("what remains is the
single-action CreateProduct dispatch") is corrected: the header now says the redeemer
tag itself is a dropped capability gap and "What remains is the owner signature and
the exactly-one-token mint guard" (artifact:12-17) — accurate against the body.

**F-3 (class 6, controller-side state label) — APPLIED.**
VERIFICATION.md (regenerated 2026-09-23, per its own header line 3) records for
pascard: command `dune exec pascard -- parse <artifact>` (via the installed binary),
`exit: 0`, `mechanical state: parsed-clean`, diagnostic
`name: CardanoFoundationTemplateFactory | params: [Context] | body: [require; require; accept]`
— I reproduced all three lines byte-for-byte (§5). The mischaracterized
`parse-rejected-route-prelock` label is gone from the pascard entry, no A6 credit is
claimed for it, and the file's law note (lines 5-7) now states the correct rule
(parsed-clean recorded as such; A3 sanction is the reviewer's call). The other four
language entries in that file are outside this artifact's verdict.

**F-4 (wording, fail-open imprecision) — APPLIED.**
LIMITATIONS.md:88 now states both readings exactly as prescribed: "fail-closed as
shipped (SignedBy over the 56-zero placeholder owner is unsatisfiable by any real
signature until substitution) and fail-open relative to the source once the real owner
is substituted", with the concrete spoofing scenarios. Accurate against the artifact
(artifact:40 placeholder, :42 SignedBy).

**F-5 (`find_input` not named) — APPLIED.**
LIMITATIONS.md:84 now names `find_input(inputs, oref)` with the factory.ak:32 citation
(verified against the source line) and the cabol section's "structural binding" framing,
as prescribed.

**F-6 (advisory, test-citation precision) — APPLIED.**
LIMITATIONS.md:91 uncertainty 1 now attributes correctly: `factory_spend_valid :114`
with `mint(True, 1, ...) at :122` and `factory_spend_without_mint_fails :136` for the
factory spend, and the quantity-2 path `factory_create_product_wrong_quantity :90-112`
with `mint(True, 2, ...) at :94` as exercising the **product** policy — every line
number and identifier verified by me against `factory_test.ak` (154 lines, sha
`cf92647f…` = round-1 pin). Uncertainty 2 additionally records the revise history
honestly (constructs removed after the review showed E016/E017 and the register-mix
unparseability; lane ran no parser; parse conformance is the controller's gate).

**F-7 / F-8 (controller advisories) — no artifact change required; status unchanged.**
License duality disclosure is still accurate (repo-root LICENSE verified MIT,
"Copyright (c) 2025 Cardano Foundation"; `aiken.toml:5` `license = "Apache-2.0"`;
LIMITATIONS.md:91 uncertainty 4 discloses it). Program-name convention is still
unpinned (`waves/` holds only W0-pilot-selection.md); `CardanoFoundationTemplateFactory`
remains within PAS-14's "derive from the unit slug in PascalCase" latitude. F-9
(fleet-wide pascard convention) is the controller's campaign-level item; the revise
commit's stat shows sibling pascard artifacts were corrected in the same commit — not
examined (independence), outside this verdict.

## 4. Per-class re-scoring on the revised bytes

### Class 1 — Fidelity: PASS

Full re-trace of `factory.ak` (sha-identical to round 1) against the revised artifact
+ LIMITATIONS pascard section; every citation line-verified this session:

| Source (factory.ak) | Disposition | Evidence |
|---|---|---|
| `validator factory(owner, factory_marker_policy)` (:21) | owner → disclosed 56-zero placeholder `const` (artifact:40 — counted: exactly 56 hex zeros); marker policy not representable | LIMITATIONS:86, :87; header:17-21 |
| `FactoryRedeemer { CreateProduct {…} }` (:17-19), tag decode (:30) | tag check dropped — capability gap, recorded per F-2 | LIMITATIONS:85 (citations :17-19, :30 verified) |
| `expect Some(own_input) = find_input(inputs, oref)` (:32) | structural; now named | LIMITATIONS:84 (F-5 applied) |
| `has_nft_strict(…, "FACTORY_MARKER")` (:37-42) | dropped, recorded | LIMITATIONS:80 (citation verified) |
| `outputs_at |> outputs_with` + singleton (:46-49) | dropped, recorded (PAS-12) | LIMITATIONS:81 (citation verified) |
| `only_minted_token(mint, pid, name, 1)` (:51-52) | reduced to `require Context.Tx.MintsExactlyOne();` (artifact:43, FC04:6 form); identity-pin loss + vodka strictness uncertainty recorded | LIMITATIONS:82, :91 u1 (test lines verified) |
| `InlineDatum` + `FactoryDatum{products}` + `list.has` (:54-60) | dropped, recorded | LIMITATIONS:83 (citation verified) |
| `key_signed(extra_signatories, owner)` (:62) | → `require Context.Tx.SignedBy(owner);` (artifact:42, FC02:5 form) | LIMITATIONS:86 |
| `else(_) { fail }` (:65-67) | purpose pinning; `purpose spending` (artifact:39, header:31) | header:21-22; A9 ✓ (never swapped) |

No policy-bearing literal, branch, operator, or transition is missing without a
limitations entry; the two surviving guards are the same ones round 1 traced (the
revise removed only the mechanically-dead enum/case wrapper and the era clause — no
policy content changed). No undisclosed strengthening: the placeholder gate's
fail-closed-as-shipped behavior and the MintsExactlyOne reduction direction are both
disclosed (LIMITATIONS:88, :82, :91 u1). Expressible-subset golden law honored.
Header prose describes the source accurately (checked clause-by-clause against
factory.ak:10-15 comments and :30-62 code) and now describes the artifact accurately.

### Class 2 — Surface legality: PASS (blocking class cleared)

Every form is route-register and individually attested; the register mix is gone:
`program …;` (PAS-01, FC00 shape); `params Context` (FC02:2, FC04:2); `purpose
spending` after `params` (order attested FC04:2-3; value attested FC07:3);
`const owner: PaymentKeyHash = "56-hex";` (FC02:3 verbatim form, PAS-08/PAS-14 —
bare lowercase hex, no `0x`, typed const); `require Context.Tx.SignedBy(owner);`
(FC02:5); `require Context.Tx.MintsExactlyOne();` (FC04:6); final bare `accept` +
`end.` (PAS-07). No `plutus` clause, no `type`, no `case`, no `reject`, no if/else,
no loops, no foreign forms, no invented `uses`, no embedded UPLC — A7 clean; no
construct outside the two sanctioned registers.

Mechanical confirmation (this session, same binary round 1 pinned): artifact parses
**exit 0** (§5); the three attesting examples parse exit 0; the locked fixture still
rejects at `2:5 [PASC-E2001]` = HARNESS.md baseline (route state unchanged since
round 1, so the exit-0 result is attributable to the correction, not to route drift).
Per the style-guide parse-gate note, route-register artifacts "are expected to
parse" — and this one does. A3 is judged by sanction: every form is sanctioned, so
the clean exit is legitimate, not a route artifact. The round-1 root-cause analysis
(`product_compile.ml` token-scan routing; canonical-v2 header order; E016 ≥2-ctor
rule) is untouched by the revise and no longer engaged: the file contains no `plutus`
token and no case dispatch.

### Class 3 — Idiomaticity: PASS

The body is exactly the FC04/FC02 canonical idiom — the parse output is structurally
identical to FC02's and FC04's (`params: [Context]` / `body: [require; require;
accept]`). PAS-14 conformant: PascalCase program name derived from the unit slug,
lowercase const `owner`, lowercase keywords, one condition per `require` line, final
bare `accept`, `end.`. Provenance header in the FC05/FC06 `(** … *)` form (PAS-02).
Carried advisory (round-1 F-8, non-blocking): the slug→program-name convention is
still unpinned campaign-wide; within PAS-14 latitude as written.

### Class 4 — Honesty: PASS (no REJECT trigger)

Every testable companion claim re-verified true this session: source sha/path/commit
(§2); all LIMITATIONS pascard line citations against factory.ak and factory_test.ak
(§3/§4 tables); vodka not vendored (`find factory -type f`: `lib/types.ak` is the only
lib file; `aiken.toml:19` names the external dep); license duality disclosure accurate
(§3 F-7); VERIFICATION.md pascard entry matches my reproduction byte-for-byte (§5);
LIMITATIONS uncertainty 2's account of the revise is accurate and unexaggerated (it
explicitly keeps parse conformance as the controller's gate, and the lane-uncertainty
about the placeholder convention is preserved at u3). The round-1 mislabel (F-3) is
corrected, not repeated. No overstated fidelity claim, no silent simplification, no
fake verification data.

### Class 5 — License/provenance: PASS

Header block (artifact:24-35): all twelve A1 keys (plan :271-273), consecutive lines,
in WORK-ORDER-TEMPLATE §7's exact order: unit-id, corpus-row CC-0019, source-repo,
source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` (= the pinned corpus
directory), source-path, source-sha256 (= my independent hash), license MIT (= corpus
row / SOURCE.md / repo-root LICENSE; Apache-2.0 duality disclosed — F-7 remains a
controller hygiene advisory), purpose spending (= source, A9), base-commit
`2c2700dc…` (= campaign.lock.json), date 2026-09-22, lane `pilot-cc-0019-pascard`,
`reviewer: queued`. The `reviewer: queued` literal is **correct** post-revise: the
template's key rule says "The lane always writes the literal `reviewer: queued`" and
the controller fills it after senior review — i.e., after this round. Observation
(not a finding): `date:` retains the original translation date 2026-09-22 although the
revise landed 2026-09-23 (commit `2a316f449`, 06:07 +0900); the template prescribes no
revise-time date bump, controller-owned SOURCE.md (unchanged, sha = round-1 pin) still
records "Translation date: 2026-09-22", and controller-owned VERIFICATION.md carries
its own regeneration date 2026-09-23 — the campaign's date semantics are consistent as
recorded. MIT/Apache-2.0 both permissive; no GPL/AGPL anywhere in this unit's
provenance (A8 ✓). SOURCE.md pascard entries check out (artifact path exists, purpose
spending = source).

### Class 6 — Parse evidence: PASS

VERIFICATION.md exists, is regenerated after the revise (its line 3), and its pascard
entry records command + exit 0 + `parsed-clean` + the full diagnostic — reproduced
exactly (§5). No failure exists to leave unlogged; the round-1 mislabel is corrected
(F-3, §3). The file's state-law note matches the rubric/VERIFICATION semantics
(accepted-pending-route only by senior review; A3 sanction is the reviewer's call).

## 5. Parse transcript (this session)

```
$ shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.pascard
f989ee7b42fda580ac03e040358a78c5be7a44ebfe067ae99a1fa936c91948f4  …   # = ask's recorded sha

$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.pascard
name: CardanoFoundationTemplateFactory
params: [Context]
body: [require; require; accept]
EXIT=0        # first diagnostic line = the ask's/VERIFICATION.md's recorded line

$ _build/install/default/bin/pascard parse test/family/locked_fc01/family_vesting_claim.pascard
…:2:5: error: [PASC-E2001] syntax error near unexpected token or incomplete construct; …
FIXTURE_EXIT=1     # = HARNESS.md baseline (route state unchanged since round 1)

$ _build/install/default/bin/pascard parse examples/family/contracts/FC02-hello-owner/pascard/port.pascard   → EXIT=0
$ _build/install/default/bin/pascard parse examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard → EXIT=0
$ _build/install/default/bin/pascard parse examples/family/contracts/FC07-gift-simple/pascard/port.pascard    → EXIT=0

$ git show be17e1b92:<artifact> | shasum -a 256   → 3aeb209a…  # = round-1 pin (diff basis)
$ diff -u /tmp/cu019-r1.pascard <revised artifact> # header prose + program block only; program = r1 T3 text verbatim
```

Binary: `_build/install/default/bin/pascard` sha `23f1a433…` — identical to the
round-1 pin; no build was run.

## 6. Checks run (this session, in order)

1. `shasum -a 256` on: revised artifact (= ask's `f989ee7b…`), corpus `factory.ak`
   (= header's `da24a7a4…`), SOURCE.md (= round-1 pin, unchanged), LIMITATIONS.md,
   VERIFICATION.md, parse binary (= round-1 pin), `factory_test.ak`, `aiken.toml`,
   repo-root `LICENSE` (all three = round-1 pins), campaign.lock.json (= round-1 pin),
   round-1 REVIEW.md, all authority docs + FC02/FC04/FC07 + locked fixture (all =
   round-1 pins), campaign plan file.
2. Reproduced the mechanical gate: `pascard parse <revised artifact>` → **exit 0**,
   `name: CardanoFoundationTemplateFactory / params: [Context] / body: [require;
   require; accept]` — matches VERIFICATION.md and the ask's recorded state.
3. Route baselines: locked fixture exit 1 at `2:5 [PASC-E2001]` (HARNESS baseline);
   FC02/FC04/FC07 exit 0.
4. Read in full: round-1 REVIEW.md + SHA256SUMS; revised artifact (45 lines);
   factory.ak (68); factory_test.ak cited lines; SOURCE.md; LIMITATIONS.md;
   VERIFICATION.md; REVIEW-RUBRIC.md; sections/pascard.md; WORK-ORDER-TEMPLATE.md
   header spec; HARNESS.md baseline sections; plan A1/L-5/T-15 extracts; FC02/FC04/FC07.
5. Diffed round-1 bytes (`git show be17e1b92:…`, hash-verified `3aeb209a…`) against
   the revised file; confirmed the program block equals the r1 T3-verified text
   verbatim and the diff touches nothing else except header prose.
6. Verified the placeholder literal is exactly 56 hex zeros (PAS-08/PAS-14 form).
7. Line-citation audit of every factory.ak citation in the revised LIMITATIONS pascard
   section (:17-19, :21, :30, :32, :37-42, :46-49, :51-52, :54-60, :62, :65-67) and
   of the factory_test.ak citations (:90-112, :94, :114, :122, :136; file = 154 lines).
8. `find factory -type f` — vodka not vendored (lib/types.ak only lib file);
   `aiken.toml` read in full (`plutus = "v3"` :4, `license = "Apache-2.0"` :5,
   stdlib :14, vodka :19); LICENSE head (MIT, Copyright (c) 2025 Cardano Foundation).
9. `git log --oneline -- <artifact>` (two commits: authoring, revise);
   `git status --porcelain examples/corpus-idiomatic src/pascard` → clean;
   `git rev-parse HEAD` → `1554b079…`; `git show 2a316f449 --stat` (revise scope;
   siblings noted but not examined); `git show 50f071f9d --stat -- <unit dir>` → empty
   (round-1 verdict integration touched no unit file — consistent with the template's
   "controller fills `reviewer:` after senior review" convention).
10. `campaign.lock.json` base-commit field = `2c2700dcc…` ✓ (only ledger field read;
    no other ledger opened).
11. Header A1 audit against WORK-ORDER-TEMPLATE §7 (twelve keys, order, consecutiveness,
    `reviewer: queued` lane law) and plan :271-273.

## 7. A6 determination — a6_confirmed: **false**; parse_clean_confirmed: **true**

A6 (`accepted-pending-route`) is not engaged: the revised artifact **passes** the gate
(exit 0, reproduced and logged). There is no rejection to sanction-test. Per the ask's
verdict law, coverage is plain **`accepted`**. Conversely, A3 is satisfied by sanction,
not merely by route behavior: every form in the file is attested by FC02/FC04/FC07 +
PAS-01/07/08/14 (§4 class 2), so the clean exit is legitimate. The round-1 rejection
keeps its round-1 disposition (no A6 credit, per r1 §7) and is now moot.

## 8. What I did NOT check

- No `dune build` / `make` (prohibited); no compile-to-UPLC or execution of the
  artifact; no execution of corpus code (read/hash only).
- Sibling pilot-r2 dossiers and the other four CU-019 language artifacts — not opened
  (independence); sibling pascard artifacts appear in `git show --stat` output only.
  The other-language entries in the unit's VERIFICATION.md were not audited (outside
  this artifact's verdict).
- Campaign ledgers (`units.jsonl`, `coverage.jsonl`, `review-log.jsonl`,
  `catalogue-map.jsonl`, `STATUS.md`, `staging/`) — deliberately not opened; the sole
  exception is `campaign.lock.json`'s base-commit field + file hash, read to verify
  the header pin (same exception round 1 took).
- `sidan-lab/vodka` helper sources — still not vendored in the snapshot (verified);
  their semantics rest on source comments + tests, as LIMITATIONS:91 u1 discloses.
  No upstream fetch.
- Route source files (`src/pascard/*`) — not re-read this round: round-1's root-cause
  analysis is pinned by file hashes, the revised artifact no longer contains the
  constructs that analysis concerned (`plutus` token, case dispatch), and the route's
  behavior was verified empirically instead (artifact + fixture + 3 examples).
- Phase 8 HTML — hash-verified identical to the copy round 1 text-extracted
  (FAM-1/FAM-2/LD-P2/LD-P3); not re-extracted. The const-spelling question it bears
  on is settled by PAS-08's explicit FC02:3 sanction.
- The F-9 fleet-wide convention item and the F-7 license-row reconciliation —
  controller-side; status noted (§3), disposition not mine.

## 9. Verdict

**ACCEPT** (round 2, final for this artifact). All round-1 corrections F-1…F-6 are
applied — F-1/F-2 exactly (program block = r1 T3 text verbatim), F-3 re-recorded
truthfully, F-4/F-5/F-6 folded in with verified citations. Six classes: fidelity PASS,
surface legality PASS, idiomaticity PASS, honesty PASS, license/provenance PASS, parse
evidence PASS. a6_confirmed: false (A6 not engaged); parse_clean_confirmed: true.
Controller: record coverage as plain `accepted` (T-15), fill `reviewer:` per the
template convention, and carry the standing advisories (F-7 license-row reconciliation,
F-8 program-name pin, F-9 fleet convention — the latter apparently addressed by the
same revise commit, to be confirmed by the sibling re-reviews).
