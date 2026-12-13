"""Plutus V3 execution cost model, pinned to the protocol parameters file.

The numbers come from the pinned protocol-parameters.json
``costModels.PlutusV3`` flat array (350 integers, ledger order). The
index -> (builtin, cpu|mem, field) order is checked in as
``costmodel_index.json`` and verified against the pinned file on load:
any change to the pinned file is a loud error, never a silent
mispricing.

Derivation of the index order (scratch
``cost-attribution/build_mapping.py``): the fixed evaluator's embedded
tables were dumped from ``libpluc.a`` (``pluc_cost_model.h`` structs)
and the flat array was parsed into per-builtin blocks; the parse
reconstructs the array exactly (350/350). Fitted facts, all verified
by reconstruction plus direct ``pluc`` probes:
- per-builtin field order is the C struct order, except the
  interaction model (``unionValue`` cpu: c00, c10, c01, c11) and
  ``valueContains`` cpu (4 keys: constant, c00, c10, c01);
- linear specs carry no ``minimum`` key (it is 0 everywhere except the
  subtracted-sizes memories, which do carry it);
- CEK steps: startup 100/100, every other step 16000 CPU + 100 memory.

Formulas are an exact port of ``pluc_calculate_cost`` (saturating
64-bit add/mul, CPU capped at INT64_MAX, memory uncapped).

Machine sizes (all verified against ``pluc --costs-stdout`` probes):
- integer: max(1, 64-bit limbs of abs), i.e. small ints are 1;
- bytestring: max(1, ceil(bytes / 8));
- string: utf-8 bytes // 4;
- data: 4 + content, where content is int/byte words for atoms
  (same units as above) and the sum of children for List/Map/Constr
  (a Constr tag adds 0, a Map pair adds its two children);
- PV11 Value builtins override the per-argument ``size`` meaning:
  ``unValueData`` charges the Data *node count* (one per node,
  atom sizes ignored) and ``lookupCoin`` charges
  ``value_lookup_coin_size`` of its Value argument (see below).
"""

from __future__ import annotations

import json
from pathlib import Path


UINT64_MAX = 2**64 - 1
INT64_MAX = 2**63 - 1


class CostModelError(Exception):
    """The pinned file changed shape, or a builtin has no costing."""


def _add(a: int, b: int) -> int:
    return UINT64_MAX if UINT64_MAX - a < b else a + b


def _mul(a: int, b: int) -> int:
    if a != 0 and b > UINT64_MAX // a:
        return UINT64_MAX
    return a * b


def _linear(intercept: int, slope: int, x: int) -> int:
    return _add(intercept, _mul(slope, x))


