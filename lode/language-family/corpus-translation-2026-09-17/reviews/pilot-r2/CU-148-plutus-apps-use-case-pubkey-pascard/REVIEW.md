# Senior re-review (pilot round 2, final round for this artifact) — CU-148-plutus-apps-use-case-pubkey × pascard

**VERDICT: ACCEPT** — **parse_clean_confirmed: true**, **a6_confirmed: false** (A6 is not
engaged: the route accepts the revised artifact, so the coverage row is plain **`accepted`**,
not `accepted-pending-route`). Round-1's single blocking finding **F-1** (class 2, surface
legality) is corrected **byte-exactly** as prescribed (option (a), the FC07-exact shell),
together with the one consequential header edit that option (a) required; round-1's quality
finding **F-2** (class 3, idiomaticity) is resolved by the same edit. All six rubric classes
pass on the revised bytes. No new finding is blocking; five advisory observations (O-1…O-5)
are recorded for the controller, none of which is a correction item for this artifact.

- **Revised artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.pascard` — 47 lines (`wc -l`, my run), sha256 `92a3752aa182d1d048e191122e7e95bc41be320a053a490266c85b23ac9e0081` (my `shasum -a 256` run = the ask's recorded hash). Committed, worktree clean for that path (`git status --porcelain <unit dir>` → empty).
- **Pre-revise bytes identified and hash-matched:** `git show 50f071f9d:<artifact> | shasum -a 256` → `c3def1e0682d2df3c368b1f3a52e1e33703ecbc12ab986b9f834aeffcb12fe76` = the hash pinned in the round-1 dossier's `SHA256SUMS` and quoted at round-1 `REVIEW.md:15`. So the diff I audited in §1 is exactly round-1's reviewed artifact → the revised artifact, with no intermediate edit.
- **Round-1 dossier integrity (my input):** `shasum -a 256 …/pilot-r1/CU-148-…-pascard/REVIEW.md` → `31fa4642134125799848b96c155eb62dde0c10e3f6a906fc42303690f163bc43` = the value that dossier's own `SHA256SUMS` pins. Read in full this session (246 lines).
- **Corpus source of record (read in full, 132 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/PubKey.hs` — sha256 `c16a63c3bf74d3ac33205456e7a37bc7b8a2ec4af7e1b7b4abb0c4fe35f08188` (my run = artifact header:30 = SOURCE.md:9 = corpus `manifest/contract-files.jsonl` row CF-0011036 `sha256`, line 11036, my grep). Round-1 reported "133 lines"; my `wc -l` says 132 and `cat -n` ends at 132 — an off-by-one in round-1's prose, immaterial to any finding (all its line citations check out against my read).
- **Companions audited as claims, none credited as proof:** `SOURCE.md` (sha256 `efac6879…`, **unchanged** since round 1), `LIMITATIONS.md` (sha256 `22048b1e…`, **unchanged** since round 1), `VERIFICATION.md` (sha256 `fc614d37…`, **regenerated 2026-09-23**; round-1 pin was `bfd5d2f3…`). All three read in full this session.
- **Authorities read this session:** `REVIEW-RUBRIC.md` (full; sha256 `cf881b7a…` = round-1 pin), `sections/pascard.md` (full, 384 lines; sha256 `56d9a6f0…` = round-1 pin), locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard` (full, 20 lines; sha256 `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` = plan §5 pin = round-1 pin), Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = plan pin = round-1 pin), `HARNESS.md` parse-route table + baseline-evidence lines (:17-40, :54, :69-76), route-register exemplar `examples/family/contracts/FC07-gift-simple/pascard/port.pascard` (full, 10 lines), FC05/FC06 header-comment form, campaign plan `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` (A1 :271-273, A2 :274-277, L-5 :253-256, T-14/T-15 :377-381), corpus catalogue row CC-0148 and manifest row CF-0011036 (read-only), pinned-snapshot `LICENSE`.
- **Bias control (plan §9):** the translator's self-report is not in the repo and was not requested or reconstructed. SOURCE.md/LIMITATIONS.md are controller-assembled from that self-report; each was treated as a claim and audited against the source file, the corpus manifests, the authorities and my own command runs.
- **Writes:** only this dossier directory (`…/reviews/pilot-r2/CU-148-plutus-apps-use-case-pubkey-pascard/`: `REVIEW.md`, `SHA256SUMS`; created with `mkdir -p`, empty before I wrote). No campaign ledger, no `src/`, `test/`, `examples/`, `Makefile`, and no `lode/language-family/locked-surface-migration-2026-09-14/` file was created, modified or staged. Corpus tree read and hashed only — never executed, never written. No `dune build`, no `make`, no branch switch, no `git add`/`git commit`. Probe files were written only under `/tmp/cu148-r2/` (outside the repo).

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning
xhigh; date 2026-09-23; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
(my run: `git cat-file -t` → `commit`; `git merge-base --is-ancestor … HEAD` → true;
`git log -1` → "Fri Sep 18 20:58:26 2026 +0900 review(stage0): accept finite R4 exit
correction"). Pilot **re-review round 2** (campaign plan L-5: revise round 1 of ≤2 already
consumed), after which this is the final round for this artifact. Reviewer ≠ author (plan
I-6/L-5); provider per the 2026-09-22 review-substitution direction in AGENTS.md. I am not
the round-1 reviewer instance (fresh context; round-1's dossier was read as input, and every
load-bearing claim below is re-established by my own run or read).

## 1. Round-1 blocking findings — correction verification

Round-1 issued exactly one blocking finding (**F-1**, class 2) with two alternative exact
corrections, plus one quality finding (**F-2**, class 3) resolved by the same edit, plus
advisories O-1…O-4 addressed to the controller (not correction items for the artifact).

### F-1 correction — **APPLIED, byte-exact, option (a)**

Round-1 `REVIEW.md:112-128` prescribed (option (a), "preferred — FC07-exact shell") replacing
artifact :38-48 with a ten-line clause set, and `:128` prescribed the one consequential header
edit. I extracted the prescribed block mechanically and diffed it against the revised file:

- `sed -n '115,124p' <round-1 REVIEW.md> | sed 's/^  //' > /tmp/cu148-r2/prescribed_a.txt`
- `sed -n '38,47p' <artifact> > /tmp/cu148-r2/actual_shell.txt`
- `diff /tmp/cu148-r2/prescribed_a.txt /tmp/cu148-r2/actual_shell.txt` → **no output** (exit 0)

i.e. the revised shell is **byte-identical** to the prescribed correction (a), `cat -A`
compared (no whitespace/CRLF drift):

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

The consequential header edit is applied: header :8 now reads
`Context.Tx.SignedBy(Context.Datum.owner). The source takes its key from script` (was
`Context.Tx.SignedBy(Datum.owner). …`), so the header stays true of the code — exactly the
edit round-1 :128 demanded. `grep -n "Datum\.owner"` on the artifact → only :8 (header prose)
and :45 (code), both the `Context.Datum.owner` spelling; no stale `Datum.owner` remnant.

**Whole-file delta audited (nothing else changed):** `git diff 50f071f9d -- <artifact>` shows
exactly two hunks — the one header line (old :8) and the shell (old :38-48 → new :38-47). In
particular round-1's instruction "change nothing in the provenance header fields (:25-36) or
the policy semantics" was obeyed: the twelve A1 fields at :25-36 are untouched (diff-verified),
and the body is still one `require` of the same operator/polarity plus a bare `accept`.

**Sanction of every clause now rests on an attested pairing, not on my tolerance** (this was
the substance of F-1). My own normalized diff proves the shell is FC07 line-for-line:

- `diff <(sed -n '38,47p' <artifact> | sed -E 's/PlutusAppsUseCasePubKey/NAME/; s/PubKeyDatum/REC/; s/owner/FIELD/; s/PaymentKeyHash/TYPE/') <(sed -n '1,10p' examples/family/contracts/FC07-gift-simple/pascard/port.pascard | sed -E 's/FamilyGiftSimple/NAME/; s/GiftDatum/REC/; s/beneficiary/FIELD/; s/PubKeyHash/TYPE/')` → **no output**.
- Attestation grep (my run) `grep -rn "plutus" examples/family/contracts/FC0*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard` → exactly two hits, `FC07…/port.pascard:2` and `family_vesting_claim.pascard:3` — **both** with a typed params clause, which is the pairing F-1 found missing before. `grep -rn "params Context: ScriptContext of\|redeemer _" examples/family/contracts/FC0*/pascard/*.pascard` → FC07:5 and FC07:6 only, i.e. the artifact's :42/:43 are the attested spellings.
- Field type `PaymentKeyHash` (artifact :41) is the style guide's own evidenced field type (PAS-04, `sections/pascard.md:119-120`: "Field types in evidence are `PaymentKeyHash` and `Integer` only"; FC01-claim:4 quoted at :104) — a *stronger* sanction than FC07's `PubKeyHash` spelling in that slot; round-1 verified both parse.
- The `(** … *)` header sitting above a `plutus v3` shell is mandated, not improvised: PAS-02 (`sections/pascard.md:75-81`) requires the campaign A1 header in that form and explicitly says "don't omit the header because FC00–FC04/FC07 have none: those examples predate the campaign header convention; FC05/FC06 set the form" (FC05/FC06 are the only two FC pascard files carrying `(**`, my `grep -l`).

→ **F-1 closed.** The unsanctioned hybrid composition (plutus clause + untyped `params
Context` + FC01-style multi-line record) is gone; the file is now an attested route-register
shell.

### F-2 (class 3, quality) — **CLOSED by the same edit**

Round-1's F-2 was that the file "reads as FC01-claim with FC07's two header lines grafted on"
and that A4 requires it to read like a canonical example, with correction (a) making it "read
exactly like FC07". The mechanical FC07 diff above is the proof: it now *is* FC07's shape with
unit-specific names. Nothing else in round-1's class-3 assessment needed changing (program
name slug-derived PascalCase per PAS-14 with no work-order pin — my grep found no pin for
CU-148 anywhere in the campaign dossier outside `reviews/`; lowercase field `owner`;
PascalCase type `PubKeyDatum`; single `require` guard + bare `accept` per PAS-07).

### Round-1 advisories — disposition

- **O-1** (source is Plutus V2 while the artifact declares `plutus v3`, no per-unit era note): unchanged by the revise and still campaign law, not an artifact defect — the plan pins one shared ABI (`lode/language-family/locked-surface-migration-2026-09-14/plutus-v3-abi-pin.json`, read this session: `fc01_boundary` / `script_context: Constr 0 [TxInfo, Redeemer, ScriptInfo]` / `spending_datum` Maybe-shape), all pilot pascard siblings declare `plutus v3`, catalogue row CC-0148 marks "Plutus / era": "Legacy Plutus stack", and the sole policy (signatory membership) is era-invariant. Carried forward as advisory; controller decision at T-16.
- **O-2** (LIMITATIONS expected the shell to parse and the gate proved otherwise for the pre-revise shell): now moot for this unit — the gate returns exit 0 (§3). The style-guide reconciliation it asked for remains a T-16 item.
- **O-3** (VERIFICATION.md's `parse-rejected-route-prelock` state was the wrong label for the pascard row): **corrected by the controller** — the regenerated VERIFICATION.md pascard block (:37-42) now reads `exit: 0`, `mechanical state: parsed-clean`. The other four language rows of this unit still record exit 1 / `parse-rejected-route-prelock` (:9-35); those cells are out of scope for this review.
- **O-4** (installed binary not strictly a base-pin build): **resolved and closed by my own runs — see §3.2.** Round-1's caution was well founded on the evidence it had, but the binary is in fact base-pin-equivalent for `src/pascard`, so A5's "at the baseline pin" limb is satisfied directly rather than by argument.

## 2. The six rubric classes, re-scored on the revised bytes

### 2.1 Fidelity (class 1, blocking) — **PASS**

Source re-read in full this session; every policy-bearing element re-traced to the revised
artifact (line numbers are mine, from `cat -n` of both files):

| Source (`PubKey.hs`) | Revised artifact / record | Verdict |
|---|---|---|
| :38-39 `mkValidator pk' _ _ p = V2.txSignedBy (V2.scriptContextTxInfo p) (unPaymentPubKeyHash pk')` — the entire on-chain policy | :45 `require Context.Tx.SignedBy(Context.Datum.owner);` + :46 `accept` — same operator (`SignedBy` ⇔ `txSignedBy`), same polarity, same single-condition policy; no added or dropped condition | ✓ |
| :47-52 key arrives as a *validator parameter* (`typedValidator = V2.mkTypedValidatorParam @PubKeyContract …`, `wrap = Scripts.mkUntypedValidator`) | key moved to the sole datum field (:41 `type PubKeyDatum record owner:PaymentKeyHash`, bound through :42 `params Context: ScriptContext of PubKeyDatum`); recorded at header :8-14 ("moving key selection from validator parameterization to output-datum configuration — a recorded intentional deviation") and LIMITATIONS :54-56. **No key-hash literal invented:** `grep -n '"' <artifact>` → no match (exit 1), i.e. the file contains no string literal at all | ✓ recorded deviation |
| :44-45 `type instance RedeemerType PubKeyContract = ()`, `DatumType = ()` | redeemer unconstrained: :43 `redeemer _` (FC07:6 spelling) and no `case` dispatch anywhere in the body; header :14-15 "The unit redeemer stays unconstrained (no case dispatch)"; the `()` datum replaced by the one-field record hosting the former parameter (LIMITATIONS :55) | ✓ recorded |
| :68-116 off-chain `pubKeyContract` driver (`mustPayToTheScriptWithDatumInTx () vl` :79, `mkTxConstraints`/`adjustUnbalancedTx`/`submitUnbalancedTx` :81-82, `awaitTxConfirmed` :84, produced-output ref filtering :85-87, `throwing` :90/:116) | not translated; LIMITATIONS :57 + header :15-21; PAS-15(14) cited correctly (`sections/pascard.md:368` — procedures-as-effects/I-O forbidden) | ✓ honest gap (wallet/PAB host effects, not policy) |
| :92-110 TODO block + :111-112 `currentNodeClientSlot`/`awaitChainIndexSlot` call + :119-132 `awaitChainIndexSlot` definition (chain-index polling, `waitNSlots`, `TipAtGenesis`) | not translated; LIMITATIONS :58 + header :17-18 | ✓ off-chain indexing workaround, not policy |
| :54-59 `PubKeyError` (`ScriptOutputMissing`, `MultipleScriptOutputs`, `PKContractError`) | not translated; LIMITATIONS :59 + header :19-21 | ✓ client error plumbing, not policy |
| no validity-interval, value, output or mint constraint anywhere in the source | none added — the body is one `require` + `accept` (:44-47); header :22-23 claim re-verified against the code | ✓ |
| purpose: source declares none; it is a spending validator (typed validator over `mustPayToTheScriptWithDatumInTx` script outputs, :47-52/:79). Catalogue row CC-0148 (my grep, `catalogue/tables/contract_catalogue.jsonl:148`) records `"Script purpose": "Spending"` | :40 `purpose spending` + header :32 `purpose: spending`; LIMITATIONS :62 flags the inference as a judgment | ✓ no purpose swap (A9) |

The revise did not touch policy: the only semantic-bearing code change is the datum access
path `Datum.owner` → `Context.Datum.owner`, which is the access form that belongs to the typed
params clause (PAS-05, `sections/pascard.md:138-143` cites FC07:5,8 for exactly this pairing)
and denotes the same value — the single datum field of the spent output. The added `redeemer _`
clause *increases* fidelity to :44 (an explicitly unconstrained redeemer) without adding a
dispatch. A2 traceability holds; A9 holds.

### 2.2 Surface legality (class 2, blocking) — **PASS** (A3 sanctioned, A7 clean)

Every form in the revised file is attested in the route register, and the composition is now
an attested one (FC07 line-for-line, §1). Clause by clause:

| Artifact line | Form | Sanction (my reads) |
|---|---|---|
| :1-36 | `(** … *)` provenance header block | PAS-02 (`sections/pascard.md:62-81`), FC06:1-4 form (read; `grep -l '(\*\*'` → FC05 vault + FC06 port only) |
| :38 | `program PlutusAppsUseCasePubKey;` | PAS-01; FC07:1 |
| :39 | `plutus v3` (unpunctuated) | PAS-03; FC07:2 exact spelling (fixture:3 is `plutus v3;`) |
| :40 | `purpose spending` | PAS-03; FC07:3 |
| :41 | `type PubKeyDatum record owner:PaymentKeyHash` (single-line) | PAS-04; FC07:4 shape; field type per PAS-04's evidenced set |
| :42 | `params Context: ScriptContext of PubKeyDatum` | PAS-05 typed-context datum; FC07:5 |
| :43 | `redeemer _` | FC07:6 |
| :44-47 | `begin` / `require …;` / bare `accept` / `end.` | PAS-07; FC07:7-10 |
| :45 | `require Context.Tx.SignedBy(Context.Datum.owner);` | PAS-05/PAS-07/PAS-08; FC07:8 |

A7 (no fabrication): no `uses` pseudo-import (grep-verified), no foreign forms (no Aiken
`expect`/`validator … on`, no PlutusTx `txInfoSignatories`, no `ctx.datum.content`), no
embedded UPLC, no `reject(…)`, no `if/then/else`, no loops, no compound `and`/`or` conditions,
no arithmetic — `grep -nEi 'reject|if .*then|while|for |uses |uplc|target |interface|implementation|\band\b|\bor\b'` matches **only header prose lines (:6-:25)**, never a code line
(:38-47). PAS-15 gaps were not needed: the expressible subset covers the whole policy.
A3 is therefore satisfied **by sanction**, which is the standard the ask sets — not by route
behavior alone (though the route agrees, §3).

### 2.3 Idiomaticity (class 3, quality) — **PASS**

The file now reads as FC07 with unit-specific names (mechanical diff, §1) — the canonical
example for a single-signer spending gate, which is what this source is. Naming per PAS-14
(PascalCase program derived from the unit slug, PascalCase type, lowercase field `owner`
following the CU-032 precedent for the identical allowed-spender role, recorded as a judgment
in LIMITATIONS :62). Header block modeled on FC05/FC06 per PAS-02. Single-guard policy +
final bare `accept` per PAS-07. Only cosmetic residue: header line :8 is now 82 columns
against the file's ~76-column wrap (my `awk 'length($0)>78'` run → :8 at 82 cols and :30 at
83 cols, the latter being the unavoidable 64-hex sha256 field) — O-4 in §4 below, not a
finding.

### 2.4 Honesty (class 4, blocking) — **PASS**

No overstated claim, no missing limitation, no fabricated verification data. Every testable
statement re-audited on the revised state:

- **Header prose** :4-6 quotes `mkValidator pk' _ _ p = txSignedBy (scriptContextTxInfo p) (unPaymentPubKeyHash pk')` — source :38-39 with the `V2.` module qualifiers dropped in prose (accurate rendering, and it is a comment, not code). :8 now names the *actual* code expression `Context.Tx.SignedBy(Context.Datum.owner)` — true of :45 after the prescribed edit (this was the honesty risk the revise created, and it was handled). :8-14 parameter→datum story ✓ (:47-52, :44-45). :14-15 redeemer-unconstrained claim ✓ (:44, and no `case` in the body). :15-23 off-chain/error/no-added-constraint claims ✓ (:68-116, :119-132, :54-59, verified line-by-line in §2.1).
- **A1 fields** :25-36 — every value independently re-verified in §2.5.
- **LIMITATIONS.md pascard** (:52-62, byte-unchanged since round 1: sha256 `22048b1e…` both rounds): :54 parameter→datum deviation with CU-032 precedent ✓; :55 datum-ABI deviation ✓; :56 "no key-hash literal invented" ✓ (no string literal in the file, my grep); :57 off-chain driver + PAS-15(14) citation ✓; :58 `awaitChainIndexSlot` ✓; :59 `PubKeyError` ✓; :60 "Parse gate … NOT run (ask forbids running parsers/compilers); expected-parse status rests on route-register forms, unverified here" — still true *as a statement about the authoring lane*, and no longer load-bearing now that the controller has run the gate and recorded exit 0; :62 uncertainties are flagged as judgments (field name, double datum-ABI deviation, purpose inference), not asserted as facts. Nothing in it became false because of the revise: the section describes the datum/policy deviations, not the shell's clause spelling, so the shell change invalidates no entry.
- **SOURCE.md** (byte-unchanged, `efac6879…` both rounds): row CC-0148 ✓ (catalogue line 148), repo/commit/path/sha256 ✓ (manifest CF-0011036 = my hash run), license Apache-2.0 ✓ (§2.5), purpose spending ✓ (catalogue), base commit ✓ (= ask; = my `git cat-file`/`merge-base`), translation date 2026-09-22 ✓ (authoring date; the revise landed 2026-09-23 — see O-3), "Provenance verified by lane: yes" is unverifiable as a lane action but every checkable content of it is independently true from my runs.
- **VERIFICATION.md** (regenerated): the pascard block is truthful and matches my own run byte-for-byte (§3.1). Its header (:3-7) states the pin and the mechanical-state law, including "parsed-clean artifacts are recorded parsed-clean and their A3 sanction is the reviewer's call" — my A3 sanction is given in §2.2. No fake data anywhere in the file; the four non-pascard rows still report exit 1 with located diagnostics (out of scope here).

→ No class-4 trigger; REJECT is not on the table.

### 2.5 License / provenance (class 5, blocking) — **PASS**

A1 header fields, all present, consecutive at :25-36, each checked against an independent
source this session:

| Field (artifact line) | Value | Independent confirmation (my run) |
|---|---|---|
| `unit-id` :25 | `CU-148-plutus-apps-use-case-pubkey` | = ask; = unit directory name; = `waves/W0-pilot-selection.md:28` row 4 |
| `corpus-row` :26 | `CC-0148` | = ask; = catalogue row id (`contract_catalogue.jsonl:148`); = manifest `contract_ids` membership |
| `source-repo` :27 | `IntersectMBO/plutus-apps` | = manifest `repository_url` `https://github.com/IntersectMBO/plutus-apps`; = catalogue "Primary URL" |
| `source-commit` :28 | `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` | = manifest `commit_sha`; = pinned snapshot directory name `dbafa0ffdc1b` (exists; I read files under it) |
| `source-path` :29 | `plutus-use-cases/src/Plutus/Contracts/PubKey.hs` | = manifest `source_path`; file exists at that path under the snapshot (read in full) |
| `source-sha256` :30 | `c16a63c3bf74d3ac33205456e7a37bc7b8a2ec4af7e1b7b4abb0c4fe35f08188` | = my `shasum -a 256` of that file = manifest `sha256` = SOURCE.md:9 |
| `license` :31 | `Apache-2.0` | snapshot `LICENSE` head → "Apache License / Version 2.0, January 2004"; `licenses/IntersectMBO/plutus-apps/dbafa0ffdc1b/` contains `LICENSE`, `NOTICE`; catalogue row lists no copyleft signal |
| `purpose` :32 | `spending` | catalogue `"Script purpose": "Spending"`; source shape (§2.1) |
| `base-commit` :33 | `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` | = ask; real commit and ancestor of HEAD (my `git cat-file -t`, `git merge-base --is-ancestor`) |
| `date` :34 | `2026-09-22` | original translation date (authoring commit `be17e1b92`); the revise commit `2a316f449` is dated Sep 23 — see O-3 |
| `lane` :35 | `pilot-cc-0148-pascard` | campaign lane-naming form; consistent with siblings (`pilot-cc-0032-pascard` etc., my grep) |
| `reviewer` :36 | `queued` | unchanged by the revise, as round-1 instructed; uniform across every revised sibling pascard header I grepped (CU-005/017/019/029/032/041) — see O-3 |

A8 license hygiene: Apache-2.0 (permissive), no GPL/AGPL involvement, no user decision needed.
Header form satisfies PAS-02. Class 5 passes.

### 2.6 Parse evidence (class 6, blocking) — **PASS**

§3 below: my own reproduction of the ask's named command (exit 0), byte-identical to the
regenerated VERIFICATION.md diagnostic, plus an independent establishment that the binary I
used is base-pin-equivalent for `src/pascard` (A5's "at the baseline pin" limb) and a
reproduction of the documented locked-fixture baseline for contrast.

## 3. Parse evidence — my reproduction

### 3.1 The check the ask names

Run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.pascard
```

→ **exit 0**; stdout (captured to `/tmp/cu148-r2/myparse.txt`, shown with `cat -A`):

```
name: PlutusAppsUseCasePubKey$
params: [Context]$
body: [require-cardano; accept]$
```

stderr: empty. First diagnostic line `name: PlutusAppsUseCasePubKey` = the recorded mechanical
state in the ask ✓. And it is **byte-identical** to the regenerated VERIFICATION.md:42
diagnostic after normalizing that line's ` | ` separators to newlines: I extracted
`grep -n '^- diagnostic:' VERIFICATION.md | tail -1 | sed 's/^[0-9]*:- diagnostic: //' | tr '|' '\n' | sed 's/^ *//;s/ *$//'` into `/tmp/cu148-r2/verif.txt` and `diff` against my
stdout → **no output**. VERIFICATION.md:40 `exit: 0` and :41 `mechanical state: parsed-clean`
match my run. (I ran the installed binary directly, which is the ask's named command;
VERIFICATION.md:39 records the equivalent `dune exec pascard -- parse <artifact>` form from
HARNESS.md:22 and notes it was executed via `_build/install/default/bin/pascard`. I did not
run `dune exec` — `dune build`/`make` are prohibited for me.)

