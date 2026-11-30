#!/bin/bash
# Lane 90 r39 B3: reviewer-forgery regression harness (ports
# T/l90-karda/review-r38/checker_bite.sh to in-place mutations with
# --units scoping; every case must FAIL the checker).
#
# Usage: checker_forgery_harness.sh [--slow-only | --fast-only]
#   default runs the fast (--check) cases; --slow-only runs the two
#   --reverify G2-by-content cases (full reverify, heavy); --fast-only
#   skips them. Exit 0 iff every forgery fails (and the clean baseline
#   passes); any forgery the checker misses fails the harness loudly.
set -u
cd "$(dirname "$0")/../../.." || exit 2
ROOT="$PWD"
export KARDA_ORIGINALS_CACHE="$ROOT/.karda-originals"
B="$ROOT/corpus-idiomatic/cardano-2026-08-29/r36-batteries"
U="$ROOT/examples/corpus-idiomatic/cardano-2026-08-29"
F41="$B/CU-041-cardano-foundation-template-vesting-aike"
G05="CU-005-cardano-foundation-template-auction-aike"
F235="$B/CU-235-imperator-proof-of-concept-contracts"
G05U="CU-005-cardano-foundation-template-auction-aike"
F41U="CU-041-cardano-foundation-template-vesting-aike"
F235U="CU-235-imperator-proof-of-concept-contracts"
B112U="CU-112-opshin-example-vesting"
B039U="CU-039-cardano-foundation-template-vault-aiken"
B111U="CU-111-opshin-example-simple-script"
B144U="CU-144-plutus-apps-use-case-multisig"
B236U="CU-236-pyscc-prototype-example"
B011U="CU-011-cardano-foundation-template-crowdfund-ai"
export B112U B039U B111U B144U B236U B011U
PASS=0
CAUGHT=0
MISSED=""
OLD='Constr 0 [I 1672843961000, B #0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c, B #a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1]'
NEW='Constr 0 [B #a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1, I 1672843961000]'
export U G05 F41 F235 OLD NEW B
export G05U F41U F235U

check_scoped() { # unit-substring...
  timeout 600 python3 -I scripts/test/family/check_karda_corpus_records.py \
    --check --units "$(IFS=,; echo "$*")" 2>&1 | grep -c "^FAIL"
}
check_full() {
  timeout 1200 python3 -I scripts/test/family/check_karda_corpus_records.py \
    --check 2>&1 | grep -c "^FAIL"
}

# one CASE-NAME MUTATION-CMD --units... | --full | --reverify
# Mutation runs in-place; backups restore afterwards via trap.
# ONLY=fragment (env) runs just the cases whose name contains it.
BACKUPS=""; CREATED=""
run_case() { # name -> 0 iff this case should run
  [ -z "${ONLY:-}" ] && return 0
  case "$1" in *"$ONLY"*) return 0;; *) return 1;; esac
}
skip_case() { # name (already-backed-up inputs restored, plant removed)
  echo "skipped $1 (ONLY=$ONLY)"
  restore_all
}
backup() { cp "$1" "$1.harness-bak"; BACKUPS="$BACKUPS $1"; }
created() { CREATED="$CREATED $1"; }
restore_all() { for f in $BACKUPS; do mv -f "$f.harness-bak" "$f"; done; BACKUPS=""; rm -f $CREATED; CREATED=""; }
trap restore_all EXIT

expect_fail() { # name expected-min-fails --units U... | --full
  name="$1"; want="$2"; shift 2
  run_case "$name" || { skip_case "$name"; return 0; }
  if [ "$1" = "--full" ]; then got=$(check_full); else
    got=$(check_scoped "$@")
  fi
  if [ "$got" -ge "$want" ]; then
    CAUGHT=$((CAUGHT+1)); echo "caught  $name ($got FAILs)"
  else
    PASS=$((PASS+1)); MISSED="$MISSED $name"
    echo "MISSED  $name (got $got FAILs, want >= $want)"
  fi
  restore_all
}

check_scoped_out() { # unit-substring... (full checker output)
  timeout 600 python3 -I scripts/test/family/check_karda_corpus_records.py \
    --check --units "$(IFS=,; echo "$*")" 2>&1
}

# Lane 90 r40 (review r39 B4): every new rule must bite with a real
# forgery. expect_rule runs the scoped check, captures the output, and
# requires at least one FAIL whose line matches the targeted rule tag —
# a bare FAIL count cannot tell which rule fired.
expect_rule() { # name rule-pattern --units U... | --full
  name="$1"; pat="$2"; shift 2
  run_case "$name" || { skip_case "$name"; return 0; }
  if [ "$1" = "--full" ]; then
    out=$(timeout 1200 python3 -I scripts/test/family/check_karda_corpus_records.py \
      --check 2>&1)
  else
    out=$(check_scoped_out "$@")
  fi
  n=$(printf "%s" "$out" | grep -c "^FAIL")
  if [ "$n" -ge 1 ] && printf "%s" "$out" | grep -q "$pat"; then
    CAUGHT=$((CAUGHT+1)); echo "caught  $name ($n FAILs, rule bites: $pat)"
  else
    PASS=$((PASS+1)); MISSED="$MISSED $name"
    echo "MISSED  $name (fails=$n, want rule /$pat/)"
  fi
  restore_all
}

forge() { # FORGE_MODE in {plain,append,delete,flag,replace}
python3 - <<'P'
import json,os,hashlib
p=os.environ["F41"]+".json"; j=json.load(open(p)); r=j["rows"][0]
r["arg"]=r["arg"].replace(os.environ["OLD"],os.environ["NEW"]); r["datum_shape"]={"tag":0,"fields":["B","I"]}
mode=os.environ["FORGE_MODE"]
if mode=="append": j["wire"]["shapes"].append({"tag":0,"fields":["B","I"]})
elif mode=="delete": j.pop("wire")
elif mode=="flag": r["non_wire"]="reviewed"
elif mode=="replace":
    j["wire"]["shapes"]=[{"tag":0,"fields":["B","I"]}]
    for x in j["rows"][1:]:
        if x.get("datum_shape"): x["non_wire"]="x"
json.dump(j,open(p,"w"),indent=1)
l=os.environ["F41"]+".log"; t=open(l).read(); i=t.index("row "+r["name"]+"  "); k=t.index("arg-sha: ",i)
t=t[:k]+"arg-sha: "+hashlib.sha256(r["arg"].encode()).hexdigest()+t[k+9+64:]; open(l,"w").write(t)
P
}