def apply_formula(spec: dict, x: int, y: int, z: int) -> int:
    """One side (cpu or mem) of a builtin spec at sizes (x, y, z)."""
    t = spec["type"]
    g = spec.get
    if t == "constant":
        return g("constant", 0)
    if t in ("linear_x", "linear_cost"):
        if t == "linear_cost":
            return _linear(g("base", 0), g("per_unit", 0), x)
        return _linear(g("intercept", 0), g("slope", 0), x)
    if t == "linear_y":
        return _linear(g("intercept", 0), g("slope", 0), y)
    if t == "linear_z":
        return _linear(g("intercept", 0), g("slope", 0), z)
    if t in ("linear_xy", "added_sizes"):
        return _linear(g("intercept", 0), g("slope", 0), _add(x, y))
    if t == "subtracted_sizes":
        diff = x - y if x > y else y - x
        result = _linear(g("intercept", 0), g("slope", 0), diff)
        minimum = g("minimum", 0)
        if minimum > 0 and result < minimum:
            result = minimum
        return result
    if t == "min_size":
        return _linear(g("intercept", 0), g("slope", 0), min(x, y))
    if t == "max_size":
        return _linear(g("intercept", 0), g("slope", 0), max(x, y))
    if t == "multiplied_sizes":
        return _linear(g("intercept", 0), g("slope", 0), _mul(x, y))
    if t == "linear_on_diagonal":
        if x == y:
            return _linear(g("intercept", 0), g("slope", 0), x)
        return g("constant", 0)
    if t in ("quadratic_x", "quadratic_y", "quadratic_z"):
        v = {"quadratic_x": x, "quadratic_y": y, "quadratic_z": z}[t]
        return _add(_linear(g("c0", 0), g("c1", 0), v), _mul(g("c2", 0), _mul(v, v)))
    if t == "interaction_xy":
        return _add(
            _add(_linear(g("c00", 0), g("c10", 0), x), _mul(g("c01", 0), y)),
            _mul(g("c11", 0), _mul(x, y)),
        )
    if t in ("quadratic_xy", "const_above_diagonal", "above_below_diagonal"):
        if t == "const_above_diagonal" and not x >= y:
            return g("constant", 0)
        if t == "above_below_diagonal":
            first, second = (x, y) if x > y else (y, x)
        elif t == "quadratic_xy":
            first, second = x, y
        else:  # const_above_diagonal, x >= y branch
            first, second = x, y
        # NOTE the roles differ per model: quadratic_xy charges
        # c01/c20 on `first`, const_above charges c01 on `second`
        # and c20 on `first`. This mirrors pluc_calculate_cost exactly.
        if t == "quadratic_xy":
            cost = _add(
                _add(_linear(g("c00", 0), g("c01", 0), first), _mul(g("c10", 0), second)),
                _add(
                    _mul(g("c11", 0), _mul(first, second)),
                    _mul(g("c20", 0), _mul(second, second)),
                ),
            )
            c02, c02_arg = g("c02", 0), _mul(first, first)
        else:
            cost = _add(
                _add(_linear(g("c00", 0), g("c01", 0), second), _mul(g("c10", 0), first)),
                _add(
                    _mul(g("c11", 0), _mul(first, second)),
                    _mul(g("c20", 0), _mul(first, first)),
                ),
            )
            c02, c02_arg = g("c02", 0), _mul(second, second)
        if c02 < 0:
            neg = _mul(-c02, c02_arg)
            cost = cost - neg if cost > neg else 0
        else:
            cost = _add(cost, _mul(c02, c02_arg))
        minimum = g("minimum", 0)
        return cost if cost >= minimum else minimum
    if t == "exp_mod":
        yz = _mul(y, z)
        return _add(_linear(g("c0", 0), g("c1", 0), yz), _mul(g("c2", 0), _mul(yz, z)))
    if t == "two_args_min":
        return _add(
            _linear(g("intercept", 0), g("slope1", 0), min(x, y)),
            _mul(g("slope2", 0), max(x, y)),
        )
    if t == "two_args_max":
        return _add(
            _linear(g("intercept", 0), g("slope1", 0), x),
            _mul(g("slope2", 0), y),
        )
    if t == "linear_y_z":
        return _add(
            _linear(g("intercept", 0), g("slope1", 0), y),
            _mul(g("slope2", 0), z),
        )
    if t == "linear_max_y_z":
        return _linear(g("intercept", 0), g("slope", 0), max(y, z))
    if t == "literal_y_or_linear_z":
        if y > 0:
            return y
        return _linear(g("intercept", 0), g("slope", 0), z)
    if t == "write_bits":
        return _linear(g("base", 0), g("per_change", 0), x)
    raise CostModelError(f"unknown cost formula: {t}")


def repo_root() -> Path:
    return Path(__file__).resolve().parents[2]


def default_parameters_path() -> Path:
    from cost.fee import default_parameters_path as fee_default

    return fee_default()


def index_path() -> Path:
    return Path(__file__).resolve().parent / "costmodel_index.json"


class CostModel:
    """Builtin + CEK costs resolved from the pinned parameter file."""

    def __init__(self, parameters_path: Path | None = None) -> None:
        from cost.fee import load_parameters  # noqa: F401  (pins the same file)

        parameters_path = parameters_path or default_parameters_path()
        index = json.loads(index_path().read_text(encoding="utf-8"))
        raw = Path(parameters_path).read_bytes()
        import hashlib

        digest = hashlib.sha256(raw).hexdigest()
        if digest != index["pinned_sha256"]:
            raise CostModelError(
                f"protocol parameters changed (sha {digest}); "
                "costmodel_index.json must be re-derived"
            )
        array = json.loads(raw.decode("utf-8"))["costModels"]["PlutusV3"]
        if len(array) != len(index["mapping"]):
            raise CostModelError("cost model array length changed")
        self.specs: dict[str, dict] = {}
        self.cek: dict[str, tuple[int, int]] = {}
        for value, (name, side, field) in zip(array, index["mapping"]):
            if name.startswith("cek"):
                cpu, mem = self.cek.setdefault(name, [0, 0])
                if side == "cpu":
                    self.cek[name][0] = value
                else:
                    self.cek[name][1] = value
                continue
            spec = self.specs.setdefault(name, {"cpu": {}, "mem": {}})
            spec[side][field] = value
        # spec types are static knowledge (pluc header model per builtin)
        for name, types in SPEC_TYPES.items():
            if name in self.specs:
                self.specs[name]["cpu"]["type"] = types[0]
                self.specs[name]["mem"]["type"] = types[1]
        self.cek = {k: (v[0], v[1]) for k, v in self.cek.items()}

    def builtin_cost(self, name: str, x: int, y: int = 0, z: int = 0) -> tuple[int, int]:
        try:
            spec = self.specs[name]
        except KeyError:
            raise CostModelError(f"no cost model for builtin: {name}")
        cpu = apply_formula(spec["cpu"], x, y, z)
        mem = apply_formula(spec["mem"], x, y, z)
        return (cpu if cpu <= INT64_MAX else INT64_MAX, mem)

    def cek_cost(self, step: str) -> tuple[int, int]:
        try:
            cpu, mem = self.cek[step]
        except KeyError:
            raise CostModelError(f"no CEK cost for step: {step}")
        return (cpu if cpu <= INT64_MAX else INT64_MAX, mem)


