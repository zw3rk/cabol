"""Bounded source-control preparation, before candidate construction.

During this package the API is used only by explicit compiler-control tests.
Stage 2 authority/manifest pinning is added after reviewed facts are frozen;
this development control is not a qualifying contract oracle.
"""
import json
from pathlib import Path
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
OCAMLC = Path("/nix/store/g33vax2gr1mai9vlrg2zigd17xzvz4h7-ocaml-5.3.0/bin/ocamlc")


def command(argv, cwd):
    result = subprocess.run([str(x) for x in argv], cwd=cwd, capture_output=True, timeout=10)
    if result.returncode:
        raise ValueError("COMPILER_CONTROL: " + result.stderr.decode(errors="replace"))
    return result.stdout


def compile_probe(scratch):
    scratch = Path(scratch)
    source = scratch / "stage2_probe.ml"
    source.write_bytes((HERE / source.name).read_bytes())
    executable = scratch / "stage2_probe"
    command([OCAMLC, "-w", "-a", "-I", OCAMLC.parent.parent / "lib/ocaml/compiler-libs",
             OCAMLC.parent.parent / "lib/ocaml/compiler-libs/ocamlcommon.cma", source.name,
             "-o", executable.name], scratch)
    return executable


def observe_source(probe, source, scratch):
    directory = Path(tempfile.mkdtemp(prefix=Path(source).stem + "-", dir=scratch))
    materialized = directory / Path(source).name
    materialized.write_bytes(Path(source).read_bytes())
    parsed = json.loads(command([probe, "parse", materialized.name], directory))
    command([OCAMLC, "-w", "-a", "-bin-annot", "-c", materialized.name], directory)
    annotation = ".cmti" if materialized.suffix == ".mli" else ".cmt"
    typed = json.loads(command([probe, "typed", materialized.with_suffix(annotation).name], directory))
    compilation = json.loads(command([probe, "compilation", materialized.with_suffix(annotation).name], directory))
    bindings = json.loads(command([probe, "bindings", materialized.with_suffix(annotation).name], directory))
    return {"parse": parsed, "typed": typed, "compilation": compilation, "bindings": bindings}


def observe_absence(probe, source, scratch):
    directory = Path(tempfile.mkdtemp(prefix=Path(source).stem + "-", dir=scratch))
    materialized = directory / Path(source).name
    materialized.write_bytes(Path(source).read_bytes())
    parsed = json.loads(command([probe, "parse", materialized.name], directory))
    argv = [str(OCAMLC), "-w", "-a", "-color", "never", "-error-style", "short", "-c", materialized.name]
    result = subprocess.run(argv, cwd=directory, capture_output=True, timeout=10)
    if result.returncode != 2:
        raise ValueError("PRECISE_TYPING_REFUSAL_REQUIRED: " + str(result.returncode))
    return {"parse": parsed, "typed": None, "argv": argv, "returncode": result.returncode,
            "stdout": result.stdout.decode(), "stderr": result.stderr.decode()}


def exactly_one(rows, diagnostic):
    if len(rows) != 1:
        raise ValueError(diagnostic + ": " + str(len(rows)))
    return rows[0]


def validate_parse_inventory(parsed):
    if parsed["addressed_coverage"] != parsed["iterator_coverage"]:
        raise ValueError("INDEPENDENT_AST_COVERAGE")


def selected_typed_use(observed, path, constructor, name, typed_constructor, *, field="identifier", multiplicity=1):
    node = exactly_one([row for row in observed["parse"]["nodes"]
                        if row["path"] == path and row["constructor"] == constructor], "SOURCE_SELECTOR")
    occurrence = exactly_one([row for row in observed["parse"]["names"]
                              if row["owner"] == path and row["field"] == field
                              and row["name"] == name and row["role"] == "use"], "SOURCE_SELECTOR")
    matches = [row for row in observed["typed"]
               if row["constructor"] == typed_constructor and row["span"] == node["span"]
               and row["token"] == occurrence["span"] and row["name"] == name]
    if type(multiplicity) is not int or multiplicity < 1 or len(matches) != multiplicity:
        raise ValueError("TYPED_ASSOCIATION: " + str(len(matches)))
    # Some source annotations occur in multiple compiler representations. The
    # raw witness retains every copy. An explicitly reviewed count and complete
    # equality are both required before returning their common observation.
    representations = {json.dumps(row, sort_keys=True, separators=(",", ":")) for row in matches}
    if len(representations) != 1:
        raise ValueError("TYPED_COPIES_DISAGREE")
    common, = representations
    return json.loads(common)


