#!/usr/bin/env python3
"""Preserve the protected inventory and the complete captured DA/IA registrations.

Captured source: b5a533dda2148e7cc16948efbd39b1bcbb1eba97:test/adabasic/dune.
Existing 76 historical pins remain authoritative and unchanged.
"""

from collections import Counter
from pathlib import Path
import unittest

from test_dune_registration_inventory import (
    EXPECTED, digest, inventory_errors, name_value, stanzas,
)


IA_NAME = "test_ia_own_script_identity"
IA_SOURCE = """(test
 (name test_ia_own_script_identity)
 (modules test_ia_own_script_identity)
 (libraries cabol.adabasic cabol.backend cabol.kernel cabol.cps cabol.uplc
   cabol.common ounit2 adabasic_test_support)
 (deps ../../src/adabasic/adabasic_main.exe))"""
IA_STANZA = stanzas(IA_SOURCE)[0]
DA_NAME = "test_da_continuation_datum"
DA_SOURCE = """(test
 (name test_da_continuation_datum)
 (modules test_da_continuation_datum)
 (libraries cabol.adabasic cabol.backend cabol.kernel cabol.common cabol.uplc
   ounit2 adabasic_test_support)
 (deps ../../src/adabasic/adabasic_main.exe))"""
DA_STANZA = stanzas(DA_SOURCE)[0]
CAPTURED_STANZAS = {IA_NAME: IA_STANZA, DA_NAME: DA_STANZA}

# Complete public input files, independently captured from Git blobs. Compare
# their whole inventories so a second addition outside a conflict cannot vanish.
PREVIOUS_CAPTURED_SOURCE = """; Gap-closure 2026-10-03 lane V-A: typed multi-asset value predicates.
; Gap-closure 2026-10-03 lane R-A: SELECT CASE redeemer payload binds.
(test
 (name test_va_value_predicates)
 (modules test_va_value_predicates)
 (libraries cabol.adabasic cabol.backend cabol.kernel ounit2 adabasic_test_support)
 (deps ../../src/adabasic/adabasic_main.exe))

(test
 (name test_ra_select_case_binds)
 (modules test_ra_select_case_binds)
 (libraries cabol.adabasic cabol.backend cabol.kernel cabol.common cabol.uplc
   digestif ounit2))
"""
CAPTURED_SOURCE = """; Gap-closure 2026-10-03 lane V-A: typed multi-asset value predicates.
; Gap-closure 2026-10-03 lane R-A: SELECT CASE redeemer payload binds.
(test
 (name test_va_value_predicates)
 (modules test_va_value_predicates)
 (libraries cabol.adabasic cabol.backend cabol.kernel ounit2 adabasic_test_support)
 (deps ../../src/adabasic/adabasic_main.exe))

; Gap-closure 2026-10-03 lane I-A: own-script identity + credential equality.
(test
 (name test_ia_own_script_identity)
 (modules test_ia_own_script_identity)
 (libraries cabol.adabasic cabol.backend cabol.kernel cabol.cps cabol.uplc
   cabol.common ounit2 adabasic_test_support)
 (deps ../../src/adabasic/adabasic_main.exe))

(test
 (name test_ra_select_case_binds)
 (modules test_ra_select_case_binds)
 (libraries cabol.adabasic cabol.backend cabol.kernel cabol.common cabol.uplc
   digestif ounit2))

; Gap-closure 2026-10-03 lane D-A: output-datum / continuation reads.
(test
 (name test_da_continuation_datum)
 (modules test_da_continuation_datum)
 (libraries cabol.adabasic cabol.backend cabol.kernel cabol.common cabol.uplc
   ounit2 adabasic_test_support)
 (deps ../../src/adabasic/adabasic_main.exe))
"""


def capture_merge_errors(source):
    errors = inventory_errors(source)
    parsed = stanzas(source)
    for name, stanza in CAPTURED_STANZAS.items():
        count = Counter(parsed)[stanza]
        if count != 1:
            errors.append(f"{name}: complete captured stanza expected once, found {count}")
    registered = Counter()
    for stanza in parsed:
        if stanza[1] not in ("test", "tests", "executable", "executables"):
            continue
        depth = 0
        for index, token in enumerate(stanza):
            if token == "(":
                depth += 1
            elif token == ")":
                depth -= 1
            elif depth == 2 and token in ("name", "names") and stanza[index - 1] == "(":
                for name in stanza[index + 1:]:
                    if name == ")":
                        break
                    try:
                        registered[name_value(name)] += 1
                    except ValueError:
                        pass  # inventory_errors already reports unsupported names.
    for name in CAPTURED_STANZAS:
        if registered[name] != 1:
            errors.append(f"{name}: registration expected once, found {registered[name]}")
    return errors


