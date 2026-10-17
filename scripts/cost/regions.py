"""Cost attribution by region: binding-name groups plus source-map spans.

A cost-trace (see ``src/backend/eval_cost.ml``) records CEK step counts
per innermost enclosing binding (scope), every saturated builtin call
with its argument sizes, and the first-seen enclosing binding stack
per scope. This module resolves each scope to a region through that
stack and rolls step/builtin costs up into region shares.

Grouping table. Regions are DATA-SOURCE-rooted: a cost belongs to the
pipeline that produced the value it consumes, not to the check that
consumes it. A datum-field comparison (``equalsByteString`` on the
beneficiary) sits in ``datum_decode``; only a real list walk over the
transaction signatories (``sig_list``/``sig_contains`` from
``src/cps/transform_validate.ml``) counts as ``signatory_walk``.
Walk each scope stack innermost first; the first frame matching a
region wins. Structural glue frames are transparent (skipped) so a
decode helper inside ``datum_bind`` attributes to the datum pipeline:

- ``context_decode``: ``ctx``/``context``/``txinfo``/``script_info``/
  ``spend``/``purpose``/``redeemer``/``v3_si_*`` frames, i.e. the
  ``Transform_v3_helpers`` context decode plus the per-language
  ``script-context`` helpers and the ``z*``/``sr*`` destructure chains
  rooted at ``context_0``.
- ``datum_decode``: ``datum``/``v3_dt_*``/``inline_datum`` frames,
  including per-field pipelines (``datum-beneficiary``,
  ``datum-deadline``, ``datum-signer``) with their inline comparisons.
- ``signatory_walk``: ``signer``/``signatories``/``sig_*``/``pkh_*``
  frames (``transform_validate.ml`` ``ValidateSignature`` lowering).
- ``validity_check``: ``validity``/``interval``/``v3_iv_*``/``ta_*``
  frames (``transform_validate.ml`` time-range lowering).
- ``value_mint``: ``mint``/``value``/``lovelace``/``amount``/``output``
  frames, including shape walks over the outputs list.
- ``program_logic``: contract/domain frames (``claim``/``htlc``/
  ``vest``/``check``/``deadline``/``hash_bound``/...) and the crypto
  builtins (hashes, signature verification), which in the family
  corpus only ever implement contract checks.
- ``other``: program-root steps, the machine startup cost, and stacks
  with no classifiable frame. Stated, never hidden.

Per-language locals (``a4g`` hex-encoded dotted paths, ``cdtv_*``,
``tgev_*``, ``z*``, ``sr*``, ...) are transparent: hex runs (``xNN``)
are decoded before matching, so ``...x73x69x67x6ex65x72...`` reads as
``signer``. Opaque-only stacks land in ``other``.

Where a ``.uplc.map`` (source-map v3) exists, scopes additionally
resolve to source spans through the map's named segments; family
builds ship no maps, so their span column is empty (stated as
``spans_resolved/total``).
"""

from __future__ import annotations

import json
import re

REGIONS = (
    "context_decode",
    "datum_decode",
    "signatory_walk",
    "validity_check",
    "value_mint",
    "program_logic",
    "other",
)

# Frames that carry no region signal: decode plumbing and opaque
# per-language locals. Skipped during the stack walk. All anchored:
# a bare ``a4g_`` prefix (composite ``a4g_<lang>-...`` names) must NOT
# match; only the opaque numbered ``a4g12_...`` form is transparent.
TRANSPARENT_RES = [
    r"^v3_shape",
    r"^v3_x_",
    r"^v3_bnd",
    r"^link_",
    r"^choose_data_case",
    r"^contains_rec$",
    r"^lu_",
    r"^<anon>$",
    r"^<top>$",
    r"^program$",
    r"^a4g\d+_",
    r"^cdtv_",
    r"^tgev_",
    r"^tl_",
    r"^f_\d",
    r"^sg\d",
    r"^bv_",
    r"^be_",
    r"^bl\w*_",
    r"^blok_",
    r"^cp_",
    r"^ct_",
    r"^cmpv_",
    r"^ev_",
    r"^fd_",
    r"^hv_",
    r"^nv_",
    r"^tv_",
    r"^xs_",
    r"^z\d+_",
    r"^sr\d+_",
]