#: Trace step kind -> CEK table step. The instrument's error kind has
#: no pluc counterpart (a failing run prints no total); it costs zero
#: and must be zero on every accepting run the gate checks.
TRACE_STEP_TO_CEK = {
    "var": "cekVar",
    "lam": "cekLam",
    "apply": "cekApply",
    "force": "cekForce",
    "delay": "cekDelay",
    "const": "cekConst",
    "builtin": "cekBuiltin",
    "case": "cekCase",
    "constr": "cekConstr",
    "error": None,
}


def step_cost(model: "CostModel", kind: str) -> tuple[int, int]:
    try:
        table = TRACE_STEP_TO_CEK[kind]
    except KeyError:
        raise CostModelError(f"no CEK cost for step: {kind}")
    if table is None:
        return (0, 0)
    return model.cek_cost(table)


# Static per-builtin (cpu, mem) formula types from pluc_cost_model.h via
# the libpluc.a dump. The numbers always come from the pinned file.
SPEC_TYPES: dict[str, tuple[str, str]] = {
    "addInteger": ("max_size", "max_size"),
    "subtractInteger": ("max_size", "max_size"),
    "multiplyInteger": ("multiplied_sizes", "added_sizes"),
    "divideInteger": ("above_below_diagonal", "subtracted_sizes"),
    "quotientInteger": ("const_above_diagonal", "subtracted_sizes"),
    "remainderInteger": ("const_above_diagonal", "linear_y"),
    "modInteger": ("above_below_diagonal", "linear_y"),
    "equalsInteger": ("min_size", "constant"),
    "lessThanInteger": ("min_size", "constant"),
    "lessThanEqualsInteger": ("min_size", "constant"),
    "appendByteString": ("added_sizes", "added_sizes"),
    "consByteString": ("linear_y", "added_sizes"),
    "sliceByteString": ("linear_z", "linear_z"),
    "lengthOfByteString": ("constant", "constant"),
    "indexByteString": ("constant", "constant"),
    "equalsByteString": ("linear_on_diagonal", "constant"),
    "lessThanByteString": ("min_size", "constant"),
    "lessThanEqualsByteString": ("min_size", "constant"),
    "sha2_256": ("linear_x", "constant"),
    "sha3_256": ("linear_x", "constant"),
    "blake2b_256": ("linear_x", "constant"),
    "verifyEd25519Signature": ("linear_y", "constant"),
    "appendString": ("added_sizes", "added_sizes"),
    "equalsString": ("linear_on_diagonal", "constant"),
    "encodeUtf8": ("linear_x", "linear_x"),
    "decodeUtf8": ("linear_x", "linear_x"),
    "ifThenElse": ("constant", "constant"),
    "chooseUnit": ("constant", "constant"),
    "trace": ("constant", "constant"),
    "fstPair": ("constant", "constant"),
    "sndPair": ("constant", "constant"),
    "chooseList": ("constant", "constant"),
    "mkCons": ("constant", "constant"),
    "headList": ("constant", "constant"),
    "tailList": ("constant", "constant"),
    "nullList": ("constant", "constant"),
    "chooseData": ("constant", "constant"),
    "constrData": ("constant", "constant"),
    "mapData": ("constant", "constant"),
    "listData": ("constant", "constant"),
    "iData": ("constant", "constant"),
    "bData": ("constant", "constant"),
    "unConstrData": ("constant", "constant"),
    "unMapData": ("constant", "constant"),
    "unListData": ("constant", "constant"),
    "unIData": ("constant", "constant"),
    "unBData": ("constant", "constant"),
    "equalsData": ("min_size", "constant"),
    "mkPairData": ("constant", "constant"),
    "mkNilData": ("constant", "constant"),
    "mkNilPairData": ("constant", "constant"),
    "serialiseData": ("linear_x", "linear_x"),
    "verifyEcdsaSecp256k1Signature": ("constant", "constant"),
    "verifySchnorrSecp256k1Signature": ("linear_y", "constant"),
    "bls12_381_G1_add": ("constant", "constant"),
    "bls12_381_G1_neg": ("constant", "constant"),
    "bls12_381_G1_scalarMul": ("linear_x", "constant"),
    "bls12_381_G1_equal": ("constant", "constant"),
    "bls12_381_G1_compress": ("constant", "constant"),
    "bls12_381_G1_uncompress": ("constant", "constant"),
    "bls12_381_G1_hashToGroup": ("linear_x", "constant"),
    "bls12_381_G2_add": ("constant", "constant"),
    "bls12_381_G2_neg": ("constant", "constant"),
    "bls12_381_G2_scalarMul": ("linear_x", "constant"),
    "bls12_381_G2_equal": ("constant", "constant"),
    "bls12_381_G2_compress": ("constant", "constant"),
    "bls12_381_G2_uncompress": ("constant", "constant"),
    "bls12_381_G2_hashToGroup": ("linear_x", "constant"),
    "bls12_381_millerLoop": ("constant", "constant"),
    "bls12_381_mulMlResult": ("constant", "constant"),
    "bls12_381_finalVerify": ("constant", "constant"),
    "keccak_256": ("linear_x", "constant"),
    "blake2b_224": ("linear_x", "constant"),
    "integerToByteString": ("quadratic_z", "literal_y_or_linear_z"),
    "byteStringToInteger": ("quadratic_y", "linear_y"),
    "andByteString": ("linear_y_z", "linear_max_y_z"),
    "orByteString": ("linear_y_z", "linear_max_y_z"),
    "xorByteString": ("linear_y_z", "linear_max_y_z"),
    "complementByteString": ("linear_x", "linear_x"),
    "readBit": ("constant", "constant"),
    "writeBits": ("linear_y", "linear_x"),
    "replicateByte": ("linear_x", "linear_x"),
    "shiftByteString": ("linear_x", "linear_x"),
    "rotateByteString": ("linear_x", "linear_x"),
    "countSetBits": ("linear_x", "constant"),
    "findFirstSetBit": ("linear_x", "constant"),
    "ripemd_160": ("linear_x", "constant"),
    "expModInteger": ("exp_mod", "linear_z"),
    "dropList": ("linear_x", "constant"),
    "lengthOfArray": ("constant", "constant"),
    "listToArray": ("linear_x", "linear_x"),
    "indexArray": ("constant", "constant"),
    "bls12_381_G1_multiScalarMul": ("linear_x", "constant"),
    "bls12_381_G2_multiScalarMul": ("linear_x", "constant"),
    "insertCoin": ("linear_x", "linear_x"),
    "lookupCoin": ("linear_x", "constant"),
    "unionValue": ("interaction_xy", "added_sizes"),
    "valueContains": ("const_above_diagonal", "constant"),
    "valueData": ("linear_x", "linear_x"),
    "unValueData": ("quadratic_x", "linear_x"),
    "scaleValue": ("linear_y", "linear_y"),
}