def render(parsed):
    return "\n".join(" ".join(stanza) for stanza in parsed)


class CaptureMergeTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = Path(__file__).with_name("dune").read_text()

    def test_complete_union_is_accepted(self):
        self.assertEqual(capture_merge_errors(self.source), [])
        self.assertEqual(len(EXPECTED), 76)
        self.assertEqual(len(stanzas(self.source)), 78)

    def test_omitted_ia_is_rejected(self):
        source = render(s for s in stanzas(self.source) if s != IA_STANZA)
        self.assertEqual(inventory_errors(source), [])
        self.assertTrue(any(IA_NAME in e for e in capture_merge_errors(source)))

    def test_each_lost_protected_stanza_is_rejected(self):
        parsed = stanzas(self.source)
        protected = [s for s in parsed if digest(s) in EXPECTED]
        self.assertEqual(len(protected), 76)
        for lost in protected:
            with self.subTest(registration=EXPECTED[digest(lost)]):
                errors = capture_merge_errors(render(s for s in parsed if s != lost))
                self.assertTrue(any(EXPECTED[digest(lost)] in e for e in errors))
                self.assertFalse(any(IA_NAME in e for e in errors))
                self.assertFalse(any(DA_NAME in e for e in errors))

    def assert_fields_rejected(self, name, stanza):
        for field in ("modules", "libraries", "deps"):
            with self.subTest(field=field):
                changed = list(stanza)
                changed[changed.index(field) + 1] += "_changed"
                candidate = render(changed if s == stanza else s
                                   for s in stanzas(self.source))
                self.assertTrue(any(name in e for e in capture_merge_errors(candidate)))

    def test_changed_ia_fields_are_rejected(self):
        self.assert_fields_rejected(IA_NAME, IA_STANZA)

    def assert_duplicates_rejected(self, registration_name, registration_source):
        additions = [registration_source]
        for kind, field in (("test", "name"), ("tests", "names"),
                            ("executable", "name"), ("executables", "names")):
            for name in (registration_name, f'"{registration_name}"',
                         '"' + r"\116" + registration_name[1:] + '"'):
                additions.append(f"({kind} ({field} {name}) (libraries ounit2))")
        for addition in additions:
            with self.subTest(addition=addition):
                self.assertTrue(any(registration_name in e for e in
                                    capture_merge_errors(self.source + "\n" + addition)))

    def test_exact_and_changed_ia_duplicates_are_rejected(self):
        self.assert_duplicates_rejected(IA_NAME, IA_SOURCE)

    def test_omitted_da_is_rejected(self):
        source = render(s for s in stanzas(self.source) if s != DA_STANZA)
        self.assertEqual(inventory_errors(source), [])
        self.assertTrue(any(DA_NAME in e for e in capture_merge_errors(source)))
        self.assertFalse(any(IA_NAME in e for e in capture_merge_errors(source)))

    def test_changed_da_fields_are_rejected(self):
        self.assert_fields_rejected(DA_NAME, DA_STANZA)

    def test_exact_and_changed_da_duplicates_are_rejected(self):
        self.assert_duplicates_rejected(DA_NAME, DA_SOURCE)

    def test_captured_addition_inventory_is_complete(self):
        previous = Counter(stanzas(PREVIOUS_CAPTURED_SOURCE))
        captured = Counter(stanzas(CAPTURED_SOURCE))
        self.assertEqual(len(previous), 2)
        self.assertEqual(len(captured), 4)
        self.assertEqual(previous - captured, Counter())
        self.assertEqual(captured - previous, Counter(CAPTURED_STANZAS.values()))
        merged = Counter(digest(s) for s in stanzas(self.source))
        protected = Counter({pin: 1 for pin in EXPECTED})
        additions = Counter(digest(s) for s in (captured - previous).elements())
        self.assertEqual(merged, protected + additions)


if __name__ == "__main__":
    unittest.main(verbosity=2)
