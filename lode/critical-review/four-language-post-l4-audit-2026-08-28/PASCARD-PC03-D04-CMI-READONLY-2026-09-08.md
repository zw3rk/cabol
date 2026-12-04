# PasCard PC03 CMI boundary after D04 — exact read-only comparison

Date: 2026-09-08 KST

## Verdict

The D04 range leaves the PasCard installed source API and installed CMI
inventory unchanged, but it changes the self CRCs of
`Cabol_pascard__Lower` and `Cabol_pascard__Pascard` through rebuilt imported
interfaces. `Cabol_pascard__Surface_bridge` keeps its approved self CRC.

The current protected PC03 test stops at the first failed assertion, so its
reported Lower mismatch hides a second required Pascard mismatch. A complete
mechanical compatibility repin requires exactly two constant changes. No
production source, public interface, inventory expectation, source-client,
negative-client, or Surface_bridge pin needs to change.

## Exact comparison points

- Pre-D04 worktree:
  `/private/tmp/cabol-integration-cleared-20260908`
- Pre-D04 commit:
  `8292126228f66162baefbd1ab068c6599cde9bb1`
- Post-D04 detached worktree:
  `/private/tmp/cabol-pascard-d04-cmi-post`
- Post-D04 commit:
  `b2d3d71bf8f5251c1e692dc1351dbce98cd32a8e`
- Compared range:
  `8292126228f66162baefbd1ab068c6599cde9bb1..b2d3d71bf8f5251c1e692dc1351dbce98cd32a8e`

The post tree was built exactly with:

```sh
nix develop -c timeout 300 dune build @install
```

Result: exit 0. Build log:
`/private/tmp/cabol-completion-20260908/pascard-d04-exact-post-install.log`
(SHA-256
`f845d0af3dda34ec518b00365f6f172f76175fbde15502683551e035d0048895`).

The D04 range changes `src/kernel/**` and kernel/backend tests and evidence.
It changes no `src/pascard/**` or `test/pascard/**` path. A direct Git diff of
the three relevant PasCard interfaces exits 0 with no output.

## Installed source signatures

The installed `.mli` bytes are identical before and after D04:

| Installed interface | Pre SHA-256 | Post SHA-256 |
|---|---|---|
| `lower.mli` | `2e70bc22e5a06cb54a9458df103e0a4042430e39d4457deb901936fcd0078bb7` | `2e70bc22e5a06cb54a9458df103e0a4042430e39d4457deb901936fcd0078bb7` |
| `pascard.mli` | `8f645e873624f39f0e6f74389f1c7af7f0610ac33dbbf7b43d98f04e9f38f3f3` | `8f645e873624f39f0e6f74389f1c7af7f0610ac33dbbf7b43d98f04e9f38f3f3` |
| `surface_bridge.mli` | `dd7483b6f32fdacf4e59fbf74ba7f45e9140d542f4944a5e54d129e3a4bf67e5` | `dd7483b6f32fdacf4e59fbf74ba7f45e9140d542f4944a5e54d129e3a4bf67e5` |

This proves that the PasCard declarations shipped to source clients did not
change in the D04 range.

## Installed inventory

Both installs contain exactly 32 PasCard CMIs:

- 21 public CMIs
- 11 `.private` CMIs

The sorted inventories are byte-identical and their unified diff is empty:

- pre inventory:
  `/private/tmp/cabol-completion-20260908/pascard-cmi-inventory-pre-829212622.txt`
- post inventory:
  `/private/tmp/cabol-completion-20260908/pascard-cmi-inventory-post-b2d3d71bf.txt`
- empty diff:
  `/private/tmp/cabol-completion-20260908/pascard-cmi-inventory-diff-829-to-b2.txt`

