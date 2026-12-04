# AdaBasic Stage 0 census R4 — Astra review

**REQUEST CHANGES. AdaBasic R4 does not establish Stage-0 closure.**

Reviewed candidate SHA-256: `5e09a32d2e7c117fdfafb134575ca8b5becde719cd721c8fa36fa504782b6433`, against pinned commit `e6827f7ef3aca40b685f08f7de10c36af280540e`.

1. **Installed-client programs are omitted; output labels are counted as programs.**  
   `test/adabasic/test_installed_source_truth_client.ml:91–98` defines `InstalledAccept`; `:101–108` defines `SharedPaidTo`. Their compiler consumers are at `:117–118`, `:128`, and `:138–139`, with artifact and diagnostic assertions at `:120–159`. Neither source appears in the census. Instead, its two embedded records contain:

   - `:183`: `contract install api ok`
   - `:245–246`: `contract install api okinstalled source-truth client ok`

   Both are marked `supported-positive`. These are printed/expected output strings.

2. **Source bytes and assemblies are wrong.**  
   In `test/adabasic/test_adabasic.ml`:

   - Record `:433–434` appends the next assertion label, `later REJECT`, to the program. It claims **52 bytes**; the actual source is **40 bytes**, SHA-256 `58f489929d58f8dd8b3d8478a7bb18f5f68c52f9585062e21f66eac706e34133`.
   - Record `:435–436` similarly appends `statement after ACCEPT`.
   - Record `:462–466` drops the `String.concat "\n"` separators. The actual assembly, including its final newline, is **65 bytes**, SHA-256 `5e6e7b38a215b88eccc0da683c8a01212ae1d55a37c8b1436780142aee6f6d8d`; R4 claims **61 bytes** with a different hash.

   Matching the host file’s hash does not validate these extracted bytes.

3. **Refusal classifications remain wrong, including a new regression in outcome fields.**

   - `test_adabasic.ml:433`, `:435`, and `:437` remain positive, although `assert_unreachable` at `:423–430` requires parser refusal. The malformed source at `:415` is omitted entirely.
   - `test_ox_f05_mandatory_end_if.ml:71`, `:75`, and `:114` say checking accepts and runtime rejects. Their `expect_end_if_error` consumer at `:33–43` explicitly requires parser refusal. Inputs at `:79`, `:81`, and `:83` are incorrectly positive.
   - GEN2 `nope_source` at `test_gen2_datum_records.ml:95–113` retains the negative disposition but now says `check=accepted`, `runtime=rejected`, and `artifacts=may-exist`. Its actual compiler refusal and diagnostic assertions are at `:227–237`.

   The three R3 examples at `test_adabasic.ml:303/333/364` have corrected dispositions. That narrow correction does not resolve the remaining cases.

4. **Consumer and generated-input closure is missing.**  
   **47 of 59 embedded hosts have empty `consumer_provenance`.** For example, GEN2 records no consumers despite `Canonical.compile_source` at `:129` and `:227`, and `Surface.parse_and_compile` at `:210`.

   `test_a4g_fc05_syntax_core.ml` also has no consumer provenance despite parser, formatter, and checker calls at `:34`, `:40–47`, `:161`, and `:166`. Its `live_source` builder at `:157–158` is recorded with the `iterable` argument removed. The eight concrete diagnostic inputs supplied at `:188–193` and `:204–206` are absent, as are the derived source variants at `:215–270`.

   Generator lines `31–35` require `(` immediately after a recognized qualified identifier. This misses ordinary OCaml applications and aliases, while incorrectly capturing constructor patterns such as `Syntax_ast.If` as calls.

5. **The generator and validator use the rejected ledger as their oracle.**  
   Generator lines `256–277` copy embedded bytes and hashes; lines `295–303` take the inventory from the input ledger. Validator lines `538–545` compare embedded hashes and classifications against that same input. They do not reconstruct the programs from pinned source.

   Outcomes at lines `211–252` use inherited dispositions and source-word matching. All **631 positive records** receive `check=accepted-or-not-exercised`, rather than resolved baseline evidence.

   Independent in-memory mutations all returned **zero validation errors**:

   - Delete a program and reconcile nested IDs/counts and the total.
   - Delete all consumer provenance while retaining the anchor.
   - Append an invented dependency.
   - Replace a positive program’s outcome with `{}`.
   - Replace its source preview with invented text.
   - Invent its row’s invocation and behavior.
   - Replace a consumer expression with unrelated text.

   The supplied deletion selftests avoid these cases: the program test leaves a stale count; the consumer test also removes the anchor (`:624–627`).

Verification completed:

- `shasum -a 256` matched the supplied candidate, launcher, and generator hashes.
- An independent Python loop using `git show PIN:PATH` verified **all 186 row byte counts and SHA-256 hashes**, with zero mismatches.
- `PYTHONDONTWRITEBYTECODE=1 python3 /tmp/adabasic-baseline-r4-work/controller_dry_integration.py` **passed**, reproducing the exact candidate twice.
- Imported `selftest(doc, repo, input_path)` **passed all 16 supplied mutations**.
- The seven independent mutations above were **incorrectly accepted**.
- Repository status remained unchanged. No repository or candidate files were edited; no heavyweight builds ran.

R4 needs source-derived extraction, concrete consumer/assembly links, assertion-based classifications, and closure checks that reject reconciled omissions before another acceptance review.
