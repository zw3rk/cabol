"""Independent finite pattern inventory and selected lookup verification."""
from source_semantics import address, span_array, keyed, require, InventoryMismatch


class PatternMismatch(ValueError):
    def __init__(self, code, decision):
        self.code, self.decision = code, decision
        super().__init__(code)


def validate_pattern_tables(wire, facts, nodes, context):
    """Raise a precise semantic code; IDs have already passed strict decoding."""
    decision = "inventory"

    def check(condition, code):
        if not condition:
            raise PatternMismatch(code, decision)

    paths = {row["id"]: path for path, row in nodes.items()}
    source = [r for r in wire["declarations"] if r["origin"]["kind"] == "source"]
    by_owner = keyed(source, lambda d: paths[d["origin"]["owner"]])
    check(set(by_owner) == {d["owner"] for d in facts["declarations"]}, "PATTERN_DECLARATION_INVENTORY")
    groups = keyed(wire["binding_groups"], lambda g: paths[g["owner"]])
    check(set(groups) == {g["owner"] for g in facts["groups"]}, "PATTERN_GROUP_INVENTORY")
    declarations = {}
    for d in facts["declarations"]:
        row = by_owner[d["owner"]]
        declarations[d["key"]] = row
        n = d["names"][0]
        check(row["name"] == n["name"] and row["namespace"] == n["namespace"] and row["role"] == d["role"], "PATTERN_DECLARATION_IDENTITY")
        annotation = row["declared_type"]
        if d["annotation"] is None:
            check(annotation == {"kind": "Unannotated"}, "PATTERN_DECLARATION_ANNOTATION")
        else:
            check(annotation["kind"] == "Annotation" and paths[annotation["node"]] == d["annotation"]["owner"],
                  "PATTERN_DECLARATION_ANNOTATION")
        check(row["binding_group"] == groups[d["group"]]["id"], "PATTERN_LOGICAL_ASSOCIATION")
        actual = [(paths[n["owner"]], address(n["field_path"]), span_array(n["span"]), n["decoded_name"]) for n in row["origin"]["names"]]
        expected = [(n["owner"], n["field"], n["span"], n["name"]) for n in d["names"]]
        check(actual == expected, "PATTERN_BINDING_OCCURRENCES")
    for g in facts["groups"]:
        check(groups[g["owner"]]["recursive"] == g["recursive"] and groups[g["owner"]]["declarations"] ==
              [declarations[key]["id"] for key in g["members"]], "PATTERN_LOGICAL_ASSOCIATION")
    scope_owners = keyed(wire["scopes"], lambda r: paths[r["introducer"]])
    check(set(scope_owners) == {s["owner"] for s in facts["scopes"]}, "PATTERN_SCOPE_INVENTORY")
    scopes = {s["key"]: scope_owners[s["owner"]] for s in facts["scopes"]}
    for s in facts["scopes"]:
        actual = scopes[s["key"]]
        check(actual["kind"] == s["kind"] and actual["parent"] == ({"kind": "Root"} if s["parent"] is None else
              {"kind": "Parent", "scope_id": scopes[s["parent"]]["id"]}), "PATTERN_SCOPE_REGION")
        check(paths[actual["region"]["entry_node"]] == s["entry"] and paths[actual["region"]["exit_node"]] == s["exit"] and
              address(actual["region"]["child_role"]) == s["child_role"], "PATTERN_SCOPE_REGION")
    imports = {r["source_module_name"]: r for r in wire["imports"]}
    views = {r["owner"]["import_id"]: r for r in wire["views"]}
    exposures = {r["declaration"]: r for r in wire["exposures"]}
    imported = {(r["origin"]["import_id"], address(r["origin"]["signature_path"])): r for r in wire["declarations"] if r["origin"]["kind"] == "imported_signature"}
    predefined = {(r["namespace"], r["name"]): r for r in wire["declarations"] if r["origin"]["kind"] == "compiler_predefined"}
    event_rows = keyed(wire["events"], lambda row: (row["scope"], row["ordinal"]))
    events, used = {}, set()
    for s in facts["scopes"]:
        entries = [("group", g["owner"]) for g in facts["groups"] if g["scope"] == s["key"]]
        entries += [("open", o["owner"]) for o in facts["opens"] if o["scope"] == s["key"]]
        entries.sort(key=lambda entry: (nodes[entry[1]]["span"]["start_byte"], entry))
        expected = [(s["owner"], {"kind": "Enter", "scope_id": scopes[s["key"]]["id"]})]
        for kind, owner in entries:
            if kind == "group":
                action = {"kind": "BindGroup", "group_id": groups[owner]["id"]}
            else:
                opened, = [o for o in facts["opens"] if o["owner"] == owner]
                action = {"kind": "OpenView", "view_id": views[imports[opened["import_name"]]["id"]]["id"]}
            expected.append((owner, action))
        expected.append((s["exit"], {"kind": "Exit", "scope_id": scopes[s["key"]]["id"]}))
        for index, (owner, action) in enumerate(expected):
            key = (scopes[s["key"]]["id"], index)
            check(key in event_rows and paths[event_rows[key]["node"]] == owner and event_rows[key]["action"] == action, "PATTERN_SCOPE_EVENTS")
            used.add(key)
            if 0 < index <= len(entries):
                events[entries[index-1]] = event_rows[key]["id"]
    check(set(event_rows) == used, "PATTERN_SCOPE_EVENTS")
    references = keyed(wire["references"], lambda row: (paths[row["occurrence"]], address(row["occurrence_field"])))
    check(set(references) == {(r["owner"], r["field"]) for r in facts["references"]}, "PATTERN_REFERENCE_INVENTORY")
    envs = {r["id"]: r for r in wire["environments"]}
    used_envs = set()
    declaration_specs = {d["key"]: d for d in facts["declarations"]}
    for r in facts["references"]:
        decision = r["decision"]
        row = references[(r["owner"], r["field"])]
        parts = r["name"].split(".")
        name = {"kind": "Lident", "name": parts[0]}
        for part in parts[1:]:
            name = {"kind": "Ldot", "prefix": name, "name": part}
        check(row["longident"] == name and row["namespace"] == r["namespace"] and span_array(row["token_span"]) == r["token"], "PATTERN_REFERENCE_OCCURRENCE")
        target = r["target"]
        if target["kind"] == "source":
            declaration = declarations[target["key"]]
            proof = [{"kind": "LexicalBinding", "event_id": events[("group", declaration_specs[target["key"]]["group"])], "declaration_id": declaration["id"]}]
        elif target["kind"] == "predefined":
            declaration = predefined[(target["key"]["namespace"], target["key"]["name"])]
            proof = [{"kind": "CompilerPredefined", "context_id": context["id"], "declaration_id": declaration["id"], "descriptor_key": target["key"]}]
        else:
            imported_id = imports[target["import_name"]]["id"]
            declaration = imported[(imported_id, target["path"])]
            opened = [event for event in r["events"] if event[0] == "open"]
            if target["import_name"] == "List" and opened:
                proof = [{"kind": "OpenMember", "event_id": events[tuple(opened[-1])], "view_id": views[imported_id]["id"], "exposure_id": exposures[declaration["id"]]["id"]}]
            else:
                proof = [{"kind": "CompilationImport", "context_id": context["id"], "import_id": imported_id,
                          "descriptor_path": declaration["origin"]["signature_path"]}]
        check(row["result"]["kind"] == "Bound" and row["result"]["target"] == declaration["id"], "PATTERN_REFERENCE_TARGET")
        check(row["result"]["proof"] == proof, "PATTERN_LOOKUP_PROOF")
        env = envs[row["environment"]]
        used_envs.add(env["id"])
        check(row["lexical_scope"] == scopes[r["scope"]]["id"] and env["context_id"] == context["id"] and
              env["scope_id"] == row["lexical_scope"] and env["ordered_delta_ids"] == [events[tuple(e)] for e in r["events"]], "PATTERN_SCOPE_ENVIRONMENT")
    check(set(envs) == used_envs, "PATTERN_ENVIRONMENT_INVENTORY")
    for table in ("applications", "obligations", "support_inputs", "stanzas", "build_contexts", "units", "artifacts", "derivations", "export_queries"):
        check(not wire[table], "PATTERN_UNSUPPORTED_TABLE")
