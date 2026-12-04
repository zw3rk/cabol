// R4-P2 round-2 focused re-reviews — three fresh-context GLM-5.3 lane reviewers, run in
// parallel, each writing + committing REVIEW-R2.md in its lane worktree, followed by a
// deterministic verification pass over the three dossier commits.
// Compiled cleanly 2026-10-12 but could NOT be executed in the originating session
// (workflow execution unavailable there). Re-dispatch from a capable session with:
//   CreateWorkflow({ name: "R4-P2 round-2 re-reviews (3 lanes)", path: this file })
// Reviewer model: session model (GLM-5.3 — the directed review provider). If the host
// exposes a model catalog, optionally pin subagent_model per the campaign ledger.

interface ReviewFinding {
  /** One sentence: the blocking problem. Only for REVISE/REJECT verdicts. */
  what: string;
  /** Where it lives, as file:line inside the lane worktree. */
  where: string;
  /** Command + output tail, or diff lines, that demonstrate the finding. */
  evidence: string;
  /** true only when a command you ran (exit code or observed output) demonstrates this finding. */
  commandDemonstrated: boolean;
  /** How much it matters. Reserve "high" for a wrong result or a campaign-law violation. */
  severity: "low" | "medium" | "high";
}

interface LaneReview {
  /** ACCEPT, REVISE or REJECT. */
  verdict: "ACCEPT" | "REVISE" | "REJECT";
  /** Blocking findings — empty when ACCEPT. */
  findings: ReviewFinding[];
  /** Every check you ran, one per line, as: command -> outcome (tail). */
  evidence: string;
  /** What you could not check, and why. */
  gaps: string;
  /** Absolute path of the REVIEW-R2.md dossier you committed. */
  dossierPath: string;
  /** Full hash of the commit containing only the dossier. */
  dossierCommit: string;
  /** 2-4 sentences: the basis of the verdict, for the campaign coordinator. */
  summary: string;
}

interface Lane {
  id: string;
  slug: string;
  worktree: string;
  branch: string;
  anchors: string;
  findingsText: string;
}

interface Finding {
  /** Path (absolute into the lane worktree) the finding is about. */
  where: string;
  /** One sentence: what is wrong, or what was found. */
  what: string;
  /** What showed it: the lines read, or the command and the output that proved it. */
  evidence: string;
  /** "verified" when a deterministic check or command output confirmed it; "unconfirmed" otherwise. */
  status: "verified" | "unconfirmed";
  /** How much it matters. Reserve "high" for a wrong result or a law violation. */
  severity: "low" | "medium" | "high";
}

interface WorkflowReport {
  /** Two or three sentences answering what the user asked for. */
  conclusion: string;
  findings: Finding[];
  /** What the run checked and how: the commands it ran, the files it covered. */
  verified: string[];
  /** What the run did not look at or could not check, and why. */
  notCovered: string[];
}

interface CommitCheck {
  lane: string;
  headHash: string;
  commitOk: boolean;
  onlyDossierFile: boolean;
  firstLineOk: boolean;
  identityOk: boolean;
  noTrailerOk: boolean;
  filesInCommit: string[];
}

const lanes: Lane[] = [
  {
    id: "R4P2C",
    slug: "r4p2c",
    worktree: "/Users/angerman/Projects/zw3rk/cabol-r4p2c-res01",
    branch: "family/r4p2c-res01",
    anchors:
      "round-1 review commit f7178b5bb; the fix is 2 commits beyond it: 8a73204cd (corpus corrections) then 6bb5d0b84 (report corrections)",
    findingsText:
      "- F1 the CU-045 clause now the CU-044/CU-212 pattern (own-hash named as the FAM-2 residual; the NFT/LP/Admin external components served);\n" +
      "- F2 CU-214#6 and CU-207#9 derived (mixed + dead-consumer) with the corrected derivation of record reconciling 68+39=107;\n" +
      "- F3 the self-HEAD corrected.",
  },
  {
    id: "R4P2P",
    slug: "r4p2p",
    worktree: "/Users/angerman/Projects/zw3rk/cabol-r4p2p-res01",
    branch: "family/r4p2p-res01",
    anchors:
      "round-1 review commit 93541194f; the fix is 1 commit beyond it: 395123f5b (P2 revise round — F1 blocker-history correction at every site, F2 mesh-edge disclosure)",
    findingsText:
      "- F1 the CU-201 note now ONE standing blocker (the 64-hex TxId decoder) + the honest retired-at-R3 history, consistently across ALL sites (dispositions.json, report §2a + finding 4, LIMITATIONS.md:60) — run the route yourself: dune exec pascard -- parse examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard (from the worktree; use the exact CLI form the dossier/LIMITATIONS records if it differs) must exit 1 with 37:37 PASC-P5-E010 as the first error, line 36 parsing;\n" +
      "- F2 the mesh-edge disclosure present with the 14-unit follow-up list and the justified deferral.",
  },
  {
    id: "R4P2K",
    slug: "r4p2k",
    worktree: "/Users/angerman/Projects/zw3rk/cabol-r4p2k-res01",
    branch: "family/r4p2k-res01",
    anchors:
      "round-1 review commit 1a96e45f3; the fix is 1 commit beyond it: e3d8577ff (review fix round — F1 SS2a exclusion partition, F2 CU-010 AmmParams corrected to MIXED)",
    findingsText:
      "- F1 §2a now reconciles 9+2+3+23=37 with the (b)-class bullet;\n" +
      "- F2 CU-010's AmmParams corrected to MIXED with the dated marker.",
  },
];

