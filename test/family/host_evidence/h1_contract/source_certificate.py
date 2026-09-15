"""Candidate construction from frozen witnesses and independently held controls.

The source oracle does not import this module. No lookup algorithm selects a
target here: every source target and environment is in the reviewed witness.
"""
import json
from pathlib import Path

from identities import SCHEMA, record
from compiler_identity import stable_identity
from schema import TABLES, strict_contract
from source_oracle import sha
from stage2_authority import file_pin


def source_edges(address):
    parts = address.split("/") if address else []
    result = []
    while parts:
        name = parts.pop(0)
        if parts and parts[0].isdigit():
            result.append({"kind": "Element", "name": name, "index": int(parts.pop(0))})
        else:
            result.append({"kind": "Field", "name": name})
    return result


def location(span):
    return dict(start_byte=span[0], end_byte=span[1], ghost=span[2])


def make_source_certificate(authority, observations, fixture_key):
    config = authority.config()["fixtures"][fixture_key]
    source = authority.source(config["source"])
    facts = json.loads(authority.source(config["witness"]).data)
    observed = observations.fixture(fixture_key)
    wire = {"schema": SCHEMA, "authority_ref": authority.authority_ref,
            "toolchain_ref": authority.toolchain_ref, **{table: [] for table in TABLES}}

    def add(table, **fields):
        row = record(table, **fields)
        wire[table].append(row)
        return row["id"]

    wire["physical_sources"] = [source.wire() for _, source in authority.sources]
    host = add("hosts", source_id=source.wire()["id"], kind="implementation")
    context = add("contexts", kind="StandaloneSource", host=host, toolchain_id=authority.toolchain_ref)
    nodes = {row["path"]: add("nodes", host=host, path=source_edges(row["path"]), constructor=row["constructor"],
                             span=location(row["span"]), children=[]) for row in observed["parse"]["nodes"]}
    node_rows = {row["id"]: row for row in wire["nodes"]}
    for address, node in nodes.items():
        ancestors = [prefix for prefix in nodes if address.startswith(prefix + "/")]
        if ancestors:
            parent = max(ancestors, key=lambda value: len(value.split("/")))
            node_rows[nodes[parent]]["children"].append({"edge_path": source_edges(address[len(parent)+1:]), "target": node})

    imported_views = {}
    imported_observations = dict(observations.imports)
    for imported in authority.imports:
        raw = imported_observations[imported.name]
        descriptors = json.loads(raw)["descriptors"]
        import_id = add("imports", source_module_name=imported.name, compiled_unit_name=json.loads(raw)["unit_name"],
                        compiler_interface_digest=json.loads(raw)["interface_digest"], source_interface=file_pin(imported.mli),
                        compiled_interface=file_pin(imported.cmi), toolchain_id=authority.toolchain_ref,
                        descriptor_digest=sha(raw))
        members = []
        for descriptor in descriptors:
            origin = descriptor["origin"]
            actual_location = {"kind": "CompilerUnlocated" if origin == {"source": "_none_", "span": [-1,-1,True]} else "CompilerReported",
                               "source_name": origin["source"], "span": location(origin["span"])}
            path = source_edges(descriptor["path"])
            declaration = add("declarations", namespace=descriptor["namespace"], name=descriptor["name"],
                origin={"kind": "imported_signature", "import_id": import_id, "signature_path": path,
                        "descriptor": {"compiler_identity": stable_identity(descriptor["identity"]), "namespace": descriptor["namespace"], "name": descriptor["name"], "location": actual_location,
                                       "installed_source": {"kind": "NotAssociated"}}},
                binding_group={"kind": "NoSourceGroup"}, role="imported",
                declared_type={"kind": "ImportedDescriptor", "import_id": import_id, "signature_path": path})
            exposure = add("exposures", kind="Direct", declaration=declaration)
            if len(path) == 1 or (len(path) == 2 and path[-1]["name"] == "constructor"):
                members.append(exposure)
        imported_views[imported.name] = add("views", owner={"kind": "ImportedDescriptor", "import_id": import_id,
                                                          "signature_path": []}, namespace_members=members)

    from predefined import catalogue_facts, declaration_fields
    for fact in catalogue_facts(observations.predefined):
        add("declarations", **declaration_fields(authority, observations.predefined, fact))

    if config["mode"] in ("patterns", "identity_patterns"):
        from pattern_certificate import append_pattern_tables
        append_pattern_tables(wire, add, nodes, context, facts)
        return strict_contract(wire)
    if config["mode"] == "pattern_blocker":
        for path in facts["blockers"]:
            add("obligations", occurrence=nodes[path], kind="AnalysisBlocker", reason="unexpanded_extension", references=[])
        return strict_contract(wire)

    groups = {owner: add("binding_groups", owner=nodes[owner], recursive=recursive, declarations=[])
              for owner, recursive, _, _ in facts["groups"]}
    member_group = {member: owner for owner, _, members, _ in facts["groups"] for member in members}
    group_rows = {row["id"]: row for row in wire["binding_groups"]}
    declarations = {}
    for key, owner, name, name_span, _descriptor, namespace, name_field, role in facts["declarations"]:
        group = groups[member_group[key]]
        declaration = add("declarations", namespace=namespace, name=name,
            origin={"kind": "source", "owner": nodes[owner], "names": [{"owner": nodes[owner],
                    "field_path": source_edges(name_field), "span": location(name_span), "decoded_name": name}]},
            binding_group=group, role=role, declared_type={"kind": "Unannotated"})
        declarations[key] = declaration
        group_rows[group]["declarations"].append(declaration)

    scopes = {}
    for key, kind, owner, parent, entry, child_role, exit in facts["scopes"]:
        scopes[key] = add("scopes", kind=kind, introducer=nodes[owner],
            parent={"kind": "Root"} if parent is None else {"kind": "Parent", "scope_id": scopes[parent]},
            region={"entry_node": nodes[entry], "child_role": source_edges(child_role), "exit_node": nodes[exit]})
    events = {}
    for key, _kind, owner, _parent, _entry, _child_role, exit in facts["scopes"]:
        add("events", node=nodes[owner], scope=scopes[key], ordinal=0, action={"kind": "Enter", "scope_id": scopes[key]})
        ordinal = 1
        for group_owner, _recursive, _members, group_scope in facts["groups"]:
            if group_scope == key:
                events[group_owner] = add("events", node=nodes[group_owner], scope=scopes[key], ordinal=ordinal,
                                         action={"kind": "BindGroup", "group_id": groups[group_owner]})
                ordinal += 1
        add("events", node=nodes[exit], scope=scopes[key], ordinal=ordinal, action={"kind": "Exit", "scope_id": scopes[key]})
    environments = {}
    for key, members in facts["environments"].items():
        deltas = list(dict.fromkeys(events[member_group[member]] for member in members))
        environments[key] = add("environments", context_id=context, scope_id=scopes[facts["environment_scopes"][key]],
                                ordered_delta_ids=deltas)
    names = {row[0]: row[2] for row in facts["declarations"]}
    namespaces = {row[0]: row[5] for row in facts["declarations"]}
    for _decision, owner, token, target, env, _constructor, field, _typed in facts["references"]:
        add("references", occurrence=nodes[owner], occurrence_field=source_edges(field), token_span=location(token),
            longident={"kind": "Lident", "name": names[target]}, namespace=namespaces[target],
            lexical_scope=scopes[facts["environment_scopes"][env]], environment=environments[env],
            result={"kind": "Bound", "target": declarations[target], "proof": [{"kind": "LexicalBinding",
                "event_id": events[member_group[target]], "declaration_id": declarations[target]}]})
    return strict_contract(wire)
