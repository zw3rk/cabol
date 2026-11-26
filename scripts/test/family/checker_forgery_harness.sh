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
# Lane 90 r40: the NEW forgery constant is a real 56-hex key hash, so the
# forged [B, I] datum is well-formed and fails ONLY on the r40
# fewer-field kind rule (verified subset), not on a malformed-constant
# technicality.
backup "$F41.json"; backup "$F41.log"
FORGE_MODE=plain forge >/dev/null
# The forgery cites the decided subset rule; the checker verifies the
# claim against the original type and rejects it (unrelated kinds).
python3 - <<'P' >/dev/null
import json,os; p=os.environ["F41"]+".json"; j=json.load(open(p))
j["rows"][0]["non_wire"]="fewer-field"; json.dump(j,open(p,"w"),indent=1)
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

# F1: fewer-field with unrelated kinds ([B,I] vs derived [I,B,B]).
# The spent datum is swapped to [B,I] so the row stays self-consistent
# and fails only on the verified-subset rule.
backup "$F41.json"; backup "$F41.log"
python3 - <<'P' >/dev/null
import json,os,hashlib; p=os.environ["F41"]+".json"; j=json.load(open(p))
for r in j["rows"]:
    if r["name"]=="reject-two-field-datum":
        old="Constr 0 [I 0, B #1111111111111111111111111111111111111111111111111111111111111111]"
        new="Constr 0 [B #1111111111111111111111111111111111111111111111111111111111111111, I 0]"
        assert r["arg"].count(old)==3, r["arg"].count(old)
        r["arg"]=r["arg"].replace(old,new)
        r["datum_shape"]={"tag":0,"fields":["B","I"]}
l=os.environ["F41"]+".log"; t=open(l).read(); i=t.index("row reject-two-field-datum  ");
k=t.index("arg-sha: ",i); a=[x for x in j["rows"] if x["name"]=="reject-two-field-datum"][0]["arg"]
t=t[:k]+"arg-sha: "+hashlib.sha256(a.encode()).hexdigest()+t[k+9+64:]; open(l,"w").write(t)
json.dump(j,open(p,"w"),indent=1)
P
expect_rule r40_fewerfield_unrelated_kinds "more kind-compatible fields" "$F41U"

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

# G2: byte-identical .karda.txt copy in a PARTIAL unit dir (fast tier).
cp "$B/$G05.prefail.karda" "$U/$F41U/extra_copy.karda.txt"
created "$U/$F41U/extra_copy.karda.txt"
expect_rule r40G2_karda_txt "byte-identical" "$F41U"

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
