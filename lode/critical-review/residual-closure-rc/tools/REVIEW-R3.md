verdict: ACCEPT
# Independent round-3 review of the RC maintenance tools
reviewer: gpt-6.1-sol (codex CLI, fresh context, round-3 narrow re-review of the remaining R4 item; assigned by the user on 2026-10-13)

## Scope

Reviewed `family/rc-tools` at `abb2f7907140dd12d0f97c9a5af9dc23dda6cba6`, its diff, and round 2's header census and required change. Scope is the remaining R4 header-identification defect and regressions in previously verified behavior. Within this scope, I would let both tools run on the real corpus as they are. No implementation changes or sub-agents.

## Resolution of R4

**Resolved.** My independent scan covers all 770 artifacts, independently checks their agreement with the ledger's artifact set, and scans each complete leading comment without relying on `unit-id:`, `reviewer:` or consecutive key runs. All **1,540 primary lane/purpose fields** match the tool's original lines, value spans and values: **0 omitted, 0 different, 0 unexpected, 0 ambiguous**. The 13 formerly omitted primary fields in seven artifacts are found. CU-162 PasCard's primary and repeated lanes at lines **12 and 81** are both identified. All **28 explanatory purpose paragraphs** (13 lowercase, 15 capitalized), individually examined with source context, remain excluded.

The rule is sound for the current corpus: continuations no longer terminate the primary block; `reviewer:` or a blank ends it; the actual leading-comment boundary excludes body comments. Independent body-comment probes pass for all five languages, including a complete date/lane/reviewer-shaped body stanza. A probe using real CU-162 bytes rewrites both lanes together when authorized and refuses differing repeated lanes without changing bytes. Precisely, equality is enforced for lane/purpose values; date/reviewer delimit the trailer and are preserved, including CU-162's existing longer reviewer suffix. This satisfies R4's repeated-lane requirement.

## Your runs

From `/Users/angerman/Projects/zw3rk/cabol-rc-tools`, with `PYTHONDONTWRITEBYTECODE=1`:

```sh
B=/Users/angerman/Projects/zw3rk/cabol-r4ri-res01/_build/install/default/bin/
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/rc-tools-r3-probes
git show abb2f7907
python3 -m unittest scripts/test/family/test_convention_normalize.py scripts/test/family/test_verification_rebaseline.py
python3 "$P/census.py"
python3 "$P/header_boundary_probes.py"
python3 scripts/test/family/convention_normalize.py --bindir "$B" --date 2026-10-13
python3 scripts/test/family/verification_rebaseline.py --bindir "$B" --date 2026-10-13
python3 -u "$P/apply_proof.py"
```

- Unit tests: exit **0**, **47 tests**, OK. Independent census and boundary probes: exit **0**.
- H-3 dry run: exit **0**; **210 artifacts in 67 units**, **146 lane / 73 purpose rewrites**, **5 purpose values left alone**, **0 ambiguous**, **210 unchanged / 0 differing routes**. My independently computed plan agrees exactly. One repeated metadata lane is reported. Date drift becomes **637**, versus round 2's 630, because the seven newly recognized headers include dates; dates remain census-only.
- N-1 check: expected exit **1**; **707 of 770 blocks** would change in 154 units, four locked blocks kept, zero skips or ledger mismatches. Its complete stdout is byte-identical to round 2's **101,975-byte** output.

Evidence and reproducible reviewer scripts are under `$P`: `header-census.json`, `narrative.txt`, `census.txt`, `header-boundary-probes.txt`, `unittest.txt`, `h3-dryrun.*`, `n1-check.*`, and `apply-proof.txt`. CLI command vectors, exits and full stdout/stderr are retained.

## The apply proof

Fresh `$P/apply-root` contains complete CU-171, CU-176, CU-162, CU-005, CU-134 and CU-084 directories, their **30 coverage rows**, **six catalogue rows**, all matching disposition rows and copied locked fixtures. Applied N-1 then H-3 using the supplied binaries, `--root "$P/apply-root" --date 2026-10-13 --apply --yes`; both exit **0**. The independent byte/value oracle imports neither reviewed implementation.

N-1 changes **28 blocks**, only the four owned bullets and provenance; all 30 blocks agree with independent direct routes, including CU-084's full **551-character** diagnostic. H-3 changes **12 artifacts in three units**, **10 lane / 5 purpose values**, their digest pins and provenance. Every new pin equals the output file's SHA-256; raw ledger rows change only in that digest. Catalogue/dispositions, untouched rows, continuations, explanatory values and all remaining file bytes are unchanged. CU-171 Cardalog, CU-176 AdaBASIC, CU-162 PasCard and CU-134 AdaBASIC remain byte-identical controls. All 12 independent before/after route pairs agree, excluding only Cardalog's two source-byte/fingerprint fields. A second apply of **each tool exits 0 and changes no byte**, across the complete scratch snapshot.

## Findings

None. R4 is resolved; no regression observed within the requested scope.

## What you did not check

No new review dimensions, full-corpus scratch apply, repeat of round 2's entire fault-injection campaign, compiler qualification, build, dune, lake, proof job, release qualification, commit or publication. No real-tree apply. Before writing this dossier, **1,330 real-tree corpus/ledger/fixture/tool/review files had identical hashes** and Git was clean. Only this dossier is changed in the worktree.
