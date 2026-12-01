#!/usr/bin/env python3
"""Source-only guard for the AdaBasic registrations lost in merge 1e7120d5c.

Pins cover every token in every complete stanza, including generated helpers,
deps, actions and runner settings. Only comments and inter-token whitespace
are ignored. No Git history, Dune, SDK, network or build is needed to run this.
Intentional future registration changes require review of these inventory pins.

Protected source: 488ce2c7daa20e1ac249b168dbc9d178b95a01b0:test/adabasic/dune
Captured addition: 678d6bbb2ff4495ca927bf784960ac5e96821786 (RA; VA already protected)
Re-pinned 2026-10-15 (CR-0002): the adabasic_a2_properties_paths.ml rule and the
test_a2_properties stanza, after the parser input moved to test/adabasic/fixtures/.
Re-pinned 2026-10-26 (cost-exp run 4): the test_fc0304_exact_bindings stanza gains
the unix library; its new verdict-matrix test evaluates with pluc (Unix.environment).
Re-pinned 2026-11-25 (lane 99 r32 B3): the test_m31_surface_split_census pin is
dropped — r19 (a49182fa2) deleted the narrowing/record/datum-binds lowering and
legs compilers with the test that pinned their artifact, as ADDENDUM 12(7)
authorizes (older-route code deleted with its route; behavioural tests go with
their route). The deletion census for that removal is test_r19_deletion_census.
"""

from collections import Counter
import functools
import hashlib
import json
from pathlib import Path
import re
import unittest


# Dune tokens used by this file: quoted strings (including escaped newlines),
# semicolon comments, parentheses and atoms. Keep strings byte-exact.
TOKEN = re.compile(r'"(?:\\.|[^"\\])*"|;[^\n]*|[()]|[^\s();"]+', re.DOTALL)


@functools.lru_cache(maxsize=None)
def _stanzas_cached(source):
    # Inner tokenizer is unchanged; results are cached so the shared
    # baseline file is tokenized once per process instead of once per
    # candidate. Returns an immutable tuple; stanzas() copies to a list
    # so callers can mutate their own list safely.
    result, current, depth, end = [], [], 0, 0
    finditer = TOKEN.finditer
    for match in finditer(source):
        start = match.start()
        if start != end and source[end:start].strip():
            raise ValueError("unsupported Dune token")
        end = match.end()
        token = match.group()
        if token.startswith(";"):
            continue
        if token == "(":
            depth += 1
        elif token == ")":
            depth -= 1
        if depth < 0 or (depth == 0 and token != ")"):
            raise ValueError("unbalanced Dune stanza")
        current.append(token)
        if depth == 0:
            result.append(tuple(current))
            current = []
    if depth or source[end:].strip():
        raise ValueError("incomplete Dune stanza")
    return tuple(result)


def stanzas(source):
    return list(_stanzas_cached(source))


@functools.lru_cache(maxsize=None)
def digest(stanza):
    return hashlib.sha256(json.dumps(stanza, separators=(",", ":")).encode()).hexdigest()


