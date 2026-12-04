// Wave D — theorem semantics: D1 (OCCURS tails ± ASSUME VALID LEDGER CONTEXT
// + DUMP2 removal), D2 (partial operations vs CEK), D3 (Lean keyword
// identifiers). Same reviewed pattern. All three add one dune stanza each;
// the controller serializes stanza conflicts at integration. D2's semantic
// conclusions get supervisor + Muse G3 review before integration.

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

const BASE = "5ea0ee6da548e1b02e0d70a27a0c44550452ea25";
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

const D_GATE = (exe: string) => (wt: string) => [
  "-c",
  `cd ${wt} && timeout 600 nix develop -c dune build -j 1 test/${exe}.exe && timeout 300 nix develop -c dune exec -j 1 -- test/${exe}.exe && timeout 1500 nix develop -c dune exec -j 1 -- test/test_blaster_theorem.exe -runner sequential`,
];

const LANES: LaneSpec[] = [
  {
    lane: "D1",
    branch: "blaster/d1-20260930",
    worktree: "/Users/angerman/Projects/zw3rk/cabol-blaster-d1-20260930",
    woPath: `${DOSSIER}/WO-D1.md`,
    acl: [
      "src/blaster_predicate_internal.ml",
      "src/blaster_theorem_internal.ml",
      "test/test_blaster_theorem.ml",
      "test/blaster_theorem_occurs.ml",
      "test/dune",
    ],
    buildPolicy:
      "OCaml + dune: builds ONLY via `nix develop -c dune ... -j 1` for your new executable and the theorem suite; no Lake, no nix build, no proof runs.",
    addendum:
      "test/dune: add exactly ONE stanza for your new executable — the controller resolves stanza conflicts at integration. test/test_blaster_theorem.ml: ONLY the DUMP2 removal and your new suite registrations. If a red test proves the frozen source cannot be modeled soundly, prefer a source-located eligibility error and keep neighboring valid cases eligible. If nix develop stalls >5 minutes, report blocked rather than working around it. D3 edits name-emission sites in src/blaster_theorem_internal.ml; keep your edits to the guard sites named in the WO.",
    gateTimeoutMs: 2_700_000,
    gateArgs: D_GATE("blaster_theorem_occurs"),
  },
  {
    lane: "D2",
    branch: "blaster/d2-20260930",
    worktree: "/Users/angerman/Projects/zw3rk/cabol-blaster-d2-20260930",
    woPath: `${DOSSIER}/WO-D2.md`,
    acl: [
      "src/blaster_spec_internal.ml",
      "src/blaster_operand_internal.ml",
      "test/blaster_theorem_partial.ml",
      "test/dune",
    ],
    buildPolicy:
      "OCaml + dune: builds ONLY via `nix develop -c dune ... -j 1` for your new executable and the theorem suite; no Lake, no nix build, no proof runs.",
    addendum:
      "test/dune: add exactly ONE stanza (your new executable needs libraries incl. cabol.backend and cabol.kernel per the WO). Theorem-domain changes for ops exercised by the 24 rows MUST be flagged in your report for supervisor + Muse G3 review with exact hypothesis text. The proof-tools nix build may be running concurrently on the host — if `nix develop` stalls >5 minutes, report blocked rather than working around it.",
    gateTimeoutMs: 2_700_000,
    gateArgs: D_GATE("blaster_theorem_partial"),
  },
  {
    lane: "D3",
    branch: "blaster/d3-20260930",
    worktree: "/Users/angerman/Projects/zw3rk/cabol-blaster-d3-20260930",
    woPath: `${DOSSIER}/WO-D3.md`,
    acl: [
      "src/blaster_model_internal.ml",
      "src/blaster_theorem_internal.ml",
      "test/blaster_theorem_keywords.ml",
      "test/dune",
    ],
    buildPolicy:
      "OCaml + dune: builds ONLY via `nix develop -c dune ... -j 1` for your new executable and the theorem suite; no Lake, no nix build, no proof runs.",
    addendum:
      "test/dune: add exactly ONE stanza. Note D1 may also touch src/blaster_theorem_internal.ml — keep your edits confined to the name-emission sites named in your WO; the controller resolves any integration overlap. Ordinary names must emit byte-identically to today (pin one representative fixture source). If nix develop stalls >5 minutes, report blocked rather than working around it.",
    gateTimeoutMs: 2_700_000,
    gateArgs: D_GATE("blaster_theorem_keywords"),
  },
];

