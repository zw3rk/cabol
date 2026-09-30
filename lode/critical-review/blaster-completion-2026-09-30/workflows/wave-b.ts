// Wave B — four parallel fast-gate repair lanes (campaign blaster-completion-2026-09-30)
// Workers: GLM-5.3-Flash (set via CreateWorkflow subagent_model at submission) in
// isolated task worktrees. Controller-owned checks verify ACL compliance (committed
// AND working-tree state), commit trailers, and a non-empty diff before the lane's
// primary gate re-runs each WO's verification command deterministically. One ACL
// fix round plus up to two gate fix rounds per lane.

interface WorkerReport {
  /** Full SHAs of the commits made on the task branch (may be empty when blocked). */
  commits: string[];
  /** implemented = WO complete and committed; blocked = stopped with reasons; failed = could not finish. */
  verdict: "implemented" | "blocked" | "failed";
  /** Two or three sentences: what was changed and why. */
  summary: string;
  /** Every verification command the worker ran, with its exit code. */
  verification: { command: string; exitCode: number }[];
  /** One paragraph: the red evidence before the fix and the green evidence after. */
  redGreen: string;
  /** Remaining risks, open questions, or "none". */
  risks: string;
}

interface LaneSpec {
  lane: string;
  branch: string;
  worktree: string;
  woPath: string;
  /** Exact allowed write paths (controller-side ACL check). */
  acl: string[];
  /** Lane-specific build constraints quoted verbatim in the prompt. */
  buildPolicy: string;
  /** Lane addendum quoted verbatim in the prompt (controller amendments to the WO). */
  addendum: string;
  /** Primary gate: command + argv-builder, run after the worker reports. */
  gateCmd: string;
  gateArgs: (wt: string) => string[];
}

const BASE = "81e95a325";
const DOSSIER = "lode/critical-review/blaster-completion-2026-09-30";
const CONTROLLER_REPO = "/Users/angerman/Projects/zw3rk/cabol";
const FORBIDDEN_TRAILER_RES: RegExp[] = [
  /^\s*co-authored-by:/im,
  /^\s*generated-by:/im,
  /^\s*assisted-by:/im,
];

/** Normalize a worker report so later interpolation can never print undefined. */
function normalizeReport(r: WorkerReport): WorkerReport {
  const safe: WorkerReport = {
    commits: Array.isArray(r?.commits) ? r.commits : [],
    verdict: r?.verdict === "implemented" || r?.verdict === "blocked" ? r.verdict : "failed",
    summary: typeof r?.summary === "string" ? r.summary : "",
    verification: Array.isArray(r?.verification) ? r.verification : [],
    redGreen: typeof r?.redGreen === "string" ? r.redGreen : "",
    risks: typeof r?.risks === "string" ? r.risks : "",
  };
  return safe;
}