# Whole-stanza SHA-256 -> human-readable registration/support identity.
EXPECTED = {
    '24985c6192eaa7725e50621e9635c54b96a8f1e5482268a762ec2fe858ad9cf7': 'tests names test_adabasic test_basic_eval test_signer_present test_bounded_for_each test_a4g_fc05_syntax_core test_a4g_fc05_reference test_ox_f05_mandatory_end_if test_woi_remediation',
    '4667b5db5bbe95be1d3096b555e2de344ce242231242d45040f5b8640faab7c7': 'rule targets adabasic_a2_properties_paths.ml',
    '0c89208d1f071af670c9d0652ac3c8e3b6c6f1f96b4193cce3d515c04f103b11': 'test name test_a2_properties',
    'bad98c733ab2d915879b0ce72703b8b8917b03f5525c28ca65c8d06ad289fa3d': 'test name test_a4g_fc05_residual',
    '0712e62306c0dae27af5935d8ec4d4e0c71e1ce7b460a70f7886f9ce1ad82ec7': 'test name test_a4g_fc03_live',
    '96bc3e8b75bc7a7c38182d01238678f87da2b7bc5d43604af407644b0c33acba': 'test name test_a4g_fc03_cli',
    '2022f7512ca6c1605126d584e2c1c283577a67119a7b6aa70a572b9926f56717': 'rule targets a4g_fc03_test_paths.ml',
    '2ba875ea7ecd12bf483d7317a1ee17fc1d89f7a8e35e13da067c98a9b62fb0bb': 'test name test_a4g_fc05_cli',
    '30d27910844b2fb9db7f125137de0884cf0b3a81c0b3a8e78b37e88f3d8af4f1': 'test name test_a4g_fc05_contract_install',
    '99bccf1290e02cfe7771f34072be42b3e965bce6405e8deca8740fb2a918c8a1': 'rule targets a4g_test_paths.ml',
    'b4ee7a4985f4eefc38a8076601b240b3f6f5893fc4fac793b40aa430867d55b5': 'test name test_a4h_fc01_live',
    '5eb8b64a7a125344ee0a0cc6a38f90fa6ebf5bd9dea136774046bff528f1ec99': 'test name test_adabasic_installed_api',
    '5eb57e0bd108bac7baa3455ed68d966e4dc948f6b0d6c3973830d2d7d8fe246c': 'test name test_a4h_fc01_cli',
    '4e16bcf11114e70ed4d070c78d15a7d51bd5c74397a7997e068bf4083cd9a356': 'rule targets a4h_fc01_test_paths.ml',
    'a384dd87e67fb7957148ef3be924e243b05cca73321819ae5951db9993f3849b': 'test name test_a5_checked_explain',
    'ed4c5b1b3721fa6dd7a2e085e0752c06a9568046ca8b7aeecdaced61c700865e': 'test name test_a4i_contract_cli',
    '64c7f163f3246fcf17b0c0e106b9bf1c159e49ca096585a8632907672d1f1b21': 'test name test_a1a_contract_tools',
    'ff40db745613a050296724b39b81ac9d396c9a539acd5b68a27ad02671aedce7': 'test name test_a1b_contract_cost',
    '984987be78866c9a9dbbf6e1c91cc33483245e65d06b582493e313b828ef82ba': 'test name test_a1c_eval_route',
    '8dc5cb83a7477dc5e85d9a09b7ff292c9cc16248c4cd265ee5e3dbd0d76e749d': 'test name test_a4j_datum_bound',
    '5e591755c509730c0752b93a26d956b09e7967a3fa4e0337c687bdb602bc072e': 'test name test_a4k_scriptcontext_record',
    'ca88ba551783be6ba4a1a71997a1b0925d73d032a67bd473cca391e0f412315d': 'test name test_a4l_narrowing',
    '73be576fd602ef91d8cf0cc8669de53648cce0f21253e3dcc0da7495dcd3dccc': 'test name test_membership_expression',
    '426cf95dab6624ab284c6c3e52a644f310bdf4f6aebd0162b44e5d4349cfb1d9': 'test name test_a4m_family_fc05_fc06',
    'cc726afacb23f776307055e6dbe264f3c72c70322bac058ee5f1d78042b009ac': 'executable name test_a4n_family_evidence_route',
    '7e75fc3efde84df8bbbf210b3731cfc430fa1fd5954e816b73830c41c9d6e86e': 'rule alias runtest',
    'b9b3738a477e73a0da342c9cb51c0e5d78dc8956a3f524a53d743824c6d1eaa4': 'copy_files# ../family/family_frozen_data.ml',
    '005e4fcd8761eb346068b34751287a8fd6143ff76d20f476a94b8d156b5acca7': 'copy_files# ../family/family_strict_json.ml',
    '3854b9340847329d402f834c8c33b27e72cbc67b243178f0908a7f0489fbe16e': 'test name test_contract_context_fc0506',
    '07920c4576d0a01df13e1ff5102b6ae3d9adc2755eeec782f5048f0625a57d73': 'test name test_ox_f07_nongoal_negatives',
    '0bebba4e355146e438c5cab1649617e4f2da409fb16a6dfe17ba78553263f574': 'rule target ox_source_truth_paths.ml',
    '34da902f2743f1fd401f580b60752df5a0b977fe91ffbe84a40bd36cf55c1fbd': 'rule target ox_cli_path_source_truth.ml',
    '4b4fad682aee75342d1a10de1c8a129508040035ab36320ae8308c97fff9aa8f': 'rule target ox_cli_path_overflow.ml',
    '9d9dd6444365848a7fd8c7dc638b590cace21368e778eb0a140e576ff7de9acf': 'rule target ox_cli_path_generic_atomic.ml',
    '219c0a455e91391ef1b33d2d1f9bb75fadef51114a6fb44105afa4fe72d3adaf': 'rule target adabasic_critical_fix_paths.ml',
    'df6da0dcc48d5d17444525c2def4868ce7c40c92e4a9db64db17faa3d5260d18': 'test name test_ox_source_truth_p0',
    'ec3750cbdde8f120c5d24a480b068eab1056d4ee919d684a525348ee13d168e2': 'test name test_purpose_overflow_p0',
    'f0bf52063f19cfd22418dbafc903a7274789420adedb30c94324f7c63531f16d': 'test name test_generic_atomic_publish_p0',
    '8453912bc43cf9e212db484a23253030a93ed73258827022e56ee54c627e9668': 'test name test_critical_source_truth_fix',
    '6ace7350558d5c535965996ac493878da54be13468504bc6a0af16d436801520': 'test name test_fc0304_exact_bindings',
    '0f6ed2bf6ff7941b78cbd2f272cb694f774f969d44022dcd77480a87a339b90e': 'test name test_installed_source_truth_client',
    '871acc0f8abf03a66958a540fe60656c71cb4ba10e2a16d4ed98092ff38abaa0': 'test name test_l4_public_compile',
    'b9716ae723431bb78bec20807f2b74d77178729d82f04c2f5c48cf93cfaaa6b5': 'test name test_d123_public_routes',
    '1097bed1a3c9a7a4da9bb45178d559cbb40227a02d591dc71e21745a4b85b211': 'test name test_typed_immutable_const',
    'e3bc797b1fc96366cbc16750f521a6fac68892dcb255e4038b76f6fe6dd819ce': 'test name test_gen1_source_validator_names',
    '5f9a973df77a00e22077b4c9d730d53d5313e98dd2f8f8fc7760bc83cefc338a': 'test name test_gen2_datum_records',
    '3218fe7ef8ab29be89d4f0e83281dbbeb828806dbddb3b0bb5e2d78eae976160': 'test name test_gen3_aliases_control',
    'fefa125bd485375c5479933bfa8b5a9966a18358cc1c9dda324538d4aa30ece6': 'test name test_gen4_helpers_compile',
    'f25d895433ae00097a852865943323500eaa88108abf98b09c4ad3160e466c7a': 'test name test_gen5_nested_mint',
    'c9dafaad1b7f755fe9a0ee15df5128ac1aab755209c1567fd102657573b8d548': 'test name test_gen6_hashlock',
    '12fe83b8dd2fbb62a8e573d2725b1ec26e124e364f4f02de0f84fbc49aa10c78': 'test name test_gen7_purposes',
    'c65c797fceae24d5aaf618a685120d25ecfac71c4a7d42ef546dc9f1ff54fbd2': 'test name test_gen8_flagship_general',
    '7566f014b6ea37e4b3d24845deb679b193f07719b9687d191d73ede13fa361dd': 'test name test_gen9_cli_honesty',
    '7d766669ea00d18331818864555d8e991ce31148cb848d8b6b7ff8a640509d39': 'test name test_gen10_context_purpose',
    'a024f51ddb1ee419b8bd4c81373e796fe2030698c9c959ca9d5f42982ef5e6e1': 'test name test_gen11_bounded_horn',
    '74d362e7108d39501f432545baf4bccf830f18c27acd71f407163e0146779a0e': 'test name test_compile_contract_enrolled_bounds',
    'bd4b990e72affd545cead45ef3354aecb0dac538e8e90ece31fcf108868c6223': 'test name test_parameterized_enrolled_signers',
    '9e11be84c1b689959fda33776695ee8cb346e5e8d951536fe13db85b9c18053f': 'test name test_second_dim_assignment',
    '78d3964170f75f3f988ac69dbebe463bf3021b1b73538d8c602888120451042d': 'rule target adabasic_cps_spans_test_private.ml',
    'dc483c5a8b5b235e6bb9a34aa7be2d270e93195b6ce340e8b4f6ee72a68e23d7': 'test name test_ox_b05_cps_spans',
    '3c31c6b3fb81d8f15953ddb8f4c6d0e822aaca996b6038c0ff477123bdcb145b': 'test name test_b05_source_coordinates',
    'fd82974e4289db809d3ea756e7166b7e77ea270522cd4ea7493e8e125c4bc305': 'test name test_rb01_enrolled_routes',
    'ceda41d450b0cbdf0a6f96522fc9a7e07f0303dca13809f318dc3e72906201bd': 'test name test_b05_operand_origins',
    'aabfe16f3e5a622bdaf009d9b68807ca5689100257c9944189ec97726f892e6f': 'test name test_m29_cost_diagnostics',
    '606126aa0a2b681ba3b76b959af176838f97d28550f0403435be294f49ded010': 'test name test_m30_eval_exit_codes',
    '3f948842461a85f326eb6c855d5f6356f057865f9ce87f03b3ed31eee3c6a331': 'test name test_menv_precise_codes',
    'b7233dcc461f9b310484b39154999a107ea5a17f2e287567247e0217008707b2': 'test name test_l34_is_map_dim',
    '029ed42b0b18a1782071d9588182c015b7f3b08c238840bcca8e45a83f273a75': 'test name test_l35_source_map_honesty',
    '0e816e4c5768da02ea5a129d07e497e95ece995359cfb4647db6b54bd13bd398': 'test name test_l36_single_parse',
    'fc14cb8eaac02a038710589c96b42b7b0975afc56f658b248b85dec6e5484592': 'test name test_l37_fixture_table',
    '66288bbfdeff09236172135d07cbab94e46fa1242c351b21d337c0d2e26b723e': 'test name test_rt_a1_classifier',
    '8662b7b163fe91161590128deeca7f25424863e9ba9979f0534827fed0f7466a': 'rule targets woi_i06_cli_paths.ml',
    '495a30aa86baf4a8c4dd7adba231471be3ebee104f1fe60aa39e1887240eceee': 'test name test_woi_i06_cli',
    '4db08ac8590851847c4524ce02212e9b4639fa7663a46c1951b1620773848c77': 'test name test_va_value_predicates',
    '08432406ab4faba0898fd70bca780cdbecbef9a035286e838116e94a37049813': 'test name test_ra_select_case_binds',
}


