// R4-P3 round-2 focused re-review — compiled clean this session, but workflow
// EXECUTION was unavailable in the fix-round worker's session, so it is staged
// here unrun for the controller to execute (CreateWorkflow path:..., or reuse
// the inline brief with the controller's own Agent tool).
// Reviewer model per the campaign's 2026-09-28 substitution (fourth review
// provider): account:zai-individual-coding-plan/GLM-5.3, fresh context — set
// subagent_model accordingly if the host catalog allows; the session model on
// this account is itself GLM-5.3, so an unset subagent_model is the same model.
// Everything the reviewer needs is in the single ask below (absolute paths; the
// script has no files/git/world calls, so it runs from any workspace).

interface ReviewResult {
  /** The dossier's verdict line: ACCEPT | REVISE | REJECT. */
  verdict: "ACCEPT" | "REVISE" | "REJECT";
  /** Commit hash of the dossier-only commit, or the empty string if none was made. */
  dossier_commit: string;
  /** Each gate the reviewer re-ran itself, one line: command and outcome. */
  gates: string[];
  /** Findings that block acceptance (empty on a clean ACCEPT); each with file:line evidence. */
  findings: string[];
}

phase("Round-2 focused re-review of the R4-P3 fix commit");

const reviewer = agent("R4-P3 round-2 senior reviewer", {
  system:
    "You are a fresh-context senior reviewer for a Cardano language-family compiler campaign " +
    "(residual-closure stage R4). You review with evidence: every claim in your dossier names " +
    "what you actually read and every check you actually ran this session; you never report a " +
    "check you did not run. Verdicts are ACCEPT | REVISE | REJECT, always with evidence. If a " +
    "verification step is impossible, record that plainly in the dossier rather than working " +
    "around it or softening an assertion. You are not the author of the work under review and " +
    "you have no stake in its acceptance; the easy move is to object with evidence, not to approve.",
});

