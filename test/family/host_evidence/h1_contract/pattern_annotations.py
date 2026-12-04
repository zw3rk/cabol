"""Source annotation associations; never distribute a composite type to binders."""
from identities import canonical


def source_annotations(parsed):
    nodes = {n["path"]: n for n in parsed["nodes"]}
    names = [n for n in parsed["names"] if n["role"] == "binding"]
    result = {(n["owner"], n["field"]): None for n in names}

    def whole_value(path):
        """Only these binders denote the entire annotated pattern value."""
        kind = nodes[path]["constructor"]
        own = [(n["owner"], n["field"]) for n in names if n["owner"] == path and
               ((kind == "Ppat_var" and n["namespace"] == "value") or
                (kind == "Ppat_unpack" and n["namespace"] == "module") or
                (kind == "Ppat_alias" and n["field"] == "alias"))]
        if kind in ("Ppat_alias", "Ppat_constraint", "Ppat_open"):
            return own + whole_value(path + "/pattern")
        if kind == "Ppat_or":
            return whole_value(path + "/left") + whole_value(path + "/right")
        return own

    # Nearest explicit constraints win. All source type nodes remain present;
    # a declaration's Annotation names one actual annotation, not an inferred
    # component type or a synthesized combination of annotations.
    for path in sorted(nodes, key=lambda p: (-len(p.split("/")), p)):
        kind = nodes[path]["constructor"]
        target = None
        bindings = []
        if kind == "Ppat_constraint":
            target, bindings = path + "/type", whole_value(path + "/pattern")
        elif kind == "value_binding":
            target = next((path + suffix for suffix in ("/constraint/type", "/constraint/coercion")
                           if path + suffix in nodes), None)
            bindings = whole_value(path + "/pattern")
        elif kind in ("value_description", "label_declaration"):
            target = path + "/type"
            bindings = [(n["owner"], n["field"]) for n in names if n["owner"] == path and n["field"] == "name"]
        if target is not None:
            node = nodes[target]
            if not node["constructor"].startswith("Ptyp_"):
                raise ValueError("PATTERN_ANNOTATION_TYPE_NODE")
            annotation = {"owner": target, "constructor": node["constructor"], "span": node["span"]}
            for binding in bindings:
                if result[binding] is None:
                    result[binding] = annotation
    return result


def declaration_annotation(declaration, associations):
    annotations = {canonical(value): value for name in declaration["names"]
                   if (value := associations[(name["owner"], name["field"])]) is not None}
    # The current finite sources have at most one distinct annotation per
    # logical binding. Do not fabricate a combined node for another source.
    if len(annotations) > 1:
        raise ValueError("PATTERN_MULTIPLE_ANNOTATIONS")
    return next(iter(annotations.values()), None)
