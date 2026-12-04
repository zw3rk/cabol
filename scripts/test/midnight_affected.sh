#!/bin/sh
# Lane 66 (stanza-aware since lane 75): family-gate helper. Does this batch touch code Midnight links?
#
# Usage: midnight_affected.sh BASE HEAD
#
# Exits 0 and prints the matching paths (one per line) when
# `git diff --name-only BASE HEAD` touches any source of the libraries
# Midnight links (cabol.common -> src/common, cabol.parser -> src/parser,
# cabol.validation -> src/validation; see src/midnight/dune and
# src/midnight_audit/dune), anything under src/midnight* (Midnight itself,
# the midnight_test_support library and the audit executable), the Midnight
# test and goldens (test/test_midnight*, test/golden/midnight), the
# other gated suites' own modules (test/reg_M49_bounded_tool_invocations*,
# test/property/test_generated_properties*; lane 75 review r2 B2),
# scripts/test/skip_unless.sh (a (deps ...) entry of all three Midnight
# stanzas), test/property/generated_*.ml (modules of
# test_generated_properties), or a Midnight-affected stanza of test/dune
# or test/property/dune.
#
# A dune-file edit counts as Midnight-affected when the diff touches a
# Midnight test stanza (test_midnight,
# reg_M49_bounded_tool_invocations, test_generated_properties, or any
# test/tests/executable stanza that links cabol.midnight or
# midnight_test_support), or ANY other stanza head at all: a (library
# ...) stanza may be linked by test_midnight, an (env ...) stanza
# applies to every stanza in the directory, and rule/include/copy_files
# /subdir/alias/data_only_dirs/unknown heads cannot be proven safe, so
# all of them count as affected (fail closed; lane 75 review r1 B1).
# Only a test/tests/executable stanza of a known non-Midnight test
# stays unaffected. Stanza boundaries are parsed from the BASE and HEAD
# versions of the file (never guessed from hunk text): added and
# changed lines map to HEAD stanzas, removed lines map to BASE stanzas.
#
# Otherwise exits 1 (Midnight unaffected: the family gate may set
# CABOL_GATE_SKIP_MIDNIGHT=1). A git failure, or a dune file that cannot
# be parsed, exits 0 (fail closed: run the Midnight suites rather than
# skip on an unreadable diff).
set -u
base=${1:?usage: midnight_affected.sh BASE HEAD}
head=${2:?usage: midnight_affected.sh BASE HEAD}
paths=$(git diff --name-only "$base" "$head" --) || exit 0
hit=1