const result = await reviewer.ask<ReviewResult>([
  "ROUND-2 FOCUSED RE-REVIEW — lane R4-P3 (CC-0238 recorded posture), residual-closure R4 wave 3.",
  "",
  "You are the round-2 fresh-context GLM-5.3 senior reviewer. The round-1 review returned REVISE;",
  "a fix commit landed; you verify the fix and write the round-2 dossier. Work in this worktree:",
  "/Users/angerman/Projects/zw3rk/cabol-r4p3-res01 (branch family/r4p3-res01). The controller",
  "repo /Users/angerman/Projects/zw3rk/cabol is READ-ONLY — never write there.",
  "",
  "Commits under review:",
  "- 606af5437 = round-1 REVISE dossier commit (REVIEW.md, the findings F1-F4 you verify against).",
  "- 9ec9627a0 = the fix commit you are reviewing (its parent is 606af5437).",
  "",
  "STEP 0 — read, in this order:",
  "1. lode/critical-review/residual-closure-r4/r4p3/REVIEW.md (the round-1 findings F1-F4).",
  "2. git show --stat 9ec9627a0 and git diff 606af5437..9ec9627a0 (the full fix diff).",
  "3. lode/language-family/residual-closure-2026-10-05/lanes/R4P3-REPORT.md (the corrected",
  "   derivation of record).",
  "4. The round-1 REVIEW.md already re-verified register citations verbatim",
  "   (STYLE-GUIDE.md rows CBL-25/PAS-15(7)/ABA-20/KRD-15/CLG-15/SUB-PARAM-1) and the goal law",
  "   at RESIDUAL-CLOSURE-2026-10-05.goal:131-132; spot-check two of them yourself, you need not",
  "   re-verify all.",
  "",
  "STEP 1 — verify the fix diff is documentation-only, name-by-name. Expected scope of",
  "606af5437..9ec9627a0 (13 files, all docs): five new '## R4-P3 CC-0238 posture' sections in",
  "CU-089/CU-105/CU-107/CU-161/CU-230 LIMITATIONS.md; five new '## R4-P3 R4P3 provenance'",
  "blocks in the same units' VERIFICATION.md; in-place edits confined to bytes the lane itself",
  "added on this branch: CU-087-utxo-indexer/LIMITATIONS.md (F2 sentence + F3 edge note),",
  "CU-084-transaction-level-minting/LIMITATIONS.md (F4 spelling-table trim), and",
  "lanes/R4P3-REPORT.md. Confirm ZERO bytes under src/, test/, no artifact extensions",
  "(.cabol/.pascard/.abas/.karda/.clog), no coverage.jsonl / ledger / register / style-guide",
  "changes, and that vs the lane base c07fd7ec2 the corpus diff is still pure append",
  "(git diff --numstat c07fd7ec2: deletions must be 0). Confirm the fix commit message carries",
  "no trailers of any kind and nothing was pushed.",
  "",
  "STEP 2 — verify F1 (HIGH, the derivation-of-record fix):",
  "a) The five named units now carry posture sections whose counted bullets are exactly:",
  "   CU-089 adabasic #3 (line ~11, function abstraction/ABA-20) + pascard #6 (line ~90, private",
  "   helpers/PAS-15(7)); CU-107 pascard #3 (has_valid_payment inlined, PAS-15(7)) + adabasic #9",
  "   (no functions/constants, ABA-13/16/20); CU-161 adabasic #5 (no functions/fixpoints,",
  "   ABA-20). Re-extract the numbered bullets yourself (the five canonical '## lang' sections",
  "   only; the '## karda — R…' disposition sections are excluded) and confirm each claimed",
  "   bullet exists at its claimed index and names the function shape.",
  "b) The two borderlines are adjudicated explicitly: CU-105 adabasic #8 IN and CU-230 adabasic",
  "   #3 IN (function form a leading named blocker; DESIGN-REVIEW SS1 multi-blocker precedent),",
  "   each with an in-section adjudication paragraph; CU-230 pascard #5 OUT with a named",
  "   recursion-leg reason.",
  "c) The re-count reconciles: REPORT §3 table must total 69 bullets / 21 units (cabol 15,",
  "   pascard 19, adabasic 18, karda 7, cardalog 10; six concentrated units = 46, tail = 23",
  "   bullets over 15 units). §4 lists all of them. Re-derive the arithmetic yourself.",
  "d) Every named exclusion is disclosed with a reason in §3 (CU-233; the non-counted cells of",
  "   CU-089/CU-105/CU-107/CU-161/CU-230; CU-001 pascard #3, CU-047 pascard #7, CU-210 pascard",
  "   #5, CU-204 cabol #4; CU-051, CU-213; the CU-043/CU-045 list-helper class).",
  "e) The 'two likeliest dossier-only units' framing inversion is corrected (§3 now states a",
  "   faithful application admits MORE units than the dossier's 18, not two fewer, and that the",
  "   residual disagreement is per-bullet membership inside shared units).",
  "f) REPORT §2 states the adjudication rule reproducibly (IN on named-function-form blocker or",
  "   wrapper-subject; OUT reasons enumerated).",
  "",
  "STEP 3 — verify F2 (MEDIUM): CU-087-utxo-indexer/LIMITATIONS.md posture section no longer",
  "claims the karda row's ledger note is refreshed via R4P3-dispositions.json. The corrected",
  "text must state the row keeps its R4P2K note (already callback-bearing) and that CU-087 is",
  "out of this lane's disposition scope (the dispositions file carries CU-083/085/088 only).",
  "Cross-check R4P3-dispositions.json and the CU-087 karda row's note in",
  "corpus-idiomatic/cardano-2026-08-29/coverage.jsonl (revision r4-p2-k, not R4P3).",
  "",
  "STEP 4 — verify F3 (LOW): the CU-087 cabol #4 vs CU-084 karda #3 adjudication asymmetry is",
  "resolved — CU-087's posture section now carries an explicit edge note for cabol #4 (kept IN",
  "on wrapper-subject grounds: the subject one_to_one_with_redeemer is the callback-consuming",
  "wrapper; named blockers data-shape), naming the mirror adjudications (CU-084 karda #3 OUT,",
  "CU-086 cabol #4 OUT) — or, if the bullet was dropped instead, the re-count reflects 68;",
  "either resolution is acceptable, the asymmetry was the defect.",
  "",
  "STEP 5 — verify F4 (NIT): REPORT §7 file-count line now states the true round-1 range",
  "(34 files: 32 modified + 2 new, the report itself being the second new file) and honestly",
  "describes the fix round's added files; CU-084's posture spelling table is trimmed to the",
  "languages actually carrying (b) bullets (karda row removed; the adjacent karda-cell",
  "disclosure sentence remains).",
  "",
  "STEP 6 — re-run the gates yourself in the worktree (they are the lane's gate list; use",
  "exactly these forms, serialized, no parallel loads):",
  "  DUNE_CACHE=enabled direnv exec . dune build -j 1        (expect exit 0)",
  "  python3 scripts/test/family/route_sweep.py --langs karda  (expect 154 rows, REGRESS 0)",
  "  shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}",
  "    and compare against lode/language-family/residual-closure-2026-10-05/fixture-pins-stage0.txt",
  "    (expect all five byte-equal — a docs-only diff cannot move them; verify).",
  "Record the actual outputs in the dossier. If any gate fails or regresses, that is evidence",
  "for REVISE, not something to work around.",
  "",
  "STEP 7 — write the round-2 dossier at",
  "lode/critical-review/residual-closure-r4/r4p3/REVIEW-R2.md",
  "with FIRST content line exactly 'verdict: ACCEPT' or 'verdict: REVISE' (or REJECT only for a",
  "law violation), second line exactly:",
  "reviewer: GLM-5.3 (residual-closure r4 R4-P3 round-2 focused re-review, fresh context)",
  "Then: scope reviewed; per-finding verification F1/F2/F3/F4 each with evidence (paths, line",
  "numbers, your re-derived counts, your gate outputs); what you verified clean; any new",
  "findings with severity. Be honest about what you did not check.",
  "",
  "STEP 8 — commit ONLY that file: git add lode/critical-review/residual-closure-r4/r4p3/REVIEW-R2.md",
  "then git commit with a plain message (no Co-authored-by, no attribution trailers of any",
  "kind), and NEVER push. Do not create, modify or stage any other file. After your commit,",
  "git status must be clean.",
  "",
  "Return: the verdict, the dossier commit hash (git rev-parse HEAD after your commit), your",
  "gate outcomes (one line each), and any findings (empty if none).",
].join("\n"));

return result;
