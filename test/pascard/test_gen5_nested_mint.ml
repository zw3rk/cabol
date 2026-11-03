(* GEN-5 — nested helper DAG and minting without an FC04 catalog.

   Two-level [function Inner] / [function Outer] unfolding is admitted on
   the public [Pascard.compile_source] path. Recursion still fail-closes.
   [purpose minting] + [MintsExactlyOne] is a Minting residual (no
   authority-spent / nft / one-shot names). Default spending + mint
   primitive fail-closes. GEN-4 single helper stays enrolled. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Diag = Cabol_backend.Diagnostic

let pkh_ben = "ben"

let owner_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let owner_bytes =
  let n = String.length owner_hex in
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub owner_hex (2 * i) 2)))

let owner_pkh = Bytes.to_string owner_bytes

let nested_helpers_source =
  Printf.sprintf
    {|program NestedHelpers;
params Context
const Owner: PaymentKeyHash = "%s";
function Inner
begin
  require Context.Tx.SignedBy(Owner);
  accept
end-function
function Outer
begin
  call Inner
end-function
begin
  call Outer
end.|}
    owner_hex

let signed_by_helper_source =
  Printf.sprintf
    {|program Helper;
params Context
const Owner: PaymentKeyHash = "%s";
function Check
begin
  require Context.Tx.SignedBy(Owner);
  accept
end-function
begin
  call Check
end.|}
    owner_hex