const reviewerPersona = {
  system:
    "You are a GLM-5.3 senior reviewer for the CABOL language-family completion campaign, judging with fresh eyes: you never authored this lane's work and you did not perform its round-1 review. Every claim you make is backed by a command you ran or a diff you read; never report a check you did not run, and say plainly what you could not check. Verdicts are ACCEPT | REVISE | REJECT with evidence. A documentation-only fix that addresses every round-1 finding per its dossier instruction, touches zero artifact/src/test bytes, and re-runs its fix-scope gates cleanly earns ACCEPT; anything less earns REVISE with blocking findings. If a gate is impossible to pass or your instructions conflict, escalate and say so plainly rather than working around it. You edit nothing except the single dossier file you are told to write.",
};

log("Dispatching three fresh-context GLM-5.3 round-2 reviewers, one per lane worktree");

phase("Round-2 focused re-review of the three lanes in parallel");
const reviews: LaneReview[] = await Promise.all(
  lanes.map(async (lane: Lane) => {
    const instructions =
      "You are a fresh-context GLM-5.3 senior reviewer performing the focused round-2 re-review for lane " +
      lane.id +
      " (residual-closure R4-P2). You are NOT the author and NOT the round-1 reviewer. Work only in the worktree " +
      lane.worktree +
      " (branch " +
      lane.branch +
      "): use git -C " +
      lane.worktree +
      " for every git call and run every command from that worktree. Never touch the controller checkout /Users/angerman/Projects/zw3rk/cabol or any other worktree.\n\n" +
      "ROUND-1: the dossier at lode/critical-review/residual-closure-r4/" +
      lane.slug +
      "/REVIEW.md (on this branch) verdicted REVISE with documentation-only findings. Expected anchors (verify them yourself from git log, then read the fix commits' diffs in full): " +
      lane.anchors +
      ".\n\n" +
      "YOUR JOB (bounded — documentation fixes, not code):\n" +
      "1. Read the fix diff: confirm it is EXACTLY documentation-only (LIMITATIONS/VERIFICATION/report/dispositions text; ZERO artifact/src/test bytes; if the dispositions JSON changed, re-validate its contract).\n" +
      "2. Verify each round-1 finding is fixed per its dossier instruction:\n" +
      lane.findingsText +
      "\n" +
      "3. Spot-run the gates the fix scope demands: dune build -j 1; your language's sweep with 0 REGRESS (use the exact sweep invocation recorded in the round-1 dossier or the lane report, re-run it, record the tail); fixture pins unchanged. Scheduling law: dune -j 1 and sequential runners; if a timing-sensitive gate is contended, record it as inconclusive and re-run the smallest affected gate after contention drops — never weaken a semantic, timeout or cleanup assertion.\n" +
      "4. Write the dossier at lode/critical-review/residual-closure-r4/" +
      lane.slug +
      "/REVIEW-R2.md — FIRST content line exactly 'verdict: ACCEPT' or 'verdict: REVISE' (matching your verdict). Body: reasoning, checks with tails, and the identity line exactly: reviewer: GLM-5.3 (residual-closure r4 " +
      lane.id +
      " round-2 focused re-review, fresh context). Then commit ONLY that file in the worktree: git -C " +
      lane.worktree +
      " add lode/critical-review/residual-closure-r4/" +
      lane.slug +
      "/REVIEW-R2.md && git -C " +
      lane.worktree +
      " commit -m '<plain descriptive message>'. Plain message, no Co-authored-by / Generated-by / Assisted-by or any analogous trailer; stage nothing else; do not push. Do not edit any file other than that dossier.\n\n" +
      "Return your typed result: verdict, findings (blocking only), evidence (every check with its tail), gaps, dossierPath (absolute), dossierCommit (full hash), summary.";
    const review = await agent("Round-2 re-reviewer for " + lane.id, reviewerPersona).ask<LaneReview>(
      instructions,
    );
    report({
      lane: lane.id,
      verdict: review.verdict,
      basis: review.summary,
      dossierCommit: review.dossierCommit,
    });
    return review;
  }),
);