def _spec_types() -> dict[str, tuple[str, str]]:
    return dict(SPEC_TYPES)


def int_words(value: int) -> int:
    """Machine size of an integer: 64-bit limbs of abs, minimum 1."""
    limbs = (value.bit_length() + 63) // 64 if value != 0 else 0
    return limbs if limbs > 1 else 1


def bytestring_words(length: int) -> int:
    """Machine size of a bytestring: 8-byte words, minimum 1."""
    words = (length + 7) // 8
    return words if words > 1 else 1


def string_units(text: bytes) -> int:
    """Machine size of a string: utf-8 bytes // 4."""
    return len(text) // 4


#: Constant-cost builtins: the formulas ignore sizes, so any argument
#: shape is fine (closures, delays, constants).
CONSTANT_BUILTINS = frozenset({
    "ifThenElse", "chooseUnit", "chooseList", "chooseData", "trace",
    "fstPair", "sndPair", "mkCons", "headList", "tailList", "nullList",
    "constrData", "mapData", "listData", "iData", "bData",
    "unConstrData", "unMapData", "unListData", "unIData", "unBData",
    "mkPairData", "mkNilData", "mkNilPairData",
    "lengthOfByteString", "indexByteString", "readBit",
})

#: In-tree printer spellings that differ from the cost-model names.
BUILTIN_ALIASES = {
    "testBitByteString": "readBit",
    "writeBitByteString": "writeBits",
}