function askText(spec: LaneSpec): string {
  return [
    `You are a GLM-5.3-Flash implementation worker on the CABOL Blaster completion campaign.`,
    ``,
    `Your worktree (do ALL work here; cd into it first and re-check pwd before any write): ${spec.worktree}`,
    `Task branch (already checked out, do not create another): ${spec.branch}`,
    `Branch base commit: ${BASE}`,
    ``,
    `Read first, completely, from inside your worktree:`,
    `- ${spec.woPath} (your work order — follow it exactly)`,
    `- ${DOSSIER}/WORK-ORDER-COMMON.md (binding terms, all ten)`,
    `- ${DOSSIER}/interfaces-freeze.md (frozen interfaces v1.1 — the assertions encode it)`,
    ``,
    `Working method: inspect before editing; add the WO's failing tests and show them fail`,
    `(record the red output); implement the minimal correct change; make the WO's tests`,
    `pass; run the WO's exact bounded verification commands; inspect your complete diff`,
    `(git -C ${spec.worktree} diff ${BASE}..HEAD); confirm every changed file is inside your`,
    `ACL; commit clean semantic commits; leave the worktree fully committed (porcelain empty).`,
    ``,
    `Controller amendment to your work order: ${spec.addendum}`,
    ``,
    `Hard constraints:`,
    `- Write ONLY inside the ACL. Never write into ${CONTROLLER_REPO} or any other worktree.`,
    `- ${spec.buildPolicy}`,
    `- Bound any command that can exceed 120 s with timeout(1).`,
    `- Never weaken or delete an existing correct test. The CABOL surface is frozen.`,
    `- No push. No attribution trailers.`,
    `- If the work order cannot be completed as written, report verdict "blocked" with`,
    `  exact reasons; if instructions contradict each other, say so plainly.`,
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
  title: "Wave D lanes",
  key: "lane",
  status: "status",
  columns: ["working", "acl-fix", "gate-pass", "gate-failed", "blocked"],
  cardTitle: "lane",
  detail: [{ field: "commits", label: "Commits" }, { field: "summary", label: "Summary" }],
});

phase("Run the Wave-D theorem-semantics lanes in parallel");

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
          "You are a meticulous implementation worker: minimal correct changes, TDD, exact command evidence, honest reporting. You never approve your own work and never paper over a failing gate.",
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
                  `The campaign gate re-ran your lane's primary gate command and it failed (exit ${gateExit === null ? "not-run" : gateExit}):`,
                  `--- stdout ---`,
                  gateStdout.slice(-4000),
                  `--- stderr ---`,
                  gateStderr.slice(-4000),
                  ``,
                  `Fix the failure strictly within your work order and ACL, then return the same JSON shape.`,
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
  "wave-d-report",
  [
    `# Wave D — D1 + D2 + D3`,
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
    title: "Wave D lane reports",
    description: passed.length > 0 ? "Wave D lanes gate-verified." : "Wave D not yet green.",
    primary: true,
  },
);

return {
  conclusion:
    `Wave D: ${passed.length}/${LANES.length} theorem-semantics lanes gate-verified. ` +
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
    "D2 semantic conclusions for ops exercised by the 24 rows await supervisor + Muse G3 review before integration",
    "no Lean proof runs in Wave D (structural/behavioral tests only)",
  ],
};