const LANES: LaneSpec[] = [
  {
    lane: "B-SEL",
    branch: "blaster/bsel-20260930",
    worktree: "/Users/angerman/Projects/zw3rk/cabol-blaster-bsel-20260930",
    woPath: `${DOSSIER}/WO-B-SEL.md`,
    acl: ["scripts/test_blaster_ctf_strict.sh", "scripts/test_blaster_ctf_strict_driver.sh"],
    buildPolicy: "This lane is shell only: no Lake, no nix commands of any kind, no dune build.",
    addendum: "None.",
    gateCmd: "make",
    gateArgs: (wt) => ["-C", wt, "test-blaster-ctf-driver"],
  },
  {
    lane: "B-ENV",
    branch: "blaster/benv-20260930",
    worktree: "/Users/angerman/Projects/zw3rk/cabol-blaster-benv-20260930",
    woPath: `${DOSSIER}/WO-B-ENV.md`,
    acl: [
      "test/blaster_prep_cek/run_ctf_matrix.sh",
      "scripts/test_blaster_ctf_prep_cek_matrix_unit.sh",
      "test/blaster_prep_cek/fake_ctf_driver.sh",
    ],
    buildPolicy: "This lane is shell only: no Lake, no nix commands of any kind, no dune build.",
    addendum:
      "The controller has already pre-built _build/default/src/cabol.exe in your worktree; " +
      "do not rebuild it and do not run dune. If that file is missing or not executable, " +
      "report verdict \"blocked\" with that as the reason.",
    gateCmd: "make",
    gateArgs: (wt) => ["-C", wt, "test-blaster-ctf-prep-cek-matrix-unit"],
  },
  {
    lane: "B-HB",
    branch: "blaster/bhb-20260930",
    worktree: "/Users/angerman/Projects/zw3rk/cabol-blaster-bhb-20260930",
    woPath: `${DOSSIER}/WO-B-HB.md`,
    acl: ["scripts/test_blaster_product_integrity_structural.sh", "flake.nix"],
    buildPolicy:
      "This lane edits one shell script and one nix expression: no Lake, no nix build/develop/flake " +
      "check/eval commands, no dune build. Validate the repointed flake check by replicating its " +
      "grep + JSON assertions with bash/python3 only.",
    addendum:
      "Controller amendment to the WO: your ACL is exactly the two named files — do NOT create " +
      "any new file. Where the WO asks for a standalone pin-check test, implement it as a new " +
      "subcheck inside scripts/test_blaster_product_integrity_structural.sh instead (red→green " +
      "evidence still required).",
    gateCmd: "make",
    gateArgs: (wt) => ["-C", wt, "test-blaster-product-integrity-structural"],
  },
  {
    lane: "B-CAP",
    branch: "blaster/bcap-20260930",
    worktree: "/Users/angerman/Projects/zw3rk/cabol-blaster-bcap-20260930",
    woPath: `${DOSSIER}/WO-B-CAP.md`,
    acl: ["scripts/test_blaster_direct_matrix.sh", "scripts/test_blaster_direct_matrix_caps.sh"],
    buildPolicy: "This lane is shell only: no Lake, no nix commands of any kind, no dune build.",
    addendum:
      "Your new test file scripts/test_blaster_direct_matrix_caps.sh must be runnable as " +
      "`bash scripts/test_blaster_direct_matrix_caps.sh` after cd into the worktree root, must " +
      "locate the repo root from its own path (like sibling scripts), and must do all scratch " +
      "work under a fresh mktemp -d directory.",
    gateCmd: "bash",
    gateArgs: (wt) => ["-c", `cd ${wt} && timeout 240 bash scripts/test_blaster_direct_matrix_caps.sh`],
  },
];

function askText(spec: LaneSpec): string {
  return [
    `You are a GLM-5.3-Flash implementation worker on the CABOL Blaster completion campaign.`,
    ``,
    `Your worktree (do ALL work here; your shell starts elsewhere — cd into it first and re-check`,
    `pwd before any write): ${spec.worktree}`,
    `Task branch (already checked out, do not create another): ${spec.branch}`,
    `Branch base commit: ${BASE}`,
    ``,
    `Read first, completely, from inside your worktree:`,
    `- ${spec.woPath} (your work order — follow it exactly; its Allowed writes are your ACL)`,
    `- ${DOSSIER}/WORK-ORDER-COMMON.md (binding terms, all ten)`,
    `- ${DOSSIER}/interfaces-freeze.md (frozen shared interfaces)`,
    ``,
    `Base-commit note: your WO's "Base commit" line names the parent dossier commit d1e581825;`,
    `your actual branch base is its direct child ${BASE} (the only delta is the WO base-line`,
    `correction itself). Use ${BASE} in every diff/commit command.`,
    ``,
    `Working method: inspect before editing; add the failing tests named by the WO and show`,
    `them fail (record the red output); implement the minimal correct change; make every WO`,
    `test pass; run the WO's exact bounded verification commands; inspect your complete diff`,
    `(git -C ${spec.worktree} diff ${BASE}..HEAD) and confirm every changed file is inside`,
    `your ACL; then make one or more clean semantic commits on the task branch.`,
    ``,
    `Controller amendment to your work order${spec.addendum === "None." ? ": none." : `: ${spec.addendum}`}`,
    ``,
    `Hard constraints:`,
    `- Write ONLY inside your WO's allowed paths. Never write into ${CONTROLLER_REPO} or any other worktree.`,
    `- ${spec.buildPolicy}`,
    `- Bound any command that can exceed 120 s with timeout(1).`,
    `- Never weaken or delete an existing correct test. The CABOL surface is frozen: no`,
    `  lexer/parser/grammar/corpus-syntax changes.`,
    `- No push. No Co-authored-by/Generated-by/Assisted-by trailers in commit messages.`,
    `- If the work order cannot be completed as written, stop and report verdict "blocked"`,
    `  with exact reasons; do not improvise scope. If a check is impossible to pass or your`,
    `  instructions contradict each other, say so plainly rather than working around it.`,
    ``,
    `Return JSON of this shape:`,
    `{"commits": ["<full SHA>", ...], "verdict": "implemented"|"blocked"|"failed",`,
    ` "summary": "...", "verification": [{"command": "...", "exitCode": 0}],`,
    ` "redGreen": "...", "risks": "..."}`,
  ].join("\n");
}

