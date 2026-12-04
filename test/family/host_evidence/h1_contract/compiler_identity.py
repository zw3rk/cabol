"""Stable projection of retained compiler identity observations."""


def stable_identity(value):
    if value is None:
        return {"kind": "Unobserved"}

    def project(item):
        if type(item) is dict:
            return {key: project(value) for key, value in item.items() if key != "unique_name_observation"}
        if type(item) is list:
            return [project(value) for value in item]
        return item

    return {"kind": "Type" if "path" in value else "Constructor", **project(value)}


def identity_schema(value):
    from schema import boolean, enum, fields, integer, string, variant
    uid = variant(Predef={"name": string}, Item={"unit": string, "index": integer, "from": enum("interface", "implementation")},
                  CompilationUnit={"name": string}, Internal={})
    ident = fields(name=string, is_predef=boolean, persistent=boolean)

    def path(value):
        variant(Pident={"ident": ident}, Pdot={"prefix": path, "name": string},
                Papply={"functor": path, "argument": path}, Pextra_ty={"observation": string})(value)

    def key(value):
        if value is not None:
            fields(namespace=enum("type", "constructor"), name=string)(value)

    tag = variant(Constant={"index": integer}, Block={"index": integer}, Unboxed={},
                  Extension={"path": path, "constant": boolean})
    def open_count(value):
        if type(value) is not int or value != -1:
            raise ValueError("OPEN_CONSTRUCTOR_COUNT_REQUIRED")

    constructor = dict(parent_path=path, arity=integer, tag=tag, constants=integer, nonconstants=integer,
                       generalized=boolean, private=boolean)
    variant(Unobserved={}, Type={"uid": uid, "path": path, "predefined_key": key,
        "descriptor": variant(Type={"arity": integer, "form": enum("Abstract", "Variant", "Record", "Open")})},
        Constructor={"uid": uid, "parent_uid": uid, "predefined_key": key,
                     "descriptor": variant(Constructor=constructor, ExtensionConstructor={**constructor, "constants": open_count, "nonconstants": open_count})})(value)
