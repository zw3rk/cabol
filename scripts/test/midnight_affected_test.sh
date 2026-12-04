#!/bin/sh
# Lane 75: regression test for midnight_affected.sh stanza-awareness.
#
# Usage: scripts/test/midnight_affected_test.sh
#
# Exits 0 when every case passes, 1 otherwise. Synthetic cases run in a
# scratch git repo under $TMPDIR (removed afterwards); the two
# real-history cases run in this repository.
set -u

top=$(cd "$(dirname "$0")/../.." && pwd)
helper=$top/scripts/test/midnight_affected.sh
fail=0

# check DESC WANT DIR BASE HEAD: run the helper in DIR, expect exit WANT.
check() {
  desc=$1; want=$2; dir=$3; cbase=$4; chead=$5
  if (cd "$dir" && sh "$helper" "$cbase" "$chead" >/dev/null 2>&1); then
    got=0
  else
    got=1
  fi
  if [ "$got" = "$want" ]; then
    printf 'PASS %s (exit %s)\n' "$desc" "$got"
  else
    printf 'FAIL %s (want exit %s, got %s)\n' "$desc" "$want" "$got"
    fail=1
  fi
}

g() { git -c user.name=test -c user.email=test@example.invalid "$@"; }

# Minimal test/dune: one Midnight stanza (links cabol.midnight) and one
# plain stanza.
write_base_dune() {
  cat > test/dune <<'EOF'
(test
 (name test_midnight)
 (libraries cabol.midnight midnight_test_support ounit2)
 (modules test_midnight)
 (action
  (run test_midnight %{test})))

(test
 (name reg_C01_example)
 (libraries cabol.common ounit2)
 (modules reg_C01_example))
EOF
}

r=$(mktemp -d) || exit 1
trap 'rm -rf "$r"' EXIT INT TERM
(cd "$r" && g init -q -b main && mkdir -p test && write_base_dune && g add test/dune && g commit -qm base) || exit 1

# Case 1: edit inside a non-Midnight stanza -> unaffected (exit 1).
(cd "$r" && sed 's/reg_C01_example)/reg_C01_example_edited)/' test/dune > test/dune.new && mv test/dune.new test/dune && g commit -qam plain-edit) || exit 1
check "non-Midnight stanza edit" 1 "$r" HEAD^ HEAD

# Case 2: edit a Midnight stanza's action -> affected (exit 0).
(cd "$r" && write_base_dune && sed 's/(run test_midnight %{test})/(run test_midnight %{test} extra)/' test/dune > test/dune.new && mv test/dune.new test/dune && g commit -qam midnight-action) || exit 1
check "Midnight stanza action edit" 0 "$r" HEAD^ HEAD

# Case 3: a new stanza that links cabol.midnight -> affected (exit 0).
(cd "$r" && cat >> test/dune <<'EOF'

(test
 (name reg_M99_new_tool)
 (libraries cabol.midnight ounit2)
 (modules reg_M99_new_tool))
EOF
g commit -qam new-midnight-stanza) || exit 1
check "new stanza linking cabol.midnight" 0 "$r" HEAD^ HEAD

# Case 4: unparsable dune file (unbalanced paren) -> affected (exit 0).
(cd "$r" && printf '(test\n (name broken\n' > test/dune && g commit -qam broken) || exit 1
check "unparsable dune file" 0 "$r" HEAD^ HEAD

# Case 5: the real staging range a8e5dff6e..c81482db2 touches test/dune
# only outside Midnight stanzas -> unaffected (exit 1).
check "real range main..staging (expect unaffected)" 1 "$top" a8e5dff6e c81482db2

# Case 6: the lane-66 diff wraps Midnight stanzas in skip_unless ->
# affected (exit 0).
check "lane-66 diff (expect affected)" 0 "$top" 59ac7b286^ 59ac7b286