/** Controller-owned ACL / trailer / working-tree invariants (workers cannot write these). */
interface IntegrityCheck {
  ok: boolean;
  detail: string;
}

async function integrityChecks(spec: LaneSpec): Promise<IntegrityCheck> {
  let diffFiles: string[] = [];
  try {
    const diff = await world.run("git", ["-C", spec.worktree, "diff", "--name-only", `${BASE}..HEAD`], { timeoutMs: 60_000 });
    if (diff.exitCode !== 0) return { ok: false, detail: `git diff failed (exit ${diff.exitCode}): ${diff.stderr.slice(0, 500)}` };
    diffFiles = diff.stdout.split("\n").map((l) => l.trim()).filter((l) => l.length > 0);
  } catch (err) {
    return { ok: false, detail: `git diff could not run: ${String(err)}` };
  }
  if (diffFiles.length === 0) return { ok: false, detail: "empty diff: no commits or no changed files on the task branch" };
  const outside = diffFiles.filter((f) => !spec.acl.includes(f));
  if (outside.length > 0) return { ok: false, detail: `files outside ACL: ${outside.join(", ")}` };
  // The gate executes the working tree, so the working tree must be clean of
  // out-of-ACL tracked modifications too, and fully committed at gate time —
  // an uncommitted gate subject would let a lane pass on unmergeable work.
  try {
    const wtDiff = await world.run("git", ["-C", spec.worktree, "diff", "--name-only", BASE], { timeoutMs: 60_000 });
    if (wtDiff.exitCode !== 0) return { ok: false, detail: `working-tree diff failed (exit ${wtDiff.exitCode})` };
    const wtFiles = wtDiff.stdout.split("\n").map((l) => l.trim()).filter((l) => l.length > 0);
    const wtOutside = wtFiles.filter((f) => !spec.acl.includes(f));
    if (wtOutside.length > 0) return { ok: false, detail: `uncommitted tracked files outside ACL: ${wtOutside.join(", ")}` };
  } catch (err) {
    return { ok: false, detail: `working-tree diff could not run: ${String(err)}` };
  }
  try {
    const st = await world.run("git", ["-C", spec.worktree, "status", "--porcelain"], { timeoutMs: 60_000 });
    if (st.exitCode !== 0) return { ok: false, detail: `git status failed (exit ${st.exitCode})` };
    const dirtyLines = st.stdout.split("\n").map((l) => l.trim()).filter((l) => l.length > 0);
    if (dirtyLines.length > 0) return { ok: false, detail: `worktree not fully committed at gate time (${dirtyLines.length} pending entr${dirtyLines.length === 1 ? "y" : "ies"}; commit or clean everything, including new files, before finishing)` };
  } catch (err) {
    return { ok: false, detail: `git status could not run: ${String(err)}` };
  }
  try {
    const log = await world.run("git", ["-C", spec.worktree, "log", `--format=%B`, `${BASE}..HEAD`], { timeoutMs: 60_000 });
    if (log.exitCode !== 0) return { ok: false, detail: `git log failed (exit ${log.exitCode})` };
    const hit = FORBIDDEN_TRAILER_RES.filter((re) => re.test(log.stdout));
    if (hit.length > 0) return { ok: false, detail: `forbidden attribution trailers present: ${hit.map((r) => r.source).join(", ")}` };
  } catch (err) {
    return { ok: false, detail: `git log could not run: ${String(err)}` };
  }
  return { ok: true, detail: `${diffFiles.length} changed file(s), all inside ACL; working tree clean outside ACL; no forbidden trailers` };
}