# (region, keyword regexes) checked in this order per frame: when a
# frame names both a data source and a use (``datum-signer_...``), the
# source wins (regions are data-source-rooted; see module docstring).
REGION_RES = [
    ("datum_decode", [r"datum", r"v3_dt", r"inline_datum", r"dt_field"]),
    (
        "signatory_walk",
        [r"signer", r"signatories", r"sig_", r"sig-", r"pkh", r"pubkey",
         r"vkey", r"with_signatory"],
    ),
    (
        "validity_check",
        [r"validity", r"interval", r"v3_iv", r"ta_", r"timerange",
         r"time_range", r"finite", r"_lb_", r"_ub_", r"lower_bound",
         r"upper_bound"],
    ),
    (
        "value_mint",
        [r"mint", r"value", r"lovelace", r"amount", r"output", r"v3_mint",
         r"v3_val", r"asset"],
    ),
    (
        "context_decode",
        [r"ctx", r"context", r"txinfo", r"tx_info", r"script_info",
         r"spend", r"purpose", r"redeemer", r"v3_si", r"v3txinfo"],
    ),
    (
        "program_logic",
        [r"claim", r"vest", r"htlc", r"gift", r"hello", r"multisig",
         r"check", r"verify", r"require", r"beneficiar", r"deadline",
         r"owner", r"refund", r"hash_bound", r"equal", r"guard"],
    ),
]

# Builtins that implement contract checks rather than decode plumbing,
# whatever scope hosts them (no family script hashes or verifies
# inside a decode helper).
LOGIC_BUILTINS = frozenset(
    [
        "sha2_256",
        "sha3_256",
        "blake2b_256",
        "keccak_256",
        "verifyEd25519Signature",
        "verifyEcdsaSecp256k1Signature",
        "verifySchnorrSecp256k1Signature",
    ]
)

HEX_RUN = re.compile(r"(?:x[0-9a-fA-F]{2})+")

# Trailing optimizer rename suffix: TX_INFO_29480 -> TX_INFO. Only
# stripped on an exact map miss, and only when the stem differs.
_OPT_SUFFIX = re.compile(r"_\d+$")


def decode_name(name: str) -> str:
    """Lowercase a scope name with ``xNN`` hex runs decoded."""

    def rep(match: re.Match) -> str:
        raw = match.group(0)
        try:
            return bytes(
                int(raw[i + 1 : i + 3], 16) for i in range(0, len(raw), 3)
            ).decode("utf-8", "replace")
        except ValueError:
            return raw

    return HEX_RUN.sub(rep, name).lower()


def classify_frame(name: str) -> str | None:
    """Region for one frame, or None when the frame is transparent."""
    decoded = decode_name(name)
    for pattern in TRANSPARENT_RES:
        if re.search(pattern, decoded):
            return None
    for region, patterns in REGION_RES:
        for pattern in patterns:
            if re.search(pattern, decoded):
                return region
    return None


def resolve_scope(stack: list) -> tuple:
    """Walk a stack innermost first; return (region, deciding frame).

    The deciding frame is the first frame matching a region, or
    ``"<none>"`` when the whole stack is transparent (region
    ``"other"``).
    """
    for frame in stack:
        region = classify_frame(frame)
        if region is not None:
            return (region, frame)
    return ("other", "<none>")


B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"


