"""Independent inventory checks for the authority-backed Stage 1 graph."""
from identities import identity, record


def check_common_inventory(authority, observations, cert):
    wire = cert.wire()
    if sorted(wire["physical_sources"], key=lambda row: row["id"]) != sorted(
            [source.wire() for source in authority.sources], key=lambda row: row["id"]):
        return False
    # A support input is exactly an authenticated source plus a frozen mount.
    expected_supports = [record("support_inputs", source_id=source.wire()["id"], role=source.role,
                                workspace_mount_path=source.mount) for source in authority.sources]
    if sorted(wire["support_inputs"], key=lambda row: row["id"]) != sorted(expected_supports, key=lambda row: row["id"]):
        return False
    expected_build = record("build_contexts", workspace_inputs=[row["id"] for row in expected_supports
                                                               if row["workspace_mount_path"].startswith("project/")],
                            context_name="default", profile="dev", toolchain_id=authority.toolchain_ref)
    if wire["build_contexts"] != [expected_build]:
        return False
    if any(unit["build_context_id"] != expected_build["id"] for unit in wire["units"]):
        return False
    contexts = [row for row in wire["contexts"] if row["kind"] == "DuneUnit"]
    if sorted(row["unit_id"] for row in contexts) != sorted(row["id"] for row in wire["units"]):
        return False
    source_contexts = [row for row in wire["contexts"] if row["kind"] == "StandaloneSource"]
    if len(source_contexts) != 1 or source_contexts[0]["toolchain_id"] != authority.toolchain_ref:
        return False
    if len(wire["stanzas"]) != 2 or len(wire["artifacts"]) != 4:
        return False
    for library_name in ("collision_a", "collision_b"):
        source = authority.source(library_name)
        artifacts = [row for row in wire["artifacts"] if row["origin"] == {"kind": "Physical", "source_id": source.wire()["id"]}]
        if len(artifacts) != 1:
            return False
        artifact = artifacts[0]
        units = [unit for unit in wire["units"] if unit["library_name"] == library_name]
        if len(units) != 1 or units[0]["implementation_artifact"] != artifact["id"]:
            return False
        if (artifact["logical_root"], artifact["relative_path"], artifact["bytes"], artifact["sha256"], artifact["mode"]) != (
                "source", source.mount, len(source.data), source.wire()["sha256"], source.git_mode):
            return False
    return True