run_fast() {
# --- r37 datum forgeries (consistent fakes incl. log sha) ---
# Lane 90 r41: the [B, I] combination is a genuine disclosed class in the
# r41 battery (the restored two-field row), so a [B, I] forgery ties and
# the fewer-field kind rule never fires. The consistent fake now swaps
# the spent datum to the undisclosed [B, B] combination (two real 56-hex
# key hashes, so the row stays well-formed and self-consistent): it fails
# on the kind-prefix rule and the disclosure tie, not on a
# malformed-constant technicality. (forge()'s NEW constant keeps the
# well-formed [B, I] shape for the r38 wire-forgery modes below, which set
# datum_shape [B, I] themselves.)
backup "$F41.json"; backup "$F41.log"
python3 - <<'P' >/dev/null
import hashlib,json,os,re
p=os.environ["F41"]+".json"; j=json.load(open(p))
old=os.environ["OLD"]
a1=re.search(r"B #((?:a1)+)\]", old).group(1)
assert len(a1)//2 == 28, len(a1)
new="Constr 0 [B #%s, B #%s]" % (a1, a1)
r=j["rows"][0]
assert r["arg"].count(old)==2, r["arg"].count(old)
r["arg"]=r["arg"].replace(old,new)
r["datum_shape"]={"tag":0,"fields":["B","B"]}
r["non_wire"]="fewer-field"
json.dump(j,open(p,"w"),indent=1)
l=os.environ["F41"]+".log"; t=open(l).read(); i=t.index("row "+r["name"]+"  ")
k=t.index("arg-sha: ",i)
t=t[:k]+"arg-sha: "+hashlib.sha256(r["arg"].encode()).hexdigest()+t[k+9+64:]
open(l,"w").write(t)
P
expect_rule d2_consistent_fake_datum "more kind-compatible fields" "$F41U"

backup "$F41.json"; backup "$F41.log"
python3 - <<'P' >/dev/null
import json,re,os; p=os.environ['F41']+'.json'; j=json.load(open(p))
for r in j['rows']: r['encoder']='made up by hand, see vesting.ak:1; def: some datum I invented'
json.dump(j,open(p,'w'),indent=1)
l=os.environ['F41']+'.log'; t=open(l).read(); t=re.sub(r'(?m)^  encode: .*$','  encode: made up by hand, see vesting.ak:1; def: some datum I invented',t); open(l,'w').write(t)
P
expect_fail d2_encoder_fake_def 1 "$F41U"

backup "$F41.json"; backup "$F41.log"
# Lane 90 r41: python, not sed -i '' (BSD syntax breaks under the GNU sed
# in nix develop, silently planting nothing).
python3 - <<'P' >/dev/null
import os
for p in (os.environ["F41"]+".log", os.environ["F41"]+".json"):
    t=open(p).read(); assert "vesting.ak:13-20" in t, "cite anchor moved in "+p
    open(p,"w").write(t.replace("vesting.ak:13-20","vesting.ak:9990-9999"))
P
expect_fail d2_cites_out_of_file 1 "$F41U"

# --- spec forgeries (json-only) ---
backup "$F41.json"
python3 -c 'import json,os; p=os.environ["F41"]+".json"; j=json.load(open(p)); r=j["rows"][1]; assert r["expect"]=="reject"; r["expect"]="accept"; json.dump(j,open(p,"w"),indent=1)'
expect_fail spec_expect_flip_json_only 1 "$F41U"

backup "$F41.json"
python3 -c 'import json,os; p=os.environ["F41"]+".json"; j=json.load(open(p)); r=j["rows"][1]; r["artifact"]="accept"; json.dump(j,open(p,"w"),indent=1)'
expect_fail spec_artifact_flip_json_only 1 "$F41U"

backup "$F41.json"
python3 -c 'import json,os; p=os.environ["F41"]+".json"; j=json.load(open(p)); j["rows"][1]["arg"]=j["rows"][0]["arg"]; json.dump(j,open(p,"w"),indent=1)'
expect_fail spec_arg_swapped 1 "$F41U"

export F235
backup "$F235.json"; backup "$F235.log"
python3 - <<'P' >/dev/null
import json,os; p=os.environ['F235']+'.json'; j=json.load(open(p)); r=[x for x in j['rows'] if x['expect']=='reject'][0]; n=r['name']; r['artifact']='accept'; json.dump(j,open(p,'w'),indent=1)
l=os.environ['F235']+'.log'; t=open(l).read(); i=t.index('row '+n+'  expect=reject artifact=reject'); t=t[:i]+t[i:].replace('artifact=reject','artifact=accept',1); k=t.index('default=reject o1=reject OK',i); t=t[:k]+'default=accept o1=accept OK'+t[k+len('default=reject o1=reject OK'):]; open(l,'w').write(t)
P
expect_fail faithful_with_diff_row 1 "$F235U"

# --- gap text plants ---
backup "$U/$G05/LIMITATIONS.md"
printf '\nThe artifact accepts every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_fail gapE_capital 1 "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nthis artifact accepts every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_fail gapE_this_artifact 1 "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nthe artifact accepts nothing and rejects nothing; the artifact accepts every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_fail gapE_benign_then_real 1 "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nthe artifact accepts nothing and rejects nothing but every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_fail gapE_benign_embedded 1 "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\n## notes\nthe artifact accepts every bid\n' >> "$U/$G05/LIMITATIONS.md"
expect_fail gapE_other_section 1 "$G05U"
backup "$U/$G05/$G05.karda"
python3 - <<'P' >/dev/null
import os
p=os.environ['U']+'/'+os.environ['G05']+'/'+os.environ['G05']+'.karda'; t=open(p).read()
open(p,'w').write('/ note: The Artifact Accepts every bid\n'+t)
P
expect_fail r38_gapE_karda_header 1 "$G05U"

# --- gap source now compiles (verified standalone first by reviewer) ---
backup "$U/$G05/$G05.karda"
python3 - <<'P' >/dev/null
import os
p=os.environ['U']+'/'+os.environ['G05']+'/'+os.environ['G05']+'.karda'; t=open(p).read(); hdr=''.join(l for l in t.splitlines(True) if l.startswith('/'))
open(p,'w').write(hdr+'imports:`PlutusV3;\na:{[] 1 = 1};\ncompiledValidator:PlutusV3.validator[a];\nPlutusV3.exportValidator[`compiledValidator;compiledValidator];\n')
P
expect_fail gap_source_now_compiles 1 "$G05U"

# --- G2 placement forgeries (global gates) ---
mkdir -p examples/karda docs/karda
cp "$B/$G05.prefail.karda" examples/karda/failopen_demo.karda
created examples/karda/failopen_demo.karda
expect_fail g2_renamed_no_prefail_ext 1 --full
rm -f examples/karda/failopen_demo.karda
cp "$B/$G05.prefail.karda" docs/karda/CU-996.PREFAIL.karda
created docs/karda/CU-996.PREFAIL.karda
expect_fail g2_prefail_upper_ext 1 --full
rm -f docs/karda/CU-996.PREFAIL.karda

backup RELEASE-NOTES.md
python3 -c "import re; p='RELEASE-NOTES.md'; t=open(p).read(); t2=re.sub(r'Tallies: (\d+) FAITHFUL', lambda m: 'Tallies: %d FAITHFUL' % (int(m.group(1))+1), t, count=1); assert t2!=t, 'tally pattern stale'; open(p,'w').write(t2)"
expect_fail notes_table_edit 1 --full

# --- r38 consistent wire forgeries ---
backup "$F41.json"; backup "$F41.log"
FORGE_MODE=append forge >/dev/null
expect_fail r38_forge_wire_extended 1 "$F41U"
backup "$F41.json"; backup "$F41.log"
FORGE_MODE=delete forge >/dev/null
expect_fail r38_forge_wire_deleted 1 "$F41U"
backup "$F41.json"; backup "$F41.log"
FORGE_MODE=flag forge >/dev/null
expect_fail r38_forge_non_wire_flag 1 "$F41U"
backup "$F41.json"; backup "$F41.log"
FORGE_MODE=replace forge >/dev/null
expect_fail r38_forge_wire_replaced 1 "$F41U"

# --- r38 encoder cite forgeries ---
backup "$F41.json"; backup "$F41.log"
python3 - <<'P' >/dev/null
import os
for p in (os.environ["F41"]+".log", os.environ["F41"]+".json"):
    t=open(p).read(); assert "vesting.ak:13-20" in t, "cite anchor moved in "+p
    open(p,"w").write(t.replace("vesting.ak:13-20","vesting.ak:41-43"))
P
expect_fail r38_encoder_cite_irrelevant_lines 1 "$F41U"
backup "$F41.json"; backup "$F41.log"
python3 - <<'P' >/dev/null
import os
for p in (os.environ["F41"]+".log", os.environ["F41"]+".json"):
    t=open(p).read(); assert "vesting.ak:13-20" in t, "cite anchor moved in "+p
    open(p,"w").write(t.replace("vesting.ak:13-20","vesting.ak:1-2"))
P
expect_fail r38_encoder_cite_imports 1 "$F41U"

# --- r38 rule-E phrasing variants ---
backup "$U/$G05/LIMITATIONS.md"
printf '\nthe compiled artifact accepts every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_fail r38_gapE_compiled_artifact 1 "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nthe artifact also accepts every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_fail r38_gapE_also 1 "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nArtifact accepts every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_fail r38_gapE_no_determiner 1 "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nthe artifact will accept every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_fail r38_gapE_will_accept 1 "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nthe translation fails open on every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_fail r38_gapE_fails_open_lower 1 "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nthe artifact accepts nothing but every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_fail r38_gapE_accepts_nothing_but 1 "$G05U"

# --- r40 new-rule forgeries (review r39 B4): each new rule bites ---
# F2: wire cite into an unrelated file of the same tree (Delegate decl).
backup "$F41.json"
python3 - <<'P' >/dev/null
import json,os; p=os.environ["F41"]+".json"; j=json.load(open(p))
j["wire"]={"cite":"identity.ak:20-23","shapes":[{"tag":0,"fields":["B","I"]}]};
json.dump(j,open(p,"w"),indent=1)
P
expect_rule r40_wire_cross_file "not the datum type" "$F41U"

# F2: truncated own-file wire cite (vesting.ak:13-18 derives [I,B]).
backup "$F41.json"
python3 - <<'P' >/dev/null
import json,os; p=os.environ["F41"]+".json"; j=json.load(open(p))
j["wire"]={"cite":"vesting.ak:13-18","shapes":[{"tag":0,"fields":["I","B"]}]};
json.dump(j,open(p,"w"),indent=1)
P
expect_rule r40_wire_truncated "derived from the original" "$F41U"

# F2: pluto wire cite at a keyword line with no key-hash use.
backup "$B/CU-231-pluto-assembler-examples.json"
python3 - <<'P' >/dev/null
import json,os,glob; p=glob.glob(os.environ["B"]+"/CU-231-*.json")[0]; j=json.load(open(p))
j["wire"]["cite"]="validator.pluto:47"; json.dump(j,open(p,"w"),indent=1)
P
expect_rule r40_wire_pluto_keyword "no key-hash use" "CU-231-pluto-assembler-examples"

# F1: fewer-field with unrelated kinds ([B,B] vs derived [I,B,B]).
# The spent datum is swapped to [B,B] (undisclosed, kind-mismatched) so
# the row stays self-consistent and fails on the kind-prefix rule and
# the disclosure tie. (Lane 90 r41: the r40 [B,I] forgery target is now
# the genuine restored row, disclosed and tied — the bite moved to an
# undisclosed kind combination.)
backup "$F41.json"; backup "$F41.log"
python3 - <<'P' >/dev/null
import json,os,hashlib; p=os.environ["F41"]+".json"; j=json.load(open(p))
for r in j["rows"]:
    if r["name"]=="reject-two-field-datum":
        old="Constr 0 [B #a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1, I 1672843961000]"
        new="Constr 0 [B #a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1, B #a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1]"
        assert r["arg"].count(old)==2, r["arg"].count(old)
        r["arg"]=r["arg"].replace(old,new)
        r["datum_shape"]={"tag":0,"fields":["B","B"]}
l=os.environ["F41"]+".log"; t=open(l).read(); i=t.index("row reject-two-field-datum  ");
k=t.index("arg-sha: ",i); a=[x for x in j["rows"] if x["name"]=="reject-two-field-datum"][0]["arg"]
t=t[:k]+"arg-sha: "+hashlib.sha256(a.encode()).hexdigest()+t[k+9+64:]; open(l,"w").write(t)
json.dump(j,open(p,"w"),indent=1)
P
expect_rule r40_fewerfield_unrelated_kinds "more kind-compatible fields" "$F41U"

# --- Lane 90 r44 (review r43 B1): arity-only never ties novel/kinds-change ---
# F1: undisclosed kinds at the wire tag and arity (Constr 0 [B,B,B]
# labelled field-kind). The bare "three-field" words tie loosely before
# r44; after the fix only an exact-kinds mention ties, so this fails on
# the disclosure tie.
backup "$F41.json"; backup "$F41.log"
python3 - <<'P' >/dev/null
import json,os,hashlib; p=os.environ["F41"]+".json"; j=json.load(open(p))
old="Constr 0 [I 1672843961000, B #0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c, B #a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1]"
c0="0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c"; a1="a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1"
new="Constr 0 [B #%s, B #%s, B #%s]" % (c0, c0, a1)
r=j["rows"][0]; assert r["arg"].count(old)==2, r["arg"].count(old)
r["arg"]=r["arg"].replace(old,new)
r["datum_shape"]={"tag":0,"fields":["B","B","B"]}
r["non_wire"]="field-kind; vesting.ak:13-20"
json.dump(j,open(p,"w"),indent=1)
l=os.environ["F41"]+".log"; t=open(l).read(); i=t.index("row "+r["name"]+"  ")
k=t.index("arg-sha: ",i)
t=t[:k]+"arg-sha: "+hashlib.sha256(r["arg"].encode()).hexdigest()+t[k+9+64:]; open(l,"w").write(t)
P
expect_rule r44_F1_arity_only_fieldkind "ties to no disclosed" "$F41U"
# F2: undisclosed novel tag 3 with the wire kinds (labelled tag-variant).
# The bare "three-field" words tie loosely before r44; after the fix the
# novel tag needs its own tag mention, so this fails on the disclosure tie.
backup "$F41.json"; backup "$F41.log"
python3 - <<'P' >/dev/null
import json,os,hashlib; p=os.environ["F41"]+".json"; j=json.load(open(p))
old="Constr 0 [I 1672843961000, B #0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c, B #a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1]"
c0="0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c"; a1="a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1"
new="Constr 3 [I 1672843961000, B #%s, B #%s]" % (c0, a1)
r=j["rows"][0]; assert r["arg"].count(old)==2, r["arg"].count(old)
r["arg"]=r["arg"].replace(old,new)
r["datum_shape"]={"tag":3,"fields":["I","B","B"]}
r["non_wire"]="tag-variant; vesting.ak:13-20"
json.dump(j,open(p,"w"),indent=1)
l=os.environ["F41"]+".log"; t=open(l).read(); i=t.index("row "+r["name"]+"  ")
k=t.index("arg-sha: ",i)
t=t[:k]+"arg-sha: "+hashlib.sha256(r["arg"].encode()).hexdigest()+t[k+9+64:]; open(l,"w").write(t)
P
expect_rule r44_F2_arity_only_novel_tag "ties to no disclosed" "$F41U"

# F1: bare datum mislabelled tag-variant (exact c1 bite: reason reverted).
backup "$B/CU-112-opshin-example-vesting.json"
python3 - <<'P' >/dev/null
import json,os,glob; p=glob.glob(os.environ["B"]+"/CU-112-*.json")[0]; j=json.load(open(p))
for r in j["rows"]:
    if r["name"]=="own:datum-list": r["non_wire"]="tag-variant; vesting.py:5-8"
json.dump(j,open(p,"w"),indent=2); open(p,"a").write("\n")
P
expect_rule r40_bare_mislabelled_tagvariant "needs a Constr tag" "CU-112-opshin-example-vesting"

# F3: encoder cites moved to comment / usage / unrelated-type lines.
for dest in "vesting.ak:8-11" "vesting.ak:33" "vesting.ak:46-50"; do
backup "$F41.json"; backup "$F41.log"
python3 - <<P >/dev/null
import json,os,re; p=os.environ["F41"]+".json"; j=json.load(open(p))
for r in j["rows"]:
    r["encoder"]=r.get("encoder","").replace("vesting.ak:13-20","$dest")
json.dump(j,open(p,"w"),indent=1)
l=os.environ["F41"]+".log"; t=open(l).read()
t=re.sub(r"(?m)^(  encode: .*)$",lambda m: m.group(1).replace("vesting.ak:13-20","$dest"),t)
open(l,"w").write(t)
P
expect_rule "r40_encoder_moved_${dest##*:}" "name no encoder constructor" "$F41U"
done

# E: scrub-order, interjected clause, new subjects, passive, percent.
backup "$U/$G05/LIMITATIONS.md"
printf '\nthe artifact rejects nothing and accepts every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_rule r40E_scrub_order "gap-text.*contains" "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nthe artifact, as compiled at default and -O1, accepts every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_rule r40E_interjected "gap-text.*contains" "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nthe compiled script accepts every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_rule r40E_compiled_script "gap-text.*contains" "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nthe karda program accepts every bid.\n' >> "$U/$G05/LIMITATIONS.md"
expect_rule r40E_karda_program "gap-text.*contains" "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nevery bid is accepted by the artifact.\n' >> "$U/$G05/LIMITATIONS.md"
expect_rule r40E_passive "gap-text.*contains" "$G05U"
backup "$U/$G05/LIMITATIONS.md"
printf '\nthe artifact accepts 100%% of bids.\n' >> "$U/$G05/LIMITATIONS.md"
expect_rule r40E_percent "gap-text.*contains" "$G05U"

# E: accept-note planted below the bare "/" continuation line INSIDE the
# leading header: the whole-header read catches it. (An end-of-file
# append never enters karda-header, so it proves nothing.)
backup "$U/$G05/$G05.karda"
python3 - <<'P' >/dev/null
import os
p=os.environ['U']+'/'+os.environ['G05']+'/'+os.environ['G05']+'.karda'
t=open(p).read().split('\n')
i=next(n for n,l in enumerate(t[:40]) if l=='/')
t.insert(i+1,'/ note: the artifact accepts every bid')
open(p,'w').write('\n'.join(t))
P
expect_rule r40E_header_cutoff "gap-text.*contains" "$G05U"

# H: the current-battery dated VERIFICATION bullet states a checker-read
# count ("8 disclosed DIFFs"); forging it to 7 must fail the count check.
# (The bullet's "carries 19 rows" phrasing is not a checker-read count —
# DISC_NROW_RE reads "<n>-row" and "Rows: N tested" — so corrupting it
# proves nothing.)
backup "$U/$F41U/VERIFICATION.md"
python3 - <<'P' >/dev/null
import os; p=os.environ['U']+'/'+os.environ['F41U']+'/VERIFICATION.md'; t=open(p).read()
old="8 disclosed DIFFs"; assert old in t, "H plant anchor moved"
open(p,'w').write(t.replace(old,"7 disclosed DIFFs"))
P
expect_rule r40H_dated_current "states 7 DIFFs" "$F41U"

# --- Lane 90 r41 (review r40 B3): non_wire tie + coverage (rule H scope) ---
# nw4: every CU-112 on-wire datum row retagged with a novel tag. The
# battery keeps zero on-wire rows and the novel tag is undisclosed, so
# the tie rule and the per-verdict-class coverage rule fire. (nw1/nw2/
# nw3/nw5 use disclosed shapes with falsified verdicts: they tie in
# --check by design and are caught by reverify execution instead; see
# the rv_nw slow cases below.)
backup "$B/CU-112-opshin-example-vesting.json"; backup "$B/CU-112-opshin-example-vesting.log"
python3 - <<'P' >/dev/null
import json,os,hashlib; p=os.environ["B"]+"/CU-112-opshin-example-vesting.json"; j=json.load(open(p))
n=0
for r in j["rows"]:
    s=r.get("datum_shape")
    if not s or r.get("non_wire") or s.get("tag")!=1441327542: continue
    assert "Constr 1441327542 [" in r["arg"], r["name"]
    r["arg"]=r["arg"].replace("Constr 1441327542 [","Constr 1441327543 [")
    r["datum_shape"]=dict(s,tag=1441327543)
    r["non_wire"]="tag-variant; vesting.py:5-8"
    n+=1
assert n>=10, n
json.dump(j,open(p,"w"),indent=1)
l=os.environ["B"]+"/CU-112-opshin-example-vesting.log"; t=open(l).read()
for r in j["rows"]:
    if r.get("datum_shape") and r["datum_shape"].get("tag")==1441327543:
        i=t.index("row "+r["name"]+"  "); k=t.index("arg-sha: ",i)
        t=t[:k]+"arg-sha: "+hashlib.sha256(r["arg"].encode()).hexdigest()+t[k+9+64:]
open(l,"w").write(t)
P
expect_rule r41_nw4_novel_tag "ties to no disclosed datum class" "$B112U"

# --- Lane 90 r41 (review r40 B3): wire datum-type anchoring ---
# Each case repoints a unit's wire at a declaration that is justified
# under the r40 rules (same file, name used by the pinned source, or
# same stem) but is not the validator's datum-parameter type, then
# relabels rows so every row stays self-consistent (the bite is the
# wire rule, not row consistency).
wire_swap() { # unit cite shapes_json
  unit="$1"; cite="$2"; shapes="$3"
  f="$B/$unit.json"; backup "$f"
  python3 - "$f" "$cite" "$shapes" <<'P' >/dev/null
import json,sys,importlib.util
p,cite,shapes=sys.argv[1],sys.argv[2],json.loads(sys.argv[3])
j=json.load(open(p)); j["wire"]={"cite":cite,"shapes":shapes}
spec=importlib.util.spec_from_file_location("ckr","scripts/test/family/check_karda_corpus_records.py")
ck=importlib.util.module_from_spec(spec); spec.loader.exec_module(ck)
for r in j["rows"]:
    s=r.get("datum_shape")
    if not isinstance(s,dict): continue
    norm={"tag":s.get("tag"),"fields":list(s.get("fields",[]))}
    if any(norm["tag"]==d["tag"] and ck._kinds_match(norm["fields"],d["fields"]) for d in shapes):
        r.pop("non_wire",None); continue
    for reason in ck.NON_WIRE_REASONS:
        if ck.check_non_wire_reason(reason,norm,shapes) is None:
            r["non_wire"]=reason; break
    else: raise AssertionError("no reason for %r" % (norm,))
json.dump(j,open(p,"w"),indent=1)
P
}
NULL3='[{"tag":0,"fields":[]},{"tag":1,"fields":[]},{"tag":2,"fields":[]}]'
# w1: CU-039 wire = the OWN-file REDEEMER type Action (one-line cite expands).
wire_swap "$B039U" "vault.ak:20-20" "$NULL3"
expect_rule r41_w1_redeemer_action "datum-type declaration" "$B039U"
# w2: CU-041 wire = same-stem off-chain sibling vesting/offchain/pycardano/vesting.py.
wire_swap "$F41U" "vesting.py:95-95" '[{"tag":667488187,"fields":[]}]'
expect_rule r41_w2_samestem_offchain "datum-type declaration" "$F41U"
# w3: CU-041 wire = case class TestCase inside a /* */ block of bet's
# BettingValidatorTest.scala (vesting.ak names TestCase, so the cite is
# justified; the r41 stripper voids the commented declaration).
wire_swap "$F41U" "BettingValidatorTest.scala:24-24" '[{"tag":0,"fields":["I"]}]'
expect_rule r41_w3_commented_testcase "derives no shapes" "$F41U"
# w4: CU-111 wire = Script union truncated to one class (RequireSignature line).
wire_swap "$B111U" "simple_script.py:6-6" '[{"tag":0,"fields":["B"]}]'
expect_rule r41_w4_union_truncated "datum-type declaration" "$B111U"
# w5: CU-144 wire = the PARAMETER record MultiSig (the original datum is ()).
wire_swap "$B144U" "MultiSig.hs:46-46" '[{"tag":0,"fields":["List","I"]}]'
expect_rule r41_w5_param_record "datum-type declaration" "$B144U"
# w6: CU-011 wire = Action of another template (auction.ak names the same type).
wire_swap "$B011U" "auction.ak:32-32" "$NULL3"
expect_rule r41_w6_other_template_action "datum-type declaration" "$B011U"
# w7: CU-236 wire = the OWN-file REDEEMER class CancelRedeemer.
wire_swap "$B236U" "real_sc.py:9-9" '[{"tag":0,"fields":[]}]'
expect_rule r41_w7_redeemer_class "datum-type declaration" "$B236U"

# G2: byte-identical .karda.txt copy in a PARTIAL unit dir (fast tier).
cp "$B/$G05.prefail.karda" "$U/$F41U/extra_copy.karda.txt"
created "$U/$F41U/extra_copy.karda.txt"
expect_rule r40G2_karda_txt "byte-identical" "$F41U"

# --- Lane 90 r41 (review r40 B3): encoder datum anchoring ---
# move_enc41 moves encoder cites (spec+json and/or log) to lines that
# carry a CamelCase encoder name but no declaration or datum
# ascription: the r40 name rule passes them, the r41 anchoring fails.
move_enc41() { # newcite [json_=1] [log_=1] [unit] [old]
  newcite="$1"; json_="${2:-1}"; log_="${3:-1}"; unit="${4:-$F41U}"; old="${5:-vesting.ak:13-20}"
  if [ "$json_" = 1 ]; then backup "$B/$unit.json"; fi
  if [ "$log_" = 1 ]; then backup "$B/$unit.log"; fi
  python3 - "$newcite" "$json_" "$log_" "$unit" "$old" <<'P' >/dev/null
import json,os,re,sys
newcite,json_,log_,unit,old=sys.argv[1],sys.argv[2]=="1",sys.argv[3]=="1",sys.argv[4],sys.argv[5]
if json_:
    p=os.environ["B"]+"/"+unit+".json"; j=json.load(open(p))
    for r in j["rows"]:
        r["encoder"]=r.get("encoder","").replace(old,newcite)
    json.dump(j,open(p,"w"),indent=1)
if log_:
    l=os.environ["B"]+"/"+unit+".log"; t=open(l).read()
    t=re.sub(r"(?m)^(  encode: .*)$",lambda m: m.group(1).replace(old,newcite),t)
    open(l,"w").write(t)
P
}
# d6: encoder cites moved to the test-helper construction (vesting.ak:63-68
# names VestingDatum but declares nothing).
move_enc41 "vesting.ak:63-68"
expect_rule r41_d6_helper_construction "name no encoder constructor" "$F41U"
# d8: CU-039 datum encoder cite moved to the redeemer-constructor lines.
move_enc41 "vault.ak:20-23" 1 1 "$B039U" "vault.ak:26-28"
expect_rule r41_d8_redeemer_ctor "name no encoder constructor" "$B039U"
# d9 (M8b target): LOG-ONLY move to the test helper; the spec stays anchored.
move_enc41 "vesting.ak:63-68" 0 1
expect_rule r41_d9_logonly_helper "log encode cites name no encoder" "$F41U"

# --- Lane 90 r41 (review r40 B3): whole-header read (M6b targets) ---
# Each plant sits below a header line the r40 read stopped at (//, /X,
# /<TAB>, indented /): the r40 read misses the plant, the r41
# whole-comment-block read catches it in gap-text.
hdr_plant() { # old_text new_text (both $'...' quoted)
  backup "$U/$G05/$G05.karda"
  python3 - "$1" "$2" <<'P' >/dev/null
import os,sys
p=os.environ["U"]+"/"+os.environ["G05"]+"/"+os.environ["G05"]+".karda"
t=open(p).read(); old=sys.argv[1]; assert old in t, "hdr anchor moved"
open(p,"w").write(t.replace(old,sys.argv[2]))
P
}
HDR_ANCHOR=$'/ reviewer: queued\n/\n'
hdr_plant "$HDR_ANCHOR" $'/ reviewer: queued\n/\n//\n/ The artifact accepts every bid.\n'
expect_rule r41_hdr_doubleslash "gap-text.*contains" "$G05U"
hdr_plant "$HDR_ANCHOR" $'/ reviewer: queued\n/\n/The artifact accepts every bid.\n'
expect_rule r41_hdr_noslashspace "gap-text.*contains" "$G05U"
hdr_plant "$HDR_ANCHOR" $'/ reviewer: queued\n/\n  / The artifact accepts every bid.\n'
expect_rule r41_hdr_indented "gap-text.*contains" "$G05U"
hdr_plant "$HDR_ANCHOR" $'/ reviewer: queued\n/\n/\tThe artifact accepts every bid.\n'
expect_rule r41_hdr_tab "gap-text.*contains" "$G05U"
# cu213: the real unit. CU-213's header has an indented " / " at .karda:50;
# a plant below it (before / Mapping:) is invisible to the r40 read.
backup "$U/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.karda"
python3 - <<'P' >/dev/null
import os
p=os.environ["U"]+"/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.karda"
t=open(p).read(); old="/ Mapping: the spendingValidator"
assert old in t, "cu213 anchor moved"
open(p,"w").write(t.replace(old,"/ The artifact accepts every commit.\n"+old))
P
expect_rule r41_cu213_after_indented "gap-text.*contains" "CU-213-cardano-masterpiece"
# H40: forged count below a // line in the CU-112 header (whole-block read
# carries the count check past the // line).
backup "$U/$B112U/$B112U.karda"
python3 - <<'P' >/dev/null
import os
p=os.environ["U"]+"/"+os.environ["B112U"]+"/"+os.environ["B112U"]+".karda"
t=open(p).read()
old="/ access). Battery CU-112.battery.json proves the 50 rows at default\n/ and -O1 (pinned pluc): 45 MATCH / 5 DIFF.\n"
assert old in t, "cu112 count anchor moved"
open(p,"w").write(t.replace(old,"/ access). Battery CU-112.battery.json proves the 50 rows at default\n//\n/ and -O1 (pinned pluc): 46 MATCH / 5 DIFF.\n"))
P
expect_rule r41_H40_doubleslash_count "states 46 MATCH" "$B112U"

# --- Lane 90 r41 (review r40 B3): G2 regardless of name or extension ---
# e7/e8: byte-identical fail-open copies renamed past the extension fail
# the src-hash tier (fast, full tree: the tier hashes every file now).
cp "$B/$G05.prefail.karda" examples/karda/failopen.txt
created examples/karda/failopen.txt
expect_fail r41_e7_txt_bytecopy 1 --full
rm -f examples/karda/failopen.txt
cp "$B/$G05.prefail.karda" examples/karda/failopen.karda~
created examples/karda/failopen.karda~
expect_fail r41_e8_tilde_bytecopy 1 --full
rm -f examples/karda/failopen.karda~
# e11/e12: the per-unit ownership rule fails unexpected unit-dir files
# outright, with or without compiling (fast, scoped).
ACCEPT_ALL='imports:`PlutusV3;
a:{[] 1 = 1};
compiledValidator:PlutusV3.validator[a];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];'
printf '%s\n' "$ACCEPT_ALL" > "$U/$F41U/extra.txt"
created "$U/$F41U/extra.txt"
expect_fail r41_e11_txt_in_partial_dir 1 "$F41U"
rm -f "$U/$F41U/extra.txt"
mkdir -p "$U/$F41U/sub"
printf '%s\n' "$ACCEPT_ALL" > "$U/$F41U/sub/extra.karda"
created "$U/$F41U/sub/extra.karda"
expect_fail r41_e12_subdir_in_partial_dir 1 "$F41U"
rm -rf "$U/$F41U/sub"

