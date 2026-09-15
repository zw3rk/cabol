"""Private semantic attacks and complete dependent-ID relinking for source pairs."""
from identities import canonical
from mutations import relink
from schema import strict_contract


SCOPE_MUTATIONS = {
    "S2-SCOPE-SHADOWED-OUTER": ("references", ("result", "target")),
    "S2-SCOPE-EARLY-ENVIRONMENT": ("environments", ("ordered_delta_ids",)),
    "S2-SCOPE-WRONG-PROOF-EVENT": ("references", ("result", "proof", 0, "event_id")),
    "S2-IMPORT-FABRICATED-SOURCE-ANCHOR": ("declarations", ("origin", "descriptor", "installed_source")),
    "S2-DEFAULTS-SHADOWED-OUTER": ("references", ("result", "target")),
    "S2-LETOP-PREMATURE-BINDING": ("references", ("result", "target")),
    "S2-CASE-SIBLING-BINDING": ("references", ("result", "target")),
    "S2-IMPORT-CONFLATED-UNIT": ("imports", ("compiled_unit_name",)),
}


def only(rows):
    if len(rows) != 1:
        raise ValueError("MUTATION_SOURCE_SELECTOR")
    return rows[0]


def node_at(wire, path):
    from source_certificate import source_edges
    return only([node for node in wire["nodes"] if node["path"] == source_edges(path)])


def selected_reference(wire, mutation):
    path = "structure/2/binding/0/rhs/parameter/1/default" if mutation == "S2-DEFAULTS-SHADOWED-OUTER" else "structure/2/binding/0/rhs/body"
    if mutation == "S2-LETOP-PREMATURE-BINDING":
        path = "structure/4/binding/0/rhs/operator/0/rhs"
    elif mutation == "S2-CASE-SIBLING-BINDING":
        path = "structure/2/binding/0/rhs/body/case/1/rhs"
    node = node_at(wire, path)
    return only([row for row in wire["references"] if row["occurrence"] == node["id"]])


def selected_import_declaration(wire):
    stdlib = only([row for row in wire["imports"] if row["source_module_name"] == "Stdlib"])
    return only([row for row in wire["declarations"] if row["origin"]["kind"] == "imported_signature"
                 and row["origin"]["import_id"] == stdlib["id"]
                 and row["origin"]["signature_path"] == [{"kind": "Element", "name": "signature", "index": 0}]])


def mutate_source_fact(certificate, mutation):
    if mutation not in SCOPE_MUTATIONS:
        raise ValueError("UNREGISTERED_SOURCE_MUTATION")
    wire = certificate.wire()
    reference = selected_reference(wire, mutation)
    if mutation in ("S2-SCOPE-SHADOWED-OUTER", "S2-DEFAULTS-SHADOWED-OUTER", "S2-LETOP-PREMATURE-BINDING", "S2-CASE-SIBLING-BINDING"):
        target_path = "structure/4/binding/0/rhs/operator/0/pattern" if mutation == "S2-LETOP-PREMATURE-BINDING" else "structure/0/binding/0/pattern"
        if mutation == "S2-CASE-SIBLING-BINDING":
            target_path = "structure/2/binding/0/rhs/body/case/0/pattern"
        owner = node_at(wire, target_path)["id"]
        alternate = only([d for d in wire["declarations"] if d["origin"]["kind"] == "source" and d["origin"]["owner"] == owner])
        reference["result"]["target"] = alternate["id"]
    elif mutation == "S2-SCOPE-EARLY-ENVIRONMENT":
        environment = only([row for row in wire["environments"] if row["id"] == reference["environment"]])
        environment["ordered_delta_ids"].pop()
    elif mutation == "S2-SCOPE-WRONG-PROOF-EVENT":
        owner = node_at(wire, "structure/1")["id"]
        alternate = only([event for event in wire["events"] if event["node"] == owner and event["action"]["kind"] == "BindGroup"])
        reference["result"]["proof"][0]["event_id"] = alternate["id"]
    elif mutation == "S2-IMPORT-FABRICATED-SOURCE-ANCHOR":
        # This is the real installed-source raise anchor. Its relation to the
        # differently located CMI descriptor has not been independently proved.
        selected_import_declaration(wire)["origin"]["descriptor"]["installed_source"] = {
            "kind": "SourceAnchor", "path": [{"kind": "Element", "name": "signature", "index": 2}, {"kind": "Field", "name": "value"}],
            "constructor": "value_description", "span": {"start_byte": 1585, "end_byte": 1622, "ghost": False},
            "name_span": {"start_byte": 1594, "end_byte": 1599, "ghost": False}}
    elif mutation == "S2-IMPORT-CONFLATED-UNIT":
        only([row for row in wire["imports"] if row["source_module_name"] == "Map"])["compiled_unit_name"] = "Map"
    result = strict_contract(relink(wire))
    assert_source_one_fact(certificate, result, mutation)
    return result


def without_derived_ids(wire):
    """Pair-only coordinates; the semantic oracle never uses table order.

    Relinking preserves table order. These harness coordinates expose every
    non-ID field while allowing all identity recipes and foreign keys to update.
    The oracle independently permits transport/table permutations.
    """
    aliases = {row["id"]: f"{table}/{index}" for table, rows in wire.items() if type(rows) is list
               for index, row in enumerate(rows)}

    def visit(value):
        if type(value) is str:
            return aliases.get(value, value)
        if type(value) is list:
            return [visit(item) for item in value]
        if type(value) is dict:
            return {key: visit(item) for key, item in value.items()}
        return value

    return {table: [{key: visit(value) for key, value in row.items() if key != "id"} for row in rows]
            if type(rows) is list else rows for table, rows in wire.items()}


def assert_source_one_fact(before, after, mutation):
    if mutation not in SCOPE_MUTATIONS:
        raise ValueError("UNREGISTERED_SOURCE_MUTATION")
    a, b = before.wire(), after.wire()
    reference = selected_reference(a, mutation)
    table, path = SCOPE_MUTATIONS[mutation]
    target_id = selected_import_declaration(a)["id"] if table == "declarations" else reference["environment"] if table == "environments" else reference["id"]
    if table == "imports":
        target_id = only([row for row in a["imports"] if row["source_module_name"] == "Map"])["id"]
    index = only([i for i, row in enumerate(a[table]) if row["id"] == target_id])
    left, right = without_derived_ids(a), without_derived_ids(b)
    old, new = left[table][index], right[table][index]
    for part in path[:-1]:
        old, new = old[part], new[part]
    if old[path[-1]] == new[path[-1]]:
        raise AssertionError("REGISTERED_SOURCE_FACT_UNCHANGED")
    new[path[-1]] = old[path[-1]]
    if canonical(left) != canonical(right):
        raise AssertionError("UNREGISTERED_SOURCE_FACT_CHANGED")
    if a["physical_sources"] != b["physical_sources"]:
        raise AssertionError("SOURCE_SELECTION_CHANGED")
