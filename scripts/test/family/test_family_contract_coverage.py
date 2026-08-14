#!/usr/bin/env python3
"""Independent high-signal tests for the C32 compact census."""
import copy, json, subprocess, sys, tempfile, unittest
from pathlib import Path

ROOT=Path(__file__).resolve().parents[3]
CHECKER=ROOT/"scripts/test/family/check_family_contract_coverage.py"
sys.path.insert(0,str(CHECKER.parent))
import check_family_contract_coverage as law

class CensusTests(unittest.TestCase):
    def run_cli(self,*args):
        return subprocess.run([sys.executable,str(CHECKER),*args],cwd=ROOT,text=True,capture_output=True)
    def test_audit(self):
        r=self.run_cli("--audit"); self.assertEqual(r.returncode,0,r.stdout+r.stderr)
        self.assertIn("inventory=115",r.stdout)
    def test_semantic_case_lock(self):
        rows=law.all_vector_rows(); self.assertEqual(len(rows),130)
        self.assertEqual({p:sum(x["policy"]==p for x in rows if x["id"].startswith("fc")) for p in [f"FC{i:02d}" for i in range(8)]},{"FC00":3,"FC01":10,"FC02":8,"FC03":8,"FC04":12,"FC05":13,"FC06":16,"FC07":6})
        self.assertEqual(len(law.ABI_CATEGORIES),6); self.assertEqual(len(law.VARIANTS),9)
    def test_no_shadow_fields(self):
        text=json.dumps(law.all_vector_rows())
        for name in ("message","authority","action","preimage","hash","purpose","arity"):
            self.assertNotIn('"'+name+'"',text)
    def test_fc02_real_redeemer(self):
        x=next(c for c in law.CASES if c.id=="fc02-message-wrong")
        self.assertEqual(x.change["dimension"],"context.redeemer")
        self.assertEqual(x.change["path"],list(law.REDEEMER))
        self.assertEqual(next(c for c in law.CASES if c.id=="fc02-redeemer-wrong-data-shape").expected,"validator-failure")
    def test_fc03_regressions(self):
        for i in ("fc03-a1-a1-a2-accept","fc03-a1-a2-other-accept"): self.assertEqual(next(c for c in law.CASES if c.id==i).expected,"success-unit")
        self.assertEqual(next(c for c in law.CASES if c.id=="fc03-a1-a1-reject").expected,"validator-failure")
    def test_fc04_raw_paths(self):
        for i in ("fc04-missing-authority","fc04-duplicate-authority"): self.assertEqual(next(c for c in law.CASES if c.id==i).change["dimension"],"tx.inputs")
        self.assertEqual(next(c for c in law.CASES if c.id=="fc04-mint-alternate-token-accept").change["dimension"],"tx.mint")
    def test_fc05_redeemers(self):
        for i in ("fc05-claim-accept","fc05-cancel-accept","fc05-unknown","fc05-claim-wrong-arity"): self.assertEqual(next(c for c in law.CASES if c.id==i).change is None if i.endswith("accept") and i.startswith("fc05-claim") else True,True)
        self.assertEqual(next(c for c in law.CASES if c.id=="fc05-unknown").change["dimension"],"context.redeemer")
    def test_fc06_corrections(self):
        for i,d in (("fc06-wrong-hash","datum.hashlock"),("fc06-claim-redeemer-wrong-arity","claim.redeemer.arity"),("fc06-refund-redeemer-wrong-arity","refund.redeemer.arity")):
            self.assertEqual(next(c for c in law.CASES if c.id==i).change["dimension"],d)
        for i in ("fc06-refund-buyer-noninterference","fc06-refund-hashlock-noninterference"): self.assertEqual(next(c for c in law.CASES if c.id==i).boundary,"lower+1")
    def test_fc07_noninterference_keeps_signer(self):
        x=next(c for c in law.CASES if c.id=="fc07-unrelated-fee-noninterference"); self.assertEqual(x.change["dimension"],"tx.fee")
    def test_data_rejects_invalid_nested_type(self):
        with self.assertRaises(ValueError): law.validate_data(["z",0])
        with self.assertRaises(ValueError): law.validate_data(law.M([law.B("aa"),law.I(1)],[law.B("aa"),law.I(2)]))
    def test_karda_lexer_context(self):
        self.assertTrue(law.is_karda_table("x.karda",'TABLE x'))
        self.assertTrue(law.is_karda_table("x.karda",'ASSERT "TABLE ROW" IN SIGNERS'))
        self.assertTrue(law.is_karda_table("x.karda",'# TABLE\n% ROW\nASSERT "ben" IN SIGNERS'))
        self.assertTrue(law.is_karda_table("x.karda",'SUM (amount)'))
        self.assertFalse(law.is_karda_table("x.karda",'"TABLE ROW"'))
    def test_derived_identity(self):
        self.assertEqual(law.derived_identity("examples/adabasic/x.abas")[0],"AdaBasic")
        with self.assertRaises(ValueError): law.derived_identity("examples/adabasic/x.txt")
    def test_manifest_is_compact_and_has_no_vectors(self):
        m=json.loads(law.MANIFEST.read_text()); self.assertNotIn("vector_rows",m); self.assertLess(len(law.MANIFEST.read_bytes()),180000); self.assertLessEqual(len(law.MANIFEST.read_text().splitlines()),3000)
    def test_equality_is_symmetric(self):
        m=json.loads(law.MANIFEST.read_text()); src=law.source_rows(m,law.tracked_files()); law.equality_check(m,src)
        bad=copy.deepcopy(m); bad["equivalence_rows"][0][3]=list(reversed(bad["equivalence_rows"][0][3]))
        with self.assertRaises(ValueError): law.equality_check(bad,src)
    def test_aiken_inventory_is_live(self):
        m=json.loads(law.MANIFEST.read_text()); tracked=law.tracked_files(); law.aiken_rows(m,tracked)
        bad=copy.deepcopy(m); bad["reference_rows"][0][1]="comparison/not-live.ak"
        with self.assertRaises(ValueError): law.aiken_rows(bad,tracked)
    def test_path_relabel_and_schema_attack(self):
        m=json.loads(law.MANIFEST.read_text()); bad=copy.deepcopy(m); bad["source_rows"][0][1]="examples/adabasic/not-a-real.abas"
        with self.assertRaises(ValueError): law.source_rows(bad,law.tracked_files())
        bad=copy.deepcopy(m); bad["vector_rows"]=[]
        with self.assertRaises(ValueError): law.check_manifest_shape(bad)
    def test_derive_level_is_pure_and_empty_production(self):
        self.assertEqual(law.derive_level({},[],{}, {},[])[0],"L0")
        root={"source_root":"s","policy_root":"p","vector_root":"v","artifact_digest":"a","adapter_root":"d"}
        impl={"policy":"FC00","language":"PasCard","variant":"always-accept"}; ev={"source_root":"s","policy_root":"p","vector_root":"v","review_verdict":"PASS","reviewer":"independent","source_bytes":[],"parser_located":True,"checker_located":True,"artifact_digest":"a","adapter_root":"d","results":[],"l4_facts":{}}
        ev["l4_facts"]={"publication":"receipt-last"}
        self.assertEqual(law.derive_level(impl,[],ev,{("FC00","PasCard","always-accept"):root},[])[0],"L4")
    def test_generated_subprocess_contract(self):
        path=law.DOCS[0]; original=path.read_bytes()
        try:
            path.write_bytes(original.replace(b"C32-GENERATED-BEGIN",b"C32-GENERATED-MUTATED",1))
            r=self.run_cli("--check-generated"); self.assertEqual(r.returncode,2); self.assertIn("AUDIT-ERROR",r.stdout)
        finally: path.write_bytes(original)
        original=path.read_bytes()
        try:
            path.write_bytes(original.replace(b"CABOL family",b"CABOL mutated",1))
            r=self.run_cli("--check-generated"); self.assertEqual(r.returncode,2); self.assertIn("AUDIT-ERROR",r.stdout)
        finally: path.write_bytes(original)

if __name__=="__main__": unittest.main()
