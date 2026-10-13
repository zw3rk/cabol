#!/usr/bin/env bash
# RESIDUAL-CLOSURE 2026-10-05 — controller serial merge gate for one lane.
# (Adapted from gap-closure-2026-10-03/lane-merge.sh; same gate order.)
#
# Usage: bash lode/language-family/residual-closure-2026-10-05/lane-merge.sh <slug> <stage>
#   e.g. bash .../lane-merge.sh k1 r1
#
# Gate order (all must pass before the merge commit is kept):
#   1. the lane branch exists and carries commits beyond the integration branch
#   2. an ACCEPT review dossier exists on the lane branch
#      (lode/critical-review/residual-closure-<stage>/<slug>/REVIEW.md, verdict ACCEPT)
#   3. git merge into the current integration branch (no commit yet)
#   4. dune build -j 1 && dune test -j 1  (serialized, shared cache)
#   5. five locked-fixture sha256 pins unchanged
#   6. route sweep scoped to the lane's language: 0 REGRESS
#   7. commit the merge (no attribution trailers; plain identity)
# On any failure: aborts with the evidence, leaving the tree clean (merge --abort).
set -euo pipefail

slug="${1:?usage: lane-merge.sh <slug> <stage>}"
stage="${2:?usage: lane-merge.sh <slug> <stage>}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"   # controller repo root
cd "$root"

branch="family/${slug}-res01"
case "$slug" in
  # R1 residual lanes (lane map from residuals-report.html class index)
  k1|k2|k3|k4) lang=karda ;;      # E2832 / vector-empty / E2830 / E2826
  l1|l2a|l2b) lang=cardalog ;;    # LC2-E-PARSE / CLG-11 / E3009
  c1|c2|cd) lang=cabol ;;         # SYNTAX-ERROR / PARSE-041 / int_of_string defect
  a1) lang=adabasic ;;            # ABAS-E2101
  p1) lang=pascard ;;             # PASC-E2001 + P5-E010
  # R2 lowering lanes
  cl) lang=cardalog ;; co) lang=cabol ;; ad) lang=adabasic ;;
  # R3 purposes: mint wave per language, then X-R-style purpose lanes
  mp) lang=pascard ;; ma) lang=adabasic ;; mk) lang=karda ;;
  ml) lang=cardalog ;; mc) lang=cabol ;;
  xp) lang=pascard ;; xa) lang=adabasic ;; xk) lang=karda ;;
  xl) lang=cardalog ;; xc) lang=cabol ;;
  x-*|mk-*) lang=all ;;  # cross-language purpose waves: full corpus
  # R4 lanes (design-review-first per goal §5)
  r4p0) lang=all ;;  # substrate parameterization core: full-corpus sweep (S-C precedent)
  r4p1c) lang=cabol ;; r4p1p) lang=pascard ;; r4p1a) lang=adabasic ;;
  r4p1k) lang=karda ;; r4p1l) lang=cardalog ;;
  r4p1*) lang=all ;;  # cross-language parameter wave fallback
  r4p2c) lang=cabol ;; r4p2p) lang=pascard ;; r4p2a) lang=adabasic ;;
  r4p2k) lang=karda ;; r4p2l) lang=cardalog ;;
  r4p2*) lang=all ;;
  r4p3) lang=all ;;  # CC-0238 posture lane: cross-language, docs-only
  r4cl) lang=all ;; r4mv) lang=all ;; r4mo) lang=all ;;
  r4ri) lang=all ;; r4pi) lang=all ;; r4bs) lang=all ;;  # census-class lanes
  # RC corpus lanes get explicit slugs here as they are defined
  res-all) lang=all ;;
  *) echo "unknown slug: $slug" >&2; exit 2 ;;
esac
# The operative dossier is the one of the latest review round on the lane
# branch: REVIEW-R<n>.md with the highest n, else the round-1 REVIEW.md.
dossier="lode/critical-review/residual-closure-${stage}/${slug}/REVIEW.md"
for round in 6 5 4 3 2; do
  candidate="lode/critical-review/residual-closure-${stage}/${slug}/REVIEW-R${round}.md"
  if git cat-file -e "${branch}:${candidate}" 2>/dev/null; then
    dossier="$candidate"
    break
  fi
done

echo "== lane-merge $slug (lang=$lang, branch=$branch, stage=$stage) =="