**parse_clean_confirmed = true.**

### 3.2 The binary is base-pin-equivalent for `src/pascard` (closes round-1 O-4)

Round-1 could only argue base-pin faithfulness from source reads. I close it with two
independent checks:

1. **Source-state delta:** the installed exe is `_build/install/default/bin/pascard` → symlink to `../../../default/src/pascard/pascard_main.exe` (my `ls -la`/`readlink`), mtime **Sep 14 08:44**; `_build/default/src/pascard/parser.ml` mtime Sep 13 15:30. The last commit touching `src/pascard` before that build time is `2a52e488c` (2026-09-13 23:49:28, "refactor: M61 — parameterised flagship envelope…"), per `git log --format='%h %ad %s' --date=iso -8 2c2700dcc -- src/pascard/`. And `git diff --stat 2a52e488c..2c2700dcc -- src/pascard/` → **empty**: the whole `src/pascard` tree is byte-identical between that state and the campaign base pin. Working tree is clean for `src/pascard/`, `examples/family/contracts/`, `test/family/locked_fc01/` (my `git status --porcelain`), and `git log --oneline 2c2700dcc..HEAD -- src/pascard/` is empty, so nothing after the base pin is involved either.
2. **Behavioural confirmation:** the base pin's parse path adds the RT-P1 precheck `looks_like_legacy_surface` (`git show 2c2700dcc:src/pascard/product_compile.ml` → `:581`, called from `parse_source` `:767-782` and `check_source` `:747`). A binary lacking it would not emit `PASC-CLI-LEGACY-RETIRE`. Probe (written only under `/tmp/cu148-r2/`): `printf 'program Foo\nbegin\n  accept\nend.\n' > /tmp/cu148-r2/legacy_probe.pascard; _build/install/default/bin/pascard parse /tmp/cu148-r2/legacy_probe.pascard` → **exit 1**, `1:1: error: [PASC-CLI-LEGACY-RETIRE] legacy line-oriented PROGRAM surface is retired (v2-only product default); …`. So the installed binary **does** carry the base-pin precheck.
   For completeness: that precheck returns **false** for the artifact — its significant tokens are `PROGRAM :: IDENT("PlutusAppsUseCasePubKey") :: SEMI :: PLUTUS …`, and the base-pin code (my read of `:581-604`) returns true in the `SEMI` branch only when the next non-newline token is `BEGIN_KW`. The file therefore reaches `select_current_route` → `looks_like_script_argument_surface` (`:499-542`, byte-identical between `7a3c8fbf` and the base pin — my `diff` of those line ranges → empty) → `Route_script_record` (the `plutus v3` token) → `Parse_checked.menhir_of_string_detailed`, with `parser.mly`/`lexer.mll`/`parse_checked.ml` unchanged across the range (`git diff --exit-code 7a3c8fbf..2c2700dcc -- src/pascard/parser.mly src/pascard/lexer.mll src/pascard/parse_checked.ml` → exit 0, "UNCHANGED"). Exit 0 is thus a **base-pin** result, satisfying A5.

