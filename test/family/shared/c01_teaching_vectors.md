# Shared C01 teaching vectors (S-036 / ADR-036 spirit)

Pinned host constants for **accept** / **reject** agreement between
PasCard residual fixtures and CABOL family contracts. Not full ScriptContext
Data CEK — flat/host until S-SC field decode lands.

## Accept (both languages)

| Name | Value | PasCard | CABOL family |
|------|-------|---------|--------------|
| deadline_ms / DEADLINE-MS | **1000** | `Sc_fixture.c01_accept` | `c01_vesting_shape.cabol` |
| now lower bound | **500** | residual `require-lt 500 deadline_ms` | `NOW-MS = 500` |
| lovelace_need | **5** | flat inject | `LOVELACE-NEED` |
| lovelace_have | **10** | flat inject | `LOVELACE-HAVE` |
| redeemer_tag | **0** | flat inject | (host body omits) |

**Outcome:** accept / unit success path.

## Reject axes

| Axis | Constants | PasCard fixture | CABOL fixture |
|------|-----------|-----------------|---------------|
| **deadline** | deadline=**400** (fails 500 < deadline); redeemer=0; lovelace ok | `c01_reject_deadline_fixture` | `c01_vesting_reject.cabol` (NOW=2000 ≥ DEADLINE=1000) |
| **lovelace** | need=**5** > have=**3**; deadline ok; redeemer=0 | `c01_reject_lovelace_fixture` | same body would hit `lovelace-insufficient` if constants flipped |
| **redeemer** | redeemer=**9** ≠ 0 | `c01_reject_redeemer_fixture` | (CABOL body does not check redeemer yet) |

Deadline semantics differ in *encoding* (PasCard: constant lower bound vs
deadline field; CABOL: now vs deadline) but both encode **time not yet
reached / past deadline → reject**.

## Schema / Data (PASC-1 Host_codec)

VestingDatum product layout (Constr 0, KERN-007a order):

```
schema VestingDatum 1 beneficiary:PubKeyHash deadline:PosixTime
→ Constr 0 [ B beneficiary; I deadline_ms ]
```

Fingerprint via `Cabol_kernel.Schema.content_fingerprint` / PasCard
`schema_to_kernel`. Encode/decode reference: `Pascard.Host_codec`.

## Evidence commands

```bash
make test-pascard          # includes S-SC + Host_codec + deadline/lovelace reject
bash lode/language-family/m4/scripts/c01-agreement.sh
# Class A family set (incl. c01 reject)
```
