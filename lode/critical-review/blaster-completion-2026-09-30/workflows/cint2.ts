// C-INT2 — single corrective lane: unify the deepPin closureDigest formula
// (writer vs classifier) so writer-sealed UL stamps classify (campaign
// blaster-completion-2026-09-30). Same reviewed pattern; the gate IS the WO's
// full six-command verification chain.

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
  acl: string[];
  buildPolicy: string;
  addendum: string;
  gateTimeoutMs: number;
  gateArgs: (wt: string) => string[];
}

const BASE = "21c31f020db64ad7eb1603a7f4373d65f69c7f98";
const DOSSIER = "lode/critical-review/blaster-completion-2026-09-30";
const CONTROLLER_REPO = "/Users/angerman/Projects/zw3rk/cabol";
const FORBIDDEN_TRAILER_RES: RegExp[] = [
  /^\s*co-authored-by:/im,
  /^\s*generated-by:/im,
  /^\s*assisted-by:/im,
];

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

function inAcl(path: string, acl: string[]): boolean {
  return acl.some((a) => (a.endsWith("/") ? path.startsWith(a) : path === a));
}

const LANES: LaneSpec[] = [
  {
    lane: "C-INT2",
    branch: "blaster/cint2-20260930",
    worktree: "/Users/angerman/Projects/zw3rk/cabol-blaster-cint2-20260930",
    woPath: `${DOSSIER}/WO-C-INT2.md`,
    acl: [
      "scripts/blaster_provenance.py",
      "scripts/blaster_status.py",
      "scripts/test_blaster_evidence_mutation.py",
      "scripts/test_blaster_provenance_v2_unit.py",
      "scripts/test_blaster_status_v3_unit.py",
      "scripts/test_blaster_status_fixtures/",
    ],
    buildPolicy:
      "Python only: no Lake, no nix commands of any kind, no dune build; do not run test_blaster_evidence_freshness (controller-deferred).",
    addendum:
      "The frozen formula decision is in the WO: closureDigest over exactly the per-bank required module set, no bank field. Removing the expectedFailure marker on the finding test is REQUIRED by the WO (the fix landing), not a weakening.",
    gateTimeoutMs: 2_100_000,
    gateArgs: (wt) => [
      "-c",
      `cd ${wt} && timeout 600 python3 scripts/test_blaster_evidence_mutation.py && timeout 400 python3 scripts/test_blaster_provenance_v2_unit.py && timeout 400 python3 scripts/test_blaster_status_v3_unit.py && timeout 400 python3 scripts/blaster_status.py --self-test && PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 scripts/blaster_status.py --check-drift && PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 scripts/blaster_status.py --check-vacuity`,
    ],
  },
];

function askText(spec: LaneSpec): string {
  return [
    `You are a GLM-5.3-Flash corrective worker on the CABOL Blaster completion campaign.`,
    ``,
    `Your worktree (do ALL work here; cd into it first and re-check pwd before any write): ${spec.worktree}`,
    `Task branch (already checked out, do not create another): ${spec.branch}`,
    `Branch base commit: ${BASE}`,
    ``,
    `Read first, completely, from inside your worktree:`,
    `- ${spec.woPath} (your corrective work order — follow it exactly)`,
    `- ${DOSSIER}/WORK-ORDER-COMMON.md (binding terms, all ten)`,
    `- ${DOSSIER}/interfaces-freeze.md (frozen interfaces v1.1 — the assertions encode it)`,
    ``,
    `Working method: reproduce the finding failure first (run the expectedFailure-marked closureDigest test and record the underlying assertion failing); fix per`,
    `classifier per the WO rules; make the WO's ENTIRE verification chain green; inspect`,
    `your complete diff (git -C ${spec.worktree} diff ${BASE}..HEAD); confirm ACL; commit`,
    `clean semantic commits; leave the worktree fully committed (porcelain empty).`,
    ``,
    `Controller amendment: ${spec.addendum}`,
    ``,
    `Hard constraints:`,
    `- Write ONLY inside the ACL. Never write into ${CONTROLLER_REPO} or any other worktree.`,
    `- ${spec.buildPolicy}`,
    `- NEVER weaken, delete, or skip an assertion. The failing tests are correct unless the`,
    `  freeze text proves otherwise — then report the contradiction instead of editing.`,
    `- No push. No attribution trailers.`,
    `- If you cannot make the union green without weakening an assertion, report verdict`,
    `  "blocked" with the exact contradiction.`,
    ``,
    `Return JSON: {"commits": [...], "verdict": "implemented"|"blocked"|"failed", "summary": "...",`,
    ` "verification": [{"command": "...", "exitCode": 0}], "redGreen": "...", "risks": "..."}`,
  ].join("\n");
}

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
  const outside = diffFiles.filter((f) => !inAcl(f, spec.acl));
  if (outside.length > 0) return { ok: false, detail: `files outside ACL: ${outside.join(", ")}` };
  try {
    const wtDiff = await world.run("git", ["-C", spec.worktree, "diff", "--name-only", BASE], { timeoutMs: 60_000 });
    if (wtDiff.exitCode !== 0) return { ok: false, detail: `working-tree diff failed (exit ${wtDiff.exitCode})` };
    const wtFiles = wtDiff.stdout.split("\n").map((l) => l.trim()).filter((l) => l.length > 0);
    const wtOutside = wtFiles.filter((f) => !inAcl(f, spec.acl));
    if (wtOutside.length > 0) return { ok: false, detail: `uncommitted tracked files outside ACL: ${wtOutside.join(", ")}` };
  } catch (err) {
    return { ok: false, detail: `working-tree diff could not run: ${String(err)}` };
  }
  try {
    const st = await world.run("git", ["-C", spec.worktree, "status", "--porcelain"], { timeoutMs: 60_000 });
    if (st.exitCode !== 0) return { ok: false, detail: `git status failed (exit ${st.exitCode})` };
    const dirtyLines = st.stdout.split("\n").map((l) => l.trim()).filter((l) => l.length > 0);
    if (dirtyLines.length > 0) return { ok: false, detail: `worktree not fully committed at gate time (${dirtyLines.length} pending entries)` };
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
  return { ok: true, detail: `${diffFiles.length} changed file(s), all inside ACL; working tree clean; no forbidden trailers` };
}