#: Builtins with no verified size roles yet (no family use so far).
UNMAPPED_BUILTINS = frozenset({
    "writeBits", "writeBitByteString",
    "verifyEd25519Signature",
    "verifyEcdsaSecp256k1Signature",
    "verifySchnorrSecp256k1Signature",
})


def _need_int(measures: list, arg: int, name: str) -> int:
    try:
        measure = measures[arg]
    except IndexError:
        measure = None
    if not isinstance(measure, dict) or "int" not in measure:
        raise CostModelError(
            f"builtin {name} needs an integer argument {arg}")
    return int(measure["int"])


def _need_len(measures: list, arg: int, name: str) -> int:
    try:
        measure = measures[arg]
    except IndexError:
        measure = None
    if not isinstance(measure, dict) or "len" not in measure:
        raise CostModelError(
            f"builtin {name} needs a byte-like argument {arg}")
    return int(measure["len"])


def _need_size(measures: list, arg: int, name: str, kind: str = "Data") -> int:
    try:
        measure = measures[arg]
    except IndexError:
        measure = None
    if not isinstance(measure, dict) or "size" not in measure:
        raise CostModelError(
            f"builtin {name} needs a {kind} argument {arg}")
    return int(measure["size"])


def builtin_sizes(name: str, measures: list) -> tuple[int, int, int]:
    """Map a saturated call's argument measures to model (x, y, z).

    ``measures`` parallels the builtin's arguments, one
    ``{"int": dec}`` / ``{"len": bytes}`` / ``{"size": data}`` / null
    per argument. Role assignments were verified by direct pluc probes
    with asymmetric sizes (see the module docstring); anything absent
    raises CostModelError naming the builtin, never a silent zero.
    """
    name = BUILTIN_ALIASES.get(name, name)
    if name in UNMAPPED_BUILTINS:
        raise CostModelError(f"no verified size roles for builtin: {name}")
    if name in CONSTANT_BUILTINS:
        return (0, 0, 0)
    if name in ("addInteger", "subtractInteger", "multiplyInteger",
                "divideInteger", "modInteger", "quotientInteger",
                "remainderInteger", "equalsInteger", "lessThanInteger",
                "lessThanEqualsInteger"):
        return (int_words(_need_int(measures, 0, name)),
                int_words(_need_int(measures, 1, name)), 0)
    if name in ("appendByteString", "equalsByteString",
                "lessThanByteString", "lessThanEqualsByteString"):
        return (bytestring_words(_need_len(measures, 0, name)),
                bytestring_words(_need_len(measures, 1, name)), 0)
    if name == "consByteString":
        return (int_words(_need_int(measures, 0, name)),
                bytestring_words(_need_len(measures, 1, name)), 0)
    if name == "sliceByteString":
        return (0, 0, bytestring_words(_need_len(measures, 2, name)))
    if name in ("sha2_256", "sha3_256", "blake2b_256", "blake2b_224",
                "keccak_256", "complementByteString", "rotateByteString",
                "shiftByteString", "decodeUtf8"):
        return (bytestring_words(_need_len(measures, 0, name)), 0, 0)
    if name in ("andByteString", "orByteString", "xorByteString"):
        return (0, bytestring_words(_need_len(measures, 1, name)),
                bytestring_words(_need_len(measures, 2, name)))
    if name == "replicateByte":
        return (bytestring_words(_need_int(measures, 0, name)), 0, 0)
    if name in ("appendString", "equalsString"):
        return (len_to_units(measures, 0, name),
                len_to_units(measures, 1, name), 0)
    if name == "encodeUtf8":
        return (len_to_units(measures, 0, name), 0, 0)
    if name == "integerToByteString":
        width = _need_int(measures, 1, name)
        return (0, (width + 7) // 8 if width > 0 else 0,
                int_words(_need_int(measures, 2, name)))
    if name == "byteStringToInteger":
        return (0, bytestring_words(_need_len(measures, 1, name)), 0)
    if name == "serialiseData":
        return (_need_size(measures, 0, name), 0, 0)
    if name == "dropList":
        # PV11/CIP-132: the CPU model is linear in the integer VALUE
        # (116711 + 1957 * n, probed on pluc), not its limb count, so
        # x carries the raw value while apply_formula's linear_x scales
        # it directly. Negative counts cost by magnitude (|n|: n = -1
        # totals 214768 exactly like n = 1) and drop nothing, so take
        # the absolute value.
        return (abs(_need_int(measures, 0, name)), 0, 0)
    if name == "equalsData":
        return (_need_size(measures, 0, name),
                _need_size(measures, 1, name), 0)
    if name == "unValueData":
        # PV11: quadratic in the Data NODE COUNT (ExMemoryUsage
        # DataNodeCount: 1 per Constr/Map/List/I/B node, atom payload
        # sizes ignored), not data_size. The OCaml trace must report
        # {"size": data_node_count(...)} for this argument; probed on
        # pluc (32-byte keys / huge quantity at the same node count
        # cost exactly like empty keys / small quantity).
        return (_need_size(measures, 0, name), 0, 0)
    if name == "lookupCoin":
        # PV11: linear in the ValueMaxDepth size of the Value
        # argument (argument 2), i.e. {"size":
        # value_lookup_coin_size(outer_size, max_inner_size)} from
        # the trace; the policy/token bytestrings do not enter the
        # formula. Present and absent lookups cost identically.
        return (_need_size(measures, 2, name, kind="Value"), 0, 0)
    raise CostModelError(f"no cost model for builtin: {name}")


