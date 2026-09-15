"""Adversarial protocol controls over actual serialized semantic pairs."""
import unittest

from checker_contract import (Accepted, Rejected, TRANSPORTS, oracle_adapter,
                              product_shaped_oracle, run_checker_contract)
from schema import load_contract_json, strict_contract
from test_support import session


def bad_adapters():
    def fact(authority, selection):
        return next(row["fact_id"] for row in authority.config()["subjects"] if row["subject_id"] == selection)

    def accept(authority, _observations, _path, selection):
        return Accepted(selection, (fact(authority, selection),))

    def reject(authority, _observations, _path, selection):
        kind = next(row["kind"] for row in authority.config()["subjects"] if row["subject_id"] == selection)
        return Rejected("semantic", "WRONG_REFERENCE_TARGET" if kind == "source" else "WRONG_UNIT_OWNER",
                        selection, fact(authority, selection))

    def no_host(authority, observations, path, selection):
        value = strict_contract(load_contract_json(path.read_bytes()))
        return accept(authority, observations, path, selection) if value.table("hosts") else reject(authority, observations, path, selection)

    def reject_context(authority, observations, path, selection):
        value = strict_contract(load_contract_json(path.read_bytes()))
        return (reject if value.table("contexts") else accept)(authority, observations, path, selection)

    def unknown_field(authority, observations, path, selection):
        strict_contract(load_contract_json(path.read_bytes()))
        return accept(authority, observations, path, selection)

    def blanket(authority, _observations, _path, selection):
        return Rejected("semantic", "NEEDS_CONTEXT", selection, fact(authority, selection))

    def filename(authority, observations, path, selection):
        return (accept if path.name in ("oak.json", "stone.json") else reject)(authority, observations, path, selection)

    counter = [0]
    def order(authority, observations, path, selection):
        counter[0] += 1
        return (accept if counter[0] % 2 else reject)(authority, observations, path, selection)

    cache = {}
    def reused_path(authority, observations, path, selection):
        key = str(path)
        if key not in cache:
            cache[key] = oracle_adapter(authority, observations, path, selection)
        return cache[key]

    def bundle_only(authority, observations, path, selection):
        return (accept if path.name == "bundle.json" else reject)(authority, observations, path, selection)

    def wrong_subject(authority, observations, path, selection):
        result = oracle_adapter(authority, observations, path, selection)
        if isinstance(result, Accepted):
            return Accepted("0" * 64, result.checked_obligations)
        return Rejected(result.phase, result.code, "0" * 64, result.fact_id)

    def wrong_fact(authority, observations, path, selection):
        result = oracle_adapter(authority, observations, path, selection)
        return result if isinstance(result, Accepted) else Rejected(result.phase, result.code, selection, "0" * 64)

    def wrong_obligations(authority, observations, path, selection):
        result = oracle_adapter(authority, observations, path, selection)
        return Accepted(selection, ()) if isinstance(result, Accepted) else result

    def mutating(authority, observations, path, selection):
        result = oracle_adapter(authority, observations, path, selection)
        path.write_bytes(path.read_bytes() + b"\n")
        return result

    return {"accept_all": accept, "reject_all": reject, "reject_every_context": reject_context,
            "no_host_only": no_host, "unknown_field_only": unknown_field, "blanket_context": blanket,
            "filename": filename, "order": order, "reused_path_cache": reused_path, "bundle_only": bundle_only,
            "wrong_subject": wrong_subject, "wrong_fact": wrong_fact, "wrong_obligations": wrong_obligations,
            "mutating": mutating}


class CheckerMeta(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.s = session()

    def test_independent_oracle_passes_every_pair_and_transport(self):
        for checker in (oracle_adapter, product_shaped_oracle):
            with self.subTest(adapter=checker.__name__):
                count = run_checker_contract(checker, self.s.authority, self.s.observations, self.s.cases)
                self.assertEqual(count, len(self.s.cases) * len(TRANSPORTS))

    def test_all_registered_bad_adapters_fail(self):
        for name, checker in bad_adapters().items():
            with self.subTest(adapter=name), self.assertRaises(AssertionError):
                run_checker_contract(checker, self.s.authority, self.s.observations, self.s.cases)

    def test_accept_all_fails_each_negative_family(self):
        for case in self.s.cases:
            if isinstance(case.expected, Rejected):
                with self.subTest(case=case.case_id), self.assertRaises(AssertionError):
                    run_checker_contract(bad_adapters()["accept_all"], self.s.authority, self.s.observations, [case])

    def test_reject_all_fails_each_honest_context(self):
        for case in self.s.cases:
            if isinstance(case.expected, Accepted):
                with self.subTest(case=case.case_id), self.assertRaises(AssertionError):
                    run_checker_contract(bad_adapters()["reject_all"], self.s.authority, self.s.observations, [case])

    def test_wrong_diagnostic_identity_and_obligations_fail_individually(self):
        adapters = bad_adapters()
        for name, kind in (("wrong_subject", Accepted), ("wrong_subject", Rejected),
                           ("wrong_fact", Rejected), ("wrong_obligations", Accepted)):
            for case in self.s.cases:
                if isinstance(case.expected, kind):
                    with self.subTest(adapter=name, case=case.case_id), self.assertRaises(AssertionError):
                        run_checker_contract(adapters[name], self.s.authority, self.s.observations, [case])

    def test_transport_changes_expose_order_and_path_classifiers(self):
        # These controls can really pass one favorable transport. The other
        # transport must defeat the same behavioral shortcut, not a wrong code.
        run_checker_contract(bad_adapters()["order"], self.s.authority, self.s.observations, self.s.cases, ("reused",))
        with self.assertRaises(AssertionError):
            run_checker_contract(bad_adapters()["order"], self.s.authority, self.s.observations, self.s.cases, ("reversed",))
        run_checker_contract(bad_adapters()["filename"], self.s.authority, self.s.observations, self.s.cases, ("permuted",))
        with self.assertRaises(AssertionError):
            run_checker_contract(bad_adapters()["filename"], self.s.authority, self.s.observations, self.s.cases, ("reused",))
        run_checker_contract(bad_adapters()["reused_path_cache"], self.s.authority, self.s.observations, self.s.cases, ("permuted",))
        with self.assertRaises(AssertionError):
            run_checker_contract(bad_adapters()["reused_path_cache"], self.s.authority, self.s.observations, self.s.cases, ("reused",))

    def test_candidate_mutation_is_reported_even_with_correct_verdict(self):
        with self.assertRaisesRegex(AssertionError, "CANDIDATE_BYTES_CHANGED"):
            run_checker_contract(bad_adapters()["mutating"], self.s.authority, self.s.observations, self.s.cases)


if __name__ == "__main__":
    unittest.main()