artifact.board("lanes", {
  title: "Wave B lanes",
  key: "lane",
  status: "status",
  columns: ["working", "acl-fix", "gate-pass", "gate-failed", "blocked"],
  cardTitle: "lane",
  detail: [{ field: "commits", label: "Commits" }, { field: "summary", label: "Summary" }],
});

phase("Run the four Wave-B repair lanes in parallel");

interface LaneOutcome {
  lane: string;
  report: WorkerReport;
  gateExit: number | null;
  gateVerified: boolean;
  aclHeld: boolean;
  integrityDetail: string;
}

const outcomes: LaneOutcome[] = await Promise.all(
  LANES.map(async (spec): Promise<LaneOutcome> => {
    const empty: WorkerReport = { commits: [], verdict: "failed", summary: "", verification: [], redGreen: "", risks: "" };
    try {
      const worker = agent(`worker-${spec.lane}`, {
        system:
          "You are a meticulous implementation worker: minimal correct changes, TDD, exact " +
          "command evidence, honest reporting. You never approve your own work and never " +
          "paper over a failing gate.",
      });
      report({ lane: spec.lane, status: "working", commits: "", summary: "lane dispatched" }, "lanes");

      let reportResult = normalizeReport(await worker.ask<WorkerReport>(askText(spec)));

      if (reportResult.verdict === "blocked") {
        report({ lane: spec.lane, status: "blocked", commits: reportResult.commits.join(" "), summary: reportResult.summary }, "lanes");
        return { lane: spec.lane, report: reportResult, gateExit: null, gateVerified: false, aclHeld: false, integrityDetail: "not checked (worker blocked)" };
      }

      // Controller-owned integrity check; one fix round for a mechanical violation.
      let integrity = await integrityChecks(spec);
      if (!integrity.ok) {
        report({ lane: spec.lane, status: "acl-fix", commits: reportResult.commits.join(" "), summary: integrity.detail }, "lanes");
        reportResult = normalizeReport(
          await worker.ask<WorkerReport>(
            [
              `The controller's integrity check found a violation:`,
              integrity.detail,
              ``,
              `Repair it strictly within your work order (revert stray files, remove forbidden`,
              `trailers by rewriting commits with git commit --amend / rebase, commit real work`,
              `if the diff was empty), then return the same JSON shape.`,
            ].join("\n"),
          ),
        );
        if (reportResult.verdict === "blocked") {
          report({ lane: spec.lane, status: "blocked", commits: reportResult.commits.join(" "), summary: reportResult.summary }, "lanes");
          return { lane: spec.lane, report: reportResult, gateExit: null, gateVerified: false, aclHeld: false, integrityDetail: "worker blocked during integrity fix" };
        }
        integrity = await integrityChecks(spec);
      }

      let gateExit: number | null = null;
      let gateVerified = false;
      let gateStdout = "";
      let gateStderr = "";

      if (integrity.ok) {
        for (let round = 0; round <= 2; round += 1) {
          try {
            const gate =
              spec.gateCmd === "make"
                ? await world.run("make", spec.gateArgs(spec.worktree), { timeoutMs: 360_000 })
                : await world.run("bash", spec.gateArgs(spec.worktree), { timeoutMs: 360_000 });
            gateExit = gate.exitCode;
            gateStdout = gate.stdout;
            gateStderr = gate.stderr;
          } catch (err) {
            gateExit = null;
            gateStdout = "";
            gateStderr = `gate could not run: ${String(err)}`;
          }
          if (gateExit === 0) {
            gateVerified = true;
            break;
          }
          if (round < 2) {
            reportResult = normalizeReport(
              await worker.ask<WorkerReport>(
                [
                  `The campaign gate re-ran your work order's primary verification command and it failed`,
                  `(exit ${gateExit === null ? "not-run" : gateExit}):`,
                  `--- stdout ---`,
                  gateStdout.slice(-4000),
                  `--- stderr ---`,
                  gateStderr.slice(-4000),
                  ``,
                  `Fix the failure strictly within your work order and ACL, re-run your verification,`,
                  `amend or add commits on the task branch, and return the same JSON shape.`,
                ].join("\n"),
              ),
            );
            if (reportResult.verdict === "blocked") break;
          }
        }
      }

      const status = integrity.ok
        ? gateVerified
          ? "gate-pass"
          : reportResult.verdict === "blocked"
            ? "blocked"
            : "gate-failed"
        : "gate-failed";
      report(
        { lane: spec.lane, status, commits: reportResult.commits.join(" "), summary: reportResult.summary },
        "lanes",
      );
      return { lane: spec.lane, report: reportResult, gateExit, gateVerified, aclHeld: integrity.ok, integrityDetail: integrity.detail };
    } catch (err) {
      report({ lane: spec.lane, status: "gate-failed", commits: "", summary: `lane crashed: ${String(err)}` }, "lanes");
      return { lane: spec.lane, report: { ...empty, summary: `lane ask rejected: ${String(err)}`, risks: "lane aborted by an exception" }, gateExit: null, gateVerified: false, aclHeld: false, integrityDetail: "not checked" };
    }
  }),
);