@functools.lru_cache(maxsize=None)
def name_value(token):
    """Decode a static name, keeping the stanza's original token untouched.

    Dune 3.18.2 src/dune_sexp/lexer.mll, escape_sequence and
    quoted_string_after_escaped_newline (upstream 7b971c877d1403da3d536cc180cdd384c7b26341).
    Templates, block strings and nested name expressions are outside this
    inventory guard's static-name scope and fail closed.
    """
    if token in ("(", ")"):
        raise ValueError("nested registration name")
    if not token.startswith('"'):
        if "%{" in token:
            raise ValueError("template registration name")
        return token  # Backslashes in Dune atoms are literal.
    if len(token) < 2 or not token.endswith('"') or token.startswith(('"\\|', '"\\>')):
        raise ValueError("unsupported quoted registration name")
    text, decoded, index = token[1:-1], [], 0
    simple = {"n": "\n", "r": "\r", "b": "\b", "t": "\t",
              "\\": "\\", "'": "'", '"': '"', "%": "%"}
    while index < len(text):
        if text.startswith("%{", index):
            raise ValueError("template registration name")
        char = text[index]
        index += 1
        if char != "\\":
            decoded.append(char)
            continue
        if index == len(text):
            raise ValueError("unterminated name escape")
        char = text[index]
        index += 1
        if char in simple:
            decoded.append(simple[char])
        elif char == "\n" or (char == "\r" and text[index:index + 1] == "\n"):
            if char == "\r":
                index += 1
            while index < len(text) and text[index] in " \t":
                index += 1
        elif char in "0123456789":
            digits = char + text[index:index + 2]
            if len(digits) != 3 or not re.fullmatch(r"[0-9]{3}", digits) or int(digits) > 255:
                raise ValueError("invalid decimal name escape")
            decoded.append(chr(int(digits)))
            index += 2
        elif char == "x":
            digits = text[index:index + 2]
            if not re.fullmatch(r"[0-9a-fA-F]{2}", digits):
                raise ValueError("invalid hexadecimal name escape")
            decoded.append(chr(int(digits, 16)))
            index += 2
        else:
            raise ValueError("unknown name escape")
    return "".join(decoded)


