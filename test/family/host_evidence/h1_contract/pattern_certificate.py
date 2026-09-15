"""Construct the finite pattern tranche in the existing source certificate."""
from source_certificate import source_edges, location


def longident(name):
    parts = name.split(".")
    value = {"kind": "Lident", "name": parts[0]}
    for part in parts[1:]:
        value = {"kind": "Ldot", "prefix": value, "name": part}
    return value


def append_pattern_tables(wire, add, nodes, context, facts):
    node_rows = {row["id"]: row for row in wire["nodes"]}
    imports = {r["source_module_name"]: r for r in wire["imports"]}
    views = {r["owner"]["import_id"]: r for r in wire["views"]}
    imported = {(d["origin"]["import_id"], str(d["origin"]["signature_path"])): d for d in wire["declarations"] if d["origin"]["kind"] == "imported_signature"}
    predefined = {(d["namespace"], d["name"]): d for d in wire["declarations"] if d["origin"]["kind"] == "compiler_predefined"}
    exposures = {r["declaration"]: r for r in wire["exposures"]}
    groups = {g["owner"]: add("binding_groups", owner=nodes[g["owner"]], recursive=g["recursive"], declarations=[]) for g in facts["groups"]}
    group_rows = {r["id"]: r for r in wire["binding_groups"]}
    declarations = {}
    for d in facts["declarations"]:
        n = d["names"][0]
        declared_type = {"kind": "Unannotated"} if d["annotation"] is None else {
            "kind": "Annotation", "node": nodes[d["annotation"]["owner"]]}
        declarations[d["key"]] = add("declarations", namespace=n["namespace"], name=n["name"],
            origin={"kind": "source", "owner": nodes[d["owner"]], "names": [
                {"owner": nodes[n["owner"]], "field_path": source_edges(n["field"]), "span": location(n["span"]),
                 "decoded_name": n["name"]} for n in d["names"]]},
            binding_group=groups[d["group"]], role=d["role"], declared_type=declared_type)
    for g in facts["groups"]:
        group_rows[groups[g["owner"]]]["declarations"] = [declarations[key] for key in g["members"]]
    scopes = {}
    for s in facts["scopes"]:
        scopes[s["key"]] = add("scopes", kind=s["kind"], introducer=nodes[s["owner"]],
            parent={"kind": "Root"} if s["parent"] is None else {"kind": "Parent", "scope_id": scopes[s["parent"]]},
            region={"entry_node": nodes[s["entry"]], "exit_node": nodes[s["exit"]], "child_role": source_edges(s["child_role"])})
    events = {}
    for s in facts["scopes"]:
        add("events", node=nodes[s["owner"]], scope=scopes[s["key"]], ordinal=0, action={"kind": "Enter", "scope_id": scopes[s["key"]]})
        entries = [("group", g["owner"]) for g in facts["groups"] if g["scope"] == s["key"]]
        entries += [("open", o["owner"]) for o in facts["opens"] if o["scope"] == s["key"]]
        entries.sort(key=lambda entry: (node_rows[nodes[entry[1]]]["span"]["start_byte"], entry))
        for index, (kind, owner) in enumerate(entries, 1):
            if kind == "group":
                action = {"kind": "BindGroup", "group_id": groups[owner]}
            else:
                o, = [o for o in facts["opens"] if o["owner"] == owner]
                action = {"kind": "OpenView", "view_id": views[imports[o["import_name"]]["id"]]["id"]}
            events[(kind, owner)] = add("events", node=nodes[owner], scope=scopes[s["key"]], ordinal=index, action=action)
        add("events", node=nodes[s["exit"]], scope=scopes[s["key"]], ordinal=len(entries)+1,
            action={"kind": "Exit", "scope_id": scopes[s["key"]]})
    declaration_specs = {d["key"]: d for d in facts["declarations"]}
    environments = {}
    for r in facts["references"]:
        delta = tuple(events[tuple(event)] for event in r["events"])
        env_key = (r["scope"], delta)
        if env_key not in environments:
            environments[env_key] = add("environments", context_id=context, scope_id=scopes[r["scope"]], ordered_delta_ids=list(delta))
        t = r["target"]
        if t["kind"] == "source":
            target = declarations[t["key"]]
            proof = [{"kind": "LexicalBinding", "event_id": events[("group", declaration_specs[t["key"]]["group"])], "declaration_id": target}]
        elif t["kind"] == "predefined":
            target = predefined[(t["key"]["namespace"], t["key"]["name"])]["id"]
            proof = [{"kind": "CompilerPredefined", "context_id": context, "declaration_id": target, "descriptor_key": t["key"]}]
        else:
            imported_id = imports[t["import_name"]]["id"]
            target = imported[(imported_id, str(source_edges(t["path"])) )]["id"]
            opened = [event for event in r["events"] if event[0] == "open"]
            if t["import_name"] == "List" and opened:
                proof = [{"kind": "OpenMember", "event_id": events[tuple(opened[-1])], "view_id": views[imported_id]["id"],
                          "exposure_id": exposures[target]["id"]}]
            else:
                proof = [{"kind": "CompilationImport", "context_id": context, "import_id": imported_id, "descriptor_path": source_edges(t["path"])}]
        add("references", occurrence=nodes[r["owner"]], occurrence_field=source_edges(r["field"]), token_span=location(r["token"]),
            longident=longident(r["name"]), namespace=r["namespace"], lexical_scope=scopes[r["scope"]], environment=environments[env_key],
            result={"kind": "Bound", "target": target, "proof": proof})
