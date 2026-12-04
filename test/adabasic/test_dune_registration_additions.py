#!/usr/bin/env python3
"""Additional registrations must not disable protection of historical coverage."""

from pathlib import Path
import unittest

from test_dune_registration_inventory import inventory_errors, stanzas


ADDITIONS = """
(test
 (name test_future_registration)
 (modules test_future_registration future_test_paths)
 (libraries cabol.adabasic ounit2))
(alias (name future_registration_checks) (deps future_test_paths.ml))
(rule
 (target future_test_paths.ml)
 (action (with-stdout-to %{target} (echo "let future = true"))))
"""


class RegistrationAdditionsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = Path(__file__).with_name("dune").read_text()
        cls.with_additions = cls.source + ADDITIONS

    def test_unrelated_test_alias_and_helper_are_accepted(self):
        self.assertEqual(inventory_errors(self.with_additions), [])

    def test_additions_do_not_hide_lost_test(self):
        kept = [s for s in stanzas(self.with_additions)
                if "test_a2_properties" not in s]
        errors = inventory_errors("\n".join(" ".join(s) for s in kept))
        self.assertTrue(any("test_a2_properties" in error for error in errors))

    def test_additions_do_not_hide_lost_support(self):
        changed = self.with_additions.replace(
            "(copy_files# ../family/family_frozen_data.ml)", "")
        self.assertTrue(any("copy_files# ../family/family_frozen_data.ml" in error
                            for error in inventory_errors(changed)))

    def test_additions_do_not_hide_changed_action(self):
        changed = self.with_additions.replace("OUNIT_RUNNER sequential", "OUNIT_RUNNER processes")
        self.assertTrue(any("test_va_value_predicates" in error
                            for error in inventory_errors(changed)))

    def test_additions_do_not_hide_changed_dependencies(self):
        changed = self.with_additions.replace(
            "(deps ../../src/adabasic/adabasic_main.exe)", "(deps other.exe)")
        self.assertTrue(any("test_va_value_predicates" in error
                            for error in inventory_errors(changed)))

    def test_additions_do_not_hide_changed_helper_action(self):
        changed = self.with_additions.replace("let sample =", "let altered_sample =")
        self.assertNotEqual(changed, self.with_additions)
        self.assertTrue(any("adabasic_a2_properties_paths.ml" in error
                            for error in inventory_errors(changed)))

    def test_additions_do_not_hide_duplicate_va_or_ra(self):
        for name in ("test_va_value_predicates", "test_ra_select_case_binds"):
            with self.subTest(name=name):
                stanza = next(s for s in stanzas(self.source) if name in s)
                changed = self.with_additions + "\n" + " ".join(stanza)
                self.assertTrue(any(name in error for error in inventory_errors(changed)))

    def test_changed_duplicate_protected_names_are_rejected(self):
        for name in ("test_va_value_predicates", "test_ra_select_case_binds", "test_adabasic"):
            with self.subTest(name=name):
                changed = self.with_additions + f"\n(test (name {name}) (libraries ounit2))"
                self.assertTrue(any(name in error for error in inventory_errors(changed)))


if __name__ == "__main__":
    unittest.main(verbosity=2)