# Protected names change only when EXPECTED changes; precompute once
# instead of rebuilding the set on every candidate check.
def _protected_names():
    names = set()
    for label in EXPECTED.values():
        parts = label.split(" ", 2)
        if parts[0] in ("test", "tests", "executable", "executables"):
            names.update(parts[2].split())
    return frozenset(names)


_PROTECTED_NAMES = _protected_names()


def _errors_for_parsed(parsed):
    actual = Counter(digest(stanza) for stanza in parsed)
    errors = [f"{label}: expected once, found {actual[key]}"
              for key, label in EXPECTED.items() if actual[key] != 1]

    # Extra stanzas are allowed. A changed duplicate of a protected test is
    # still a collision, even when its original whole stanza remains intact.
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
                    except ValueError as error:
                        errors.append(f"unsupported registration name {name!r}: {error}")
    errors.extend(f"{name}: protected registration appears {registered[name]} times"
                  for name in sorted(_PROTECTED_NAMES) if registered[name] > 1)
    return errors


def inventory_errors(source):
    # Identical sources hit _stanzas_cached; callers with many small
    # variants should use inventory_errors_for_stanzas() to avoid
    # re-tokenizing the unchanged baseline entirely.
    return _errors_for_parsed(stanzas(source))


def inventory_errors_for_stanzas(parsed):
    """Same as inventory_errors() but takes already-parsed stanzas.

    The error computation is identical; skipping the string round-trip
    avoids quadratic re-tokenization of unchanged lines in exhaustive
    loops while running 100% of the same assertions.
    """
    return _errors_for_parsed(list(parsed))


