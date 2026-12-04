from dataclasses import dataclass
@dataclass(frozen=True)
class ProductGap(Exception):
    gap_id: str
def read_product_projection(*_):
    raise ProductGap("H2_PRODUCT_SCHEMA_UNSUPPORTED/host-evidence-h1-contract-v1")
