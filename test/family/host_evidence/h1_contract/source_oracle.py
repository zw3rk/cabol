"""Independent source-addressed checks for selected fixture facts."""
from pathlib import Path
import hashlib, json
from checker_contract import Accepted, Rejected
def load_authority(repo, pin, fixture_manifest):
    manifest = json.loads(Path(fixture_manifest).read_text())
    return {"repo": Path(repo).resolve(), "pin": pin, "fixtures": manifest}
def prepare_controls(authority, scratch):
    observations = {}
    for name, relative in authority["fixtures"]["sources"].items():
        path = authority["repo"] / relative
        data = path.read_bytes()
        observations[name] = {"path": str(path), "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest()}
    return observations
def check_source(authority, observations, cert, selection):
    if selection not in authority["fixtures"]["decisions"]:
        return Rejected("selection", "UNREGISTERED_FIXTURE", selection, selection)
    expected = authority["fixtures"]["decisions"][selection]
    observed = observations[expected["source"]]
    if cert.get("source") != expected["source"] or cert.get("sha256") != observed["sha256"]:
        return Rejected("semantic", "SOURCE_FACT_MISMATCH", selection, expected["fact_id"])
    return Accepted(selection, ())
