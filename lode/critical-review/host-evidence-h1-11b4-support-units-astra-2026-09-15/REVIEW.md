**ACCEPT — no blocking findings in the support-unit closure package.**

Reviewed immutable range `0ff38d6a4a4538457deaf6cf43e4b5ddf640f7c6..11b4f640df686ba11d3a2d907ddbc2281ad64c7d`: three commits, nine files.

- **Identities remain distinct.** Seven source imports remain separate from seven compiled support units. `Map` remains source-facing; `Stdlib__Map` remains the compiled identity. Support units introduce no source declarations, imported views, or decision counts.
- **Installed inputs authenticate correctly.** I independently verified all 28 direct/support CMI and MLI paths, byte lengths, modes, and SHA-256 hashes. Compiler interface digests remain separate from file SHA-256 values.
- **Fresh closure is complete.** Traversing observed non-null CMI dependencies from the seven direct compiled units produces exactly the fourteen pinned units. Independent `ocamlobjinfo` output agrees with all fourteen installed CMI inventories and all seventeen freshly emitted CMI inventories. Each CMT self entry matches its emitted CMI.
- **Checks use independent inputs.** The closure validator reads fresh compiler observations and pinned interfaces before witness validation or certificate construction. It contains no fixture names, fixed support list, or expected digest table. Null CMI alias digests remain unloaded; null CMT imports are rejected.
- **Mutation controls are effective.** Missing pins, substituted support identities, wrong dependency digests, duplicate/null/extra CMT entries, wrong self entries, and coherent dependency omission are rejected. My additional probes rejected omission of each support entry, `Map` substituted for `Stdlib__Map`, and file SHA-256 substituted for an interface digest.
- **Preparation and retention work.** Corrupting the real preparation path’s returned CMT observation fails exactly `COMPILATION_IMPORT_DIGEST: CamlinternalFormatBasics`. All 128 retained command records and stdout/stderr files match their observations byte-for-byte; captured outputs remain unchanged. Existing semantic tests still reject fabricated installed-source associations and conflated source/compiled identities.

Verification from `test/family/host_evidence/h1_contract`, with each Python invocation wrapped in `subprocess.run(..., check=True, timeout=45)`:

| Command/check | Outcome |
|---|---|
| `python3 -B -m unittest -v test_compilation_inputs test_stage2_authority test_source_observations` | 16 passed, 12.413s |
| `python3 -B -m unittest -v test_source_semantics` | 7 passed, 2.947s |
| Independent pin, dependency traversal, `ocamlobjinfo`, retention, and mutation probe | Exit 0 |
| `git diff --check 0ff38d6a4a4538457deaf6cf43e4b5ddf640f7c6..11b4f640df686ba11d3a2d907ddbc2281ad64c7d` | Exit 0 |
| Final `git status --short` | Empty |

Fresh raw observations remain in [the review scratch directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/h1-11b4-support-review-vbn5jud5).

Final HEAD: `11b4f640df686ba11d3a2d907ddbc2281ad64c7d`
Final tree: `b30dc8a32f1a4b69e722b1ee46c798a55fbc7c9f`
Authority manifest SHA-256: `af175c9ecbfcff266fa2d635e7a68ac520887b49411b8e1cad0b85bd599c69d3`

Acceptance covers this finite support-unit control package only. No repository edits, commits, Dune/full/heavy gates, or Stage 2 advancement. H1 completion and product qualification remain unclaimed.
