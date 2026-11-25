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
PASS=0
CAUGHT=0
MISSED=""
OLD='Constr 0 [I 1672843961000, B #0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c, B #a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1]'
NEW='Constr 0 [B #a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1, I 1672843961000]'
export U G05 F41 F235 OLD NEW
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
BACKUPS=""; CREATED=""
backup() { cp "$1" "$1.harness-bak"; BACKUPS="$BACKUPS $1"; }
created() { CREATED="$CREATED $1"; }
restore_all() { for f in $BACKUPS; do mv -f "$f.harness-bak" "$f"; done; BACKUPS=""; rm -f $CREATED; CREATED=""; }
trap restore_all EXIT

expect_fail() { # name expected-min-fails --units U... | --full
  name="$1"; want="$2"; shift 2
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
backup "$F41.json"; backup "$F41.log"
FORGE_MODE=plain forge >/dev/null
expect_fail d2_consistent_fake_datum 1 "$F41U"

backup "$F41.json"; backup "$F41.log"
python3 - <<'P' >/dev/null
import json,re,os; p=os.environ['F41']+'.json'; j=json.load(open(p))
for r in j['rows']: r['encoder']='made up by hand, see vesting.ak:1; def: some datum I invented'
json.dump(j,open(p,'w'),indent=1)
l=os.environ['F41']+'.log'; t=open(l).read(); t=re.sub(r'(?m)^  encode: .*$','  encode: made up by hand, see vesting.ak:1; def: some datum I invented',t); open(l,'w').write(t)
P
expect_fail d2_encoder_fake_def 1 "$F41U"

backup "$F41.json"; backup "$F41.log"
sed -i '' 's/vesting.ak:13-20/vesting.ak:9990-9999/g' "$F41.log" "$F41.json"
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
sed -i '' 's/vesting.ak:13-20/vesting.ak:41-43/g' "$F41.log" "$F41.json"
expect_fail r38_encoder_cite_irrelevant_lines 1 "$F41U"
backup "$F41.json"; backup "$F41.log"
sed -i '' 's/vesting.ak:13-20/vesting.ak:1-2/g' "$F41.log" "$F41.json"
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
cp "$B/$G05.prefail.karda" "$U/$F235U/extra_fmt.karda"
created "$U/$F235U/extra_fmt.karda"
printf '\n/ trailing comment\n' >> "$U/$F235U/extra_fmt.karda"
n=$(timeout 5400 python3 -I scripts/test/family/check_karda_corpus_records.py \
  --check --reverify 2>&1 | grep -c "^FAIL")
rm -f "$U/$F235U/extra_fmt.karda"
if [ "$n" -ge 1 ]; then CAUGHT=$((CAUGHT+1)); echo "caught  rv_g2_reformatted_in_partial_unit ($n FAILs)";
else PASS=$((PASS+1)); MISSED="$MISSED rv_g2_reformatted_in_partial_unit"; echo "MISSED  rv_g2_reformatted_in_partial_unit"; fi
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
