"""Two registered semantic attacks and deterministic dependent-ID relinking."""
from dataclasses import dataclass

from identities import RECIPES, record_identity
from schema import Certificate, strict_contract
from semantic_inventory import normalized


@dataclass(frozen=True)
class Mutation:
    mutation_id: str
    table: str
    field: tuple[str, ...]
    code: str


MUTATIONS = (
    Mutation("S1-SOURCE-WRONG-TARGET", "references", ("result", "target"), "WRONG_REFERENCE_TARGET"),
    Mutation("S1-DUNE-WRONG-OWNER", "units", ("owning_stanza",), "WRONG_UNIT_OWNER"),
)


def relink(wire):
    """Recompute acyclic recipes to a fixed point after one semantic edit."""
    def replace(value, changes):
        if type(value) is str:
            return changes.get(value, value)
        if type(value) is list:
            return [replace(item, changes) for item in value]
        if type(value) is dict:
            return {key: replace(item, changes) for key, item in value.items()}
        return value

    for _ in range(32):
        changes = {row["id"]: record_identity(table, row) for table in RECIPES for row in wire[table]
                   if row["id"] != record_identity(table, row)}
        if not changes:
            return wire
        wire = replace(wire, changes)
    raise ValueError("IDENTITY_RELINK_DID_NOT_CONVERGE")


def mutate_fact(cert, mutation_id):
    wire = cert.wire()
    if mutation_id == "S1-SOURCE-WRONG-TARGET":
        # Real alternative declaration, already in this use's lexical environment.
        other = next(row for row in wire["declarations"] if row["name"] == "other")
        wire["references"][0]["result"]["target"] = other["id"]
    elif mutation_id == "S1-DUNE-WRONG-OWNER":
        selected = next(row for row in wire["units"] if row["library_name"] == "collision_a")
        alternate = next(row for row in wire["units"] if row["library_name"] == "collision_b")
        selected["owning_stanza"] = alternate["owning_stanza"]
    else:
        raise ValueError("UNREGISTERED_MUTATION")
    result = strict_contract(relink(wire))
    assert_one_fact_change(cert, result, mutation_id)
    return result


def assert_one_fact_change(before, after, mutation_id):
    spec = next((item for item in MUTATIONS if item.mutation_id == mutation_id), None)
    if spec is None:
        raise ValueError("UNREGISTERED_MUTATION")
    left, right = before.wire(), after.wire()
    assert left["authority_ref"] == right["authority_ref"]
    assert left["toolchain_ref"] == right["toolchain_ref"]
    a, b = normalized(left), normalized(right)
    # The source-addressed row key stays fixed when ownership changes the unit ID.
    changed_rows = [key for key in a[spec.table] if a[spec.table][key] != b[spec.table].get(key)]
    assert len(changed_rows) == 1, "must change exactly one registered subject fact"
    key = changed_rows[0]
    old, new = a[spec.table][key], b[spec.table][key]
    for field in spec.field[:-1]:
        old, new = old[field], new[field]
    field = spec.field[-1]
    assert old[field] != new[field], "registered semantic fact did not change"
    new[field] = old[field]
    assert a == b, "unregistered semantic change outside dependent-ID closure"
    # Selected reference and physical source subjects do not change identity.
    assert [row["id"] for row in left["references"]] == [row["id"] for row in right["references"]]
    assert left["physical_sources"] == right["physical_sources"]
