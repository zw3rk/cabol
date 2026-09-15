"""Independent finite Dune certificate predicate."""
import hashlib
SOURCE = "test/family/host_evidence/syntax/applications_and_metadata.ml"
def dune_certificate():
    return {"schema":"host-evidence-dune-v1","source":SOURCE,
            "source_identity":hashlib.sha256(SOURCE.encode()).hexdigest(),
            "unit":"host_evidence_fixture","unit_identity":hashlib.sha256(b"host_evidence_fixture").hexdigest(),
            "stanza":"library","stanza_identity":hashlib.sha256(b"library").hexdigest(),
            "support_input":SOURCE,"support_identity":hashlib.sha256(SOURCE.encode()).hexdigest(),
            "wrapper":True,"private_module":False,"interface_exports":["visible"],
            "copy":{"source":SOURCE,"output":"copied.ml"},
            "generated":{"input":SOURCE,"recipe":"copy input to output","output":"generated.ml"},
            "flags":["-w","-27"],
            "installed_command":{"argv":["ocamlc","-c","client.ml"],"input":"client.ml","output":"client.cmo"}}
from checker_contract import Accepted, Rejected
def check_dune(authority, observations, cert, selection):
    if selection not in authority["fixtures"]["dune"]:
        return Rejected("selection", "UNREGISTERED_FIXTURE", selection, selection)
    expected = authority["fixtures"]["dune"][selection]
    if cert.get("source") != expected["source"]:
        return Rejected("semantic", "WRONG_UNIT_OWNER", selection, expected["fact_id"])
    for field, code in (("wrapper", "WRONG_WRAPPER_VIEW"), ("private_module", "WRONG_PRIVATE_VISIBILITY"),
                        ("interface_exports", "WRONG_INTERFACE_EXPORT"), ("copy", "WRONG_COPY_ORIGIN"),
                        ("generated", "WRONG_GENERATED_RECIPE"), ("flags", "WRONG_EFFECTIVE_FLAGS"),
                        ("installed_command", "WRONG_COMMAND_ARGV")):
        if cert.get(field) != expected.get(field): return Rejected("semantic", code, selection, expected["fact_id"])
    return Accepted(selection, ())