# Cases 7-10 (review r1 B1/N5): a richer dune with a (library ...)
# stanza that test_midnight links, an (env ...) stanza, and a plain
# non-Midnight test stanza carrying tricky string/comment text.
r2=$(mktemp -d) || exit 1
trap 'rm -rf "$r" "$r2"' EXIT INT TERM
(cd "$r2" && g init -q -b main && mkdir -p test && cat > test/dune <<'EOF'
(library
 (name helper_lib)
 (modules helper_lib))

(env
 (_ (flags (:standard -w +a))))

(test
 (name test_midnight)
 (libraries cabol.midnight midnight_test_support helper_lib ounit2)
 (modules test_midnight)
 (action
  (run test_midnight %{test})))

(test
 (name reg_C01_example)
 (libraries cabol.common ounit2)
 (modules reg_C01_example)
 (action (run sh -c "echo (not a paren ; nor a comment) ok")))
EOF
g add test/dune && g commit -qm base) || exit 1

# Case 7 (reviewer A): edit the linked (library ...) stanza's modules ->
# affected (exit 0).
(cd "$r2" && sed 's/(modules helper_lib)/(modules helper_lib helper_extra)/' test/dune > test/dune.new && mv test/dune.new test/dune && g commit -qam lib-edit) || exit 1
check "reviewer A: linked library stanza edit" 0 "$r2" HEAD^ HEAD

# Case 8 (reviewer B): edit the (env ...) flags, which apply to every
# stanza in the directory including test_midnight -> affected (exit 0).
(cd "$r2" && sed 's/-w +a/-w +a-32/' test/dune > test/dune.new && mv test/dune.new test/dune && g commit -qam env-edit) || exit 1
check "reviewer B: env stanza edit" 0 "$r2" HEAD^ HEAD

# Case 9 (N5 path gaps): scripts/test/skip_unless.sh is a (deps ...)
# entry of all three Midnight stanzas and
# test/property/generated_*.ml are modules of test_generated_properties;
# editing either counts as affected (exit 0).
(cd "$r2" && mkdir -p scripts/test test/property && printf '#!/bin/sh\nexit 0\n' > scripts/test/skip_unless.sh && printf '(* gen *)\n' > test/property/generated_model.ml && g add scripts/test/skip_unless.sh test/property/generated_model.ml && g commit -qm gaps) || exit 1
(cd "$r2" && printf '#!/bin/sh\nexit 1\n' > scripts/test/skip_unless.sh && printf '(* gen2 *)\n' > test/property/generated_model.ml && g commit -qam gaps-edit) || exit 1
check "N5 gaps: skip_unless + generated_model edit" 0 "$r2" HEAD^ HEAD

# Case 10: editing the plain non-Midnight test stanza (tricky string
# text and all) stays unaffected (exit 1) — the conservative rule must
# not collapse to "every dune edit is affected".
(cd "$r2" && sed 's/nor a comment) ok/nor a comment) ok2/' test/dune > test/dune.new && mv test/dune.new test/dune && g commit -qam plain-edit) || exit 1
check "plain non-Midnight test stanza edit" 1 "$r2" HEAD^ HEAD

# Case 11 (review r2 B2): editing a gated suite's own module counts as
# affected (exit 0): reg_M49's test file and test_generated_properties.ml.
(cd "$r2" && printf '(* m49 *)\n' > test/reg_M49_bounded_tool_invocations.ml && printf '(* gp *)\n' > test/property/test_generated_properties.ml && g add test/reg_M49_bounded_tool_invocations.ml test/property/test_generated_properties.ml && g commit -qm suites) || exit 1
(cd "$r2" && printf '(* m49 2 *)\n' > test/reg_M49_bounded_tool_invocations.ml && g commit -qam m49-edit) || exit 1
check "B2: reg_M49 module edit" 0 "$r2" HEAD^ HEAD
(cd "$r2" && printf '(* gp 2 *)\n' > test/property/test_generated_properties.ml && g commit -qam gp-edit) || exit 1
check "B2: test_generated_properties module edit" 0 "$r2" HEAD^ HEAD

if [ "$fail" = 0 ]; then printf 'midnight_affected_test: all cases pass\n'; fi
exit "$fail"
