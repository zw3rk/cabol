"""Actual collision fixtures and fresh Dune/CMI ownership observations.

Stage 1 admits exactly two literal library stanzas as controls, with collision A
as the selected subject. B supplies a real alternate owner for the one-fact
attack. This is neither a general Dune parser nor an installed-client contract.
"""
import json
import re
from pathlib import Path

from identities import canonical, identity
from checker_contract import Accepted, Rejected


def stanza_facts(source):
    # Exact finite grammar, fully anchored. Whitespace is observed in the span;
    # only these reviewed bytes may establish ownership in this Stage 1 profile.
    text = source.data.decode("ascii")
    match = re.fullmatch(r"\(library \(name (collision_[ab])\) (\(wrapped false\) )?\(modules a\)\)\n", text)
    if not match:
        raise ValueError("UNREGISTERED_DUNE_SYNTAX")
    name, unwrapped = match.groups()
    return {"name": name, "wrapped": not bool(unwrapped), "modules": ["a"],
            "sexp_path": [0], "span": {"start_byte": 0, "end_byte": len(source.data) - 1, "ghost": False}}


def observe_dune(authority, scratch, run):
    dune, objinfo = authority.tool("dune"), authority.tool("ocamlobjinfo")
    project = scratch / "project"
    run([dune, "build", "--root", project, "--no-config", "--profile", "dev", "-j1",
         "dir_collision_a/collision_a.cma", "dir_collision_b/collision_b.cma"], project, 60)
    rules = run([dune, "rules", "--root", project, "--no-config", "-j1",
                 "dir_collision_a/.collision_a.objs/byte/collision_a__A.cmi",
                 "dir_collision_b/.collision_b.objs/byte/a.cmi"], project, 60)
    printenv = run([dune, "printenv", "--root", project, "--no-config", "--profile", "dev",
                    "dir_collision_a"], project, 60)
    (scratch / "dune-rules.sexp").write_bytes(rules)
    (scratch / "dune-printenv.sexp").write_bytes(printenv)
    result = []
    for suffix, output in (("a", "collision_a__A.cmi"), ("b", "a.cmi")):
        relative = f"project/_build/default/dir_collision_{suffix}/.collision_{suffix}.objs/byte/{output}"
        raw = run([objinfo, scratch / relative], project)
        names = re.findall(rb"^Unit name: (\S+)$", raw, re.MULTILINE)
        if len(names) != 1:
            raise ValueError("CMI_UNIT_OBSERVATION_REQUIRED")
        unit_name = names[0].decode("ascii")
        expected_name = "Collision_a__A" if suffix == "a" else "A"
        if unit_name != expected_name:
            raise ValueError("COMPILED_UNIT_CONTROL_CONTRADICTION")
        physical = authority.source("collision_" + suffix)
        stanza = authority.source("dune_" + suffix)
        output_path = "_build/default/dir_collision_" + suffix + "/.collision_" + suffix + ".objs/byte/" + output
        # Dune copied this exact physical source into this target's directory.
        built_source = project / "_build/default" / f"dir_collision_{suffix}/a.ml"
        if built_source.read_bytes() != physical.data:
            raise ValueError("DUNE_SOURCE_COPY_MISMATCH")
        if output.encode() not in rules or f"dir_collision_{suffix}/a.ml".encode() not in rules:
            raise ValueError("DUNE_RULE_SOURCE_OBSERVATION_REQUIRED")
        result.append({"source": physical.repo_path, "stanza": stanza.repo_path,
                       "stanza_facts": stanza_facts(stanza), "source_unit_name": "A",
                       "compiled_unit_name": unit_name, "library_name": "collision_" + suffix,
                       "output": relative, "dune_output": output_path})
    return result


def check_dune(authority, observations, cert, selection):
    from source_oracle import integrity_error, sha
    subjects = authority.config()["subjects"]
    subject = subjects[1]
    if type(selection) is not str or selection != subject["subject_id"]:
        return Rejected("selection", "UNREGISTERED_FIXTURE", selection, selection)
    fact = subject["fact_id"]
    error = integrity_error(authority, observations)
    if error:
        return Rejected("authority", error, selection, fact)
    wire = cert.wire()
    if wire["authority_ref"] != authority.authority_ref or wire["toolchain_ref"] != authority.toolchain_ref:
        return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
    sources = {row["id"]: row for row in wire["physical_sources"]}
    artifacts = {row["id"]: row for row in wire["artifacts"]}
    supports = {row["id"]: row for row in wire["support_inputs"]}
    stanzas = {row["id"]: row for row in wire["stanzas"]}
    # Inventory is exact for both physically observed control units, not just
    # the selected row. Removing B cannot turn it into an unauthenticated label.
    observed = json.loads(observations.dune)
    if len(wire["units"]) != len(observed):
        return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
    for item in observed:
        units = [unit for unit in wire["units"]
                 if sources[artifacts[unit["implementation_artifact"]]["origin"]["source_id"]]["repo_path"] == item["source"]]
        if len(units) != 1:
            return Rejected("semantic", "WRONG_UNIT_OWNER", selection, fact)
        unit = units[0]
        stanza = stanzas[unit["owning_stanza"]]
        support = supports[stanza["input_id"]]
        owning_path = sources[support["source_id"]]["repo_path"]
        if owning_path != item["stanza"]:
            return Rejected("semantic", "WRONG_UNIT_OWNER", selection, fact)
        sf = item["stanza_facts"]
        if stanza["span"] != sf["span"] or stanza["sexp_path"] != sf["sexp_path"] or stanza["fields_digest"] != identity("stanza_fields", sf):
            return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
        output = artifacts[unit["output_artifact"]]
        physical = next(source for source in authority.sources if source.repo_path == item["source"])
        captured = observations.output(item["output"])
        if unit["compilation_group"] != {"kind": "Library", "name": item["library_name"]}:
            return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
        if unit["source_unit_name"] != item["source_unit_name"] or unit["compiled_unit_name"] != item["compiled_unit_name"] or unit["library_name"] != item["library_name"] or unit["wrapped"] != sf["wrapped"]:
            return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
        if {"logical_root": output["logical_root"], "relative_path": output["relative_path"],
            "bytes": output["bytes"], "sha256": output["sha256"], "mode": output["mode"]} != {
                "logical_root": "build", "relative_path": item["dune_output"],
                "bytes": len(captured.data), "sha256": sha(captured.data), "mode": captured.mode}:
            return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
        if output["origin"] != {"kind": "Compiled", "stanza_id": stanza["id"], "source_id": physical.wire()["id"]}:
            return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
        if unit["interface"] != {"kind": "NoInterface"} or unit["public_library_name"] != {"kind": "NoPublicName"} or unit["private_module"] or unit["internal_visibility"] != "library":
            return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
    from authority_inventory import check_common_inventory
    if not check_common_inventory(authority, observations, cert):
        return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, fact)
    return Accepted(selection, (fact,))
