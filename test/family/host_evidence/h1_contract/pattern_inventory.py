"""Select the real pattern_desc variant in a compiler-parsed pinned interface."""
from stage2_controls import validate_parse_inventory


def compiler_constructors(parsed):
    validate_parse_inventory(parsed)
    nodes = {n["path"]: n for n in parsed["nodes"]}
    declarations = [n for n in parsed["names"] if n["namespace"] == "type" and n["role"] == "binding"
                    and n["field"] == "name" and n["name"] == "pattern_desc"
                    and nodes[n["owner"]]["constructor"] == "type_declaration" and not nodes[n["owner"]]["metadata"]]
    if len(declarations) != 1:
        raise ValueError("PINNED_PATTERN_DESC_DECLARATION")
    prefix = declarations[0]["owner"] + "/constructor/"
    rows = [n for n in parsed["names"] if n["owner"].startswith(prefix) and n["owner"][len(prefix):].isdigit()
            and n["field"] == "name" and n["namespace"] == "constructor" and n["role"] == "binding"
            and nodes[n["owner"]]["constructor"] == "constructor_declaration" and not nodes[n["owner"]]["metadata"]]
    if not rows or len({n["name"] for n in rows}) != len(rows):
        raise ValueError("PINNED_PATTERN_DESC_VARIANT")
    return rows


def validate_constructor_inventory(parsed, admitted, enrolled):
    actual = {row["name"] for row in compiler_constructors(parsed)}
    if actual != set(admitted):
        raise ValueError("PINNED_PATTERN_SCHEMA_INVENTORY")
    if actual != set(enrolled):
        raise ValueError("PINNED_PATTERN_FIXTURE_INVENTORY")