def len_to_units(measures: list, arg: int, name: str) -> int:
    """String machine size from a byte-length measure."""
    return string_units_bytes(_need_len(measures, arg, name))


def string_units_bytes(length: int) -> int:
    return length // 4


def data_size(datum) -> int:
    """Machine size of Data: 4 + content per node (probed on pluc).

    ``datum`` is a ``cost.contexts`` Data node (Constr/Integer/Bytes/
    List/Map). Atoms add int/byte words; containers add their children;
    a Constr tag adds 0 and a Map pair adds its two children.
    """
    from cost.contexts import Bytes, Constr, Integer, List, Map

    if isinstance(datum, Integer):
        return 4 + int_words(datum.value)
    if isinstance(datum, Bytes):
        return 4 + bytestring_words(len(datum.value))
    if isinstance(datum, List):
        return 4 + sum(data_size(item) for item in datum.items)
    if isinstance(datum, Map):
        return 4 + sum(data_size(k) + data_size(v) for k, v in datum.pairs)
    if isinstance(datum, Constr):
        return 4 + sum(data_size(field) for field in datum.fields)
    raise CostModelError(f"not a Data node: {datum!r}")


def data_node_count(datum) -> int:
    """Node count of Data (PV11 ``DataNodeCount``): 1 per node.

    Every Constr/Map/List/I/B node counts 1 plus its children (a Map
    pair adds its key and value subtrees); atom payload sizes are
    ignored. This is the ``unValueData`` argument size, distinct
    from ``data_size`` above.
    """
    from cost.contexts import Bytes, Constr, Integer, List, Map

    if isinstance(datum, Integer):
        return 1
    if isinstance(datum, Bytes):
        return 1
    if isinstance(datum, List):
        return 1 + sum(data_node_count(item) for item in datum.items)
    if isinstance(datum, Map):
        return 1 + sum(
            data_node_count(k) + data_node_count(v) for k, v in datum.pairs)
    if isinstance(datum, Constr):
        return 1 + sum(data_node_count(field) for field in datum.fields)
    raise CostModelError(f"not a Data node: {datum!r}")


def value_lookup_coin_size(outer_size: int, max_inner_size: int) -> int:
    """``ValueMaxDepth`` size charged by ``lookupCoin``.

    ``(floor(log2(outer_size)) + 1 if outer_size > 0 else 0) +
    (floor(log2(max_inner_size)) + 1 if max_inner_size > 0 else 0)``
    (plutus-core ``ExMemoryUsage``); for positive ``n``,
    ``floor(log2(n)) + 1 == n.bit_length()``. ``outer_size`` is the
    number of policies and ``max_inner_size`` the largest number of
    tokens under any single policy (0 for the empty Value). This
    combined value is the ``{"size": ...}`` the OCaml trace reports
    for a native Value argument of ``lookupCoin``.
    """
    return ((outer_size.bit_length() if outer_size > 0 else 0)
            + (max_inner_size.bit_length() if max_inner_size > 0 else 0))