The two inventory files both have SHA-256
`1b3b75dae128b7fbbe733b6979e5df2dcd3ec24915d9909c53c4aa6356401af0`.
The empty diff has SHA-256
`e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.

## Exact CMI evidence

`ocamlobjinfo` reports these self CRCs:

| Unit | Pre self CRC | Post self CRC | Result |
|---|---|---|---|
| `Cabol_pascard__Lower` | `971271093369c881741aa3b763637fb7` | `9d920dda7db20ea0e21f211deb8771a2` | changed |
| `Cabol_pascard__Pascard` | `b3c801c68f9a9409f13bbce1ac59d1c4` | `0649482300059d2b94f4bef6123b79a2` | changed |
| `Cabol_pascard__Surface_bridge` | `cccb474bea8a15b423e51365169cf088` | `cccb474bea8a15b423e51365169cf088` | unchanged |

The complete raw outputs are:

- pre:
  `/private/tmp/cabol-completion-20260908/pascard-cmi-objinfo-pre-829212622.txt`
  (SHA-256
  `01b818781042746b6bd624899f8abf465f2e51fb96f8c82037891b6d0d3c5de4`)
- post:
  `/private/tmp/cabol-completion-20260908/pascard-cmi-objinfo-post-b2d3d71bf.txt`
  (SHA-256
  `5cb7f258bfe7a50ce6b91a4799f11b0694d4920d1c7f28d921c9056a2e2dcb3f`)
- normalized import-row diff:
  `/private/tmp/cabol-completion-20260908/pascard-cmi-imports-diff-829-to-b2.txt`
  (SHA-256
  `6769815736d9b58e4abbac8fc178e140604b6016ea80d8fc640c71ece178d92b`)

The import-row diff gives direct provenance for the CRC movement:

- Lower changes its Ast import and its Kernel wrapper, Value, Types,
  Spending, Script_context, and Rejection imports.
- Pascard changes Surface_ast, Pascore, its Kernel wrapper and dependent
  Kernel units, and Backend_input.
- Surface_bridge changes imported Surface_ast, Kernel, and Script_context
  CRCs, but its own exported-interface CRC stays fixed.

The CMI file bytes change for all three units because their recorded imported
CRC rows change, even though Surface_bridge's self CRC is stable:

| CMI file | Pre file SHA-256 | Post file SHA-256 |
|---|---|---|
| `Lower.cmi` | `4d2eee67f356be29b2f2e576a275a0b0a81a8eeb74e2a911494d5b4c8a293671` | `41be4aafa615b313b9b8fb94739cdaf028a0fe4f2bceb2e0376db97de6572497` |
| `Pascard.cmi` | `573f743495b03965532d4cf6fe9e667a5781444086bd6b5d8041ad95f2a25dd5` | `670c14651ac23ddadf43e94c1f5f2041f2a994ad02eb4b878445b627cbcd408c` |
| `Surface_bridge.cmi` | `1bd0291f03f69e2a33eb2a1b2299f82fb5a9b50f9a0fe8ea6c2fb21a8a2e1ac6` | `7fb15478e7cca86c1b5e96de7bf099b5e4ca853cc35bc9dc3c7ca87168bb78e3` |

This is a source-compatible PasCard API with a moved compiled-interface
boundary. Consumers must rebuild against the D04 install.

## Focused PC03 result

The exact post-D04 tree ran:

```sh
nix develop -c timeout 300 \
  dune exec ./test/pascard/test_pc03_installed_api.exe -- -runner sequential
```

Result: exit 1; **3 tried, 1 failure, 0 errors, 0 skips, 0 timeouts**. The
failure is the combined digest case, which stops on Lower's old pin. The other
two tests pass: the installed positive bound-operand source client compiles and
runs, and the old exhaustive matcher remains rejected.

Log:
`/private/tmp/cabol-completion-20260908/pascard-pc03-d04-exact-post.log`
(SHA-256
`3943f5ba802dd2ba04574d06382ba6d1a634e84b9fec422802d7849053de3a95`).

## Narrow follow-up requiring protected-pin authorization

If the reviewed D04 kernel API expansion is accepted as the new installed
boundary, authorize one bounded GLM mechanical PasCard test commit that changes
only these constants in `test/pascard/test_pc03_installed_api.ml`:

```ocaml
let lower_cmi_digest = "9d920dda7db20ea0e21f211deb8771a2"
let pascard_cmi_digest = "0649482300059d2b94f4bef6123b79a2"
```

Keep this constant unchanged:

```ocaml
let surface_bridge_cmi_digest = "cccb474bea8a15b423e51365169cf088"
```

The commit may update the adjacent comment only to name the approved D04
kernel interface expansion and the required consumer rebuild. It must not
change production code, public APIs, inventory checks, client sources,
positive or negative semantics, or any other protected expectation.

Review must prove the focused PC03 executable is 3/3 green and then run full
`make test-pascard` under its existing wall bound. This report performs no pin
edit and grants no merge range.