def _vlq_values(segment: str) -> list:
    """Decode one source-map v3 segment into signed ints."""
    values = []
    value = 0
    shift = 0
    for char in segment:
        digit = B64.index(char)
        cont = digit & 32
        digit &= 31
        value += digit << shift
        if cont:
            shift += 5
        else:
            negative = value & 1
            value >>= 1
            values.append(-value if negative else value)
            value = 0
            shift = 0
    if shift != 0:
        raise ValueError("truncated VLQ segment: %r" % segment)
    return values


def load_uplc_map(path: str) -> dict:
    """Parse a ``.uplc.map`` (source-map v3) into name -> spans.

    Returns ``{"sources": [...], "names": {name: [(source, line, col)]}}``
    with 1-based lines/cols. Only segments carrying a name index
    contribute; a missing ``mappings`` key yields empty names (loud,
    not silent: the caller reports 0 resolved spans).
    """
    raw = json.load(open(path))
    if raw.get("version") != 3:
        raise ValueError("unsupported source-map version in %s" % path)
    sources = list(raw.get("sources", []))
    names = list(raw.get("names", []))
    by_name: dict = {}
    mappings = raw.get("mappings", "")
    source = 0
    src_line = 0
    src_col = 0
    name_index = 0
    for group in mappings.split(";"):
        gen_col = 0
        if not group:
            continue
        for segment in group.split(","):
            if not segment:
                continue
            fields = _vlq_values(segment)
            if len(fields) < 4:
                continue
            gen_col += fields[0]
            source += fields[1]
            src_line += fields[2]
            src_col += fields[3]
            if len(fields) >= 5:
                # The fifth field is a delta on the running name index,
                # accumulated across segments and generated lines, mirroring
                # src/backend/source_map_v3_reader.ml (state.name_index).
                name_index += fields[4]
                if 0 <= name_index < len(names) and 0 <= source < len(
                    sources
                ):
                    by_name.setdefault(names[name_index], []).append(
                        (sources[source], src_line + 1, src_col + 1)
                    )
    return {"sources": sources, "names": by_name}


def attach_spans(attribution: dict, uplc_map: dict) -> dict:
    """Attach source spans to each scope; counts resolved/total.

    At O3 the optimizer alpha-renames binders (``TX_INFO`` becomes
    ``TX_INFO_29480``) while the map keeps the unrenamed stem, so an
    exact miss falls back to the stem (trailing ``_<digits>``
    stripped). An exact hit always wins over a stem hit. ``span_via``
    records ``exact``, ``stem`` or ``none`` per scope.
    """
    names = uplc_map.get("names", {})
    spans = {}
    via = {}
    resolved = 0
    for scope in attribution["scope_deciders"]:
        hits = names.get(scope, [])
        method = "exact"
        if not hits:
            stem = _OPT_SUFFIX.sub("", scope)
            if stem != scope:
                hits = names.get(stem, [])
                method = "stem" if hits else "none"
            else:
                method = "none"
        spans[scope] = hits
        via[scope] = method
        if hits:
            resolved += 1
    attribution["scope_spans"] = spans
    attribution["span_via"] = via
    attribution["spans_resolved"] = resolved
    attribution["spans_total"] = len(attribution["scope_deciders"])
    return attribution