# stanza_map: stdin is a dune file; stdout is one "start end class"
# line per top-level stanza, where class is M for a Midnight test
# stanza (named test_midnight, reg_M49_bounded_tool_invocations or
# test_generated_properties, or linking cabol.midnight or
# midnight_test_support), T for a test/tests/executable stanza of a
# known non-Midnight test, and O for any other head (library, env,
# rule, include, copy_files, subdir, alias, data_only_dirs, or
# anything unrecognized — all fail closed as affected). A head that
# cannot be read also maps to O. Exits 1 when the parens do not
# balance (the caller fails closed).
stanza_map() {
  awk '
    BEGIN { depth = 0; start = 0; buf = ""; in_str = 0; bad = 0 }
    {
      line = $0; n = length(line); out = ""
      i = 1
      while (i <= n) {
        ch = substr(line, i, 1)
        if (in_str) {
          if (ch == "\\") { out = out ch substr(line, i + 1, 1); i += 2; continue }
          if (ch == "\"") { in_str = 0 }
          out = out ch; i++; continue
        }
        if (ch == ";") { break }
        if (ch == "\"") { in_str = 1; out = out ch; i++; continue }
        if (ch == "(") {
          if (depth == 0) { start = NR; buf = "" }
          depth++
        } else if (ch == ")") {
          depth--
          if (depth < 0) { bad = 1; exit 1 }
        }
        out = out ch; i++
      }
      if (start > 0) { buf = buf out "\n" }
      if (start > 0 && depth == 0) {
        mid = (buf ~ /test_midnight|reg_M49_bounded_tool_invocations|test_generated_properties|cabol\.midnight|midnight_test_support/) ? 1 : 0
        head = ""
        if (match(buf, /^\([A-Za-z0-9_.@+-]+/)) { head = substr(buf, 2, RLENGTH - 1) }
        if (head == "test" || head == "tests" || head == "executable") {
          cls = (mid ? "M" : "T")
        } else {
          cls = "O"
        }
        printf "%d %d %s\n", start, NR, cls
        start = 0; buf = ""
      }
    }
    END { if (bad || depth != 0 || in_str || start > 0) { exit 1 } }
  '
}

# dune_touches_midnight PATH BASE HEAD: exits 0 when the BASE..HEAD diff
# of the dune file touches a Midnight stanza, 1 when it does not. Any
# git or parse failure exits 0 (fail closed).
dune_touches_midnight() {
  d_file=$1; d_base=$2; d_head=$3
  d_head_text=$(git show "$d_head:$d_file" 2>/dev/null) || return 0
  d_base_text=$(git show "$d_base:$d_file" 2>/dev/null) || return 0
  d_head_map=$(printf '%s\n' "$d_head_text" | stanza_map) || return 0
  d_base_map=$(printf '%s\n' "$d_base_text" | stanza_map) || return 0
  d_hunks=$(git diff -U0 "$d_base" "$d_head" -- "$d_file") || return 0
  printf '%s\n' "$d_hunks" | awk -v hm="$d_head_map" -v bm="$d_base_map" '
    BEGIN {
      nh = (hm == "" ? 0 : split(hm, hl, "\n"))
      nb = (bm == "" ? 0 : split(bm, bl, "\n"))
      for (k = 1; k <= nh; k++) {
        if (hl[k] == "") { continue }
        split(hl[k], f, " ")
        hs[k] = f[1]; he[k] = f[2]; htag[k] = f[3]
      }
      for (k = 1; k <= nb; k++) {
        if (bl[k] == "") { continue }
        split(bl[k], f, " ")
        bs[k] = f[1]; be[k] = f[2]; btag[k] = f[3]
      }
      nnh = nh; nnb = nb; found = 0
    }
    /^@@ / {
      o = $2; nn = $3
      sub(/^-/, "", o); sub(/^\+/, "", nn)
      split(o, oa, ","); split(nn, na, ",")
      os = oa[1] + 0; oc = (oa[2] == "" ? 1 : oa[2] + 0)
      ns = na[1] + 0; nc = (na[2] == "" ? 1 : na[2] + 0)
      if (nc > 0) {
        rs = ns; re = ns + nc - 1
        for (k = 1; k <= nnh; k++) {
          if ((htag[k] == "M" || htag[k] == "O") && rs <= he[k] && hs[k] <= re) { found = 1; exit 0 }
        }
      }
      if (oc > 0) {
        rs = os; re = os + oc - 1
        for (k = 1; k <= nnb; k++) {
          if ((btag[k] == "M" || btag[k] == "O") && rs <= be[k] && bs[k] <= re) { found = 1; exit 0 }
        }
      }
    }
    END { if (!found) { exit 1 } }
  ' || return 1
  return 0
}

for p in $paths; do
  case "$p" in
    src/common/*|src/parser/*|src/validation/*|src/midnight*|test/test_midnight*|test/golden/midnight/*)
      printf '%s\n' "$p"; hit=0;;
    scripts/test/skip_unless.sh|test/property/generated_*.ml|test/reg_M49_bounded_tool_invocations*|test/property/test_generated_properties*)
      printf '%s\n' "$p"; hit=0;;
    test/dune|test/property/dune)
      if dune_touches_midnight "$p" "$base" "$head"; then
        printf '%s\n' "$p"; hit=0
      fi;;
  esac
done
exit $hit
