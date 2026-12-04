"""ID-free typed inventories for fixed fixture comparisons and mutation closure.

This projection contains no expected verdicts, source walker or resolver. Every
wire field remains visible; only deterministic IDs and links become structural
addresses. It lets a one-fact assertion see through required dependent relinks.
"""
from identities import canonical

SOURCE_TABLES = ("hosts", "nodes", "declarations", "binding_groups", "scopes",
                 "events", "environments", "references")


def normalized(wire):
    by_id = {row["id"]: (table, row) for table in wire if type(wire[table]) is list
             for row in wire[table]}
    addresses = {}
    active = set()

    def address(ident):
        if ident in addresses:
            return addresses[ident]
        if ident in active:
            raise ValueError("CYCLIC_ADDRESS")
        active.add(ident)
        table, row = by_id[ident]
        if table == "physical_sources":
            key = row["repo_path"]
        elif table == "hosts":
            key = [address(row["source_id"]), row["kind"]]
        elif table == "nodes":
            key = [address(row["host"]), row["path"]]
        elif table == "declarations":
            key = [address(row["origin"]["owner"]), row["role"]]
        elif table == "binding_groups":
            key = address(row["owner"])
        elif table == "scopes":
            key = [address(row["introducer"]), row["kind"]]
        elif table == "events":
            key = [address(row["scope"]), row["ordinal"]]
        elif table == "environments":
            key = address(row["scope_id"])
        elif table == "references":
            key = [address(row["occurrence"]), row["occurrence_field"]]
        elif table == "support_inputs":
            key = row["workspace_mount_path"]
        elif table == "stanzas":
            key = [address(row["input_id"]), row["sexp_path"]]
        elif table == "build_contexts":
            key = row["context_name"]
        elif table == "units":
            key = address(row["implementation_artifact"])
        elif table == "artifacts":
            key = [row["logical_root"], row["relative_path"]]
        elif table == "contexts":
            key = [row["kind"], address(row["host"] if row["kind"] == "StandaloneSource" else row["unit_id"])]
        else:
            raise ValueError("UNSUPPORTED_INVENTORY_TABLE")
        result = table + ":" + canonical(key).decode()
        active.remove(ident)
        addresses[ident] = result
        return result

    for ident in by_id:
        address(ident)
    if len(set(addresses.values())) != len(addresses):
        raise ValueError("DUPLICATE_STRUCTURAL_ADDRESS")

    def visit(value):
        if type(value) is str:
            return addresses.get(value, value)
        if type(value) is list:
            return [visit(item) for item in value]
        if type(value) is dict:
            return {key: visit(item) for key, item in value.items() if key != "id"}
        return value

    return {table: {addresses[row["id"]]: visit(row) for row in wire[table]}
            for table in wire if type(wire[table]) is list}


def source_inventory(wire):
    """Compact complete source claims, expressed in structural addresses."""
    rows = {row["id"]: row for table in wire if type(wire[table]) is list for row in wire[table]}
    def node(ident):
        return rows[ident]["path"]
    def declaration(ident):
        return node(rows[ident]["origin"]["owner"])
    def scope(ident):
        return node(rows[ident]["introducer"])
    def source_context(ident):
        context = rows[ident]
        if context["kind"] != "StandaloneSource":
            return context["kind"]
        return rows[rows[context["host"]]["source_id"]]["repo_path"]
    def events(ident):
        return [rows[event]["ordinal"] for event in rows[ident]["ordered_delta_ids"]]
    result = {}
    result["hosts"] = [{"source": rows[host["source_id"]]["repo_path"], "kind": host["kind"]}
                       for host in wire["hosts"]]
    result["nodes"] = sorted([{
        "path": row["path"], "constructor": row["constructor"], "span": row["span"],
        "host_source": rows[rows[row["host"]]["source_id"]]["repo_path"],
        "children": [{"edge_path": child["edge_path"], "target": node(child["target"])} for child in row["children"]]
    } for row in wire["nodes"]], key=lambda row: canonical(row["path"]))
    result["declarations"] = sorted([{
        "name": row["name"], "namespace": row["namespace"], "owner": node(row["origin"]["owner"]),
        "names": [{**name, "owner": node(name["owner"])} for name in row["origin"]["names"]],
        "group": node(rows[row["binding_group"]]["owner"]), "role": row["role"], "declared_type": row["declared_type"]
    } for row in wire["declarations"]], key=lambda row: canonical(row["owner"]))
    result["groups"] = sorted([{"owner": node(row["owner"]), "recursive": row["recursive"],
                                "members": [declaration(ident) for ident in row["declarations"]]}
                               for row in wire["binding_groups"]], key=lambda row: canonical(row["owner"]))
    result["scopes"] = [{"kind": row["kind"], "parent": row["parent"]["kind"] if row["parent"]["kind"] == "Root" else scope(row["parent"]["scope_id"]),
                         "introducer": node(row["introducer"]), "region": {"entry_node": node(row["region"]["entry_node"]),
                         "child_role": row["region"]["child_role"], "exit_node": node(row["region"]["exit_node"])}}
                        for row in wire["scopes"]]
    result["events"] = sorted([{"node": node(row["node"]), "scope": scope(row["scope"]), "ordinal": row["ordinal"],
                                "group": node(rows[row["action"]["group_id"]]["owner"])}
                               for row in wire["events"]], key=lambda row: row["ordinal"])
    result["environments"] = [{"context_source": source_context(row["context_id"]), "scope": scope(row["scope_id"]),
                               "events": events(row["id"])} for row in wire["environments"]]
    result["references"] = [{"occurrence": node(row["occurrence"]), "field": row["occurrence_field"],
                             "span": row["token_span"], "longident": row["longident"], "namespace": row["namespace"],
                             "scope": scope(row["lexical_scope"]), "environment_events": events(row["environment"]),
                             "target": declaration(row["result"]["target"]),
                             "proof": [{"kind": step["kind"], "event": rows[step["event_id"]]["ordinal"],
                                        "declaration": declaration(step["declaration_id"])} for step in row["result"]["proof"]]}
                            for row in wire["references"]]
    result["reference"] = {"target": result["references"][0]["target"]} if len(result["references"]) == 1 else {"target": "missing"}
    return result
