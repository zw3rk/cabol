# VERDICT: ACCEPT (accepted-pending-route) — CU-012-cardano-foundation-template-crowdfund-sc × adabasic (W2 round 2, final)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-26
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to
  exist this session: `git cat-file -e 2c2700dcc…` → OK)
- repo HEAD at review time: `811403f2302c007aac0c33f40d6bf8dfb0af1e23` ("corpus-idiomatic: W2
  revise round 1 (L-5) — 39 artifacts corrected per Kimi reviewer dossiers, gates re-run",
  commit date 2026-09-26), branch `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.abas`
  sha256 `4df2902ef7072236eb886cd2cc1addc0bbbffb138ff52e1607ff14d2945d3f60` — **verified by my
  own `shasum -a 256` this session; matches the dispatch-recorded value and the coverage.jsonl
  row (line 191)**
- round-1 dossier read in full:
  `reviews/w2-r1/CU-012-cardano-foundation-template-crowdfund-sc-adabasic/REVIEW.md` (+ its
  SHA256SUMS); its as-reviewed artifact bytes were re-derived from git at the authoring commit
  `908fdbacc` and hash to `326a60367f514956cab9e6b81714a1fd1babc6bf7ac8337cf829cf7ab28d3419` —
  exactly the round-1 pin, so the diff below is against the bytes the round-1 reviewer scored.
- a6_confirmed: **true** — the revised artifact's policy body (lines 83–154) is byte-identical
  to the round-1-reviewed bytes whose every locked-surface form was adjudicated sanctioned
  (round-1 §2, carried over in §2 below), and the route parse failure is reproduced by me this
  session and logged in the regenerated VERIFICATION.md (§6). Coverage: **accepted-pending-route**.
