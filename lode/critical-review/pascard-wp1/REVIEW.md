# Lane 49 (PasCard WP1) review r1 — `git diff 3b46a4858..aaf1e3023`

Reviewer: Claude Fable (claude-fable-5-1), substituting for gpt-6.1-sol by user decision (quota until 2026-11-04 15:35). Read-only review of the worktree; evaluated only the frozen exes HEAD `l49-aaf1e3023/pascard.exe` (md5 28334d6d60fe6a7b067ac4bb9cacfb81) and MAIN `main-3b46a4858/pascard.exe` (md5 af753464d08a2e26bd20854370d19498). No build, no lake/Lean, no pluc needed (byte constants read from the emitted UPLC). Probe files: `.../codex/eq/paswp-probes/r1/p/*.pascard`, runner `run.sh`, logs `probes-{a,b,c}.txt`, `bytes/rows.txt`, `p4/`.

## VERDICT: REVISE

Two BLOCKING findings, both in P1's own scope ("check every expression position where an identifier is resolved, not only SignedBy"): two operand positions still turn an undeclared bare identifier into bytes with no diagnostic. Everything else checked (P2, P3, P4, P5, P6 spot-checks, test pins, protected paths, byte identity) holds. The fix is small and local to `src/pascard/surface_resolve.ml`; no tracked program uses either spelling, so closing both paths flips nothing in the corpus.

## BLOCKING

### B1. `AuthoritySpent(<bare name>, n)`: undeclared identifier becomes the TxId bytes silently, and with the WRONG value for the 64-hex spelling

`src/pascard/surface_resolve.ml:1851-1853` (HEAD):

```ocaml
    | S.V2_authority_spent { context; tx_id; index; index_span; span; _ } ->
        let tx_value =
          match tx_id with
          | S.Payment_key_hash_literal { value; _ } -> value
```

The bridge turns every bare identifier in operand position into `S.Payment_key_hash_literal` (`surface_bridge.ml:476`). This arm takes the raw spelling as the TxId with no constant lookup, no hex decode, no length check and no diagnostic. Only the quoted arm runs `decode_quoted_txid` (the PAS-11 "exactly 64 hex = 32 bytes, PASC-P5-E010" law).

Concrete inputs (purpose minting, FC04 idiom):

- `p06_txid_name.pascard`: `require Context.Tx.AuthoritySpent(mytxid, 0);` → HEAD `rc=0`, no diagnostic at all, UPLC constant `#6d7974786964` ("mytxid", 6 bytes). MAIN identical. A one-shot policy pinned to a 6-byte "TxId" can never mint.
- `p07_txid_hex64.pascard`: `AuthoritySpent(a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef, 0)` (unquoted 64 hex) → HEAD `rc=0`, no diagnostic, UPLC constant `#6131323334…` = the 64 ASCII bytes of the hex text, md5 13b70261ed7dad9c5ee0b735cdfaa740.
- `p25_txid_hex64_quoted.pascard`: same TxId quoted → `rc=0`, constant `#a123456789abcdef…` (32 decoded bytes), md5 76a974b267857f0af42fb9a7dafdb1d4.

So the unquoted spelling is accepted silently and yields a different, wrong value from its quoted twin. Pre-existing on MAIN, but it is exactly the class P1 was ordered to close at every position, and the P1 cell suite (`test/pascard/test_undeclared_ident_atoms.ml`) has no AuthoritySpent cell. Register: PAS-11 (amended, R3 MP) spells the TxId quoted and says a TxId that does not decode to 32 bytes "has no honest spelling on this surface" (refuse E010); PAS-21(3) / PAS-08 DON'T forbid undeclared free identifiers. Suggested fix: resolve the bare-name arm like the other bytes slots — declared `PaymentKeyHash` const → its bytes; otherwise refuse (E010 at the operand, "expected a quoted 64-hex TxId literal"), or at minimum run the same 64-hex decode and emit W001 for a non-hex name. Add cells for the non-hex name and the unquoted 64-hex name. No tracked `.pascard` uses an unquoted `AuthoritySpent` operand (the three grep hits CU-201/203/213 are header comments), so no accepted program flips.

### B2. `Sha256(<bare hex-alphabet name>)`: undeclared identifier silently becomes the digest bytes

`src/pascard/surface_resolve.ml:1598-1611` (HEAD), the new P1 arm deliberately exempts hex-alphabet spellings:

```ocaml
        | None ->
            if is_hex_alphabet value then P.Bytes_lit (value, span)
            else ( warn teaching_atom_warning_code span ...; P.Bytes_lit (value, span)))
```

