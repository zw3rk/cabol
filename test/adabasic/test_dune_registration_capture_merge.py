#!/usr/bin/env python3
"""Preserve the protected inventory and the complete captured DA/IA registrations.

Captured source: b5a533dda2148e7cc16948efbd39b1bcbb1eba97:test/adabasic/dune.
Existing 75 historical pins remain authoritative (two re-pinned for CR-0002,
see test_dune_registration_inventory.py; the test_m31_surface_split_census pin
dropped by lane 99 r32 B3 with r19 a49182fa2's authorized older-route deletion,
ADDENDUM 12(7)).

Later registrations (LATER_REGISTRATIONS) were added by lanes after the
capture without updating this guard, so its exact-union check failed in
`make test`. They were captured from fdc86a5dd:test/adabasic/dune on
2026-10-15 (the guard-flags lane added test_check_policy and
test_guard_flags_eval on 2026-10-17, the adabasic-decode-reuse keep added
test_adabasic_context_evidence the same day, and the
adabasic-context-once-no-fc07 keep added test_a4o_context_once_order on
2026-10-19, lane 61 added test_ledgershape_payload on 2026-11-10); a new
registration must be added there too. Lane 67 re-pinned
test_ledgershape_payload on 2026-11-10 (added the FC04 port.abas dep).
Lane 96 r4 re-pinned test_check_policy on 2026-11-14 (added cabol.kernel,
cabol.uplc and zarith libraries for the ledger-context opt-out pins).
Lane 89 added test_ld_a2_check_parity (LD-A2 check/compile parity,
6fa7cf3b9) and test_cap_forward_views (FAM-1 forward redeemer/script-field
views, 0747a9fde); both are recorded in LATER_REGISTRATIONS below.
Lane 99 r32 B3 records six more registrations the guard missed while red:
test_r18_txid_slot (r18 5b428f9ed, ADDENDUM 12(8) txid slot), test_r19_deletion_census
(r19 a49182fa2, older-route deletion census), test_r21_r1_warning (r21 cca98d54e,
R1 always-accept warning), test_adabasic_purpose_evidence (r23 392357022,
ADDENDUM 12(4) purpose evidence), test_r26_width_slots (r26 257284c57,
ABAS-E2318 width gate), test_lazy_context_reads (r31 9453e3b96, C1).
"""

from collections import Counter
from pathlib import Path
import unittest