### 3.3 Route context (contrast runs, my own)

- `… pascard parse examples/family/contracts/FC07-gift-simple/pascard/port.pascard` → **exit 0**, `name: FamilyGiftSimple / params: [Context] / body: [require-cardano; accept]` — the same shape the artifact now produces, which is the strongest available evidence that the artifact sits in the sanctioned, route-accepted family.
- All 12 canonical route-register examples (FC00 port; FC01 port/claim/refund; FC02; FC03; FC04; FC05 vault/claim/cancel; FC06; FC07) → **exit 0 ×12** (my loop run), so the style guide's "route-register artifacts … are expected to parse" (`sections/pascard.md:383-384`) holds for every attested shell — including now this artifact.
- `… pascard parse test/family/locked_fc01/family_vesting_claim.pascard` → **exit 1**, `2:5: error: [PASC-E2001] syntax error near unexpected token or incomplete construct; …` = the documented locked-fixture baseline (HARNESS.md:54, :71). Recorded for contrast: the artifact's clean parse is *not* the locked-register baseline rejection, so no A6 reasoning is needed.

## 4. Advisory observations (controller-owned; none is a correction item for this artifact)

- **O-1 (carried from round 1, era note):** the source is a Plutus **V2** script (`import Plutus.Script.Utils.V2.Typed.Scripts` :33, `Plutus.V2.Ledger.Api` :34, `Plutus.V2.Ledger.Contexts` :35, `V2.TypedValidator` :47) while the artifact declares `plutus v3` (:39) with no per-unit era note. Campaign law (shared `plutus-v3-abi-pin.json`), uniform across the pilot, era clause not policy-bearing, sole policy era-invariant → not a class-1 finding. If per-unit era notes for pre-V3 sources are wanted, that is a T-16/style-guide-v1.1 convention decision.
- **O-2 (LIMITATIONS uniformity across the revise sweep):** this unit's `LIMITATIONS.md` was **not** touched by revise commit `2a316f449` (sha256 identical to round 1's pin), while several siblings' were — e.g. CU-112's pascard section gained two entries recording the shell/register adjudication ("The 'plutus v3' clause is omitted; …", "Register (adjudicated by senior review pilot-r1 F2/F4) …") and rewrote its lane-uncertainties paragraph. Nothing in CU-148's LIMITATIONS is false or missing as a *limitation* (round-1 prescribed no LIMITATIONS change for this unit, and the section documents deviations, not clause spellings), so class 4 is unaffected; but if the controller wants the sweep to leave a uniform post-review trail of the shell/register decision per unit, CU-148's pascard section is where a one-line note would go. Controller-owned file (L-7); noted, not demanded.
- **O-3 (A1 `date`/`reviewer` after a revise):** header :34 still reads `date: 2026-09-22` and :36 `reviewer: queued`, although the bytes changed on 2026-09-23 in `2a316f449` and the artifact has now been through one review round. This follows round-1's explicit instruction ("change nothing in the provenance header fields (:25-36)") and is uniform across every revised sibling pascard header I grepped (CU-005, CU-017, CU-019, CU-029, CU-032, CU-041 — all `date: 2026-09-22`, `reviewer: queued`), so it is a campaign convention question, not an artifact defect: plan A1 (:271-273) asks for "translation date … reviewer id", and the reviewer id is booked by the controller in `review-log.jsonl` (A12/T-15). Flagged so the controller decides once, for the whole sweep, whether revised artifacts re-date and/or name the reviewer in-header.
- **O-4 (cosmetic, header wrap):** header :8 is 82 columns where the file's prose otherwise wraps at ~76 (my `awk 'length($0)>78'` → :8 = 82 cols, :30 = 83 cols for the 64-hex `source-sha256` field, which cannot wrap). Introduced by the prescribed spelling change (adding `Context.`). No rule in `sections/pascard.md` sets a line width; purely aesthetic, and re-wrapping it would change bytes the round-1 prescription fixed, so I do **not** ask for it.
- **O-5 (this unit's other cells):** VERIFICATION.md still records exit 1 / `parse-rejected-route-prelock` for adabasic (:12-14), cabol (:19-21), cardalog (:26-28) and karda (:33-35). Out of scope for this review (I am the pascard cell) and not evidence about this artifact; recorded only so the controller does not read the pascard row's `parsed-clean` as a unit-wide state.

## 5. A6 determination

**a6_confirmed = false.** A6/rubric §5 concerns artifacts the *current route rejects* while
using sanctioned locked-surface forms. This artifact is not rejected: my run of the ask's
command exits **0** with a clean `name/params/body` rendering (§3.1), so there is no rejection
to credit and no pending-route state to confer. Limb (b) of A6 (reproduced + logged failure)
is vacuous here; limb (a) is moot. The correct coverage row is plain **`accepted`** — which is
also what round-1 predicted for the corrected artifact (round-1 `REVIEW.md:148`, :208) and what
the regenerated VERIFICATION.md records (`exit: 0`, `parsed-clean`). For the record, the A3
sanction question the ask poses is answered affirmatively on the merits: every form in the
file is FC07/PAS-attested (§2.2), so the clean parse is a sanctioned clean parse, not a
route-luck pass.

## 6. Checks I ran (this session, exact commands)

1. `ls -la` round-1 dossier + unit directory; `cat` round-1 `REVIEW.md` (full, 246 lines) and `SHA256SUMS`; `shasum -a 256` round-1 `REVIEW.md` → `31fa4642…` = its own pin.
2. `shasum -a 256 <artifact>` → `92a3752aa182d1d048e191122e7e95bc41be320a053a490266c85b23ac9e0081` = the ask's recorded hash.
3. **The ask's named parse gate** (from the repo root): `_build/install/default/bin/pascard parse <artifact>` → exit 0, `name: PlutusAppsUseCasePubKey / params: [Context] / body: [require-cardano; accept]`; re-run capturing stdout/stderr/exit to `/tmp/cu148-r2/myparse.{txt,err,exit}`; `cat -A` of stdout; `diff` against the pipe-normalized VERIFICATION.md:42 diagnostic → identical.
4. Pre-revise identification: `git log --oneline -5 -- <artifact>`; `git diff 50f071f9d -- <artifact>` (full delta audited); `git show 50f071f9d:<artifact> | shasum -a 256` → `c3def1e0…` = round-1's pin; `git status --porcelain <unit dir>` → empty.
5. Correction-exactness: `sed -n '115,124p'` of round-1 REVIEW.md (prescribed block) vs `sed -n '38,47p'` of the artifact, `cat -A` + `diff` → byte-identical. FC07 comparison: normalized `diff` of artifact :38-47 vs `FC07…/port.pascard` :1-10 → no output.
6. Reads in full: revised artifact (47 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, corpus `PubKey.hs` (`cat -n`, 132 lines; `wc -l`; `shasum -a 256`), REVIEW-RUBRIC.md, `sections/pascard.md` (`cat -n`, 384 lines), locked fixture (`cat -n`, 20 lines), FC07 (`cat -n`, 10 lines), FC06 header, `plutus-v3-abi-pin.json` (head), HARNESS.md parse-route/baseline lines.
7. Attestation/forbidden-form greps on the artifact: `grep -n '"'` (no string literal); `grep -nEi 'reject|if .*then|while|for |uses |uplc|\bunit\b|target |interface|implementation|\band\b|\bor\b'` (header prose only); `grep -n 'Datum\.owner'`; `grep -l '(\*\*' examples/family/contracts/FC0*/pascard/*.pascard`; `grep -rn "plutus" …FC0*… fixture`; `grep -rn "params Context: ScriptContext of\|redeemer _" …FC0*…`.
8. Route context parses (same binary): all 12 canonical pascard examples → exit 0 ×12 (loop, first line of each output recorded); locked fixture → exit 1 `2:5 [PASC-E2001]`.
9. Base-pin faithfulness: `ls -la`/`readlink` the install symlink; exe + `parser.ml` mtimes; `git log --format='%h %ad %s' --date=iso -8 2c2700dcc -- src/pascard/`; `git diff --stat 2a52e488c..2c2700dcc -- src/pascard/` → empty; `git diff --stat 7a3c8fbf..2c2700dcc -- src/pascard/` (6 files, none of them `parser.mly`/`lexer.mll`/`parse_checked.ml`); `git diff --exit-code 7a3c8fbf..2c2700dcc -- src/pascard/parser.mly src/pascard/lexer.mll src/pascard/parse_checked.ml` → exit 0; `diff` of `product_compile.ml:499-542` between the two states → identical; `git show 2c2700dcc:src/pascard/product_compile.ml` + `git show 7a3c8fbf:…` + full `diff` (120 lines, read); `grep -n` for `looks_like_legacy_surface`/`select_current_route`/`parse_source` line numbers; legacy-shape probe `/tmp/cu148-r2/legacy_probe.pascard` → exit 1 `[PASC-CLI-LEGACY-RETIRE]`; `git log --oneline 2c2700dcc..HEAD -- src/pascard/` → empty; `git status --porcelain src/pascard/ examples/family/contracts/ test/family/locked_fc01/` → clean.
10. Provenance: `git cat-file -t 2c2700dcc…`, `git merge-base --is-ancestor 2c2700dcc… HEAD`, `git log -1 --format=…`; corpus `grep -n 'CC-0148' catalogue/tables/contract_catalogue.jsonl` (line 148, full row read); `grep -n 'plutus-use-cases/src/Plutus/Contracts/PubKey.hs' manifest/contract-files.jsonl` (line 11036, row CF-0011036 read); `head -3` snapshot `LICENSE`; `ls` `licenses/IntersectMBO/plutus-apps/dbafa0ffdc1b/`; `shasum -a 256` fixture + PHASE8 html + style guide + rubric (all = round-1 pins).
11. Cosmetics: `awk 'length($0)>78'` on the artifact; `grep -nc $'\r'` → 0; `grep -n ' $'` → none; `tail -c 20 | cat -A` → file ends `end.\n`; `wc -l` → 47.
12. Convention context: `git show --stat 2a316f449` (revise sweep file list — this unit: artifact + VERIFICATION.md only); `git show 2a316f449 -- <CU-032 pascard>` and `-- <CU-112 LIMITATIONS.md>` (read as context: the sweep applied the same FC07 correction to the isomorphic sibling and records register adjudications in some units' LIMITATIONS); `grep -nE '^\s+(date|lane|reviewer):'` over six revised sibling pascard headers; `grep -rn 'CU-148' lode/language-family/corpus-translation-2026-09-17 --exclude-dir=reviews`; `grep -rn 'PlutusAppsUseCasePubKey' --include='*.md' --include='*.plan' --include='*.jsonl' lode/ examples/corpus-idiomatic/` (no work-order pin).
13. `grep -n -A6 'A1 ' <plan>`, `grep -n 'reviewer' <plan>`, `grep -n -B2 -A10 'revise round' <plan>` (A1/A2 field list, L-5 revise law, T-14/T-15 booking).
14. `mkdir -p` this dossier; `shasum -a 256` of the companions; wrote this `REVIEW.md` and `SHA256SUMS` (my only repo writes).

## 7. What I did NOT check

- No build of any kind (`dune build`/`make` prohibited for me): the parse reproduction uses the prebuilt installed binary, whose `src/pascard` source state I showed equal to the base pin (§3.2) rather than rebuilding it.
- I did not run `dune exec pascard -- parse` (the HARNESS.md/VERIFICATION.md spelling of the gate); I ran the ask's named `_build/install/default/bin/pascard parse …`, which VERIFICATION.md:39 states is how the recorded run was executed.
- No compile / UPLC emit / eval / cost measurement of the artifact — parse gate only.
- The other four language artifacts of CU-148 (`.abas`, `.cabol`, `.clog`, `.karda`) and their recorded exit-1 rows: out of scope for this cell; not parsed, not reviewed.
- Sibling units' artifacts were not re-parsed; CU-032's and CU-112's revise diffs were read as *context* for the sweep's convention only, and no claim in this review rests on them.
- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — not read, not written (hard law); A11/A12 booking of this verdict is the controller's.
- Lane-internal actions ("Provenance verified by lane: yes", "parse gate NOT run by lane") are unverifiable from the repo; I audited only their checkable content.
- The locked-surface migration dossier beyond `plutus-v3-abi-pin.json` (read for O-1) — not audited.
- Whether a future post-migration route will still accept this shell: not testable today, and not required — the artifact is in the currently-sanctioned, currently-accepted route register.

## 8. Verdict

**ACCEPT** (round 2, final round for this artifact under plan L-5). Round-1's blocking F-1 is
corrected byte-exactly per its own prescription (option (a)) together with the required header
consequence; F-2 is closed by the same edit; the six rubric classes all pass on the revised
bytes (fidelity ✓, surface legality ✓ A3-sanctioned, idiomaticity ✓ FC07-exact, honesty ✓,
license/provenance ✓ A1/A8, parse evidence ✓ A5 with a base-pin-equivalent binary).
**parse_clean_confirmed = true** (my run: exit 0, output byte-identical to VERIFICATION.md:42),
**a6_confirmed = false** (A6 not engaged — no route rejection), so the coverage row is plain
**`accepted`**. Advisories O-1…O-5 are controller-owned (era-note convention, LIMITATIONS
uniformity across the sweep, post-revise `date`/`reviewer` header convention, one 82-column
header line, and this unit's four non-pascard rows still pending) and are not conditions on
this acceptance. No escalation is required.