/** Display label for integrity state: not every unchecked lane is a violation. */
function integrityLabel(o: LaneOutcome): string {
  if (o.aclHeld) return "held";
  if (o.integrityDetail.startsWith("not checked") || o.integrityDetail.startsWith("worker blocked")) return "not checked";
  return "VIOLATION";
}

const passed = outcomes.filter((o) => o.gateVerified && o.report.verdict === "implemented" && o.aclHeld);
const blocked = outcomes.filter((o) => o.report.verdict === "blocked");
const failed = outcomes.filter((o) => !passed.includes(o) && !blocked.includes(o));

await artifact.markdown(
  "wave-b-report",
  [
    `# Wave B — first four lanes`,
    ``,
    `Gate-passed: ${passed.length === 0 ? "none" : passed.map((o) => o.lane).join(", ")}`,
    `Gate-failed: ${failed.length === 0 ? "none" : failed.map((o) => o.lane).join(", ")}`,
    `Blocked: ${blocked.length === 0 ? "none" : blocked.map((o) => o.lane).join(", ")}`,
    ``,
    ...outcomes.map((o) =>
      [
        `## ${o.lane} — ${passed.includes(o) ? "gate-pass" : blocked.includes(o) ? "blocked" : "gate-failed"}`,
        `- Commits: ${o.report.commits.join(", ") || "none"}`,
        `- Integrity: ${integrityLabel(o)} (${o.integrityDetail})`,
        `- Gate exit: ${o.gateExit === null ? "not-run" : o.gateExit}`,
        `- Summary: ${o.report.summary}`,
        `- Red→green: ${o.report.redGreen}`,
        `- Verification: ${JSON.stringify(o.report.verification)}`,
        `- Risks: ${o.report.risks}`,
        ``,
      ].join("\n"),
    ),
    `Worker commits remain candidates until supervisor review and integration.`,
  ].join("\n"),
  {
    title: "Wave B lane reports",
    description: `Four fast-gate repair lanes: ${passed.length} gate-passed, ${failed.length} failed, ${blocked.length} blocked.`,
    primary: true,
  },
);

return {
  conclusion:
    `Wave B first four lanes: ${passed.length}/4 gate-verified, implemented, and ACL-clean` +
    `${blocked.length > 0 ? `, ${blocked.length} blocked (${blocked.map((o) => o.lane).join(", ")})` : ""}` +
    `${failed.length > 0 ? `, ${failed.length} failed (${failed.map((o) => o.lane).join(", ")})` : ""}. ` +
    `Worker commits remain candidates until supervisor review and integration.`,
  findings: outcomes.map((o) => ({
    where: `${o.lane} (${o.report.commits.join(" ") || "no commits"})`,
    what: o.report.summary || "no summary returned",
    evidence: `integrity ${integrityLabel(o)}: ${o.integrityDetail}; gate exit ${o.gateExit === null ? "not-run" : o.gateExit}`,
    status: passed.includes(o) ? "verified" : "unconfirmed",
    severity: passed.includes(o) ? "low" : "high",
  })),
  verified: passed.map((o) => {
    const spec = LANES.find((s) => s.lane === o.lane);
    return `${o.lane}: ACL+trailer+non-empty-diff held; ${spec === undefined ? "" : `${spec.gateCmd} ${spec.gateArgs(spec.worktree).join(" ")} → exit 0`}`;
  }),
  notCovered: [
    "full WO verification command sets beyond the primary gate (supervisor re-runs them at integration)",
    "no Lake/Nix evidence runs in Wave B by design",
  ],
};
