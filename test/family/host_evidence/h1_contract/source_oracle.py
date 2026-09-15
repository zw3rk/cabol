"""Independent source-addressed checks for selected fixture facts."""
from pathlib import Path
import hashlib
def check_source(authority, observations, cert, selection):
    source = Path(authority[selection["source"]]).read_bytes()
    fact = selection["fact"]
    assert fact["sha256"] == hashlib.sha256(source).hexdigest(), "SOURCE_FACT_MISMATCH"
    assert source[fact["start"]:fact["end"]].decode() == fact["text"], "WRONG_REFERENCE_OCCURRENCE"
    return True