Concrete inputs (default spending shell):

- `p02_digest_hex8.pascard`: `require Context.Redeemer.Sha256(deadbeef);` → HEAD `rc=0`, no warning, no error; UPLC constant `#deadbeef` (hex-decoded 4-byte digest, md5 de69b924…, identical to the quoted `"deadbeef"` twin p26).
- `p03_digest_hex4.pascard`: `Sha256(cafe)` → `rc=0`, silent, `#cafe`.
- `p05_digest_hex64.pascard`: unquoted 64-hex identifier → `rc=0`, silent, 32-byte digest.
- `p24_case_digest_hex64.pascard`: same inside a `case` arm → `rc=0`, silent.
- Contrast `p04_digest_hexodd.pascard`: `Sha256(abc)` (odd hex alphabet) → `PASC-P5-E022 unsupported teaching lowering` with no mention of `abc` and no W001 (the hex exemption suppresses the warning); `p23 Sha256(secret)` → W001 + E022.

An undeclared bare name (a typo like `cafe` for a const `cafe_hash`, or any hex-looking label) compiles to a digest with no diagnostic. This is the same "unquoted hex must not become bytes" class the asset slots refuse with PASC-P5-E005 (`p15 MintsAssetAtLeast(face, …)` → E005 on both exes) and the PKH slot refuses for 54–58 hex (E005). PAS-13 DO spells the digest as `Datum.<field>`; PAS-14 says hashes are quoted bare-hex strings; neither sanctions an unquoted hex identifier. The author's comment "the digest may be intended hex" is a guess the compiler cannot verify. Suggested fix: in the digest arm, after the const lookup, refuse hex-alphabet undeclared names with E005 (mirror `refuse_hex_shaped_asset`: "quote it or declare a constant") and keep W001 for non-hex names; add cells for `Sha256(deadbeef)` and the odd-length case. No tracked `.pascard` uses an unquoted hex-alphabet digest name (grep: only CU-021 `secret`, CU-057 `hashedPassword`, both non-hex, both already refusing E022), so no accepted program flips.

## Checks that pass (per work-order item)

### 1. P1 posture and coverage

- Posture: W001 (located warning) instead of refusal, citing commit 9921da43cb / T8 teaching-atom law. `lode/GAPS.md:423` records FAM-2 ("free identifiers/atoms never denote key hashes", breaking, sign-off-gated) as undecided, so a blanket refusal would pre-empt that decision; a located warning is a defensible interim. Not a finding, but the controller should note that W001 now fires on 9 tracked files / 40 lines (FC05 claim/cancel `ben`/`cust`, examples/pascard canonical_claim_v2, canonical_threshold_v2, canonical_recovery_vault, shared_paid_to, shared_signer_count, lode critical-review th9 and demo_two_signers); report said 10 files — survey logs show 9 unique.
- (a) Positions that warn correctly on HEAD (all silent on MAIN, UPLC md5 identical HEAD vs MAIN): SignedBy `p01` 4:31 `owner`; `p12` 4:31 `deadbeef` (short hex teaching label); ValuePaidToAtLeast party `p13` 4:41 `bob`; MintsAssetAtLeast token `p14` 4:50 `tok`; AssetPaidToAtLeast party `p16` 4:41 `buyer`; OwnHashIs `p19` 5:29 `cafebabe`; set member `p21` 4:40 `deadbeef`; WithdrawsFrom `p22` 5:36 `credz`; digest non-hex `p23` 4:35 `secret` (alongside the E022 refusal); case-arm SignedBy `p18` 9:46 `owner`. Refusing positions preserved: int slots E005, asset even-hex E005 (`p15`), datum field E023, context E002, set name E004 (cells in `test_undeclared_ident_atoms.ml`, 14 cells, read; assertions are substantive — exact single warning, line, identifier name, PAS-08 text, artifact present, and a value-level `Eval` accept of signatory "owner").
- Positions still silent: AuthoritySpent bare operand (B1) and hex-alphabet digest names (B2).
- (b) Location: `file:line:col` at the identifier span in every probe; not emitted for declared consts, datum fields or quoted literals (`p17`, examples/pascard/shared_signer.pascard, FC01 claim: zero W001 lines in survey logs for those). `pascard check` also prints W001 after `ok:` (checked `p01`).
- (c) No value or accept/reject change: author survey `paswp/r1/survey/rows.tsv` re-tallied: 558 rows, 284 accept/accept, 274 refuse/refuse, 0 flips, 284/284 `bytes=SAME`. Independent spot-check (`bytes.sh`, every 19th tracked file, 15 files × {default, -O 1} × both exes): 16 SAME pairs, 14 refuse/refuse pairs, 0 DIFF, 0 rc flips, no non-STRUCT-W stderr delta. All 26 probe programs: identical UPLC md5 HEAD vs MAIN wherever both compile.