let minting_exactly_one_source =
  {|program AnyMint;
params Context
purpose minting;
begin
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

let spending_mints_exactly_one_source =
  {|program AnySpend;
params Context
begin
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

let recursive_helper_source =
  Printf.sprintf
    {|program RecursiveHelper;
params Context
const Owner: PaymentKeyHash = "%s";
function Check
begin
  require Context.Tx.SignedBy(Owner);
  call Check
  accept
end-function
begin
  call Check
end.|}
    owner_hex

let mutual_recursive_source =
  Printf.sprintf
    {|program MutualHelpers;
params Context
const Owner: PaymentKeyHash = "%s";
function Inner
begin
  call Outer
  accept
end-function
function Outer
begin
  call Inner
end-function
begin
  call Outer
end.|}
    owner_hex

let compile src = Cabol_pascard.Pascard.compile_source src

let diagnostics_text (ds : Diag.t list) =
  String.concat "\n" (List.map Diag.to_string ds)

let compile_ok label src =
  let out = compile src in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: " ^ diagnostics_text
           out.Cabol_backend.Compile.diagnostics)

let contains_ci haystack needle =
  let h = String.lowercase_ascii haystack in
  let n = String.lowercase_ascii needle in
  let rec loop i =
    if i + String.length n > String.length h then false
    else if String.sub h i (String.length n) = n then true
    else loop (i + 1)
  in
  String.length n = 0 || loop 0

let spending_data ?(signatories = []) ?(outputs = [ (pkh_ben, 40) ]) () =
  Fx.to_script_context_data ~signatories ~validity_lower:0 ~output_addrs:outputs
    (Fx.Spending
       {
         tx_id = "gen5-nested-mint";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = pkh_ben;
       })

let policy = String.make 28 'p'

let minting_data ?(entries = []) () =
  Fx.to_script_context_data
    ~mint:(Fx.data_mint_value entries)
    (Fx.Minting
       {
         currency_symbol = policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let accept artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let reject artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure _ -> ()
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let error_diagnostics out =
  List.filter
    (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

let assert_fail_closed ~label ~must_codes src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors = error_diagnostics out in
  assert_bool
    (label ^ " must error: " ^ diagnostics_text out.Cabol_backend.Compile.diagnostics)
    (errors <> []);
  let text = diagnostics_text errors in
  assert_bool
    (label ^ " must not emit a vault residual: " ^ text)
    (not
       (contains_ci text "unknown vault action"
       || contains_ci text "unknown recovery action"
       || contains_ci text "family-fc05"));
  assert_bool
    (label ^ " must mention " ^ String.concat " or " must_codes ^ ": " ^ text)
    (List.exists
       (fun code ->
         List.exists
           (fun (d : Diag.t) -> String.equal d.Diag.code code)
           errors)
       must_codes)

(* − Outer calls Inner SignedBy; stated key accepts, other key rejects. *)
let test_nested_helpers_inlines_and_eval _ =
  let compiled =
    compile_ok "nested Inner/Outer SignedBy helpers" nested_helpers_source
  in
  assert_equal ~msg:"nested helper residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "nested helper produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
  let data ~signatories =
    spending_data ~signatories ~outputs:[ (owner_pkh, 40) ] ()
  in
  accept compiled "Owner signer via Outer→Inner" (data ~signatories:[ owner_pkh ]);
  reject compiled "wrong signer via Outer→Inner" (data ~signatories:[ pkh_ben ]);
  reject compiled "missing signer via Outer→Inner" (data ~signatories:[])

(* + purpose minting + MintsExactlyOne compiles; residual purpose is Minting. *)
let test_minting_mints_exactly_one_without_fc04_catalog _ =
  assert_bool "minting source has no AuthoritySpent catalog name"
    (not (contains_ci minting_exactly_one_source "AuthoritySpent"));
  assert_bool "minting source has no nft catalog name"
    (not (contains_ci minting_exactly_one_source "nft"));
  assert_bool "minting source has no one-shot catalog name"
    (not (contains_ci minting_exactly_one_source "one-shot"));
  assert_bool "minting source has no fc04 catalog name"
    (not (contains_ci minting_exactly_one_source "fc04"));
  let compiled =
    compile_ok "purpose minting + MintsExactlyOne" minting_exactly_one_source
  in
  assert_equal ~msg:"minting residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "minting produced UPLC" (String.length compiled.Arts.uplc_text > 0);
  accept compiled "exactly one token of this policy"
    (minting_data ~entries:[ (policy, [ ("tok", 1) ]) ] ());
  accept compiled "unrelated extra policy is allowed"
    (minting_data
       ~entries:[ ("other", [ ("junk", 5) ]); (policy, [ ("tok", 1) ]) ]
       ());
  reject compiled "empty mint" (minting_data ~entries:[] ());
  reject compiled "quantity two"
    (minting_data ~entries:[ (policy, [ ("tok", 2) ]) ] ());
  reject compiled "two token names"
    (minting_data ~entries:[ (policy, [ ("tok", 1); ("two", 1) ]) ] ());
  reject compiled "spending context is not a minting residual"
    (spending_data ~signatories:[ owner_pkh ] ())

(* + GEN-4 single helper still inlines. *)
let test_gen4_single_helper_still_compiles _ =
  let compiled =
    compile_ok "GEN-4 single SignedBy helper via call" signed_by_helper_source
  in
  assert_equal ~msg:"GEN-4 helper residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  let data ~signatories =
    spending_data ~signatories ~outputs:[ (owner_pkh, 40) ] ()
  in
  accept compiled "Owner signer" (data ~signatories:[ owner_pkh ]);
  reject compiled "wrong signer" (data ~signatories:[ pkh_ben ]);
  reject compiled "missing signer" (data ~signatories:[])

(* − default spending + MintsExactlyOne fail-closes with the located
   purpose refusal [PASC-E2330] naming Spending (lane 49 P2). *)
let test_spending_mints_exactly_one_fail_closes _ =
  assert_fail_closed ~label:"default spending + MintsExactlyOne"
    ~must_codes:[ "PASC-E2330" ] spending_mints_exactly_one_source

(* − recursive call inside the same function fail-closes. *)
let test_recursive_call_fail_closes _ =
  assert_fail_closed ~label:"recursive call Check inside function Check"
    ~must_codes:[ "PASC-E2405"; "PASC-P5-E024" ] recursive_helper_source

(* − Outer↔Inner cycle is not a finite DAG. *)
let test_mutual_recursive_helpers_fail_closes _ =
  assert_fail_closed ~label:"mutual recursive Outer/Inner"
    ~must_codes:[ "PASC-P5-E024" ] mutual_recursive_source

let suite =
  "gen5-nested-mint"
  >::: [ "Outer calls Inner SignedBy; stated key accepts"
         >:: test_nested_helpers_inlines_and_eval;
         "purpose minting + MintsExactlyOne is a Minting residual"
         >:: test_minting_mints_exactly_one_without_fc04_catalog;
         "GEN-4 single call Check still inlines"
         >:: test_gen4_single_helper_still_compiles;
         "default spending + MintsExactlyOne fail-closes"
         >:: test_spending_mints_exactly_one_fail_closes;
         "recursive call inside the same function fail-closes"
         >:: test_recursive_call_fail_closes;
         "mutual recursive Outer/Inner fail-closes"
         >:: test_mutual_recursive_helpers_fail_closes ]

let () = run_test_tt_main suite