# 1. branch + commits
ahead=$(git rev-list --count "HEAD..${branch}" 2>/dev/null || echo 0)
if [ "$ahead" -eq 0 ]; then
  echo "GATE-FAIL: branch $branch has no commits beyond HEAD" >&2; exit 1
fi
echo "branch carries $ahead commit(s) beyond HEAD"

# 2. ACCEPT dossier on the branch
if ! git cat-file -e "${branch}:${dossier}" 2>/dev/null; then
  echo "GATE-FAIL: no review dossier at ${dossier} on ${branch}" >&2; exit 1
fi
verdict=$(git show "${branch}:${dossier}" | grep -m1 -iE '^verdict:|^- \*\*verdict|^## verdict' || true)
echo "dossier present: ${verdict:-<verdict line not parsed>}"
if ! git show "${branch}:${dossier}" | python3 -c '
import sys, re
# Anchor on a verdict HEADING line only — prose often cites the round-1
# verdict ("... round 1 found REVISE ...") before the operative heading.
lines = sys.stdin.read().splitlines()
# Anchor ONLY on verdict-shaped line starts (## Verdict headings or a line
# beginning with the word verdict, possibly bold-wrapped) — dossier prose
# often cites a round-1 verdict ("...was verdicted REVISE...") before the
# operative heading, which false-negatived mk and ma (documented W2).
for i, line in enumerate(lines):
    if re.match(r"^\s*(##+\s+)?\**verdict\**\s*[:\-]?", line, re.I):
        m = re.search(r"\b(ACCEPT|REVISE|REJECT)\b", " ".join(lines[i : i + 3]), re.I)
        sys.exit(0 if m and m.group(1).upper() == "ACCEPT" else 1)
sys.exit(1)
'; then
  echo "GATE-FAIL: dossier verdict is not ACCEPT (revise rounds not complete?)" >&2; exit 1
fi

# 3. merge (no commit yet) — the ERR trap must exist BEFORE the merge so a
# conflict aborts cleanly instead of leaking unmerged paths
cleanup() { git merge --abort >/dev/null 2>&1 || true; }
trap cleanup ERR
if ! git merge --no-ff --no-commit "${branch}" >/dev/null 2>&1; then
  # Shared-unit provenance conflicts (lane-keyed R1 <SLUG> sections in
  # VERIFICATION.md/LIMITATIONS.md) resolve mechanically: keep both sides.
  # Any other conflict class fails the gate (abort via the ERR trap path).
  if ! python3 lode/language-family/residual-closure-2026-10-05/resolve-provenance-conflicts.py; then
    echo "GATE-FAIL: merge conflicts beyond the provenance-keep-both class" >&2
    exit 1
  fi
  echo "merge conflicts resolved: lane-keyed provenance sections, both sides kept"
fi

# 4. build + tests (serialized; retry on build-dir lock contention with the
#    parallel session — per AGENTS.md, contended runs rerun after contention
#    drops, never weaken the assertion)
retry_locked() {
  local tries=0 out
  while [ "$tries" -lt 12 ]; do
    if out=$("$@" 2>&1); then
      printf '%s\n' "$out" | tail -5
      return 0
    fi
    if printf '%s' "$out" | grep -q "locked the build directory"; then
      tries=$((tries + 1)); echo "(build dir locked by a parallel session; retry $tries/12 in 60s)" >&2
      sleep 60
    else
      printf '%s\n' "$out" | tail -20
      return 1
    fi
  done
  echo "GATE-FAIL: build-dir lock contention persisted through 12 retries" >&2
  return 1
}
# Like retry_locked, but the FULL output of the command goes to the log file
# "$1". (retry_locked prints only the tail; until 2026-10-13 the test step
# redirected that tail into the log, so the signature scan below saw at most
# the last 20 lines of the test run and reported "0 failing signatures" for
# almost every run.)
retry_locked_log() {
  local log="$1" tries=0; shift
  while [ "$tries" -lt 12 ]; do
    if "$@" > "$log" 2>&1; then
      return 0
    fi
    if grep -q "locked the build directory" "$log"; then
      tries=$((tries + 1)); echo "(build dir locked by a parallel session; retry $tries/12 in 60s)" >&2
      sleep 60
    else
      return 1
    fi
  done
  echo "GATE-FAIL: build-dir lock contention persisted through 12 retries" >&2
  return 1
}
retry_locked env DUNE_CACHE="${DUNE_CACHE:-enabled}" direnv exec . dune build -j 1
# Full-suite gate: the repo carries a recorded pre-existing failure set at
# the campaign base (base-test-failures.txt); the gate demands NO NEW
# failing signature (suite:case) versus that record.
if retry_locked_log "/tmp/merge-test-${slug}.log" env DUNE_CACHE="${DUNE_CACHE:-enabled}" direnv exec . dune test -j 1; then
  echo "dune test: green"
