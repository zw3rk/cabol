PasCard proposed artifact observations and finite limits

NOT APPLIED. Proposed patch: PROPOSED-ARTIFACT-OBSERVATIONS-AND-LIMITS.patch
SHA256: ea9f1c39c0cc563a73ea5801ed0d2365195f1cb5e24576d0127ce9b15cbeae97
Base: clean408d2fa76; production source remains reviewedce2, unchanged by the subsequent test/documentation checkpoints. git apply --check passes. This is a three-file test-only proposal; no published artifact, map fixture, qualification, production or API change.

The exact old/new source/config/path/artifact/cost evidence is FINAL-ARTIFACT-DELTA-EVIDENCE.json and FINAL-ARTIFACT-DELTA-PACKET.md. All six exact old/new maps validate against their own generated UPLC. Measurements describe the combined change; they do not isolate the contribution of any individual commit.

Exact observations to re-pin:

| Assertion | Old | Measured / proposed |
|---|---:|---:|
| FC05 fingerprint | a1eeaf891eba4b7f5a488bfae46c07a9 | 75566389a6e358a0058f174e15780f45 |
| FC05 pretty bytes | 221841 | 256401 |
| FC05 compact bytes | 100935 | 114225 |
| FC05 map bytes | 40202 | 45695 |
| FC05 unvalidated Flat candidate bytes | 1851 | 2107 |
| FC05 Claim CPU / memory | 31523117 / 124808 | 34389865 / 137546 |
| FC05 Cancel CPU / memory | 11992684 / 45552 | 14174338 / 55386 |
| FC01 historical pretty Exceeded observation (limit30000) | 215662 | 243781 |
| FC01 historical compact Exceeded observation (limit5000) | 102122 | 112505 |
| FC01 historical Flat Exceeded observation (limit600) | 1707 | 1888 |
| FC01 historical double-CBOR Exceeded observation (limit620) | 1713 | 1894 |

FC05 candidate SHA256 changes e4633f4b512bb8adc9730487db6f85fb8cfca0efa0fc2239d2ebd9cb2f649f33 → eba5116b1e898d946d3ec1c4249f72c3d300b02f787171d26c225b3a3a7d8110. The existing repeated validated-Flat failure and Unavailable/Uncosted assertions remain unchanged. These bytes are still a candidate, not validated Flat.

Smallest proposed finite limit changes:

| Metric | Old strict limit | Measured | Proposed strict limit | Limit minus measurement | Tolerated growth |
|---|---:|---:|---:|---:|---:|
| FC01 pretty bytes | 226000 | 243781 | 243782 | 1 | 0 |
| FC01 compact bytes | 105000 | 112505 | 112506 | 1 | 0 |
| FC01 map bytes | 39000 | 42012 | 42013 | 1 | 0 |
| FC01 Flat candidate bytes | 1720 | 1888 | 1889 | 1 | 0 |
| FC01 double-CBOR candidate bytes | 1730 | 1894 | 1895 | 1 | 0 |
| FC05 pretty bytes | 230000 | 256401 | 256402 | 1 | 0 |
| FC05 map bytes | 45000 | 45695 | 45696 | 1 | 0 |
| FC05 Claim CPU | 34000000 | 34389865 | 34389866 | 1 | 0 |
| FC05 Claim memory | 135000 | 137546 | 137547 | 1 | 0 |

Rationale: these are deterministic observations of fixed retained artifacts and fixtures. Each existing assertion uses integer `observed < limit`. The smallest integer limit that accepts the measured value is `measured + 1`. The proposed delta therefore adds no rounding and permits zero additional measured growth. This intentionally provides no percentage contingency; a future increase remains a reviewable failure. Exact FC05 identity/size/cost assertions and exact FC01 flagship observations remain additional guards.

Limits which still fit stay unchanged: FC01 CPU34000000/memory135000; FC05 compact140000, Cancel CPU22000000/memory87000; every FC03 limit. Historical flagship ceilings30000/5000/600/620 also stay unchanged and still require Exceeded—the old D04 artifact already exceeded all four.

Requested supervisor decision: approve or revise this exact proposed patch and its explicit zero-growth margin policy. No numeric edit will be applied before that decision. After approval, run the affected retained-artifact and envelope tests, then the complete lane under the serialized gate, without refreshing tracked publication artifacts before final D123 qualification.
