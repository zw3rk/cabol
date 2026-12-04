APPROVE

Read-only independent review, 2026-09-08. No findings in the requested mechanical PC-D04-CMI scope.

Exact reviewed range: `38b7d441f152f7e2e5f8a5fad817e6ef26f4e9f5..c7a82976c4abe9868d1ce640c06634b4fc141e26`.
Candidate worktree: `/Users/angerman/Projects/zw3rk/cabol-pascard-astra-d04-alias-20260908`.
The candidate's sole parent is the stated base. HEAD and the clean working tree were checked directly. No model-provider jobs were dispatched; no GLM, ZCode, zrun or Sol was used.

I read controller-root `CLAUDE.md`, the supervisor decision and exact PC-D04-CMI section of `lode/critical-review/four-language-post-l4-audit-2026-08-28/APPROVAL-PACKET.md`, and the archived `PASCARD-PC03-D04-CMI-READONLY-2026-09-08.md` in that directory. No applicable CONTEXT.md exists at the candidate root, test/, or test/pascard/; controller-root CONTEXT.md is also absent.

The full range changes only `test/pascard/test_pc03_installed_api.ml`: five added lines and three removed lines. I reconstructed the candidate from the base using precisely the two approved string replacements and the adjacent comment replacement, then asserted complete byte equality. The working file and `_build/default/test/pascard/test_pc03_installed_api.ml` also match the committed candidate. Every assertion, source-client probe, negative-client probe and inventory expectation is unchanged. No production source, interface, inventory, fixture, map or other file changes in this range.

| Constant | Base | Candidate / independently observed installed self CRC |
|---|---|---|
| lower_cmi_digest | 971271093369c881741aa3b763637fb7 | 9d920dda7db20ea0e21f211deb8771a2 |
| pascard_cmi_digest | b3c801c68f9a9409f13bbce1ac59d1c4 | 0649482300059d2b94f4bef6123b79a2 |
| surface_bridge_cmi_digest | cccb474bea8a15b423e51365169cf088 | cccb474bea8a15b423e51365169cf088 (unchanged) |

The comment correctly identifies the approved D04 wrapped kernel dependency rebuild and the consumer rebuild requirement.

Independent checks and outcomes:

- `git --no-optional-locks rev-parse c7a82976c4abe9868d1ce640c06634b4fc141e26^`: exit 0, exact base above.
- `git diff --no-ext-diff 38b7d441f c7a82976c4abe9868d1ce640c06634b4fc141e26 --`: exit 0, only the approved diff.
- `git --no-optional-locks diff --check 38b7d441f152f7e2e5f8a5fad817e6ef26f4e9f5 c7a82976c4abe9868d1ce640c06634b4fc141e26`: exit 0, no output.
- `ocamlobjinfo` was invoked separately on each actual candidate installed file: `_build/install/default/lib/cabol/pascard/cabol_pascard__Lower.cmi`, `cabol_pascard__Pascard.cmi`, and `cabol_pascard__Surface_bridge.cmi`. All three exited 0 and reported the exact self CRCs in the table. Executable: `/nix/store/g33vax2gr1mai9vlrg2zigd17xzvz4h7-ocaml-5.3.0/bin/ocamlobjinfo`. Each subprocess had a 300-second timeout.
- Python read-only inventory and SHA-256 checks passed for all three extant installs: `/private/tmp/cabol-integration-cleared-20260908`, `/private/tmp/cabol-pascard-d04-cmi-post`, and the candidate worktree. Each contains 32 CMIs, 21 public and 11 private. Their sorted relative inventories equal the archived inventory byte for byte: SHA-256 `1b3b75dae128b7fbbe733b6979e5df2dcd3ec24915d9909c53c4aa6356401af0`.
- Installed `lower.mli`, `pascard.mli`, and `surface_bridge.mli` match across all three installs and match the archived hashes, respectively: `2e70bc22e5a06cb54a9458df103e0a4042430e39d4457deb901936fcd0078bb7`, `8f645e873624f39f0e6f74389f1c7af7f0610ac33dbbf7b43d98f04e9f38f3f3`, `dd7483b6f32fdacf4e59fbf74ba7f45e9140d542f4944a5e54d129e3a4bf67e5`.
- Candidate CMI file SHA-256 values also match the archived post-D04 values: Lower `41be4aafa615b313b9b8fb94739cdaf028a0fe4f2bceb2e0376db97de6572497`; Pascard `670c14651ac23ddadf43e94c1f5f2041f2a994ad02eb4b878445b627cbcd408c`; Surface_bridge `7fb15478e7cca86c1b5e96de7bf099b5e4ca853cc35bc9dc3c7ca87168bb78e3`.

I read the archived raw pre/post inventories, empty inventory diff, raw ocamlobjinfo outputs and normalized import diff under `/private/tmp/cabol-completion-20260908`. Their SHA-256 values match the archived report: pre objinfo `01b818781042746b6bd624899f8abf465f2e51fb96f8c82037891b6d0d3c5de4`; post objinfo `5cb7f258bfe7a50ce6b91a4799f11b0694d4920d1c7f28d921c9056a2e2dcb3f`; import diff `6769815736d9b58e4abbac8fc178e140604b6016ea80d8fc640c71ece178d92b`. These support dependency CRC movement while the three installed PasCard declarations remain unchanged.

Implementation evidence was read directly from `/private/tmp/pascard-astra-20260908/`:

- `d04-install-existing-nix.log`: parser warnings; the log does not itself record the process exit code. SHA-256 `384d6647dd8377e5f112cb3a85c1b8922cf4c3e327da2d7bed062afad29e5605`.
- `d04-pc03-red.log`: three tried, one digest failure at the old Lower pin; zero errors, skips or timeouts. SHA-256 `e067166945c62c6c9f580c64d1408a1668a5c92548d20c11fc6ac9c562ccde2c`.
- `d04-pc03-green.log`: three tests, OK. SHA-256 `155c4b5ff1a012639f956b1294f85ff3fc0b176a6d791b03bd37d002fd6d956b`.
- Both candidate raw OUnit logs were read directly: `_build/oUnit-pascard-pc03-installed-api-MacBook-Air.local#00.log` and `_build/default/test/pascard/oUnit-pascard-pc03-installed-api-MacBook-Air.local#00.log`. They explicitly mark the digest case, positive installed Op_datum_record source client, and negative old exhaustive matcher successful. Both report 3 tried, 0 failures, 0 errors, 0 skips and 0 timeouts; elapsed times 4.35 and 2.27 seconds respectively.
- `d04-full-pascard.log`: inspected as an in-progress log only. `ps -p 65394,65838 -o pid,ppid,etime,command` confirmed the existing `timeout 900 make test-pascard` and its make child still running during review.

Proof limits: This approves only the exact mechanical test commit and the currently observed D04 installed boundary. I used the expressly permitted read-only fallback: actual installed CMI inspection plus direct source-client logs. I did not independently rerun the compiled focused test because the writer's full gate remained active; the test also compiles client files and writes OUnit output. I ran no build, changed no source or writer-worktree files, and made no commit or push. The only output written is this requested report. The focused 3/3 result is verified log evidence, not a reviewer-owned rerun. Full `make test-pascard` completion and integrated family checks remain for the controller to confirm before integration. This report grants no later CRC changes, binary compatibility without rebuilding, API expansion, artifact qualification, Wave 6 release, PREP_CEK qualification, or broad tree/security approval.