def validate_reviewed_scope(facts, observed):
    """Check manually reviewed use/target/environment anchors against controls.

    This validates trusted witness proposals before any candidate exists. It
    neither emits expected answers nor constructs a candidate certificate.
    """
    validate_parse_inventory(observed["parse"])
    declarations = {row[0]: dict(zip(facts["declaration_columns"], row, strict=True))
                    for row in facts["declarations"]}
    source_name = Path(facts["source"]).name
    names = [{"owner": d["owner"], "field": d["name_field"], "namespace": d["namespace"], "role": "binding",
              "name": d["name"], "span": d["name_span"]} for d in declarations.values()]
    actual = [row for row in observed["parse"]["names"] if row["role"] == "binding"]
    if names != actual:
        raise ValueError("REVIEWED_DECLARATION_INVENTORY")
    if len(facts["groups"]) != len(observed["parse"]["groups"]):
        raise ValueError("REVIEWED_GROUP_INVENTORY")
    for owner, recursive, members, _scope in facts["groups"]:
        group = exactly_one([g for g in observed["parse"]["groups"] if g["owner"] == owner], "REVIEWED_GROUP_SELECTOR")
        actual = [n["owner"] for n in names if any(n["owner"] == p or n["owner"].startswith(p + "/") for p in group["patterns"])
                  or {"owner": n["owner"], "field": n["field"]} in group["names"]]
        if group["recursive"] != recursive or actual != [declarations[key]["owner"] for key in members]:
            raise ValueError("REVIEWED_GROUP_MEMBERS: " + owner)
    for key, kind, introducer, parent, entry, child_role, exit in facts["scopes"]:
        for address in (introducer, entry, exit):
            exactly_one([node for node in observed["parse"]["nodes"] if node["path"] == address], "REVIEWED_SCOPE_SELECTOR")
        if key != "root" and entry != introducer + "/" + child_role:
            raise ValueError("REVIEWED_SCOPE_REGION: " + key)
    for row in facts["references"]:
        decision, owner, token, target, environment, constructor, field, typed_constructor = row
        declaration = declarations[target]
        use = selected_typed_use(observed, owner, constructor, declaration["name"], typed_constructor, field=field)
        if use["namespace"] != declaration["namespace"] or use["token"] != token or use["declaration"] != {"source": source_name, "span": declaration["descriptor_span"]}:
            raise ValueError("REVIEWED_REFERENCE_TARGET: " + decision)
        bindings = [{"kind": declarations[key]["namespace"], "name": declarations[key]["name"], "source": source_name,
                     "span": declarations[key]["descriptor_span"]} for key in facts["environments"][environment]]
        if use["environment"] != [{"kind": "open", "path": "Stdlib"}, *bindings]:
            raise ValueError("REVIEWED_ENVIRONMENT: " + decision)


def validate_import_references(observed, imported, facts):
    """Source occurrences -> CMI alias descriptors -> compiler import digests.

    The finite address registry is manually reviewed. Names never select a
    source occurrence or substitute for the registered CMI signature path.
    """
    validate_parse_inventory(observed["parse"])
    if set(imported) != {row[1] for row in facts["imports"]}:
        raise ValueError("IMPORT_CONTROL_INVENTORY")
    earlier = [{"kind": "open", "path": "Stdlib"}]
    for index, name, compiled, descriptor_path, control_span in facts["imports"]:
        cmi = imported[name]
        if cmi["unit_name"] != compiled:
            raise ValueError("COMPILED_IMPORT_NAME")
        compiled_ref = exactly_one([row for row in observed["compilation"]["imports"]
                                    if row["unit_name"] == compiled], "COMPILER_IMPORT_REQUIRED")
        if compiled_ref["interface_digest"] != cmi["interface_digest"]:
            raise ValueError("COMPILER_IMPORT_DIGEST")
        if descriptor_path is None:
            declaration = {"source": "_none_", "span": [-1,-1,True]}
            typed_path = "Stdlib"
        else:
            descriptor = exactly_one([row for row in imported["Stdlib"]["descriptors"]
                                      if row["path"] == descriptor_path], "IMPORT_ALIAS_ADDRESS")
            if (descriptor["name"], descriptor["namespace"], descriptor["shape"]) != (name, "module", {"kind": "Alias", "path": compiled}):
                raise ValueError("IMPORT_ALIAS_IDENTITY")
            declaration, typed_path = descriptor["origin"], "Stdlib." + name
        for field in ("expression", "type/module"):
            use = selected_typed_use(observed, f"structure/{index}/module/body/{field}", "Pmod_ident", name, "Tmod_ident")
            if use["namespace"] != "module" or use["path"] != typed_path or use["declaration"] != declaration or use["environment"] != earlier:
                raise ValueError("IMPORT_SOURCE_REFERENCE")
        earlier = [*earlier, {"kind": "module", "name": name + "_control", "source": Path(facts["source"]).name, "span": control_span}]


def validate_absence_control(spec, negative, positive):
    """Validate source-addressed diagnostic evidence, never fabricate a CMT."""
    if negative["returncode"] != 2 or negative["stdout"] != "" or negative["stderr"] != spec["diagnostic"] or negative["typed"] is not None:
        raise ValueError("PRECISE_ABSENCE_DIAGNOSTIC")
    for side, observed in (("negative", negative), ("positive", positive)):
        validate_parse_inventory(observed["parse"])
        anchor = spec[side]
        exactly_one([node for node in observed["parse"]["nodes"] if node["path"] == anchor["owner"]
                     and node["constructor"] == anchor["constructor"]], "ABSENCE_SOURCE_ANCHOR")
        exactly_one([name for name in observed["parse"]["names"] if name == {
            "owner": anchor["owner"], "field": anchor["field"], "role": "use", "name": anchor["name"],
            "namespace": anchor["namespace"], "span": anchor["span"]}], "ABSENCE_SOURCE_ANCHOR")
    anchor = spec["positive"]
    use = selected_typed_use(positive, anchor["owner"], anchor["constructor"], anchor["name"], anchor["typed_constructor"], field=anchor["field"])
    if use["namespace"] != anchor["typed_namespace"] or use["declaration"] != {"source": anchor["file"], "span": anchor["descriptor_span"]}:
        raise ValueError("ABSENCE_POSITIVE_DESCRIPTOR")