- parse_clean_confirmed: **false** — the route rejects (exit 1) on the sanctioned locked
  `TARGET PlutusV3` spelling; per rubric §5 and the dispatch's verdict law this is the
  accepted-pending-route shape, not a defect.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w2-r2/CU-012-cardano-foundation-template-crowdfund-sc-adabasic/`, created
  with `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged; the artifact was not modified;
  no corpus code executed (corpus source read only); git used read-only (`cat-file`, `log`,
  `show`, `diff`, `status`); no builds run (the pre-existing
  `_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only).
  coverage.jsonl was **read** only, to re-audit header↔ledger consistency after the corrections.

## 0. Verdict in one paragraph

Both round-1 blocking findings are corrected **exactly** as prescribed, and nothing else in the
artifact changed. The git diff of the artifact between the round-1-reviewed bytes (authoring
commit `908fdbacc`) and the revised bytes (HEAD `811403f23`) touches precisely two apostrophe
comment lines: line 10 `' date: 2026-09-24` → `' date: 2026-09-26` (F-2) and line 11
`' lane: w2-cu-0012-adabasic` → `' lane: w2-cu-012-adabasic` (F-1); the policy body (lines
83–154) is byte-identical, honoring the round-1 instruction "do NOT change the policy body".
Both corrected values now match the coverage.jsonl row (`"lane": "w2-cu-012-adabasic"`,
`"date": "2026-09-26"`), SOURCE.md:12, and VERIFICATION.md:3. The optional non-blocking N-1
suggestion was also taken: LIMITATIONS.md's adabasic section gained an entry recording the
Recipient PubKeyHash→PaymentKeyHash nominal coarsening, which I spot-verified as accurate
against the source (`recipient: PubKeyHash`, Crowdfunding.scala:36, read this session).
Re-scoring the revised artifact: classes 1–4 carry over from round 1 unchanged (the body and
the substantive companions are untouched; the companion changes are limited to the new accurate
LIMITATIONS entry and the VERIFICATION.md regeneration line); class 5 now passes (both header
defects fixed, header↔ledger consistent); class 6 passes (I reproduced the recorded gate
byte-for-byte: exit 1, `…abas:84:1: [ABAS-E2101] TARGET requires a dotted target name`).
Per the dispatch verdict law — all round-1 corrections applied and all six classes pass, with
a6_confirmed true and the route rejecting sanctioned locked-surface forms — the verdict is
**ACCEPT**, coverage **accepted-pending-route**.

## Round-1 corrections — verification

| # | Round-1 finding (class) | Prescribed correction | Revised artifact state | Verdict |
|---|---|---|---|---|
| F-1 | header lane id `w2-cu-0012-adabasic` ≠ coverage.jsonl `w2-cu-012-adabasic` (class 5, ABA-24(2)) | artifact line 11 → `' lane: w2-cu-012-adabasic` | line 11 reads exactly `' lane: w2-cu-012-adabasic` (artifact read in full; git diff confirms the one-token edit) | **applied exactly** |
| F-2 | header date `2026-09-24` contradicts SOURCE.md:12, VERIFICATION.md:3, coverage.jsonl, authoring commit date (class 5) | artifact line 10 → `' date: 2026-09-26` | line 10 reads exactly `' date: 2026-09-26` | **applied exactly** |
| body law | — | do NOT change the policy body (lines 83–154) | `git diff 908fdbacc HEAD -- <artifact>` shows only lines 10–11 changed; body byte-identical | **honored** |
| N-1 (optional, non-blocking) | Recipient PubKeyHash→PaymentKeyHash coarsening noted only in-artifact | note it explicitly in LIMITATIONS.md | new adabasic entry added ("Recipient field type coarsened: the source datum declares Recipient PubKeyHash (:36); … PaymentKeyHash, the surface's signer type (Ctx.Signers is LIST OF PaymentKeyHash, LD-A3) — nominal coarsening per the CU-008 sibling precedent, disclosed in the artifact header schema note (review N-1, W2-r1)") — **accurate**: `recipient: PubKeyHash` verified at Crowdfunding.scala:36 by my own `sed -n '33,41p'` of the pinned corpus source this session; the artifact's schema note (line 79) and signer leg (:117) do spell PaymentKeyHash | **applied (optional); content verified accurate** |

Companion diff audit (`git diff 908fdbacc HEAD -- SOURCE.md LIMITATIONS.md VERIFICATION.md`):
SOURCE.md unchanged; LIMITATIONS.md adabasic section gained only the N-1 entry above (the other
LIMITATIONS hunks are in the karda/pascard sections — those languages' own round-1 corrections,
outside this cell but consistent with a wave-wide revise); VERIFICATION.md regenerated with the
date line now "2026-09-26 (regenerated after W2 revise round 1)" and the adabasic section
**unchanged** (exit 1, parse-rejected-route-prelock, diagnostic at 84:1 — see §6; the pascard
diagnostic hunk is that cell's business).

## Re-score of the six rubric classes on the revised artifact

### 1. Fidelity (blocking) — PASS (carried over; body byte-identical)

The policy body under review is the exact byte sequence the round-1 reviewer traced element by
element against `Crowdfunding.scala` (818 lines, sha256 `b5e1b0d1…d5155b1`): Donate failed
closed with every source leg enumerated (:262–283, :367–431), Withdraw/Reclaim expressible
regime legs rendered exactly in source order with the source's own operators (`>` from the
grounded strict `isEntirelyAfter`, `>=` :449–452, `<` :523–526, recipient-signature membership
:455–458) and then failed closed (ABA-22 rung b), Create rejected with the source's message
(:363–364), totality via `CASE ELSE` (LD-A4-identical string), donation-UTxO runs disclosed as
rejecting at the DIM, both mint surfaces recorded as purpose capability gaps, and the net
acceptance relation ("strictly stronger — the artifact accepts no spends") stated in the header
(lines 64–73) and LIMITATIONS. I read the revised artifact in full (154 lines) and the round-1
trace; nothing the revise touched intersects a policy-bearing element. **No class-1 finding.**

### 2. Surface legality (blocking) — PASS (carried over; A6 forms all sanctioned)

The revise changed only two apostrophe-comment tokens (a date and a lane id) — no form was
added, removed, or respelled. The round-1 form-by-form sanction table therefore applies
unchanged to the revised bytes: `CONTRACT…END CONTRACT` / `TARGET PlutusV3` / `USES
CampaignDatumV1` / `VALIDATOR…SPENDING CONTEXT Ctx…END VALIDATOR` / `DIM … AS … = Ctx.Datum` /
`SELECT CASE REDEEMER` with bare-constructor `CASE`s + `CASE ELSE` / `REQUIRE … >|>=|<| IN …` /
`REJECT "<message>"` / apostrophe comments — each sanctioned by the locked fixture
`test/family/locked_fc01/family_vesting_claim.abas` (sha256 `964b9604…f649d9`, re-hashed by me
this session, unchanged), the LD-A3/LD-A4 Phase-8 authorities, and ABA-01…ABA-24, including the
round-1-adjudicated datum-field-vs-datum-field compare (`TotalSum >= Goal`, `TotalSum < Goal`).
The style authority `sections/adabasic.md` is also byte-identical to the round-1 pin (my
`shasum`: `a7f5bde4…ba59`). **No class-2 finding.**

### 3. Idiomaticity (quality) — PASS (carried over)

Body unchanged: Family-prefixed PascalCase naming, four-space indentation, one REQUIRE per
policy condition in source order, ABA-12 dispatch with explicit totality, ABA-22 rung citations
in-artifact, header convention matching the accepted wave. **No class-3 finding.**

### 4. Honesty (blocking) — PASS

Every change the revise made is truthful: (a) the two header corrections *remove* the round-1
inaccuracies (date/lane now match SOURCE.md:12, VERIFICATION.md:3, coverage.jsonl line 191, and
the authoring/revise commit dates); (b) the new LIMITATIONS entry is accurate against the
source (:36, verified this session) and cites its provenance (CU-008 precedent, review N-1);
(c) VERIFICATION.md's "regenerated after W2 revise round 1" line is accurate (HEAD is the
revise commit), and its adabasic gate record matches my own reproduction exactly (§6) — no fake
verification data introduced; (d) the round-1-audited claims (provenance quintuple, boundary
groundings, net relation) are untouched. **No class-4 finding.**

### 5. License/provenance (blocking) — PASS (both findings resolved)

Header block (lines 1–12) complete per A1: unit id, corpus row CC-0012, repo, pin
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path, source sha256 (matches SOURCE.md:9 and the
round-1-verified corpus hash), license MIT (hygienic, A8), purpose spending, base commit
`2c2700d…`, date `2026-09-26`, lane `w2-cu-012-adabasic`, `reviewer: queued`. Header↔ledger
consistency re-audited this session against coverage.jsonl line 191 (READ ONLY): `"lane":
"w2-cu-012-adabasic"` ✓, `"date": "2026-09-26"` ✓, `"artifact_sha256": "4df2902e…d3f60"` ✓
(matches the revised bytes), `"baseline_pin": "2c2700dcc…"` ✓, `"review": "REVISE (W2 round 1)
— corrections applied; round-2 re-review queued"` ✓. **No class-5 finding.**

### 6. Parse evidence (blocking) — PASS (reproduced by me this session)

VERIFICATION.md (regenerated 2026-09-26) adabasic section records: command `dune exec adabasic
-- parse <artifact>` (executed via `_build/install/default/bin/adabasic`), exit 1, mechanical
state `parse-rejected-route-prelock`, diagnostic `…abas:84:1: [ABAS-E2101] TARGET requires a
dotted target name`. My own reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.abas:84:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical diagnostic, identical exit, at the same line 84 — exactly as the round-1 dossier
predicted (the one-token comment-line edits leave line numbering untouched). The rejection
stems from the locked-surface `TARGET PlutusV3` spelling (fixture:2) rejected by the pre-lock
route — documented baseline behavior, not an artifact defect. Every locked-surface form in the
revised artifact is sanctioned (§2), so per rubric §5 **A6 is confirmed: a6_confirmed = true**
and the artifact stands as **accepted-pending-route**. **No class-6 finding.**

## Checks run (this session)

1. `shasum -a 256` revised artifact → `4df2902e…d3f60` ✓ matches dispatch value and
   coverage.jsonl line 191.
2. Read round-1 dossier in full (REVIEW.md 368 lines + SHA256SUMS).
3. `git show 908fdbacc:<artifact> | shasum -a 256` → `326a6036…8d3419` ✓ matches the round-1
   pin — the diff baseline is the as-reviewed bytes.
4. `git diff 908fdbacc HEAD -- <artifact>` → exactly lines 10–11 changed (date, lane); body
   (83–154) byte-identical. F-1/F-2/body-law verified from this diff plus a full read of the
   revised artifact.
5. Read revised artifact in full (154 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md
   in full at HEAD.
6. `git diff 908fdbacc HEAD -- SOURCE.md LIMITATIONS.md VERIFICATION.md` → SOURCE.md unchanged;
   adabasic LIMITATIONS gained only the N-1 entry; VERIFICATION.md date line regenerated,
   adabasic gate record unchanged.
7. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic
   `…:84:1: [ABAS-E2101] TARGET requires a dotted target name` (reproduced byte-for-byte; §6).
8. coverage.jsonl line 191 read (READ ONLY): lane/date/sha256/diagnostic/parse_exit/review
   fields all consistent with the revised artifact and this review's reproduction.
9. `git log -1 --format='%H %ci'` → HEAD `811403f23…` dated 2026-09-26; `git cat-file -e
   2c2700dcc…` → base commit exists; `git status --porcelain -- <unit dir>` → clean (no
   uncommitted changes in the unit directory).
10. `shasum -a 256` locked fixture (`964b9604…f649d9`) and `sections/adabasic.md`
    (`a7f5bde4…ba59`) → both byte-identical to the round-1 pins (style authorities unchanged).
11. New LIMITATIONS entry spot-verified: `sed -n '33,41p` of the pinned corpus
    `Crowdfunding.scala` shows `recipient: PubKeyHash` at :36 ✓ (claim accurate).
12. `shasum -a 256` current SOURCE.md / LIMITATIONS.md / VERIFICATION.md → recorded in this
    dossier's SHA256SUMS.

## What I did NOT check

- I did not re-derive the round-1 fidelity/sanction traces from scratch (re-reading the corpus
  source in full, re-extracting the Phase-8 HTML authorities): the revised body is byte-identical
  to the bytes those traces scored (check 4), the style authorities are byte-identical to the
  round-1 pins (check 10), and the round-1 dossier's evidence is recorded and pinned; re-running
  them would audit the same bytes against the same authorities. The one **new** claim introduced
  by the revise (LIMITATIONS N-1 entry) was verified directly (check 11).
- I did not run `dune exec adabasic -- parse` itself (the `_build/install/default/bin/adabasic`
  binary it dispatches to was invoked directly — same executable per VERIFICATION.md's own
  parenthetical); no builds of any kind (`dune build`/`make` prohibited and not needed).
- I did not execute or compile any corpus code (read only, per law).
- The other four languages' artifacts of this unit and their LIMITATIONS/VERIFICATION hunks are
  out of scope (this review is the adabasic cell); their diff lines were noted only as
  consistent with a wave-wide revise.
- The translator's self-report is not in the repo and was not sought (bias control, plan §9);
  companions were audited as claims, not credited.
- No GLM/Qwen/Astra dispatch was made or needed; reviewer identity is as stated in the header.

## Round-2 disposition

Final round per L-5 (revise round 1 of ≤2 completed). All round-1 corrections applied exactly;
all six rubric classes pass on the revised bytes; A6 confirmed (route rejects sanctioned
locked-surface forms, failure reproduced and logged). **ACCEPT — coverage
accepted-pending-route.** No findings remain; no third round exists.