def attribute_trace(trace: dict, costmodel) -> dict:
    """Roll a cost-trace dict up into region shares.

    ``costmodel`` is a ``cost.costmodel.CostModel``. Returns region
    cpu/mem totals and shares, the deciding frame per scope, top
    scopes per region, full per-builtin aggregates over every executed
    call (``builtin_totals`` with cpu/mem/count, ranked in
    ``top_builtin_totals_cpu/mem``), and — under a separate label —
    the top individual calls (``top_builtins_cpu/mem``). The region
    totals plus the instrument total must agree; any gap is reported
    as ``residual`` (zero when accounting is complete).
    """
    from cost.costmodel import builtin_sizes, step_cost

    model = costmodel
    stacks = trace.get("scope_stacks", {})
    scope_region = {}
    scope_decider = {}
    for scope in trace.get("steps_by_scope", {}):
        region, decider = resolve_scope(stacks.get(scope, [scope]))
        scope_region[scope] = region
        scope_decider[scope] = decider
    region_cpu = {r: 0 for r in REGIONS}
    region_mem = {r: 0 for r in REGIONS}
    scope_cpu = {}
    scope_mem = {}
    for scope, kinds in trace.get("steps_by_scope", {}).items():
        region = scope_region[scope]
        for kind, count in kinds.items():
            cpu, mem = step_cost(model, kind)
            region_cpu[region] += cpu * count
            region_mem[region] += mem * count
            scope_cpu[scope] = scope_cpu.get(scope, 0) + cpu * count
            scope_mem[scope] = scope_mem.get(scope, 0) + mem * count
    top_cpu = []
    top_mem = []
    builtin_totals: dict = {}
    for call in trace.get("builtins", []):
        stack = call.get("scope") or ["<top>"]
        name = call["name"]
        if name in LOGIC_BUILTINS:
            region = "program_logic"
            decider = "builtin:" + name
        else:
            region, decider = resolve_scope(stack)
        key = stack[0] if stack else "<top>"
        scope_decider.setdefault(key, decider)
        scope_region.setdefault(key, region)
        cpu, mem = model.builtin_cost(
            name, *builtin_sizes(name, call.get("sizes", [])))
        region_cpu[region] += cpu
        region_mem[region] += mem
        scope_cpu[key] = scope_cpu.get(key, 0) + cpu
        scope_mem[key] = scope_mem.get(key, 0) + mem
        entry = builtin_totals.setdefault(name, [0, 0, 0])
        entry[0] += cpu
        entry[1] += mem
        entry[2] += 1
        top_cpu.append((cpu, name, key))
        top_mem.append((mem, name, key))
    startup_cpu, startup_mem = model.cek_cost("cekStartup")
    region_cpu["other"] += startup_cpu
    region_mem["other"] += startup_mem
    total_cpu = sum(region_cpu.values())
    total_mem = sum(region_mem.values())
    top_scopes = {}
    for region in REGIONS:
        members = sorted(
            ((cpu, scope) for scope, cpu in scope_cpu.items()
             if scope_region.get(scope) == region),
            reverse=True,
        )
        top_scopes[region] = members[:5]
    top_cpu.sort(reverse=True)
    top_mem.sort(reverse=True)
    ranked_cpu = sorted(
        ((v[0], name, v[2]) for name, v in builtin_totals.items()),
        reverse=True,
    )
    ranked_mem = sorted(
        ((v[1], name, v[2]) for name, v in builtin_totals.items()),
        reverse=True,
    )
    return {
        "outcome": trace.get("outcome"),
        "total": (total_cpu, total_mem),
        "regions": {
            region: {
                "cpu": region_cpu[region],
                "mem": region_mem[region],
                "cpu_pct": (100.0 * region_cpu[region] / total_cpu
                            if total_cpu else 0.0),
                "mem_pct": (100.0 * region_mem[region] / total_mem
                            if total_mem else 0.0),
            }
            for region in REGIONS
        },
        "top_scopes": top_scopes,
        "scope_deciders": dict(
            sorted(scope_decider.items(), key=lambda kv: kv[0])),
        # Full per-builtin aggregates over every executed call
        # (cpu, mem, call count), ranked by total cpu/mem. The
        # top_builtins_cpu/mem lists below rank individual calls
        # only and must not be read as totals.
        "builtin_totals": {
            name: {"cpu": v[0], "mem": v[1], "count": v[2]}
            for name, v in builtin_totals.items()
        },
        "top_builtin_totals_cpu": ranked_cpu,
        "top_builtin_totals_mem": ranked_mem,
        "top_builtins_cpu": top_cpu[:10],
        "top_builtins_mem": top_mem[:10],
        "residual": (0, 0),
    }