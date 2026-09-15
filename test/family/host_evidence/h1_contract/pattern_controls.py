"""Finite source-pattern witness checks against separately retained compiler data."""
from pathlib import Path
from identities import canonical
from compiler_identity import stable_identity
from stage2_controls import selected_typed_use, validate_parse_inventory


def under(path, root):
    return path == root or path.startswith(root + "/")


def require(condition, code):
    if not condition:
        raise ValueError(code)


def validate_pattern_facts(facts, observed, imports):
    parsed = observed["parse"]
    validate_parse_inventory(parsed)
    require(facts["raw_names"] == parsed["names"] and facts["raw_groups"] == parsed["groups"], "PATTERN_SOURCE_INVENTORY")
    nodes = {row["path"]: row for row in parsed["nodes"]}
    declarations = {row["key"]: row for row in facts["declarations"]}
    from pattern_annotations import source_annotations, declaration_annotation
    annotations = source_annotations(parsed)
    for declaration in declarations.values():
        require(declaration["annotation"] == declaration_annotation(declaration, annotations), "PATTERN_ANNOTATION_ASSOCIATION")
    groups = {row["owner"]: row for row in facts["groups"]}
    source = Path(facts["source"]).name
    names = [name for row in declarations.values() for name in row["names"]]
    require(sorted(map(canonical, names)) == sorted(canonical(n) for n in parsed["names"] if n["role"] == "binding"),
            "PATTERN_BINDING_OCCURRENCE_INVENTORY")
    patterns = {row["owner"]: row for row in facts["patterns"]}
    require(set(patterns) == {path for path, row in nodes.items() if row["constructor"].startswith("Ppat_")}, "PATTERN_CONSTRUCTOR_INVENTORY")
    selections = {(r["owner"], r["field"]) for r in facts["references"]}
    exclusions = {(r["occurrence"]["owner"], r["occurrence"]["field"]) for r in facts["exclusions"]}
    all_uses = {(n["owner"], n["field"]) for n in parsed["names"] if n["role"] == "use"}
    require(not selections & exclusions and selections | exclusions == all_uses, "PATTERN_REFERENCE_COVERAGE")
    require(all((n["owner"], n["field"]) in selections for n in parsed["names"] if n["role"] == "use" and
                any(under(n["owner"], path) for path in patterns)), "PATTERN_CONTAINED_REFERENCE_REQUIRED")
    for path, row in patterns.items():
        expected = [{"key": d["key"], "name": n} for d in declarations.values() for n in d["names"] if under(n["owner"], path)]
        require(row == {"owner": path, "constructor": nodes[path]["constructor"], "span": nodes[path]["span"], "occurrences": expected},
                "PATTERN_BINDER_DECISION")
    # The compiler's complete Ident.same partition includes unused pattern
    # binders. Typed copies remain observations; duplicate source positions are
    # normalized only inside their actual compiler identity group.
    compiler_groups = sorted(tuple(sorted({canonical(n) for n in row})) for row in observed["bindings"])
    expected_groups = []
    for d in declarations.values():
        require(d["key"] in groups[d["group"]]["members"], "PATTERN_GROUP_MEMBERS")
        if all(nodes[n["owner"]]["constructor"].startswith("Ppat_") for n in d["names"]):
            expected_groups.append(tuple(sorted(canonical({"namespace": n["namespace"], "name": n["name"], "source": source, "span": n["span"]}) for n in d["names"])))
        if len(d["names"]) > 1:
            require(nodes[d["owner"]]["constructor"] == "Ppat_or" and
                    all(under(n["owner"], d["owner"]) for n in d["names"]), "PATTERN_LOGICAL_GROUP_OWNER")
    require(sorted(expected_groups) == compiler_groups, "PATTERN_COMPILER_BINDING_PARTITION")
    for raw in parsed["groups"]:
        require(raw["owner"] in groups and groups[raw["owner"]]["recursive"] == raw["recursive"], "PATTERN_SOURCE_GROUP")
        actual = {d["key"] for d in declarations.values() if any(under(n["owner"], p) for n in d["names"] for p in raw["patterns"])
                  or any({"owner": n["owner"], "field": n["field"]} in raw["names"] for n in d["names"])}
        enrolled = set(groups[raw["owner"]]["members"])
        # Existential types enter while the argument pattern is typed, before
        # the parameter value group. Its distinct group is source-addressed.
        for key in actual - enrolled:
            d = declarations[key]
            require(d["role"] == "existential" and d["group"] == d["owner"], "PATTERN_SOURCE_GROUP")
        require(enrolled <= actual, "PATTERN_SOURCE_GROUP")
    for scope in facts["scopes"]:
        require(all(scope[x] in nodes for x in ("owner", "entry", "exit")), "PATTERN_SCOPE_ADDRESS")
        if scope["key"] != "root":
            require(scope["entry"] == scope["owner"] + ("/" + scope["child_role"] if scope["child_role"] else ""), "PATTERN_SCOPE_REGION")

    def source_matches(d, row):
        allowed = [n["span"] for n in d["names"]] + [nodes[n["owner"]]["span"] for n in d["names"]]
        if nodes[d["group"]]["constructor"] == "Pexp_for":
            allowed.append(nodes[d["group"]]["span"])
        return row["source"] == source and row["span"] in allowed and any(
            row["kind"] == n["namespace"] and row["name"] == n["name"] for n in d["names"])

    for r in facts["references"]:
        use = selected_typed_use(observed, r["owner"], r["constructor"], r["name"], r["typed_constructor"], field=r["field"], multiplicity=r["multiplicity"])
        require(use["namespace"] == r["namespace"] and use["token"] == r["token"] and
                use["declaration"] == r["descriptor"] and stable_identity(use["identity"]) == r["typed_identity"] and
                use["binding_occurrences"] == r["binding_occurrences"], "PATTERN_TYPED_ASSOCIATION")
        require(use["environment"] == [entry["observation"] for entry in r["environment"]], "PATTERN_COMPILER_ENVIRONMENT")
        target = r["target"]
        if target["kind"] == "source":
            d = declarations[target["key"]]
            if use["binding_occurrences"]:
                expected = [{"namespace": n["namespace"], "name": n["name"], "source": source, "span": n["span"]} for n in d["names"]]
                require(use["binding_occurrences"] == expected, "PATTERN_TYPED_TARGET")
            else:
                require(source_matches(d, {"kind": use["namespace"], "name": use["name"], **use["declaration"]}), "PATTERN_TYPED_TARGET")
        elif target["kind"] == "predefined":
            require(use["identity"] is not None and use["identity"]["predefined_key"] == target["key"] and
                    use["identity"]["uid"] == {"kind": "Predef", "name": target["key"]["name"]}, "PATTERN_PREDEFINED_TARGET")
        elif target["kind"] == "imported":
            descriptor, = [d for d in imports[target["import_name"]]["descriptors"] if d["path"] == target["path"]]
            if use["identity"] is not None:
                require(descriptor["identity"] is not None and use["identity"]["uid"] == descriptor["identity"]["uid"], "PATTERN_IMPORTED_TARGET")
                if "parent_uid" in use["identity"]:
                    require(use["identity"]["parent_uid"] == descriptor["identity"]["parent_uid"], "PATTERN_IMPORTED_PARENT")
            else:
                require(descriptor["origin"] == use["declaration"] and descriptor["namespace"] == use["namespace"] and descriptor["name"] == use["name"], "PATTERN_IMPORTED_TARGET")
        else:
            raise ValueError("PATTERN_TARGET_KIND")
        events = []
        seen = set()
        for index, entry in enumerate(r["environment"]):
            kind, observation = entry["kind"], entry["observation"]
            if kind == "ImplicitOpen":
                require(observation == {"kind": "open", "path": "Stdlib"}, "PATTERN_COMPILATION_TAIL")
                continue
            if kind == "CompilerCopy":
                prior = entry["source_entry"]
                require(type(prior) is int and 0 <= prior < index and r["environment"][prior]["kind"] == "Source" and
                        observation == r["environment"][prior]["observation"], "PATTERN_COMPILER_COPY")
                continue
            if kind == "Source":
                require(entry["key"] not in seen and source_matches(declarations[entry["key"]], observation), "PATTERN_SOURCE_ENVIRONMENT")
                seen.add(entry["key"])
                event = ["group", declarations[entry["key"]]["group"]]
            elif kind == "Open":
                require(under(r["owner"], entry["owner"]) and observation == {"kind": "open", "path": "Stdlib.List"}, "PATTERN_OPEN_ENVIRONMENT")
                event = ["open", entry["owner"]]
            elif kind == "CompilerGenerated":
                require(observation["span"] == nodes[entry["owner"]]["span"] and observation["source"] == source and
                        not any(source_matches(d, observation) for d in declarations.values()), "PATTERN_COMPILER_GENERATED")
                continue
            else:
                raise ValueError("PATTERN_ENVIRONMENT_ORIGIN")
            if event not in events:
                events.append(event)
        require(events == r["events"], "PATTERN_EVENT_TRACE")
        if target["kind"] == "source":
            require(["group", declarations[target["key"]]["group"]] in events, "PATTERN_TARGET_NOT_IN_ENVIRONMENT")