CAPTURED_BROKEN = '; Gap-closure 2026-10-03 lane V-A: typed multi-asset value predicates.\n; Gap-closure 2026-10-03 lane R-A: SELECT CASE redeemer payload binds.\n(test\n (name test_va_value_predicates)\n (modules test_va_value_predicates)\n (libraries cabol.adabasic cabol.backend cabol.kernel ounit2 adabasic_test_support)\n (deps ../../src/adabasic/adabasic_main.exe))\n\n(test\n (name test_ra_select_case_binds)\n (modules test_ra_select_case_binds)\n (libraries cabol.adabasic cabol.backend cabol.kernel cabol.common cabol.uplc\n   digestif ounit2))\n'


class RegistrationInventoryTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = Path(__file__).with_name("dune").read_text()

    def test_captured_loss_is_rejected(self):
        errors = inventory_errors(CAPTURED_BROKEN)
        self.assertTrue(any("test_adabasic " in error for error in errors))
        self.assertTrue(any("adabasic_cps_spans_test_private.ml" in error for error in errors))
        self.assertTrue(any("test_va_value_predicates" in error for error in errors))
        self.assertFalse(any("test_ra_select_case_binds" in error for error in errors))

    def test_current_preserves_every_stanza_once(self):
        self.assertEqual(inventory_errors(self.source), [])

    def test_missing_support_is_rejected(self):
        changed = self.source.replace("(copy_files# ../family/family_frozen_data.ml)", "")
        self.assertTrue(any("copy_files# ../family/family_frozen_data.ml" in error
                            for error in inventory_errors(changed)))

    def test_changed_action_is_rejected(self):
        changed = self.source.replace("OUNIT_RUNNER sequential", "OUNIT_RUNNER processes")
        self.assertTrue(any("test_va_value_predicates" in error
                            for error in inventory_errors(changed)))

    def test_duplicate_va_and_ra_are_rejected(self):
        for name in ("test_va_value_predicates", "test_ra_select_case_binds"):
            with self.subTest(name=name):
                stanza = next(s for s in stanzas(self.source) if name in s)
                changed = self.source + "\n" + " ".join(stanza)
                self.assertTrue(any(name in error for error in inventory_errors(changed)))

    def test_quoted_helper_strings_remain_whole(self):
        quoted = '"a; (b) ' + "\\" + "\n" + ' c"'
        source = '(rule (action (bash ' + quoted + '))) ; ignored\n'
        self.assertEqual(len(stanzas(source)), 1)
        self.assertIn(quoted, stanzas(source)[0])
        with self.assertRaises(ValueError):
            stanzas('(test (name incomplete)')


if __name__ == "__main__":
    unittest.main(verbosity=2)
