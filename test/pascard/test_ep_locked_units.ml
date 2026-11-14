(* EP-PASCARD — locked compiler unit tests (M1).

   White-box coverage for the Ep_* modules that the verdict suite
   (test_ep_locked_m1) exercises only end to end: dispatch ownership,
   located checker refusals, the embedded-unit drift pin, and the
   structural distinctness of the run-time diagnostics (the backend
   drops TError text at codegen, so Nothing-vs-malformed distinctness
   is asserted on the lowered CPS). *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module C = Cabol_cps.Cps_ast
module Ep_syntax = Cabol_pascard.Ep_syntax
module Ep_lex = Cabol_pascard.Ep_lex
module Ep_parse = Cabol_pascard.Ep_parse
module Ep_check = Cabol_pascard.Ep_check
module Ep_lower = Cabol_pascard.Ep_lower
module Ep_units = Cabol_pascard.Ep_units
module Ep_compile = Cabol_pascard.Ep_compile

(* Workspace root discovered from the executable location (rb01 pattern):
   the PASCARD_WORKSPACE_ROOT stanza variable expands to a path relative
   to the action directory, which resolves into the build tree under dune
   (only materialized deps visible there); exe-relative discovery always
   lands on the source tree that holds the corpus. *)
let workspace_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then
        failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let repo_path rel = Filename.concat workspace_root rel

let read_text path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let locked_fixture_path =
  repo_path "test/family/locked_fc01/family_vesting_claim.pascard"

let contains ~sub text =
  let n = String.length sub and m = String.length text in
  let rec go i =
    if i + n > m then false
    else if String.sub text i n = sub then true
    else go (i + 1)
  in
  n = 0 || go 0

(* ------------------------------------------------------------------ *)
(* Fixture program text (same shape as the locked fixture).           *)
(* ------------------------------------------------------------------ *)

let fixture_src = {|
program FamilyVestingClaim;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;

  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.
|}

let check_errors src =
  match Ep_parse.parse_program ~file:"<unit>" src with
  | Error e -> [ ("PASC-EP-E002", e.Ep_parse.at) ]
  | Ok prog -> (
      match Ep_check.check_program prog with
      | Error e -> [ (e.Ep_check.code, e.Ep_check.at) ]
      | Ok _ -> [])

let assert_check_error ~label ~code src =
  match check_errors src with
  | [ (got, _) ] ->
      assert_equal ~msg:(label ^ ": code") code got
  | [] -> assert_failure (label ^ ": expected an error, got none")
  | _ :: _ :: _ -> assert_failure (label ^ ": expected one error")

let assert_check_error_at ~label ~code ~line ~col src =
  match check_errors src with
  | [ (got, at) ] ->
      assert_equal ~msg:(label ^ ": code") code got;
      assert_equal ~msg:(label ^ ": line") line at.Ep_syntax.start_p.line;
      assert_equal ~msg:(label ^ ": col") col at.Ep_syntax.start_p.col
  | [] -> assert_failure (label ^ ": expected an error, got none")
  | _ :: _ :: _ -> assert_failure (label ^ ": expected one error")

(* ------------------------------------------------------------------ *)
(* Dispatch ownership.                                                *)
(* ------------------------------------------------------------------ *)

let test_dispatch_fixture_is_locked _test_ctxt =
  assert_bool "fixture text routes to the locked compiler"
    (Ep_compile.is_locked_surface fixture_src);
  assert_bool "locked fixture file routes to the locked compiler"
    (Ep_compile.is_locked_surface (read_text locked_fixture_path))

let legacy_sources =
  [
    (* P-4: the single-cast source formerly listed here is now the
       locked surface (test_dispatch_single_cast_locked). *)
    ("canonical route has no uses", {|program SharedSigner;
params Context
begin
  accept
end.
|} );
    ( "older surface with a uses line keeps the legacy route",
      {|program FamilyGiftSimple;
uses PlutusV3;
plutus v3
purpose spending
type GiftDatum record beneficiary:PubKeyHash
params Context: ScriptContext of GiftDatum
redeemer _
begin
  accept
end.
|} );
    ( "purpose line keeps the legacy route",
      {|program FamilyGiftSimple;
plutus v3
purpose spending
type GiftDatum record beneficiary:PubKeyHash
params Context: ScriptContext of GiftDatum
redeemer _
begin
  accept
end.
|} );
  ]

let test_dispatch_legacy_keeps_route _test_ctxt =
  List.iter
    (fun (label, src) ->
      assert_bool
        ("must not route to the locked compiler: " ^ label)
        (not (Ep_compile.is_locked_surface src)))
    legacy_sources

(* Lane l88 rewrite set: the corpus units ported to the locked surface
   (batches b2a/b2b/b2c/b2d, plus r2 capability exemplars). Every other
   census file keeps a retired route. Controller decisions extend this
   set; update it with them. *)
let lane_l88_locked_corpus =
  [
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-025-cardano-foundation-template-payment-spli/CU-025-cardano-foundation-template-payment-spli.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-081-cardano-ctf-aiken-challenges/CU-081-cardano-ctf-aiken-challenges.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/CU-082-wingriders-parsing-comparison.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.pascard";
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.pascard";
  ]

(* Lane l88 rewrite outside the census: CU-125 never compiled on any route
   (PASC-P5-E010, self-documented in its header), so the 2026-10-12 baseline
   census does not list it; its rewrite is the first compiling version and
   routes locked. Asserted by direct read. *)
let lane_l88_locked_uncensused =
  [
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.pascard";
  ]

let test_dispatch_corpus_locked_set _test_ctxt =
  (* The lane baseline is the corpus census: every listed file except
     the locked fixture is walked, and the locked-routed set must be
     exactly the lane-88 rewrite set. (Directory walking is avoided:
     under dune the test sees declared deps only.) *)
  let baseline = read_text (repo_path "test/pascard/ep_pascard_baseline.txt") in
  let files =
    String.split_on_char '\n' baseline
    |> List.filter_map (fun line ->
        let line = String.trim line in
        if line = "" || line.[0] = '#' then None
        else
          match String.split_on_char '|' line with
          | path :: _ ->
              let path = String.trim path in
              if path = "test/family/locked_fc01/family_vesting_claim.pascard"
              then None
              else Some path
          | [] -> None)
  in
  assert_bool "baseline census is non-empty" (files <> []);
  (* Census reads are loud: a missing baseline file is a guard failure,
     not a silent non-locked vote (a silent "" once masked 152 files). *)
  let routed =
    List.filter
      (fun path -> Ep_compile.is_locked_surface (read_text (repo_path path)))
      files
  in
  let sort = List.sort String.compare in
  assert_equal ~msg:"locked corpus set is exactly the lane-88 rewrite set"
    ~printer:(String.concat "; ") (sort lane_l88_locked_corpus) (sort routed);
  List.iter
    (fun path ->
      assert_bool
        ("uncensused rewrite routes locked: " ^ path)
        (Ep_compile.is_locked_surface (read_text (repo_path path))))
    lane_l88_locked_uncensused

(* ------------------------------------------------------------------ *)
(* Checker refusals (each located, each coded).                       *)
(* ------------------------------------------------------------------ *)

let with_body body_src =
  Printf.sprintf
    {|program T;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
begin
%s
end.
|}
    body_src

let full_casts =
  {|  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
|}

let test_check_unknown_unit _test_ctxt =
  assert_check_error_at ~label:"unknown unit" ~code:"PASC-EP-E003" ~line:2
    ~col:16
    {|program T;
uses PlutusV3, BogusUnit;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  accept
end.
|}

let test_check_duplicate_unit _test_ctxt =
  assert_check_error ~label:"duplicate unit" ~code:"PASC-EP-E004"
    {|program T;
uses PlutusV3, PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  accept
end.
|}

let test_check_old_vocab_refused _test_ctxt =
  (* PubKeyHash/Integer are the Menhir route's vocabulary, not the
     locked one. *)
  assert_check_error ~label:"old vocab type" ~code:"PASC-EP-E005"
    {|program T;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
  Who: PlutusV3.PubKeyHash;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  accept
end.
|}

let test_check_as_type_mismatch _test_ctxt =
  assert_check_error_at ~label:"as mismatch" ~code:"PASC-EP-E006" ~line:9
    ~col:3
    (with_body
       {|  SpendScript :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  accept
|})

let test_check_require_before_casts _test_ctxt =
  assert_check_error ~label:"require before casts" ~code:"PASC-EP-E007"
    (with_body
       {|  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  accept
|})

let test_check_unbound_var _test_ctxt =
  assert_check_error ~label:"unbound var" ~code:"PASC-EP-E007"
    (with_body
       {|  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  accept
|})

let test_check_unknown_predicate _test_ctxt =
  assert_check_error ~label:"unknown predicate" ~code:"PASC-EP-E008"
    (with_body
       (full_casts
      ^ {|  require(Frobnicate(ctx.TxInfo, ClaimDatum.beneficiary));
  accept
|}))

let test_check_bad_operand _test_ctxt =
  assert_check_error ~label:"bad operand" ~code:"PASC-EP-E008"
    (with_body
       (full_casts
      ^ {|  require(SignedBy(ctx.TxInfo, ClaimDatum.deadline));
  accept
|}))

let test_check_bad_selector _test_ctxt =
  assert_check_error ~label:"bad selector" ~code:"PASC-EP-E009"
    (with_body
       {|  SpendScript :=
    ctx.TxInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  accept
|})

let test_check_params_not_scriptcontext _test_ctxt =
  assert_check_error ~label:"params type" ~code:"PASC-EP-E010"
    {|program T;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: VestingDatumV1.VestingDatum;
begin
  accept
end.
|}

let test_check_plutus_v2_refused _test_ctxt =
  assert_check_error ~label:"plutus v2" ~code:"PASC-EP-E010"
    {|program T;
uses PlutusV3, VestingDatumV1;
plutus v2;
params ctx: PlutusV3.ScriptContext;
begin
  accept
end.
|}

let test_check_purpose_conflict _test_ctxt =
  assert_check_error ~label:"purpose conflict" ~code:"PASC-EP-E011"
    {|program T;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  MintScript: PlutusV3.MintingScript;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  MintScript :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  accept
end.
|}

let test_check_parse_error_located _test_ctxt =
  assert_check_error_at ~label:"parse error" ~code:"PASC-EP-E002" ~line:4
    ~col:1
    {|program T;
uses PlutusV3, VestingDatumV1;
plutus v3
params ctx: PlutusV3.ScriptContext;
begin
  accept
end.
|}

(* P-1 (closed by r2 capability 6): StartsAfter is on the locked
   surface (the strict interval linkage compares strictly); calling it
   checks clean. *)
let test_check_starts_after_admitted _test_ctxt =
  let src =
    {|program T;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(StartsAfter(ctx.TxInfo.Validity, 1000));
  accept
end.
|}
  in
  assert_bool "StartsAfter routes to the locked compiler"
    (Ep_compile.is_locked_surface src);
  assert_equal ~msg:"StartsAfter checks clean" [] (check_errors src)

(* The retired one-line record spelling stays on the locked compiler,
   which refuses it at the [type] keyword (E002, line 5 col 1). *)
let test_dispatch_retired_record_spelling_refused _test_ctxt =
  let src =
    {|program LockedDeclared;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type VestingDatum record beneficiary:PubKeyHash deadline:Integer
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  accept
end.
|}
  in
  assert_bool "retired spelling routes to the locked compiler"
    (Ep_compile.is_locked_surface src);
  assert_check_error_at ~label:"retired record spelling" ~code:"PASC-EP-E002"
    ~line:5 ~col:1 src

(* An older-surface program (purpose line) with a [uses] line keeps its
   route: it compiles to the same UPLC as without the line. The source is
   inline: the pre-lane-88 CU-001 body (that file now carries the locked
   port, lane l88 b2a). *)
let test_dispatch_uses_older_surface_same_uplc _test_ctxt =
  let plain =
    {|program CardanoFoundationTemplateAnonymousData;
plutus v3
purpose spending
params Context
begin
  accept
end.
|}
  in
  let lines = String.split_on_char '\n' plain in
  let with_uses =
    let rec insert = function
      | [] -> []
      | l :: rest
        when String.length l >= 8 && String.sub l 0 8 = "program " ->
          l :: "uses PlutusV3;" :: rest
      | l :: rest -> l :: insert rest
    in
    String.concat "\n" (insert lines)
  in
  assert_bool "the uses line was inserted" (with_uses <> plain);
  (* The older surface keeps its route with or without the uses line:
     both compile to the same UPLC. *)
  assert_bool "older surface must not route locked"
    (not (Ep_compile.is_locked_surface plain));
  assert_bool "older surface with uses must not route locked"
    (not (Ep_compile.is_locked_surface with_uses));
  let uplc src =
    match (Cabol_pascard.Pascard.compile_source src)
            .Cabol_backend.Compile.artifacts with
    | Some a -> a.Cabol_backend.Backend_artifacts.uplc_text
    | None -> assert_failure "older-surface source did not compile"
  in
  assert_equal ~msg:"same UPLC with and without the uses line"
    (uplc plain) (uplc with_uses)

(* P-4: one cast that names no purpose is still the locked surface; the
   datum read needs the purpose cast. *)
let test_dispatch_single_cast_locked _test_ctxt =
  let src =
    {|program T;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  D: VestingDatumV1.VestingDatum;
begin
  D :=
    ctx.ScriptInfo.Datum as VestingDatumV1.VestingDatum;
  accept
end.
|}
  in
  assert_bool "single non-purpose cast routes locked"
    (Ep_compile.is_locked_surface src);
  match Ep_compile.check_source src with
  | d :: _ ->
      assert_bool
        ("PASC-EP-E0xx code: " ^ d.Diag.code)
        (String.length d.Diag.code >= 10
        && String.sub d.Diag.code 0 9 = "PASC-EP-E");
      assert_bool "located" (d.Diag.primary <> None)
  | [] -> assert_failure "expected a refusal"

(* ------------------------------------------------------------------ *)
(* Embedded unit drift pin.                                           *)
(* ------------------------------------------------------------------ *)

let test_units_embedded_matches_lib_file _test_ctxt =
  let path = repo_path Ep_units.vesting_datum_v1_filename in
  assert_bool "lib unit file exists" (Sys.file_exists path);
  assert_equal ~msg:"embedded VestingDatumV1 equals src/pascard/lib copy"
    ~printer:(fun s -> s) (read_text path)
    Ep_units.vesting_datum_v1_source

let test_units_vesting_layout _test_ctxt =
  match Ep_units.load_embedded_vesting_datum () with
  | Error e ->
      assert_failure ("embedded unit broken: " ^ e.Ep_units.message)
  | Ok env -> (
      match Ep_units.find_record env "VestingDatum" with
      | None -> assert_failure "VestingDatum record missing"
      | Some record -> (
          (match Ep_units.find_field record "beneficiary" with
          | Some (0, Ep_units.F_scalar Ep_units.Bytes28) -> ()
          | _ -> assert_failure "beneficiary is not field 0 bytes28");
          (match Ep_units.find_field record "deadline" with
          | Some (1, Ep_units.F_scalar Ep_units.Int) -> ()
          | _ -> assert_failure "deadline is not field 1 int")))

(* ------------------------------------------------------------------ *)
(* Run-time diagnostics are structurally distinct in the CPS.         *)
(* ------------------------------------------------------------------ *)

let rec terror_messages term acc =
  match term with
  | C.TValue _ | C.TVar _ -> acc
  | C.TLet (_, v, b) -> terror_messages v (terror_messages b acc)
  | C.TLetCont (_, _, v, b) -> terror_messages v (terror_messages b acc)
  | C.TApp (f, args) ->
      List.fold_left (fun a t -> terror_messages t a) (terror_messages f acc)
        args
  | C.TContApp (_, args) ->
      List.fold_left (fun a t -> terror_messages t a) acc args
  | C.TPrimApp (_, args, _) ->
      List.fold_left (fun a t -> terror_messages t a) acc args
  | C.TIf (c, t, e) ->
      terror_messages c (terror_messages t (terror_messages e acc))
  | C.TSelect (r, _) -> terror_messages r acc
  | C.THalt v -> terror_messages v acc
  | C.TError msg -> msg :: acc
  | C.TLocated (_, t) -> terror_messages t acc

let test_lower_distinct_datum_diagnostics _test_ctxt =
  let prog =
    match Ep_parse.parse_program ~file:"<unit>" fixture_src with
    | Error e -> assert_failure ("fixture parse: " ^ e.Ep_parse.message)
    | Ok prog -> prog
  in
  let checked =
    match Ep_check.check_program prog with
    | Error e -> assert_failure ("fixture check: " ^ e.Ep_check.message)
    | Ok checked -> checked
  in
  let cps = Ep_lower.lower ~filename:"<unit>" checked in
  let messages = terror_messages cps.C.body [] in
  assert_bool "lowered CPS has rejects" (messages <> []);
  let has sub = List.exists (contains ~sub) messages in
  assert_bool "Nothing diagnostic present" (has "Nothing");
  assert_bool "malformed-datum diagnostic present"
    (has "malformed vesting datum");
  assert_bool "purpose-cast diagnostic present"
    (has "ScriptInfo cast to PlutusV3.SpendingScript");
  assert_bool "signer diagnostic present" (has "did not sign");
  assert_bool "validity diagnostic present" (has "before the datum deadline")

(* ------------------------------------------------------------------ *)
(* Lexer/parser hygiene: no global state, case-insensitive keywords.  *)
(* ------------------------------------------------------------------ *)

let test_parse_isolation _test_ctxt =
  let once () = Ep_parse.parse_program ~file:"<unit>" fixture_src in
  let prog_of = function
    | Ok prog -> prog
    | Error e -> assert_failure ("fixture parse: " ^ e.Ep_parse.message)
  in
  let p1 = prog_of (once ()) and p2 = prog_of (once ()) in
  assert_equal ~msg:"program name stable" p1.Ep_syntax.name.text
    p2.Ep_syntax.name.text;
  assert_equal ~msg:"statement count stable"
    (List.length p1.Ep_syntax.body)
    (List.length p2.Ep_syntax.body);
  (* A failing parse between two good ones changes nothing. *)
  let _ = Ep_parse.parse_program ~file:"<unit>" "program Broken(;" in
  let p3 = prog_of (once ()) in
  assert_equal ~msg:"statement count stable after failure"
    (List.length p1.Ep_syntax.body)
    (List.length p3.Ep_syntax.body)

let test_parse_case_insensitive_keywords _test_ctxt =
  let upper =
    {|PROGRAM T;
USES PlutusV3, VestingDatumV1;
PLUTUS v3;
PARAMS ctx: PlutusV3.ScriptContext;
VAR
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
BEGIN
  SpendScript :=
    ctx.ScriptInfo AS PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum AS VestingDatumV1.VestingDatum;
  REQUIRE(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  REQUIRE(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  ACCEPT
END.
|}
  in
  (match Ep_parse.parse_program ~file:"<unit>" upper with
  | Error e -> assert_failure ("upper-case parse: " ^ e.Ep_parse.message)
  | Ok prog -> (
      match Ep_check.check_program prog with
      | Error e ->
          assert_failure ("upper-case check: " ^ e.Ep_check.message)
      | Ok _ -> ()));
  assert_bool "upper-case routes to the locked compiler"
    (Ep_compile.is_locked_surface upper)

let () =
  run_test_tt_main
    ("ep-locked-units"
    >::: [
           "dispatch: fixture is locked" >:: test_dispatch_fixture_is_locked;
           "dispatch: legacy keeps route" >:: test_dispatch_legacy_keeps_route;
           "dispatch: corpus locked set is the lane-88 rewrite set"
           >:: test_dispatch_corpus_locked_set;
           "check: unknown unit" >:: test_check_unknown_unit;
           "check: duplicate unit" >:: test_check_duplicate_unit;
           "check: old vocab refused" >:: test_check_old_vocab_refused;
           "check: as-type mismatch" >:: test_check_as_type_mismatch;
           "check: require before casts" >:: test_check_require_before_casts;
           "check: unbound var" >:: test_check_unbound_var;
           "check: unknown predicate" >:: test_check_unknown_predicate;
           "check: bad operand" >:: test_check_bad_operand;
           "check: bad selector" >:: test_check_bad_selector;
           "check: params not ScriptContext"
           >:: test_check_params_not_scriptcontext;
           "check: plutus v2 refused" >:: test_check_plutus_v2_refused;
           "check: purpose conflict" >:: test_check_purpose_conflict;
           "check: parse error located" >:: test_check_parse_error_located;
          "check: StartsAfter admitted (P-1)" >:: test_check_starts_after_admitted;
          "dispatch: older surface with uses keeps its route (same UPLC)"
          >:: test_dispatch_uses_older_surface_same_uplc;
          "dispatch: retired record spelling refused"
          >:: test_dispatch_retired_record_spelling_refused;
          "dispatch: single cast is locked (P-4)"
          >:: test_dispatch_single_cast_locked;
           "units: embedded matches lib file"
           >:: test_units_embedded_matches_lib_file;
           "units: vesting layout" >:: test_units_vesting_layout;
           "lower: distinct datum diagnostics"
           >:: test_lower_distinct_datum_diagnostics;
           "parse: isolation" >:: test_parse_isolation;
           "parse: case-insensitive keywords"
           >:: test_parse_case_insensitive_keywords;
         ])