### 2. P2

`p08` (census bad02, `purpose spending;`) → HEAD `5:3: error: [PASC-E2330] MintsExactlyOne() states a minting policy leg, but the declared purpose is Spending; …`; MAIN gave generic E022 at the same span. `p10` purpose rewarding → E2330 naming Rewarding. `p11` no purpose line → E2330 naming Spending (the default). `p09` purpose minting → `rc=0`, identical UPLC on both exes (08405be9…). `--family-diagnostic` on p08 changes only the code field E022→E2330 (expected, same span). Survey: E022 62→60, E2330 0→2 (CU-019 default and -O 1), no accept→refuse flips. `pascard check p08` also reports E2330.

### 3. P3

`Makefile:603` glob run with the HEAD exe from the worktree: 22 files, 22 ok, 0 fail (author wrote 23; the glob expands to 22 here — cosmetic). Retired fixtures still refuse `PASC-CLI-LEGACY-RETIRE` (`fixtures/accept.pascard`, `multi_require.pascard` checked). `git diff --stat 3b46a4858..aaf1e3023 -- test/pascard/fixtures examples` is empty: no fixture added, moved or deleted. `test_rt_p1_legacy_retire.ml` pins the retirement code on four inline legacy sources plus canonical/script-record controls; `test_l31_legacy_fence.ml` reads `fixtures/require_chain.pascard` through the sealed legacy parser. Both are dune test stanzas (`test/pascard/dune:711,752`). The gate is not hollow: it exercises 2 current fixtures, 6 examples, 13 family ports and the locked FC01 fixture through `pascard check`. NONBLOCKING note: the other 15 retired fixture files are now read by no target at all (their refusal is pinned on inline twins, not on the files) — evidence kept, but unexercised.

### 4. P4 / P5

- FC01 claim: HEAD default stderr 3 lines (`summary: DeepNesting x2 (post-opt x1, pre-opt x1)`, `ExcessiveBuiltinApplications x1`, `UnusedBinding x12 (post-opt x4, pre-opt x8)`); HEAD `--verbose` 15 lines, byte-identical to MAIN's default 15 lines; UPLC identical. The verbose kinds tally (1+1 DeepNesting, 1 Excessive, 8+4 Unused) matches the summary counts, so nothing is dropped. Code: `pascard_main.ml:79-141` partitions only `code = "BE-UPLC-STRUCT-W" && severity = Warning`; errors and every other code print in full; unparsed renderings fall into an `other` bucket rather than vanish. Error path `p04`: non-STRUCT-W stderr identical HEAD vs MAIN. `--family-diagnostic` success path: identical (empty) on both exes; `cmd_check` untouched (still full `print_diagnostics`).
- P5: `pascard check --help|-h|help` prints the new usage, rc 0 (MAIN: `fail: --help … PC-PARSE`). Sibling CLIs still treat `--help` as a filename (out of scope, as the report says). NONBLOCKING: the new check usage advertises `--unchecked=…/--checked=…`, but `pascard check --checked=all FILE` → `Usage: pascard check FILE.pascard`, rc 1 (`pascard_main.ml:962-968` only accepts `check PATH`). The sentence was copied from the compile usage; either drop it from `check_usage` or say the classes are source directives for `check`.

### 5. P6 authority table (3 spot-checks)