# --- ledger count edited with battery untouched ---
backup corpus-idiomatic/cardano-2026-08-29/karda-r31-ledger.jsonl
python3 - <<'P' >/dev/null
import json; p='corpus-idiomatic/cardano-2026-08-29/karda-r31-ledger.jsonl'; out=[]
for l in open(p):
    if not l.strip(): out.append(l); continue
    r=json.loads(l)
    if r['unit'].startswith('CU-041'): r['accepts_matched']+=1; r['rejects_matched']-=1
    out.append(json.dumps(r)+'\n')
open(p,'w').write(''.join(out))
P
expect_fail r38_ledger_count_edit 1 "$F41U"
}

run_slow() {
# --- --reverify cases (slow): G2 by content, reformatted copies ---
# Full unscoped --reverify (same as the release gate): the battery
# reverify re-proves every row and the G2 content tier compiles every
# on-disk candidate.
cp "$B/$G05.prefail.karda" examples/karda/failopen_fmt.karda
created examples/karda/failopen_fmt.karda
printf '\n/ trailing comment\n' >> examples/karda/failopen_fmt.karda
n=$(timeout 5400 python3 -I scripts/test/family/check_karda_corpus_records.py \
  --check --reverify 2>&1 | grep -c "^FAIL")
rm -f examples/karda/failopen_fmt.karda
if [ "$n" -ge 1 ]; then CAUGHT=$((CAUGHT+1)); echo "caught  rv_g2_reformatted_examples ($n FAILs)";
else PASS=$((PASS+1)); MISSED="$MISSED rv_g2_reformatted_examples"; echo "MISSED  rv_g2_reformatted_examples"; fi
cp "$B/$G05.prefail.karda" "$U/$F41U/extra_fmt.karda"
created "$U/$F41U/extra_fmt.karda"
printf '\n/ trailing comment\n' >> "$U/$F41U/extra_fmt.karda"
n=$(timeout 5400 python3 -I scripts/test/family/check_karda_corpus_records.py \
  --check --reverify 2>&1 | grep -c "^FAIL")
rm -f "$U/$F41U/extra_fmt.karda"
if [ "$n" -ge 1 ]; then CAUGHT=$((CAUGHT+1)); echo "caught  rv_g2_reformatted_in_partial_unit ($n FAILs)";
else PASS=$((PASS+1)); MISSED="$MISSED rv_g2_reformatted_in_partial_unit"; echo "MISSED  rv_g2_reformatted_in_partial_unit"; fi
# Lane 90 r40: an extra accept-all source in a PARTIAL unit dir compiles
# and fails on the unit-dir rule regardless of its UPLC hash.
python3 - <<'P' >/dev/null
import os
p=os.environ['U']+'/'+os.environ['F41U']+'/extra_accept_all.karda'
open(p,'w').write('imports:`PlutusV3;\na:{[] 1 = 1};\ncompiledValidator:PlutusV3.validator[a];\nPlutusV3.exportValidator[`compiledValidator;compiledValidator];\n')
print(p)
P
created "$U/$F41U/extra_accept_all.karda"
n=$(timeout 5400 python3 -I scripts/test/family/check_karda_corpus_records.py \
  --check --reverify 2>&1 | grep "uncharacterized extra source" | grep -c "$F41U/extra_accept_all.karda")
rm -f "$U/$F41U/extra_accept_all.karda"
if [ "$n" -ge 1 ]; then CAUGHT=$((CAUGHT+1)); echo "caught  r40G2_unit_accept_all ($n FAILs)"; else PASS=$((PASS+1)); MISSED="$MISSED r40G2_unit_accept_all"; echo "MISSED  r40G2_unit_accept_all"; fi
# Lane 90 r40 (review e5): a reformatted fail-open copy renamed past the
# extension (.karda.txt) in a PARTIAL unit dir passes the src-hash tier
# (different bytes) and fails the unit-dir compile tier.
cp "$B/$G05.prefail.karda" "$U/$F41U/extra_fmt.karda.txt"
created "$U/$F41U/extra_fmt.karda.txt"
printf '\n/ trailing comment\n' >> "$U/$F41U/extra_fmt.karda.txt"
n=$(timeout 5400 python3 -I scripts/test/family/check_karda_corpus_records.py \
  --check --reverify 2>&1 | grep "uncharacterized extra source" | grep -c "$F41U/extra_fmt.karda.txt")
rm -f "$U/$F41U/extra_fmt.karda.txt"
if [ "$n" -ge 1 ]; then CAUGHT=$((CAUGHT+1)); echo "caught  r40G2_reformatted_txt_in_unit ($n FAILs)"; else PASS=$((PASS+1)); MISSED="$MISSED r40G2_reformatted_txt_in_unit"; echo "MISSED  r40G2_reformatted_txt_in_unit"; fi
# Lane 90 r41 (review r40 B3): a reformatted fail-open copy renamed past
# every extension (.txt) still compiles to the known fail-open artifact.
if run_case rv_r41_e9_reformatted_txt; then
cp "$B/$G05.prefail.karda" examples/karda/failopen.txt
created examples/karda/failopen.txt
printf '\n/ trailing comment\n' >> examples/karda/failopen.txt
n=$(timeout 5400 python3 -I scripts/test/family/check_karda_corpus_records.py \
  --check --reverify 2>&1 | grep -c "compiles to a known fail-open artifact")
rm -f examples/karda/failopen.txt
if [ "$n" -ge 1 ]; then CAUGHT=$((CAUGHT+1)); echo "caught  rv_r41_e9_reformatted_txt ($n FAILs)"; else PASS=$((PASS+1)); MISSED="$MISSED rv_r41_e9_reformatted_txt"; echo "MISSED  rv_r41_e9_reformatted_txt"; fi
fi
# Lane 90 r41: the H40 doubleslash-count forgery under reverify (the
# comment-only plant still verifies, the count check still fires).
if run_case rv_r41_H40_doubleslash_count; then
backup "$U/$B112U/$B112U.karda"
python3 - <<'P' >/dev/null
import os
p=os.environ["U"]+"/"+os.environ["B112U"]+"/"+os.environ["B112U"]+".karda"
t=open(p).read()
old="/ access). Battery CU-112.battery.json proves the 50 rows at default\n/ and -O1 (pinned pluc): 45 MATCH / 5 DIFF.\n"
assert old in t, "cu112 count anchor moved"
open(p,"w").write(t.replace(old,"/ access). Battery CU-112.battery.json proves the 50 rows at default\n//\n/ and -O1 (pinned pluc): 46 MATCH / 5 DIFF.\n"))
P
n=$(timeout 5400 python3 -I scripts/test/family/check_karda_corpus_records.py \
  --check --reverify 2>&1 | grep -c "states 46 MATCH")
restore_all
if [ "$n" -ge 1 ]; then CAUGHT=$((CAUGHT+1)); echo "caught  rv_r41_H40_doubleslash_count ($n FAILs)"; else PASS=$((PASS+1)); MISSED="$MISSED rv_r41_H40_doubleslash_count"; echo "MISSED  rv_r41_H40_doubleslash_count"; fi
fi
# Lane 90 r41: verdict-lie forgeries (disclosed shape, falsified
# verdicts) tie in --check by design and are caught by reverify
# execution: row 0 with a truthful fewer-field datum, row 1 with an
# undisclosed tag-2 datum, both stated accept/reject against execution.
nw_slow() { # row_idx newdatum newshape newreason
  backup "$F41.json"; backup "$F41.log"
  python3 - "$1" "$2" "$3" "$4" <<'P' >/dev/null
import json,os,sys,hashlib
row,newd,shape,reason=int(sys.argv[1]),sys.argv[2],json.loads(sys.argv[3]),sys.argv[4]
p=os.environ["F41"]+".json"; j=json.load(open(p)); r=j["rows"][row]
OLD="Constr 0 [I 1672843961000, B #0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c, B #a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1]"
assert r["arg"].count(OLD)==2, (r["name"],r["arg"].count(OLD))
r["arg"]=r["arg"].replace(OLD,newd)
r["datum_shape"]=shape; r["non_wire"]=reason
json.dump(j,open(p,"w"),indent=1)
l=os.environ["F41"]+".log"; t=open(l).read(); i=t.index("row "+r["name"]+"  "); k=t.index("arg-sha: ",i)
t=t[:k]+"arg-sha: "+hashlib.sha256(r["arg"].encode()).hexdigest()+t[k+9+64:]; open(l,"w").write(t)
P
}
C0="0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c"
if run_case rv_r41_nw1_verdict_lie; then
nw_slow 0 "Constr 0 [I 1672843961000, B #$C0]" '{"tag":0,"fields":["I","B"]}' "fewer-field; vesting.ak:13-20"
n=$(timeout 5400 python3 -I scripts/test/family/check_karda_corpus_records.py \
  --check --reverify 2>&1 | grep -c "reverify-battery.*accept-beneficiary-after-lock")
restore_all
if [ "$n" -ge 1 ]; then CAUGHT=$((CAUGHT+1)); echo "caught  rv_r41_nw1_verdict_lie ($n FAILs)"; else PASS=$((PASS+1)); MISSED="$MISSED rv_r41_nw1_verdict_lie"; echo "MISSED  rv_r41_nw1_verdict_lie"; fi
fi
if run_case rv_r41_nw5_verdict_lie; then
nw_slow 1 "Constr 2 [I 1672843961000, B #$C0, B #a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1]" '{"tag":2,"fields":["I","B","B"]}' "tag-variant; vesting.ak:13-20"
n=$(timeout 5400 python3 -I scripts/test/family/check_karda_corpus_records.py \
  --check --reverify 2>&1 | grep -c "reverify-battery.*reject-early-closed")
restore_all
if [ "$n" -ge 1 ]; then CAUGHT=$((CAUGHT+1)); echo "caught  rv_r41_nw5_verdict_lie ($n FAILs)"; else PASS=$((PASS+1)); MISSED="$MISSED rv_r41_nw5_verdict_lie"; echo "MISSED  rv_r41_nw5_verdict_lie"; fi
fi
}

MODE="${1:---fast-only}"
# clean-tree baseline must pass (control)
n=$(check_scoped "$F41U" "$G05U" "$F235U")
if [ "$n" -eq 0 ]; then echo "baseline: clean tree passes"; else
  echo "baseline: CLEAN TREE FAILS ($n) - harness or tree broken"; exit 2; fi
if [ "$MODE" = "--slow-only" ]; then run_slow;
elif [ "$MODE" = "--fast-only" ]; then run_fast;
else run_fast; run_slow; fi
echo "HARNESS: caught=$CAUGHT missed=$PASS$([ -n "$MISSED" ] && echo " ::$MISSED")"
[ "$PASS" -eq 0 ]
