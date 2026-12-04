"""Candidate construction for exactly two Stage 1 subjects.

This module may use trusted facts to construct candidates. The independent
oracles never call it or read its output as authority.
"""
import json
from pathlib import Path

from identities import SCHEMA, identity, record
from schema import TABLES, strict_contract
from source_oracle import HERE, ROOT, PIN, load_authority, prepare_controls, sha


def field(name):
    return {"kind": "Field", "name": name}


def element(name, index):
    return {"kind": "Element", "name": name, "index": index}


def location(triple):
    start, end, ghost = triple
    return {"start_byte": start, "end_byte": end, "ghost": ghost}


def make_source_records(authority):
    facts = json.loads(authority.trusted_files[1].data)
    source = authority.source("direct").wire()
    host = record("hosts", source_id=source["id"], kind="implementation")
    nodes, groups, declarations = [], [], []
    for item in facts["parse"]:
        path = [element("structure", item["index"])]
        owner = record("nodes", host=host["id"], path=path, constructor="Pstr_value",
                       span=location(item["structure"]), children=[])
        pattern = record("nodes", host=host["id"], path=path + [element("binding", 0), field("pattern")],
                         constructor="Ppat_var", span=location(item["pattern"]), children=[])
        rhs = record("nodes", host=host["id"], path=path + [element("binding", 0), field("rhs")],
                     constructor=item["constructor"], span=location(item["rhs"]), children=[])
        owner["children"] = [{"edge_path": [element("binding", 0), field(role)], "target": target["id"]}
                             for role, target in (("pattern", pattern), ("rhs", rhs))]
        group = record("binding_groups", owner=owner["id"], recursive=False, declarations=[])
        declaration = record("declarations", namespace="value", name=item["name"],
                             origin={"kind": "source", "owner": pattern["id"], "names": [{
                                 "owner": pattern["id"], "field_path": [field("name")],
                                 "span": location(item["name_span"]), "decoded_name": item["name"]}]},
                             binding_group=group["id"], role="let", declared_type={"kind": "Int"})
        group["declarations"] = [declaration["id"]]
        nodes.extend([owner, pattern, rhs])
        groups.append(group)
        declarations.append(declaration)
    scope = record("scopes", kind="compilation_unit", parent={"kind": "Root"},
                   introducer=nodes[0]["id"], region={"entry_node": nodes[0]["id"],
                                                    "child_role": [], "exit_node": nodes[6]["id"]})
    events = [record("events", node=nodes[i * 3]["id"], scope=scope["id"], ordinal=i,
                     action={"kind": "BindGroup", "group_id": group["id"]}) for i, group in enumerate(groups)]
    context = record("contexts", kind="StandaloneSource", host=host["id"], toolchain_id=authority.toolchain_ref)
    env = record("environments", context_id=context["id"], scope_id=scope["id"],
                 ordered_delta_ids=[event["id"] for event in events[:2]])
    reference = record("references", occurrence=nodes[8]["id"], occurrence_field=[field("identifier")],
                       token_span=location(facts["parse"][2]["token"]), longident={"kind": "Lident", "name": "direct"},
                       namespace="value", lexical_scope=scope["id"], environment=env["id"],
                       result={"kind": "Bound", "target": declarations[0]["id"], "proof": [{
                           "kind": "LexicalBinding", "event_id": events[0]["id"], "declaration_id": declarations[0]["id"]}]})
    return {"hosts": [host], "nodes": nodes, "binding_groups": groups, "declarations": declarations,
            "scopes": [scope], "events": events, "contexts": [context], "environments": [env], "references": [reference]}


def subject_ids(authority):
    return {"source": authority.config()["subjects"][0]["subject_id"],
            "dune": authority.config()["subjects"][1]["subject_id"]}


def make_honest_certificate(authority, observations, reviewed_witnesses):
    if observations.authority_ref != authority.authority_ref:
        raise ValueError("OBSERVATION_AUTHORITY_MISMATCH")
    if reviewed_witnesses != json.loads(authority.trusted_files[2].data):
        raise ValueError("REVIEWED_WITNESS_MISMATCH")
    wire = {"schema": SCHEMA, "authority_ref": authority.authority_ref,
            "toolchain_ref": authority.toolchain_ref, **{table: [] for table in TABLES}}
    wire["physical_sources"] = [source.wire() for source in authority.sources]
    wire.update(make_source_records(authority))
    wire["support_inputs"] = [record("support_inputs", source_id=source.wire()["id"], role=source.role,
                                     workspace_mount_path=source.mount) for source in authority.sources]
    build = record("build_contexts", workspace_inputs=[support["id"] for support in wire["support_inputs"]
                                                        if support["workspace_mount_path"].startswith("project/")],
                   context_name="default", profile="dev", toolchain_id=authority.toolchain_ref)
    wire["build_contexts"] = [build]
    for item in json.loads(observations.dune):
        physical = next(source for source in authority.sources if source.repo_path == item["source"])
        dune_source = next(source for source in authority.sources if source.repo_path == item["stanza"])
        support = next(row for row in wire["support_inputs"] if row["source_id"] == dune_source.wire()["id"])
        sf = item["stanza_facts"]
        stanza = record("stanzas", input_id=support["id"], sexp_path=sf["sexp_path"], span=sf["span"],
                        constructor="library", fields_digest=identity("stanza_fields", sf))
        source_artifact = record("artifacts", logical_root="source", relative_path=physical.mount,
                                 bytes=len(physical.data), sha256=sha(physical.data), mode=physical.git_mode,
                                 origin={"kind": "Physical", "source_id": physical.wire()["id"]})
        captured = observations.output(item["output"])
        output = record("artifacts", logical_root="build", relative_path=item["dune_output"],
                        bytes=len(captured.data), sha256=sha(captured.data), mode=captured.mode,
                        origin={"kind": "Compiled", "stanza_id": stanza["id"], "source_id": physical.wire()["id"]})
        unit = record("units", build_context_id=build["id"], owning_stanza=stanza["id"],
                      compilation_group={"kind": "Library", "name": item["library_name"]},
                      source_unit_name=item["source_unit_name"], compiled_unit_name=item["compiled_unit_name"],
                      implementation_artifact=source_artifact["id"], output_artifact=output["id"],
                      interface={"kind": "NoInterface"}, library_name=item["library_name"],
                      public_library_name={"kind": "NoPublicName"}, wrapped=sf["wrapped"], private_module=False,
                      internal_visibility="library")
        wire["stanzas"].append(stanza)
        wire["artifacts"].extend([source_artifact, output])
        wire["units"].append(unit)
        wire["contexts"].append(record("contexts", kind="DuneUnit", unit_id=unit["id"]))
    certificate = strict_contract(wire)
    if make_source_records(authority)["references"][0]["id"] != subject_ids(authority)["source"]:
        raise ValueError("FROZEN_SUBJECT_ID_MISMATCH")
    return certificate
