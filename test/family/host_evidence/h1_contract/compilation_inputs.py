"""Bind fresh CMT dependencies to emitted and independently pinned interfaces.

This finite fixture control reads compiler observations only. Null CMI alias
digests remain unloaded dependencies; they do not establish an imported CMI.
The support registry introduces no source declarations or public module views.
"""
import re


def import_digests(rows, *, allow_unloaded=False):
    result = {}
    for row in rows:
        name, digest = row["unit_name"], row["interface_digest"]
        if name in result:
            raise ValueError("DUPLICATE_COMPILER_IMPORT: " + name)
        if not (allow_unloaded and digest is None) and (
            not isinstance(digest, str) or re.fullmatch(r"[0-9a-f]{32}", digest) is None
        ):
            raise ValueError("COMPILER_IMPORT_DIGEST_REQUIRED: " + name)
        result[name] = digest
    return result


def compiled_unit_index(imported, support_units):
    """Close every loaded dependency of the pinned direct and support CMIs."""
    units = {}
    for key, interface in [*imported.items(), *support_units.items()]:
        name = interface["unit_name"]
        if key in support_units and key != name:
            raise ValueError("SUPPORT_UNIT_IDENTITY: " + key)
        if name in units:
            raise ValueError("DUPLICATE_COMPILER_UNIT: " + name)
        imports = import_digests(interface["imports"], allow_unloaded=True)
        if imports.get(name) != interface["interface_digest"] or imports.get(name) is None:
            raise ValueError("CMI_SELF_DIGEST: " + name)
        units[name] = interface
    for name, interface in units.items():
        for dependency, digest in import_digests(interface["imports"], allow_unloaded=True).items():
            if digest is None:
                continue
            if dependency not in units:
                raise ValueError("UNPINNED_COMPILER_IMPORT: " + name + " -> " + dependency)
            if digest != units[dependency]["interface_digest"]:
                raise ValueError("CMI_IMPORT_DIGEST: " + name + " -> " + dependency)
    return units


def validate_compilation_imports(compilation, emitted_interface, units):
    """Check every CMT entry, including self, and the complete emitted CMI set."""
    own_name = emitted_interface["unit_name"]
    if compilation["unit_name"] != own_name or own_name in units:
        raise ValueError("COMPILATION_UNIT_IDENTITY")
    observed = import_digests(compilation["imports"])
    emitted = import_digests(emitted_interface["imports"], allow_unloaded=True)
    if observed.get(own_name) != emitted_interface["interface_digest"] or emitted.get(own_name) != emitted_interface["interface_digest"]:
        raise ValueError("COMPILATION_SELF_DIGEST")
    for name, digest in observed.items():
        if name == own_name:
            continue
        if name not in units:
            raise ValueError("UNPINNED_COMPILER_IMPORT: " + name)
        if digest != units[name]["interface_digest"]:
            raise ValueError("COMPILATION_IMPORT_DIGEST: " + name)
    if observed != {name: digest for name, digest in emitted.items() if digest is not None}:
        raise ValueError("COMPILATION_IMPORT_INVENTORY")
    for name in observed:
        if name == own_name:
            continue
        for dependency, digest in import_digests(units[name]["imports"], allow_unloaded=True).items():
            if digest is not None and observed.get(dependency) != digest:
                raise ValueError("COMPILATION_IMPORT_CLOSURE: " + name + " -> " + dependency)