- E2504 ×5 → APPROVED: verified all five units are `plutus v3` era-route files with in-file `type … record f:PaymentKeyHash` (CU-032:43, CU-148:41, CU-231:84, CU-235:78, CU-236:45). PAS-05 (amended, route-landed 2026-10-03) text: "a datum record imported through `uses` must also be declared in-file to compile … Field spellings in an in-file declaration follow the route's builtin lattice (`PubKeyHash`/`Integer`)". That governs these declarations. `subrange_typing.ml:22` accepts both spellings as type names but `:98 is_bytes_backed typ = typ = "PubKeyHash"` is what SignedBy requires, hence E2504. Wire shape: the re-spell changes one type name in the declaration only (diff CU-032 vs `paswp/r1/probes/CU-032-respell.pascard`: line 43 `PaymentKeyHash`→`PubKeyHash`); field reads are positional, so the datum Constr layout is unchanged; re-spell compiles `rc=0` on HEAD. Verdict and quote check out. The PAS-04 ("evidenced field types are PaymentKeyHash and Integer") vs PAS-05-amended tension the author flags is real and worth a register amendment note in WP2.
- E010 CU-201 → DEFERRED: PAS-11 amended quote verified verbatim ("never pad or fabricate the AuthoritySpent TxId … the row stays refused rather than re-pointed at invented bytes"); the unit itself keeps `AuthoritySpent("abc123", 0)` and its header says the literal "can never pass a decoding route". Correct. (The author's second quote attributed to the CU-201 header is not in the `.pascard`; immaterial.)
- E022 (a) minting case-dispatch → UNADDRESSED: PAS-11 (both amendments) sanctions only the flat FC04 idiom in a `purpose minting` shell; PAS-22 DON'T confines value predicates to flat bodies; no rule prescribes case-dispatched minting. Verdict is correct as a "needs user decision" row. Also note B1 above touches this class: a WP2 that admits case-dispatched minting must land on the fixed TxId operand law.

### 6. Tests and protected paths

- `git diff 3b46a4858..aaf1e3023 -- test/`: additions only (`test_undeclared_ident_atoms.ml`, `test_cli_diag_summary.ml`, two dune stanzas, one new gen10 cell) plus exactly the expected pin moves: three `must_codes` E022→E2330 (gen10/gen5/gen7) and the PC-03 `pascard_cmi_digest` 967b12c9…→e436293e… (Lower and Surface_bridge digests unchanged; the `parsed.warnings` field and the resolver result type are additive). No assertion weakened or deleted.
- Protected paths: `git diff 3b46a4858..aaf1e3023 -- 'src/midnight*' test/golden/midnight 'examples/midnight*' '*.compact' test/family/locked_fc01` → 0 bytes.
- Warnings reach every production entry: `Canonical_v2.compile_source_with` (used by `Product_compile.compile_source_v2_with:907`) and `check_source` append them; `recovery_vault.ml:236` and `flagship_envelope.ml:332` parse-then-discard but recompile through `compile_source`, so nothing is lost on the shipped route.

## NONBLOCKING (backlog)

1. `check_usage` advertises `--unchecked/--checked` that `pascard check` does not parse (above, P5).
2. Digest length is never validated: `Sha256("deadbeef")` (quoted, 4 bytes) compiles; a SHA-256 digest is 32 bytes, so such a program can only reject. Pre-existing; consider E005/E010 at the literal (both routes).
3. `Sha256(<odd-length hex name>)` refuses with the generic `PASC-P5-E022 unsupported teaching lowering` that never names the identifier (p04); folds into the B2 fix.
4. 15 retired `test/pascard/fixtures/*.pascard` are now exercised by no target; if the intent is "evidence kept", a one-line expected-refusal loop (or listing them in `test_rt_p1_legacy_retire.ml`) would keep the files themselves pinned.
5. `AuthoritySpent` unquoted operand on the era route (`p20`) refuses with a misleading `PC-PARSE canonical path Context.Tx.ValuePaidToAtLeast expects component "valuepaidtoatleast", got "AuthoritySpent"`; pre-existing parser message.
6. Report discrepancies (cosmetic): W001 files 10 vs 9 observed; check-pascard glob 23 vs 22 observed.

## Commands (abridged; full logs in the probe directory)

```
run.sh p/pXX.pascard                       # HEAD and MAIN compile, rc, uplc md5, non-STRUCT-W stderr
grep -o '#[0-9a-f]*' out/p0{2,3,5,6,7}_*.HEAD.uplc   # byte constants cited above
bash bytes.sh                              # 15 tracked files × {def,-O 1} × {HEAD,MAIN}: 0 DIFF, 0 flips
HEAD compile FC01 claim [--verbose] ; MAIN compile FC01 claim   # 3 / 15 / 15 lines, verbose == MAIN
HEAD compile --family-diagnostic ... FC01 claim | p08           # identical / code-only delta
for f in <Makefile:603 glob>; do HEAD check $f; done            # 22 ok, 0 fail
HEAD check --help|-h|help ; HEAD check --checked=all FILE       # usage rc 0 ; "Usage:" rc 1
awk tally of paswp/r1/survey/rows.tsv                            # 284 A/A, 274 R/R, 284 SAME
git diff 3b46a4858..aaf1e3023 -- test/ ; -- <protected paths>    # pins only ; empty
```

No background processes were started; nothing was written outside `.../codex/eq/paswp-probes/r1/`.
