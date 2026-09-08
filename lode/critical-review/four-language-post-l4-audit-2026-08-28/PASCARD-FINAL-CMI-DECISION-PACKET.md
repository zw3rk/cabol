PasCard exact installed CMI decision packet

Candidate: ce2abd6464e05cd323ea4ed2dad70ff5b766c5f2
PasCard source is byte-identical to independently approved B05/RB checkpoint05aa1b31bec1cf5a68ea35779aa20b30a7efccf8; controller-only merge adds approved AdaBasic walker969d5ef5a.

Full timeout900 dune build -j1 @install: GREEN exit0. Source clean. Full timeout900 make test-pascard is in progress; protected D04 pin failure reproduced. No new pin or protected artifact edit has been made.

Requested decision: approve only the following two exact imported-dependency CRC updates in test/pascard/test_pc03_installed_api.ml and a factual UP01 dependency-rebuild comment:
Lower: 9d920dda7db20ea0e21f211deb8771a2 -> b77c16ebed4391b52a2b7e254b2893ee
Pascard: 0649482300059d2b94f4bef6123b79a2 -> 374cc50e0d31225fd8e8cfbef6d318ef
Surface_bridge remains cccb474bea8a15b423e51365169cf088.

All public source .mli files, public Ast implementation/interface and copied facade remain exact D04. Actual installed inventory32=21public+11private with no additions/removals, including all private units. Named helper cores remain sealed within existing units. Existing installed route-consolidation21/21 passes exact inventory and retired public/private client controls. Elements6/6 and subrange1/1 installed clients pass. PC03 existing3cases has exactly1failure at unchanged Lower pin; bound-operand source client and negative exhaustive matcher pass.

Exact changed imports:
Lower:
  Cabol_common: None -> 8b697738464cadb40a1ac80ee0f05f3d
  Cabol_common__Ast: None -> 2eeae51e8419f5a471e33d98a60a4b2a
  Cabol_cps__Cps_ast: 4d6d88e2d31eb14222f0ca52d89c6ebf -> e059a739b521b701bc457e1c7a5490a7
  Cabol_pascard__Lower: 9d920dda7db20ea0e21f211deb8771a2 -> b77c16ebed4391b52a2b7e254b2893ee
Pascard:
  Cabol_backend__Backend_input: 9f25b8f3d40319bb161f0b1c9eedd363 -> f26581feccbb87c1b61e7d39bbf762f3
  Cabol_cps__Cps_ast: 4d6d88e2d31eb14222f0ca52d89c6ebf -> e059a739b521b701bc457e1c7a5490a7
  Cabol_cps__Field_analysis: 1955dfc0b96d387a81115f8b36008d06 -> 6d923aa887af169f4cc36ee3bfbf3324
  Cabol_pascard__Pascard: 0649482300059d2b94f4bef6123b79a2 -> 374cc50e0d31225fd8e8cfbef6d318ef
  Cabol_uplc__Uplc_ast: f9f511b42b5bd5fdb60165cdc41e2222 -> a7fc03e80c12eac76a3ad44d8c65f27e
Surface_bridge:

Exact evidence: FINAL-CMI-DECISION-EVIDENCE.json; final-composed-installed-cmis.objinfo; b05-source-interface-inventory-evidence.json; final-composed-focused-results.json. Installed CLI SHA256:4b0038141080735f15d562db95eade8babcb6a4e02735953a97d997197c8cce2. Installed alias123/123 and rollback5/5 pass with exact source/binary attestation in final-composed-binary-attestation.json. Sensitive filesystem rerun and full lane still pending; this is not a whole-lane GREEN claim.