phase("Verify each lane's dossier commit landed exactly as claimed");
const checks: CommitCheck[] = [];
for (let i = 0; i < lanes.length; i += 1) {
  const lane = lanes[i];
  const review = reviews[i];
  const msg = await world.run("git", ["-C", lane.worktree, "log", "-1", "--format=%H%n%B"]);
  const stat = await world.run("git", ["-C", lane.worktree, "show", "--name-only", "--format=", "HEAD"]);
  const content = await world.run("git", [
    "-C",
    lane.worktree,
    "show",
    "HEAD:lode/critical-review/residual-closure-r4/" + lane.slug + "/REVIEW-R2.md",
  ]);
  const msgLines = msg.stdout.split("\n");
  const headHash = (msgLines[0] || "").trim();
  const body = msgLines.slice(1).join("\n");
  const statFiles = stat.stdout
    .split("\n")
    .map((l: string) => l.trim())
    .filter((l: string) => l.length > 0);
  const firstLine = ((content.stdout.split("\n"))[0] || "").trim();
  const claimed = (review.dossierCommit || "").trim();
  const commitOk =
    claimed.length >= 7 && headHash.length >= 7 && (headHash.startsWith(claimed) || claimed.startsWith(headHash));
  const onlyDossierFile = statFiles.length === 1 && (statFiles[0] || "").includes("REVIEW-R2.md");
  const firstLineOk = firstLine === "verdict: " + review.verdict;
  const identityOk = content.stdout.includes(
    "reviewer: GLM-5.3 (residual-closure r4 " + lane.id + " round-2 focused re-review, fresh context)",
  );
  const noTrailerOk = !/(co-authored-by|generated-by|assisted-by)\s*:/i.test(body);
  checks.push({
    lane: lane.id,
    headHash: headHash,
    commitOk: commitOk,
    onlyDossierFile: onlyDossierFile,
    firstLineOk: firstLineOk,
    identityOk: identityOk,
    noTrailerOk: noTrailerOk,
    filesInCommit: statFiles,
  });
  const clean = commitOk && onlyDossierFile && firstLineOk && identityOk && noTrailerOk;
  log(lane.id + " dossier commit " + headHash + (clean ? " verified clean" : " FAILED deterministic verification"));
}

const acceptIds: string[] = [];
const reviseIds: string[] = [];
lanes.forEach((lane: Lane, i: number) => {
  (reviews[i].verdict === "ACCEPT" ? acceptIds : reviseIds).push(lane.id);
});

const findings: Finding[] = [];
const verified: string[] = [];
const notCovered: string[] = [];

lanes.forEach((lane: Lane, i: number) => {
  const review = reviews[i];
  const check = checks[i];
  const checkOk = check.commitOk && check.onlyDossierFile && check.firstLineOk && check.identityOk && check.noTrailerOk;
  findings.push({
    where: review.dossierPath,
    what: lane.id + ": round-2 verdict " + review.verdict + " — " + review.summary,
    evidence: review.evidence.substring(0, 1500),
    status: checkOk ? "verified" : "unconfirmed",
    severity: review.verdict === "ACCEPT" ? "low" : "high",
  });
  review.findings.forEach((f: ReviewFinding) => {
    findings.push({
      where: f.where,
      what: lane.id + " blocking: " + f.what,
      evidence: f.evidence.substring(0, 1500),
      status: f.commandDemonstrated ? "verified" : "unconfirmed",
      severity: f.severity,
    });
  });
  verified.push(
    lane.id +
      ": REVIEW-R2.md committed at " +
      check.headHash +
      " (deterministically checked: only file in commit, first line matches verdict, identity line present, no trailers); reviewer gate evidence: " +
      review.evidence.substring(0, 400),
  );
  if (review.gaps && review.gaps.trim().length > 0) {
    notCovered.push(lane.id + ": " + review.gaps);
  }
  if (!checkOk) {
    findings.push({
      where: lane.worktree + " @ " + check.headHash,
      what:
        lane.id +
        ": dossier commit failed deterministic verification (commitOk=" + String(check.commitOk) +
        ", onlyDossierFile=" + String(check.onlyDossierFile) +
        ", firstLineOk=" + String(check.firstLineOk) +
        ", identityOk=" + String(check.identityOk) +
        ", noTrailerOk=" + String(check.noTrailerOk) + ")",
      evidence: "files in commit: " + check.filesInCommit.join(" ; "),
      status: "verified",
      severity: "high",
    });
  }
});

notCovered.push(
  "The coordinator script deterministically verified the three dossier commits but did not independently re-run each lane's dune/sweep gates; gate evidence is the reviewers' recorded command tails in the committed dossiers.",
);

const conclusion =
  acceptIds.length +
  "/3 lanes ACCEPT (" +
  (acceptIds.join(", ") || "none") +
  "); " +
  (reviseIds.length === 0
    ? "no lane verdicted REVISE — all three documentation fix rounds hold."
    : "REVISE: " + reviseIds.join(", ") + " — blocking findings listed below.") +
  " Reviewer per lane: GLM-5.3, fresh context (dispatch model per the run's subagent_model setting; GLM-5.3 if unset).";

const finalReport: WorkflowReport = {
  conclusion: conclusion,
  findings: findings,
  verified: verified,
  notCovered: notCovered,
};
return finalReport;
