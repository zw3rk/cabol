"""Independent finite source oracle. The candidate builder is not imported.

Every candidate source address is checked against the pinned parse; reviewed
targets and complete ordered environments were checked against the fresh CMT
before this function is called. A candidate never defines its own inventory.
"""
import json

from checker_contract import Accepted, Rejected
from identities import identity
from source_oracle import sha
from stage2_authority import file_pin


def decision_fact_id(source_id, decision):
    return identity("source-decision-fact", {"source_id": source_id, "decision": decision})


def address(edges):
    parts = []
    for edge in edges:
        parts.append(edge["name"])
        if edge["kind"] == "Element":
            parts.append(str(edge["index"]))
    return "/".join(parts)


def span_array(span):
    return [span["start_byte"], span["end_byte"], span["ghost"]]


class InventoryMismatch(ValueError):
    pass


def require(condition):
    if not condition:
        raise InventoryMismatch()


def keyed(rows, key):
    result = {}
    for row in rows:
        value = key(row)
        require(value not in result)
        result[value] = row
    return result


def check_source_certificate(authority, observations, certificate, selection):
    config = authority.config()
    requested = [(key, row) for key, row in config["fixtures"].items()
                 if authority.source(row["source"]).wire()["id"] == selection]
    if len(requested) != 1:
        return Rejected("selection", "UNREGISTERED_FIXTURE", selection, selection)
    fixture_key, fixture = requested[0]
    inventory_fact = decision_fact_id(selection, "source_inventory" if fixture["mode"] == "typed" else "inventory")

    def reject(code, fact=inventory_fact):
        return Rejected("semantic", code, selection, fact)

    if not authority.unchanged():
        return reject("AUTHORITY_CHANGED")
    if observations.authority_ref != authority.authority_ref or not observations.unchanged():
        return reject("OBSERVATION_CHANGED")
    facts = json.loads(authority.source(fixture["witness"]).data)
    observed = observations.fixture(fixture_key)
    wire = certificate.wire()
    tables = {name: {row["id"]: row for row in value} for name, value in wire.items() if type(value) is list}
    try:
        require(wire["authority_ref"] == authority.authority_ref and wire["toolchain_ref"] == authority.toolchain_ref)
        require(tables["physical_sources"] == {source.wire()["id"]: source.wire() for _, source in authority.sources})
        require(len(wire["hosts"]) == 1)
        host = wire["hosts"][0]
        require(host["source_id"] == selection and host["kind"] == "implementation")
        require(len(wire["contexts"]) == 1)
        context = wire["contexts"][0]
        require(context["kind"] == "StandaloneSource" and context["host"] == host["id"]
                and context["toolchain_id"] == authority.toolchain_ref)
        nodes = keyed(wire["nodes"], lambda row: address(row["path"]))
        parsed_nodes = keyed(observed["parse"]["nodes"], lambda row: row["path"])
        require(set(nodes) == set(parsed_nodes))
        paths = {row["id"]: key for key, row in nodes.items()}
        parent_edges = {}
        for key, node in nodes.items():
            actual = parsed_nodes[key]
            require(node["host"] == host["id"] and node["constructor"] == actual["constructor"]
                    and span_array(node["span"]) == actual["span"])
            for edge in node["children"]:
                child = paths[edge["target"]]
                require(child not in parent_edges)
                parent_edges[child] = key
        for key in parsed_nodes:
            segments = key.split("/")[:-1]
            while segments and "/".join(segments) not in parsed_nodes:
                segments.pop()
            if segments:
                require(parent_edges.get(key) == "/".join(segments))
            else:
                require(key not in parent_edges)

        imports = keyed(wire["imports"], lambda row: row["source_module_name"])
        require(set(imports) == {item.name for item in authority.imports})
        imported_controls = dict(observations.imports)
        imported_declarations = [row for row in wire["declarations"] if row["origin"]["kind"] == "imported_signature"]
        imported_by_path = keyed(imported_declarations,
                                lambda row: (row["origin"]["import_id"], address(row["origin"]["signature_path"])))
        descriptors = {}
        for pinned in authority.imports:
            row = imports[pinned.name]
            raw = imported_controls[pinned.name]
            require(row["source_interface"] == file_pin(pinned.mli) and row["compiled_interface"] == file_pin(pinned.cmi)
                    and row["toolchain_id"] == authority.toolchain_ref and row["descriptor_digest"] == sha(raw)
                    and row["compiled_unit_name"] == json.loads(raw)["unit_name"]
                    and row["compiler_interface_digest"] == json.loads(raw)["interface_digest"])
            for descriptor in json.loads(raw)["descriptors"]:
                key = (row["id"], descriptor["path"])
                require(key not in descriptors)
                descriptors[key] = descriptor
        require(set(imported_by_path) == set(descriptors))
        for key, declaration in imported_by_path.items():
            descriptor = descriptors[key]
            require(declaration["namespace"] == descriptor["namespace"] and declaration["name"] == descriptor["name"]
                    and declaration["role"] == "imported" and declaration["binding_group"] == {"kind": "NoSourceGroup"})
            require(declaration["declared_type"]["kind"] == "ImportedDescriptor"
                    and declaration["declared_type"]["import_id"] == key[0]
                    and address(declaration["declared_type"]["signature_path"]) == key[1])
            d = declaration["origin"]["descriptor"]
            from compiler_identity import stable_identity
            require(d["compiler_identity"] == stable_identity(descriptor["identity"]))
            require(d["namespace"] == descriptor["namespace"] and d["name"] == descriptor["name"])
            require(d["installed_source"] == {"kind": "NotAssociated"})
            if descriptor["origin"] == {"source": "_none_", "span": [-1, -1, True]}:
                require(d["location"]["kind"] == "CompilerUnlocated" and d["location"]["source_name"] == "_none_"
                        and span_array(d["location"]["span"]) == [-1, -1, True])
            else:
                require(d["location"]["kind"] == "CompilerReported"
                        and d["location"]["source_name"] == descriptor["origin"]["source"]
                        and span_array(d["location"]["span"]) == descriptor["origin"]["span"])
        exposures = keyed(wire["exposures"], lambda row: row.get("declaration"))
        require(set(exposures) == {row["id"] for row in imported_declarations})
        require(all(row["kind"] == "Direct" for row in exposures.values()))
        views = keyed(wire["views"], lambda row: row["owner"].get("import_id"))
        require(set(views) == {row["id"] for row in imports.values()})
        for imported_id, view in views.items():
            require(view["owner"]["kind"] == "ImportedDescriptor" and view["owner"]["signature_path"] == [])
            members = [exposures[d["id"]]["id"] for (owner, path), d in imported_by_path.items()
                       if owner == imported_id and (len(path.split("/")) == 2 or
                          (len(path.split("/")) == 4 and path.split("/")[-2] == "constructor"))]
            require(set(view["namespace_members"]) == set(members))

        from predefined import validate_declarations
        try:
            validate_declarations(authority, observations.predefined, wire["declarations"])
        except ValueError as error:
            return reject(str(error))

        if fixture["mode"] in ("patterns", "identity_patterns"):
            from pattern_semantics import validate_pattern_tables, PatternMismatch
            from pattern_controls import validate_pattern_facts
            try:
                validate_pattern_facts(facts, observed, {name: json.loads(raw) for name, raw in observations.imports})
                validate_pattern_tables(wire, facts, nodes, context)
            except PatternMismatch as error:
                return reject(error.code, decision_fact_id(selection, error.decision))
            except InventoryMismatch:
                return reject("PATTERN_RECORD_INVENTORY")
            except ValueError as error:
                return reject(str(error))
            return Accepted(selection, tuple(sorted(decision_fact_id(selection, d) for d in facts["decisions"])))
        if fixture["mode"] == "pattern_blocker":
            require(observed["parse"] == facts["parse"] and observed["returncode"] == 2)
            require(not [d for d in wire["declarations"] if d["origin"]["kind"] == "source"])
            for table in ("binding_groups", "scopes", "events", "environments", "references", "applications", "support_inputs", "stanzas", "build_contexts", "units", "artifacts", "derivations", "export_queries"):
                require(not wire[table])
            obligations = keyed(wire["obligations"], lambda row: paths[row["occurrence"]])
            require(set(obligations) == set(facts["blockers"]))
            for obligation in obligations.values():
                require(obligation["kind"] == "AnalysisBlocker" and obligation["reason"] == "unexpanded_extension" and obligation["references"] == [])
            return Accepted(selection, tuple(sorted(decision_fact_id(selection, d) for d in facts["decisions"])))

        source_declarations = keyed([d for d in wire["declarations"] if d["origin"]["kind"] == "source"],
                                    lambda d: paths[d["origin"]["owner"]])
        require(set(source_declarations) == {row[1] for row in facts["declarations"]})
        groups = keyed(wire["binding_groups"], lambda row: paths[row["owner"]])
        require(set(groups) == {row[0] for row in facts["groups"]})
        declarations = {}
        membership = {key: owner for owner, _, members, _ in facts["groups"] for key in members}
        for key, owner, name, token, _descriptor, namespace, name_field, role in facts["declarations"]:
            d = source_declarations[owner]
            declarations[key] = d
            require(d["namespace"] == namespace and d["name"] == name and d["binding_group"] == groups[membership[key]]["id"])
            require(len(d["origin"]["names"]) == 1)
            occurrence = d["origin"]["names"][0]
            require(occurrence["owner"] == nodes[owner]["id"] and address(occurrence["field_path"]) == name_field
                    and occurrence["decoded_name"] == name and span_array(occurrence["span"]) == token)
            require(d["role"] == role and d["declared_type"] == {"kind": "Unannotated"})
        for owner, recursive, members, _scope in facts["groups"]:
            require(groups[owner]["recursive"] == recursive
                    and groups[owner]["declarations"] == [declarations[key]["id"] for key in members])
        scope_by_owner = keyed(wire["scopes"], lambda row: paths[row["introducer"]])
        require(set(scope_by_owner) == {row[2] for row in facts["scopes"]})
        scopes = {row[0]: scope_by_owner[row[2]] for row in facts["scopes"]}
        for key, kind, owner, parent, entry, child_role, exit in facts["scopes"]:
            s = scopes[key]
            require(s["kind"] == kind and paths[s["region"]["entry_node"]] == entry
                    and address(s["region"]["child_role"]) == child_role and paths[s["region"]["exit_node"]] == exit)
            require(s["parent"] == ({"kind": "Root"} if parent is None else {"kind": "Parent", "scope_id": scopes[parent]["id"]}))
        event_rows = keyed(wire["events"], lambda row: (row["scope"], row["ordinal"]))
        bind_events = {}
        used_events = set()
        for key, _, owner, _, _, _, exit in facts["scopes"]:
            events = [(nodes[owner]["id"], {"kind": "Enter", "scope_id": scopes[key]["id"]})]
            owners = [g[0] for g in facts["groups"] if g[3] == key]
            events.extend((nodes[g]["id"], {"kind": "BindGroup", "group_id": groups[g]["id"]}) for g in owners)
            events.append((nodes[exit]["id"], {"kind": "Exit", "scope_id": scopes[key]["id"]}))
            for ordinal, (node, action) in enumerate(events):
                index = (scopes[key]["id"], ordinal)
                require(index in event_rows)
                row = event_rows[index]
                require(row["node"] == node and row["action"] == action)
                used_events.add(index)
                if action["kind"] == "BindGroup":
                    bind_events[owners[ordinal-1]] = row["id"]
        require(set(event_rows) == used_events)
        references = keyed(wire["references"], lambda row: (paths[row["occurrence"]], address(row["occurrence_field"])))
        environments_used = set()
        for decision, owner, token, target, env, _constructor, field, _typed in facts["references"]:
            fact_id = decision_fact_id(selection, decision)
            reference = references.get((owner, field))
            if reference is None:
                return reject("WRONG_REFERENCE_OCCURRENCE", fact_id)
            if reference["namespace"] != declarations[target]["namespace"] or reference["longident"] != {"kind": "Lident", "name": declarations[target]["name"]}:
                return reject("WRONG_REFERENCE_TARGET", fact_id)
            if span_array(reference["token_span"]) != token:
                return reject("WRONG_REFERENCE_OCCURRENCE", fact_id)
            result = reference["result"]
            if result["kind"] != "Bound" or result["target"] != declarations[target]["id"]:
                return reject("WRONG_REFERENCE_TARGET", fact_id)
            actual_env = tables["environments"][reference["environment"]]
            environments_used.add(actual_env["id"])
            ordered_groups = list(dict.fromkeys(membership[key] for key in facts["environments"][env]))
            if (actual_env["context_id"] != context["id"] or actual_env["scope_id"] != scopes[facts["environment_scopes"][env]]["id"]
                or reference["lexical_scope"] != actual_env["scope_id"]
                or actual_env["ordered_delta_ids"] != [bind_events[group] for group in ordered_groups]):
                return reject("WRONG_SCOPE_ENVIRONMENT", fact_id)
            if result["proof"] != [{"kind": "LexicalBinding", "event_id": bind_events[membership[target]], "declaration_id": declarations[target]["id"]}]:
                return reject("WRONG_LOOKUP_PROOF", fact_id)
        require(len(references) == len(facts["references"]) and set(tables["environments"]) == environments_used)
        for table in ("applications", "obligations", "support_inputs", "stanzas", "build_contexts", "units", "artifacts", "derivations", "export_queries"):
            require(not wire[table])
    except (InventoryMismatch, KeyError):
        return reject("SOURCE_FACT_MISMATCH")
    return Accepted(selection, tuple(sorted(decision_fact_id(selection, row[0]) for row in facts["references"])))