artifact.board("lanes", {
  title: "C-INT2 corrective lane",
  key: "lane",
  status: "status",
  columns: ["working", "acl-fix", "gate-pass", "gate-failed", "blocked"],
  cardTitle: "lane",
  detail: [{ field: "commits", label: "Commits" }, { field: "summary", label: "Summary" }],
});

phase("Run the C-INT2 corrective lane");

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
          "You are a meticulous corrective worker: reproduce first, fix minimally, never weaken an assertion, report honestly. If the fix would require weakening a test, escalate as blocked.",
      });
      report({ lane: spec.lane, status: "working", commits: "", summary: "lane dispatched" }, "lanes");

      let reportResult = normalizeReport(await worker.ask<WorkerReport>(askText(spec)));

      if (reportResult.verdict === "blocked") {
        report({ lane: spec.lane, status: "blocked", commits: reportResult.commits.join(" "), summary: reportResult.summary }, "lanes");
        return { lane: spec.lane, report: reportResult, gateExit: null, gateVerified: false, aclHeld: false, integrityDetail: "not checked (worker blocked)" };
      }

      let integrity = await integrityChecks(spec);
      if (!integrity.ok) {
        report({ lane: spec.lane, status: "acl-fix", commits: reportResult.commits.join(" "), summary: integrity.detail }, "lanes");
        reportResult = normalizeReport(
          await worker.ask<WorkerReport>(
            [
              `The controller's integrity check found a violation:`,
              integrity.detail,
              ``,
              `Repair it strictly within your work order, then return the same JSON shape.`,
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
            const gate = await world.run("bash", spec.gateArgs(spec.worktree), { timeoutMs: spec.gateTimeoutMs });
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
                  `The campaign gate re-ran the FULL verification chain and it failed (exit ${gateExit === null ? "not-run" : gateExit}):`,
                  `--- stdout ---`,
                  gateStdout.slice(-4000),
                  `--- stderr ---`,
                  gateStderr.slice(-4000),
                  ``,
                  `Fix the failure strictly within your work order and ACL (never weaken assertions), then return the same JSON shape.`,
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
      report({ lane: spec.lane, status, commits: reportResult.commits.join(" "), summary: reportResult.summary }, "lanes");
      return { lane: spec.lane, report: reportResult, gateExit, gateVerified, aclHeld: integrity.ok, integrityDetail: integrity.detail };
    } catch (err) {
      report({ lane: spec.lane, status: "gate-failed", commits: "", summary: `lane crashed: ${String(err)}` }, "lanes");
      return { lane: spec.lane, report: { ...empty, summary: `lane ask rejected: ${String(err)}`, risks: "lane aborted by an exception" }, gateExit: null, gateVerified: false, aclHeld: false, integrityDetail: "not checked" };
    }
  }),
);

function integrityLabel(o: LaneOutcome): string {
  if (o.aclHeld) return "held";
  if (o.integrityDetail.startsWith("not checked") || o.integrityDetail.startsWith("worker blocked")) return "not checked";
  return "VIOLATION";
}

const passed = outcomes.filter((o) => o.gateVerified && o.report.verdict === "implemented" && o.aclHeld);
const blocked = outcomes.filter((o) => o.report.verdict === "blocked");
const failed = outcomes.filter((o) => !passed.includes(o) && !blocked.includes(o));

await artifact.markdown(
  "cint2-report",
  [
    `# C-INT2 corrective lane`,
    ``,
    ...outcomes.map((o) =>
      [
        `## ${o.lane} — ${passed.includes(o) ? "gate-pass" : blocked.includes(o) ? "blocked" : "gate-failed"}`,
        `- Commits: ${o.report.commits.join(", ") || "none"} (resolve via git rev-parse before integration)`,
        `- Integrity: ${integrityLabel(o)} (${o.integrityDetail})`,
        `- Gate exit: ${o.gateExit === null ? "not-run" : o.gateExit}`,
        `- Summary: ${o.report.summary}`,
        `- Red→green: ${o.report.redGreen}`,
        `- Risks: ${o.report.risks}`,
        ``,
      ].join("\n"),
    ),
    `Worker commits remain candidates until supervisor review and integration.`,
  ].join("\n"),
  {
    title: "C-INT2 corrective lane report",
    description: passed.length > 0 ? "Union verification chain green." : "Corrective lane not yet green.",
    primary: true,
  },
);

return {
  conclusion:
    `C-INT2: ${passed.length === 1 ? "writer-sealed UL stamps now classify against the real classifier; all six verification commands green" : "not yet green"}. ` +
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
    return `${o.lane}: ACL+trailer+porcelain held; bash ${spec === undefined ? "" : spec.gateArgs(spec.worktree).join(" ")} → exit 0`;
  }),
  notCovered: [
    "the evidence-freshness make target (scripts/test_blaster_evidence_freshness.py) remains controller-deferred (nix contention)",
  ],
};