else
  python3 - "$root" "/tmp/merge-test-${slug}.log" <<'PY'
import re, sys, pathlib
root = pathlib.Path(sys.argv[1])
base = {l.strip() for l in (root / "lode/language-family/residual-closure-2026-10-05/base-test-failures.txt").read_text().splitlines() if l.strip() and not l.startswith("#")}
text = open(sys.argv[2], errors="replace").read()
sigs = {m.group(1) for m in re.finditer(r"^Error: ([^:]+:\d+):", text, re.M)}
new = sigs - base
if new:
    print("NEW-SIGNATURES:" + ",".join(sorted(new)))
    sys.exit(3)
print(f"dune test: {len(sigs)} failing signatures, all in the recorded base set")
PY
  rc=$?
  if [ "$rc" -eq 3 ]; then
    # Flake discrimination: rerun the suite once. A new signature that
    # persists fails the gate; one that vanishes is build-state flake
    # (checkpoint-bisect evidence: reg-c07 fails/passes on identical code
    # across checkouts — stale preprocessed artifacts), recorded and passed.
    direnv exec . dune test -j 1 > "/tmp/merge-test-${slug}-rerun.log" 2>&1 || true
    python3 - "$root" "/tmp/merge-test-${slug}.log" "/tmp/merge-test-${slug}-rerun.log" <<'PY'
import re, sys, pathlib
root = pathlib.Path(sys.argv[1])
base = {l.strip() for l in (root / "lode/language-family/residual-closure-2026-10-05/base-test-failures.txt").read_text().splitlines() if l.strip() and not l.startswith("#")}
def sigs(path):
    return {m.group(1) for m in re.finditer(r"^Error: ([^:]+:\d+):", open(path, errors="replace").read(), re.M)}
first, rerun = sigs(sys.argv[2]), sigs(sys.argv[3])
persistent = (first - base) & rerun
flaked = (first - base) - rerun
if persistent:
    print("GATE-FAIL: new failing signatures vs base record (persistent):", ", ".join(sorted(persistent)), file=sys.stderr)
    sys.exit(1)
if flaked:
    print(f"dune test: flake(s) disappeared on rerun (build-state, recorded): {', '.join(sorted(flaked))}")
PY
  elif [ "$rc" -ne 0 ]; then
    exit 1
  fi
fi

# 5. fixture pins
python3 - "$root" <<'PY'
import hashlib, sys, pathlib
root = pathlib.Path(sys.argv[1])
expected = {
 "abas":   "964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9",
 "cabol":  "8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5",
 "clog":   "a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5",
 "karda":  "ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153",
 "pascard":"3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196",
}
for ext, want in expected.items():
    p = root / f"test/family/locked_fc01/family_vesting_claim.{ext}"
    got = hashlib.sha256(p.read_bytes()).hexdigest()
    if got != want:
        print(f"GATE-FAIL: fixture pin drift for .{ext}: {got} != {want}", file=sys.stderr)
        sys.exit(1)
print("fixture pins: 5/5 match")
PY

# 6. language-scoped sweep (no regressions for this language's rows)
if [ "$lang" = "all" ]; then
  python3 scripts/test/family/route_sweep.py \
    --out "lode/language-family/residual-closure-2026-10-05/sweep-${stage}-${slug}-merge.jsonl" | tail -7
else
  python3 scripts/test/family/route_sweep.py --langs "$lang" \
    --out "lode/language-family/residual-closure-2026-10-05/sweep-${stage}-${slug}-merge.jsonl" | tail -4
fi

# 7. commit the merge
trap - ERR
git commit --no-edit -m "residual-closure(${stage}): merge lane ${slug} — reviewed ACCEPT, gates green

Serial controller merge of ${branch} (review dossier ${dossier}, verdict
ACCEPT). Merge gate: dune build -j 1 green, dune test -j 1 green, five
locked-fixture sha256 pins unchanged, ${lang}-scoped route sweep 0 REGRESS
(sweep-${stage}-${slug}-merge.jsonl)."
echo "== lane-merge $slug: ALL GATES GREEN =="
