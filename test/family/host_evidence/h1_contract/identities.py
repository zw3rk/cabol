"""Domain-separated IDs for the finite H1 certificate schema."""
import hashlib, json
def identity(domain: str, value: object) -> str:
    raw = json.dumps(value, sort_keys=True, separators=(",", ":")).encode()
    return hashlib.sha256(b"host-evidence-h1-contract-v1\0" + domain.encode() + b"\0" + raw).hexdigest()
