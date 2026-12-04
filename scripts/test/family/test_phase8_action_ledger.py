from __future__ import annotations

import importlib.util
from pathlib import Path
import unittest


SCRIPT = Path(__file__).with_name("check_phase8_action_ledger.py")
SPEC = importlib.util.spec_from_file_location("check_phase8_action_ledger", SCRIPT)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError(f"cannot load {SCRIPT}")
action_ledger = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(action_ledger)


class Phase8ActionLedgerTest(unittest.TestCase):
    def test_extracts_all_actions_in_authority_order(self) -> None:
        html = b"""
        <table><tbody>
          <tr><td>FAM-1</td><td>all five</td><td>One route.</td><td>Approve</td></tr>
          <tr><td>LD-C1</td><td>CABOL</td><td>Fixed columns.</td><td>Approve</td></tr>
        </tbody></table>
        <h3 class="action" id="fam-1"><span class="id">FAM-1</span>Route</h3>
        <div class="card"><p>Use one checked route.</p></div>
        <h3 class="action" id="ld-c1"><span class="id">LD-C1</span>Columns</h3>
        <div class="card"><p>Use columns 1 through 72.</p></div>
        """
        rows = action_ledger.extract_actions(html)
        self.assertEqual([row["id"] for row in rows], ["FAM-1", "LD-C1"])
        self.assertEqual(rows[0]["corrected_design"], "One route.")
        self.assertIn("Use one checked route.", rows[0]["acceptance_rule"])

    def test_document_has_complete_evidence_schema(self) -> None:
        html = b"""
        <table><tbody>
          <tr><td>FAM-1</td><td>all five</td><td>One route.</td><td>Approve</td></tr>
        </tbody></table>
        <h3 class="action" id="fam-1"><span class="id">FAM-1</span>Route</h3>
        <div class="card"><p>Use one checked route.</p></div>
        """
        document = action_ledger.build_document(html, "abc123")
        row = document["actions"][0]
        self.assertEqual(row["status"], "active")
        self.assertEqual(row["owner"], "controller+five-lanes")
        self.assertEqual(row["implementation_commits"], [])
        self.assertEqual(row["tests"], [])
        self.assertEqual(row["astra_reviews"], [])
        self.assertIn(
            "FAM-1: action remains active and has no implementation evidence",
            action_ledger.audit_document(document),
        )

    def test_regeneration_preserves_curated_evidence(self) -> None:
        expected = {
            "schema": "x",
            "actions": [
                {
                    "id": "FAM-1",
                    "corrected_design": "One route.",
                    "tests": [],
                    "implementation_commits": [],
                    "astra_reviews": [],
                    "integration_evidence": [],
                    "status": "active",
                    "notes": [],
                }
            ],
        }
        actual = {
            "schema": "x",
            "actions": [
                {
                    **expected["actions"][0],
                    "tests": ["make test-route"],
                    "status": "resolved",
                }
            ],
        }
        merged = action_ledger.merge_evidence(expected, actual)
        self.assertEqual(merged["actions"][0]["tests"], ["make test-route"])
        self.assertEqual(merged["actions"][0]["status"], "resolved")
        self.assertEqual(action_ledger.validate_document(expected, merged), [])

    def test_audit_rejects_missing_action_set(self) -> None:
        self.assertIn(
            "action ledger id set does not match the 21 Phase 8 actions",
            action_ledger.audit_document({"actions": []}),
        )


if __name__ == "__main__":
    unittest.main()
