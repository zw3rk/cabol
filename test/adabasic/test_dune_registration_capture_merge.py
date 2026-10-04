#!/usr/bin/env python3
"""Preserve the protected inventory and the complete captured IA registration.

IA source: b5a533dda2148e7cc16948efbd39b1bcbb1eba97:test/adabasic/dune.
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


def capture_merge_errors(source):
    errors = inventory_errors(source)
    parsed = stanzas(source)
    count = Counter(parsed)[IA_STANZA]
    if count != 1:
        errors.append(f"{IA_NAME}: complete captured stanza expected once, found {count}")
    registered = 0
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
                        registered += name_value(name) == IA_NAME
                    except ValueError:
                        pass  # inventory_errors already reports unsupported names.
    if registered != 1:
        errors.append(f"{IA_NAME}: registration expected once, found {registered}")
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
        self.assertEqual(len(stanzas(self.source)), 77)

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

    def test_changed_ia_fields_are_rejected(self):
        for field in ("modules", "libraries", "deps"):
            with self.subTest(field=field):
                changed = list(IA_STANZA)
                changed[changed.index(field) + 1] += "_changed"
                source = render(changed if s == IA_STANZA else s
                                for s in stanzas(self.source))
                self.assertTrue(any(IA_NAME in e for e in capture_merge_errors(source)))

    def test_exact_and_changed_ia_duplicates_are_rejected(self):
        additions = [IA_SOURCE]
        for kind, field in (("test", "name"), ("tests", "names"),
                            ("executable", "name"), ("executables", "names")):
            for name in (IA_NAME, f'"{IA_NAME}"', r'"\116est_ia_own_script_identity"'):
                additions.append(f"({kind} ({field} {name}) (libraries ounit2))")
        for addition in additions:
            with self.subTest(addition=addition):
                self.assertTrue(any(IA_NAME in e for e in
                                    capture_merge_errors(self.source + "\n" + addition)))


if __name__ == "__main__":
    unittest.main(verbosity=2)
