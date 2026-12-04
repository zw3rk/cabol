"""Reviewed compiler-origin associations, separate from source binding events.

This module never builds a certificate or a source declaration. Its source
associations are exact manually reviewed Parsetree addresses. Compiler copies
and generated entries retain their full ordered observations and origins.
"""
from pathlib import Path

from stage2_controls import exactly_one, selected_typed_use, validate_parse_inventory


def validate_compiler_environments(facts, observed):
    validate_parse_inventory(observed["parse"])
    parsed = observed["parse"]

    def name_at(owner, field):
        return exactly_one([row for row in parsed["names"] if row["owner"] == owner and row["field"] == field
                            and row["role"] == "binding"], "COMPILER_ORIGIN_SOURCE_ADDRESS")

    def descriptor_span(descriptor):
        if descriptor["kind"] == "Name":
            return name_at(descriptor["owner"], descriptor["field"])["span"]
        if descriptor["kind"] == "Node":
            return exactly_one([row for row in parsed["nodes"] if row["path"] == descriptor["path"]],
                               "COMPILER_ORIGIN_SOURCE_ADDRESS")["span"]
        raise ValueError("COMPILER_ORIGIN_KIND")

    environments = {}
    repeated_source = False
    for key, entries in facts["environments"].items():
        rows = []
        source_occurrences = set()
        for entry in entries:
            kind = entry["kind"]
            if kind == "ImplicitOpen":
                observation = {"kind":"open", "path":entry["path"]}
            elif kind == "CompilerCopy":
                index = entry["source_entry"]
                if type(index) is not int or not 0 <= index < len(rows) or rows[index]["kind"] != "Source":
                    raise ValueError("COMPILER_COPY_SOURCE_REQUIRED")
                observation = rows[index]["observation"]
            elif kind in ("Source", "CompilerGenerated"):
                origin = facts["bindings"][entry["binding"]] if kind == "Source" else entry
                if kind == "Source":
                    name = name_at(origin["owner"], origin["field"])
                    # Witness keys do not define distinct source occurrences.
                    # Repeated compiler entries must point back to the first
                    # source association through an explicit CompilerCopy.
                    occurrence = (origin["owner"], origin["field"])
                    if occurrence in source_occurrences:
                        repeated_source = True
                    source_occurrences.add(occurrence)
                    namespace, text = name["namespace"], name["name"]
                else:
                    namespace, text = entry["namespace"], entry["name"]
                position = descriptor_span(origin["descriptor"])
                if kind == "CompilerGenerated" and any(row["role"] == "binding" and row["namespace"] == namespace
                    and row["name"] == text and row["span"] == position for row in parsed["names"]):
                    raise ValueError("SOURCE_BINDING_IS_NOT_COMPILER_GENERATED")
                observation = {"kind":namespace, "name":text, "source":Path(facts["source"]).name, "span":position}
            else:
                raise ValueError("COMPILER_ORIGIN_KIND")
            rows.append({**entry, "observation":observation})
        environments[key] = rows
    for decision, owner, constructor, field, name, typed, multiplicity, environment in facts["selections"]:
        use = selected_typed_use(observed, owner, constructor, name, typed, field=field, multiplicity=multiplicity)
        if use["environment"] != [row["observation"] for row in environments[environment]]:
            raise ValueError("COMPILER_ENVIRONMENT_ORIGIN: " + decision)
    if repeated_source:
        raise ValueError("COMPILER_COPY_REQUIRED")
    return environments