from test_dune_registration_inventory import (
    EXPECTED, digest, inventory_errors, inventory_errors_for_stanzas,
    name_value, stanzas,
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


# Whole-stanza SHA-256 -> registration identity, for stanzas added after the
# capture (captured from fdc86a5dd:test/adabasic/dune, 2026-10-15).
LATER_REGISTRATIONS = {
    '3cb17be0ee28bbf1e0fbf241ec1a3e8957e816dc6f8bd4ed83727269bf36ab9f': 'test name test_ad_datum_module_dim',
    '24df27dd33b72b46972f2ff03030b4808db438b60c6576d6a7a6b11ee35ca957': 'test name test_ta_validity_end',
    '72cf3a452f90b0f7dc95acc839f5a305d81479d6ae5591b89c1a483859679cad': 'test name test_xr_rewarding',
    '505396209dbac38986ee11eae5f535e2571434d45f7071373a61191612bd8522': 'test name test_ma_minting',
    '51856c16c5589271f7179d7c6f822a2bb75f8a59b455a4dd0de2866497f6bd40': 'test name test_ma_arith_operators',
    'd1b3f68f401ff0d4d0ce0dbb517628e2260e90d51ecda6fa3303f19bc031d14d': 'test name test_xa_governance',
    '93e9b82196ea5bdfb00a84298c9f5c5d601646e57234041b1a1360db37182fe0': 'test name test_qr_route_landing',
    'c871a0d87807f5a3e28187a37e027c7ad0d642528684b362f84c0ee11be0ac31': 'test name test_r4p1a_params',
    '5780a559289c2aa0c2e522cc7fcce2266c5e608771610a1f33ec6a2abb03302f': 'test name test_ep_m1_purpose',
    '5ab235fda78af5c6c0b441b4a1cd06da98b1df0196d539b2ae573cfc6b2e2af9': 'test name test_ep_m2_general',
    '0565783415f7a23638810550c754ebd050629eb2c76527a081d1fc5011e85875': 'test name test_ep_m3_modules',
    'aa062dedaca863ba2651f2038ff92cae0782e164f297e9e8ef61004ef6e83aff': 'test name test_ep_m4_plutusv3',
    '2a4c7fbc327e94f35848aec46ddc6f433c68104ed3c89e0769b4b01bbdc05a96': 'test name test_ep_m5_format',
    '5d40fbe79c53ef959f6e536f3bc75bc0537d817b4cbbe20ffbbc9729c6c896d0': 'test name test_eq_spent_ref',
    'a312404dc2232e1da2480e3e316c8ffafa691b25efe89d9314a569097ed51cb9': 'test name test_optflag_cli',
    '2d2e3eea7612547214231e9798d054fc48ed2e73561e936cfd75f98b09c813b7': 'test name test_request_forwarding',
    '0b5241cbcec5ac698e846277e4618469cb6246a887a72739f3363d96bae42b7e': 'test name test_eq_total_decode',
    '93b91250e4d9067ebf823c9b6699ced632351d9ad1a022119f036cab2b725597': 'test name test_check_policy',
    '89123173f0a9871735b092ffd5c5926dba20d49a841cbb8fbbf8f16b4e8cb921': 'test name test_guard_flags_eval',
    'afadd0e714c1fa7a0352ae3ee8c9ee9a028c83e82c80a1476f8fcbe2a0b8976a': 'test name test_adabasic_context_evidence',
    'b1db52b9dcdadfbc0074e7adf2624ff70db208f46b3d11beec6a6019f4a655a0': 'test name test_a4o_context_once_order',
    '3811fb562e9a232b8bf2073a52cdf19cca50b773e457b1992274755d21ad6198': 'test name test_ledgershape_payload',
    # Lane 89 additions (whole-stanza SHA-256 over test/adabasic/dune):
    'e021c2419d1bfd8bfa5e0f51beebebb0516f0acb81ab10af6a9a866588d0e29e': 'test name test_ld_a2_check_parity',
    '6aaac7bc13d679b035c986a11e7ddbd032d08f5b7299138a118f7fc847f90d21': 'test name test_cap_forward_views',
    # Lane 99 r32 B3 additions (whole-stanza SHA-256 over test/adabasic/dune):
    '006aa3f0f843cd9caf30f9b9e1a01ce309a669dfebbc9741dace24e6192d28c9': 'test name test_r18_txid_slot',
    'd6d739d795650ee042d1644ef4ed4b006ac91dca045f8d5b7d555c4ff58d8d34': 'test name test_r19_deletion_census',
    '129b70955661ff60d8502c709fb48786d1e16229f16d7b2259e279fc6152e1ab': 'test name test_r21_r1_warning',
    '9f3646048126beca87e8e50e2329eb101a1ccc85f3113e59b2ca79123d91d969': 'test name test_adabasic_purpose_evidence',
    '39f72fc1b056c813626ffd2ab9b14f429a2f7d6fa6f56faa828f8716de538139': 'test name test_r26_width_slots',
    'dab1d3e1c07fd039728f99394663cbcaac0dab8eed43f51854583ffd5ac9e308': 'test name test_lazy_context_reads',
}


def _capture_merge_errors_for_parsed(parsed):
    errors = inventory_errors_for_stanzas(parsed)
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


def capture_merge_errors(source):
    # Identical sources hit the shared stanza cache; hot loops should use
    # capture_merge_errors_for_stanzas() to avoid re-tokenizing entirely.
    return _capture_merge_errors_for_parsed(stanzas(source))


def capture_merge_errors_for_stanzas(parsed):
    """Same as capture_merge_errors() for already-parsed stanzas."""
    return _capture_merge_errors_for_parsed(list(parsed))


def render(parsed):
    return "\n".join(" ".join(stanza) for stanza in parsed)


class CaptureMergeTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = Path(__file__).with_name("dune").read_text()

    def test_complete_union_is_accepted(self):
        self.assertEqual(capture_merge_errors(self.source), [])
        self.assertEqual(len(EXPECTED), 75)
        self.assertEqual(len(LATER_REGISTRATIONS), 30)
        self.assertEqual(len(stanzas(self.source)), 107)

    def test_omitted_ia_is_rejected(self):
        kept = [s for s in stanzas(self.source) if s != IA_STANZA]
        self.assertEqual(inventory_errors_for_stanzas(kept), [])
        self.assertTrue(any(IA_NAME in e for e in capture_merge_errors_for_stanzas(kept)))

    def test_each_lost_protected_stanza_is_rejected(self):
        parsed = stanzas(self.source)
        protected = [s for s in parsed if digest(s) in EXPECTED]
        self.assertEqual(len(protected), 75)
        for lost in protected:
            with self.subTest(registration=EXPECTED[digest(lost)]):
                errors = capture_merge_errors_for_stanzas(
                    [s for s in parsed if s != lost])
                self.assertTrue(any(EXPECTED[digest(lost)] in e for e in errors))
                self.assertFalse(any(IA_NAME in e for e in errors))
                self.assertFalse(any(DA_NAME in e for e in errors))

    def assert_fields_rejected(self, name, stanza):
        baseline = stanzas(self.source)
        for field in ("modules", "libraries", "deps"):
            with self.subTest(field=field):
                changed = list(stanza)
                changed[changed.index(field) + 1] += "_changed"
                candidate = [tuple(changed) if s == stanza else s for s in baseline]
                self.assertTrue(any(
                    name in e for e in capture_merge_errors_for_stanzas(candidate)))

    def test_changed_ia_fields_are_rejected(self):
        self.assert_fields_rejected(IA_NAME, IA_STANZA)

    def assert_duplicates_rejected(self, registration_name, registration_source):
        additions = [registration_source]
        for kind, field in (("test", "name"), ("tests", "names"),
                            ("executable", "name"), ("executables", "names")):
            for name in (registration_name, f'"{registration_name}"',
                         '"' + r"\116" + registration_name[1:] + '"'):
                additions.append(f"({kind} ({field} {name}) (libraries ounit2))")
        baseline = stanzas(self.source)
        for addition in additions:
            with self.subTest(addition=addition):
                extra = stanzas(addition)
                self.assertTrue(any(registration_name in e for e in
                                    capture_merge_errors_for_stanzas(baseline + extra)))

    def test_exact_and_changed_ia_duplicates_are_rejected(self):
        self.assert_duplicates_rejected(IA_NAME, IA_SOURCE)

    def test_omitted_da_is_rejected(self):
        kept = [s for s in stanzas(self.source) if s != DA_STANZA]
        self.assertEqual(inventory_errors_for_stanzas(kept), [])
        self.assertTrue(any(DA_NAME in e for e in capture_merge_errors_for_stanzas(kept)))
        self.assertFalse(any(IA_NAME in e for e in capture_merge_errors_for_stanzas(kept)))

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
        later = Counter({pin: 1 for pin in LATER_REGISTRATIONS})
        self.assertEqual(merged, protected + additions + later)


if __name__ == "__main__":
    unittest.main(verbosity=2)
