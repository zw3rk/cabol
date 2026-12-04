PasCard protected artifact delta — proposal evidence only

D04 installed baseline versus reviewed combined ce2 source. No protected test/fixture edits, no optimization, no isolated causal attribution. Full failure census is FINAL-FULL-LANE-FAILURE-CENSUS.json. Test-only walker729d4f2d2 and approved CMI d36bdcfaa do not alter the installed production artifacts.

Old FC01 already exceeded historical flagship probe ceilings: pretty215662>30000, compact102122>5000, Flat candidate1707>600, double-CBOR candidate1713>620. The flagship test pins exact exceeded observations; it does not claim the old route fitted those budgets. New values243781,112505,1888,1894 remain exceeded. Do not turn these into Within_ceiling.

Exact artifact deltas:

FC05-retained
Source filename: test/pascard/recovery_vault_v2_fc05.pascard
Output file argument: test/pascard/recovery_vault_v2_fc05.uplc
Config: Canonical_v2.compile_source default config
fingerprint: a1eeaf891eba4b7f5a488bfae46c07a9 -> 75566389a6e358a0058f174e15780f45
pretty: 221841 -> 256401
compact: 100935 -> 114225
map: 40202 -> 45695
flat_candidate: 1851 -> 2107
flat_validation: pluc flat validation failed (exit 1): Parse error: Extra data after program -> pluc flat validation failed (exit 1): Parse error: Extra data after program
claim: {'cost': {'cpu': 31523117, 'memory': 124808}, 'reference': 'Success(unit)'} -> {'cost': {'cpu': 34389865, 'memory': 137546}, 'reference': 'Success(unit)'}
cancel: {'cost': {'cpu': 11992684, 'memory': 45552}, 'reference': 'Success(unit)'} -> {'cost': {'cpu': 14174338, 'memory': 55386}, 'reference': 'Success(unit)'}
claim-reject: {'cost': 'pluc emitted no complete cost line (exit 1)', 'reference': 'Failure("error term")'} -> {'cost': 'pluc emitted no complete cost line (exit 1)', 'reference': 'Failure("error term")'}
cancel-reject: {'cost': 'pluc emitted no complete cost line (exit 1)', 'reference': 'Failure("error term")'} -> {'cost': 'pluc emitted no complete cost line (exit 1)', 'reference': 'Failure("error term")'}

FC01-threshold
Source filename: FC01-v2
Output file argument: None
Config: Canonical_v2.compile_source default config
fingerprint: 8675af09fc739c3bb11b8fde33558aaa -> a74310b1f105d372cd0e2541bd88cf10
pretty: 215662 -> 243781
compact: 102122 -> 112505
map: 38417 -> 42012
flat_candidate: 1707 -> 1888
flat_validation: pluc flat validation failed (exit 1): Parse error: Extra data after program -> pluc flat validation failed (exit 1): Parse error: Extra data after program
accept: {'cost': {'cpu': 30858765, 'memory': 122042}, 'reference': 'Success(unit)'} -> {'cost': {'cpu': 33725513, 'memory': 134780}, 'reference': 'Success(unit)'}
reject: {'cost': 'pluc emitted no complete cost line (exit 1)', 'reference': 'Failure("error term")'} -> {'cost': 'pluc emitted no complete cost line (exit 1)', 'reference': 'Failure("error term")'}

FC03-threshold
Source filename: FC03-v2
Output file argument: None
Config: Canonical_v2.compile_source default config
fingerprint: d9244467f91dcc808bbf7318f62d5988 -> d9244467f91dcc808bbf7318f62d5988
pretty: 58789 -> 58789
compact: 37171 -> 37171
map: 19828 -> 19831
flat_candidate: 635 -> 635
flat_validation: pluc flat validation failed (exit 1): Parse error: Extra data after program -> pluc flat validation failed (exit 1): Parse error: Extra data after program
accept: {'cost': {'cpu': 28338429, 'memory': 119401}, 'reference': 'Success(unit)'} -> {'cost': {'cpu': 28338429, 'memory': 119401}, 'reference': 'Success(unit)'}
reject: {'cost': 'pluc emitted no complete cost line (exit 1)', 'reference': 'Failure("error term")'} -> {'cost': 'pluc emitted no complete cost line (exit 1)', 'reference': 'Failure("error term")'}

Protected finite envelopes which now fail or would fail after the first exact pin:
FC01 threshold: pretty243781 >=226000; compact112505 >=105000; map42012 >=39000; Flat1888 >=1720; double-CBOR1894 >=1730. Current CPU33725513<34000000 and memory134780<135000 still fit.
FC05 retained: pretty256401 >=230000; map45695 >=45000; Claim CPU34389865 >=34000000; Claim memory137546 >=135000. Compact114225<140000 and Cancel14174338/55386<22000000/87000 still fit.
FC05 exact protected Flat candidate SHA/length and exact Claim/Cancel cost assertions also change. Full source/artifact bytes and SHA256 inventory are preserved in FINAL-ARTIFACT-DELTA-EVIDENCE.json. The candidate remains unvalidated: both old and new validated-Flat calls fail with the exact existing Extra-data diagnostic.

All six old/new maps validate against their corresponding exact generated UPLC document using the shipped Source_map_v3_reader.validate_generated_text Require_nonempty API. Full decoded raw ordered mappings are preserved beside the source maps as *.decoded-map.json.

Decision required: assess the legitimate approved scope and whether to approve exact artifact observations/explicit finite-envelope changes, or require a separate measured implementation repair. This packet proposes no new numeric ceilings and does not silently widen them.
