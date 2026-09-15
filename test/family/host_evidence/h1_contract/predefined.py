"""Exact compiler catalogue facts; names and runtime tags never select uses."""
import json
from identities import canonical
from source_oracle import sha

TYPE_NAMES = ("array", "bool", "char", "exn", "eff", "continuation", "extension_constructor", "float",
              "floatarray", "int", "int32", "int64", "lazy_t", "list", "nativeint", "option", "string", "bytes", "unit")
CONSTRUCTOR_NAMES = ("false", "true", "[]", "::", "None", "Some", "()")
EXCEPTION_NAMES = ("Assert_failure", "Division_by_zero", "End_of_file", "Failure", "Invalid_argument", "Match_failure",
    "Not_found", "Out_of_memory", "Stack_overflow", "Sys_blocked_io", "Sys_error", "Undefined_recursive_module", "Continuation_already_taken")
UNLOCATED = {"source": "_none_", "span": [-1, -1, True]}


def catalogue_facts(raw):
    """Remove allocation observations while retaining exact descriptor facts."""
    expected = {("type", n): "Type" for n in TYPE_NAMES}
    expected.update({("constructor", n): "Constructor" for n in CONSTRUCTOR_NAMES})
    expected.update({("constructor", n): "Exception" for n in EXCEPTION_NAMES})
    actual = {}
    for row in json.loads(raw):
        key = row["key"]
        pair = (key["namespace"], key["name"])
        if pair in actual or pair not in expected or row["descriptor"]["kind"] != expected[pair]:
            raise ValueError("PREDEFINED_CATALOGUE_INVENTORY")
        ident = row["ident"]
        if (ident["name"] != key["name"] or ident["is_predef"] is not True or ident["persistent"] is not False
            or row["uid"] != {"kind": "Predef", "name": key["name"]} or row["location"] != UNLOCATED):
            raise ValueError("PREDEFINED_CATALOGUE_IDENTITY")
        descriptor = json.loads(canonical(row["descriptor"]))

        def identifier(path, namespace):
            if path["kind"] != "Pident" or path["ident"]["is_predef"] is not True or path["ident"]["persistent"] is not False:
                raise ValueError("PREDEFINED_CATALOGUE_PARENT")
            name = path["ident"]["name"]
            if (namespace, name) not in expected:
                raise ValueError("PREDEFINED_CATALOGUE_PARENT")
            return {"namespace": namespace, "name": name, "uid": {"kind": "Predef", "name": name}}

        if descriptor["kind"] != "Type":
            descriptor["parent"] = identifier(descriptor.pop("parent_path"), "type")
            if descriptor["tag"]["kind"] == "Extension":
                descriptor["tag"]["extension"] = identifier(descriptor["tag"].pop("path"), "constructor")
        actual[pair] = {"key": key, "uid": row["uid"], "location": row["location"], "descriptor": descriptor}
    if set(actual) != set(expected):
        raise ValueError("PREDEFINED_CATALOGUE_INVENTORY")
    return [actual[key] for key in sorted(actual)]


def declaration_fields(authority, raw, fact):
    key = fact["key"]
    return dict(namespace=key["namespace"], name=key["name"],
        origin={"kind": "compiler_predefined", "toolchain_id": authority.toolchain_ref, "catalogue_digest": sha(raw), **fact},
        binding_group={"kind": "NoSourceGroup"}, role=key["namespace"],
        declared_type={"kind": "CompilerPredefinedDescriptor", "toolchain_id": authority.toolchain_ref,
                       "catalogue_digest": sha(raw), "key": key})


def validate_declarations(authority, raw, declarations):
    facts = catalogue_facts(raw)
    actual = [row for row in declarations if row["origin"]["kind"] == "compiler_predefined"]
    by_key = {(row["namespace"], row["name"]): row for row in actual}
    if len(by_key) != len(actual) or set(by_key) != {(f["key"]["namespace"], f["key"]["name"]) for f in facts}:
        raise ValueError("PREDEFINED_DECLARATION_INVENTORY")
    # Independent comparison: do not call candidate declaration_fields here.
    for fact in facts:
        row = by_key[(fact["key"]["namespace"], fact["key"]["name"])]
        if row["origin"] != {"kind": "compiler_predefined", "toolchain_id": authority.toolchain_ref,
                             "catalogue_digest": sha(raw), **fact}:
            raise ValueError("PREDEFINED_DESCRIPTOR_IDENTITY")
        if (row["binding_group"] != {"kind": "NoSourceGroup"} or row["role"] != fact["key"]["namespace"]
            or row["declared_type"] != {"kind": "CompilerPredefinedDescriptor", "toolchain_id": authority.toolchain_ref,
                                       "catalogue_digest": sha(raw), "key": fact["key"]}):
            raise ValueError("PREDEFINED_DECLARATION_ORIGIN")


def schema_variants(ref):
    from schema import boolean, digest, enum, fields, integer, string, variant
    key = fields(namespace=enum("type", "constructor"), name=string)
    uid = variant(Predef={"name": string})
    identifier = fields(namespace=enum("type", "constructor"), name=string, uid=uid)

    def unlocated(value):
        if value != UNLOCATED or type(value["span"][0]) is not int or type(value["span"][1]) is not int or value["span"][2] is not True:
            raise ValueError("PREDEFINED_UNLOCATED_REQUIRED")

    tag = variant(Constant={"index": integer}, Block={"index": integer}, Unboxed={},
                  Extension={"extension": identifier, "constant": boolean})
    def open_count(value):
        if type(value) is not int or value != -1:
            raise ValueError("OPEN_CONSTRUCTOR_COUNT_REQUIRED")

    constructor = dict(parent=identifier, arity=integer, tag=tag, constants=integer,
                       nonconstants=integer, generalized=boolean, private=boolean)
    origin = dict(toolchain_id=digest, catalogue_digest=digest, key=key, uid=uid, location=unlocated,
        descriptor=variant(Type={"arity": integer, "form": enum("Abstract", "Variant", "Record", "Open")},
                           Constructor=constructor, Exception={**constructor, "constants": open_count, "nonconstants": open_count}))
    declared = dict(toolchain_id=digest, catalogue_digest=digest, key=key)
    proof = dict(context_id=ref("contexts"), declaration_id=ref("declarations"), descriptor_key=key)
    return origin, declared, proof
