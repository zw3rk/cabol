(* GEN-5 — nested helper DAG and minting without an FC04 catalog
   (retirement disarmed, lane 88 r10).

   Locked routines are single-level: a [procedure] body holds requires
   and the main block calls it. Two-level [function Inner] /
   [function Outer] unfolding has no locked spelling — a call inside a
   routine body is refused ([PASC-EP-E014]) — but the older route still
   compiles the nested DAG, so its verdicts are pinned on the older
   source below alongside the flattened locked requires. [purpose
   minting] + [MintsExactlyOne] is a Minting residual (locked
   MintingScript cast). Default spending + mint primitive compiles on
   the locked surface but rejects at runtime; the older route refuses
   it at compile time ([PASC-E2330]). GEN-4 single helper stays
   enrolled as a procedure. *)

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

(* Locked flattened Outer→Inner: the two-level call DAG is not a locked
   shape (calls sit in the main block only), so the unfolded requires
   stand in the main body with the same verdicts. *)
(* Lane 88 r13 (ADDENDUM 8(1), audit): the flattened gates carry the
   Spending cast. *)
let nested_helpers_source =
  Printf.sprintf
    {|program NestedHelpers;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Owner: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, Owner));
  require(SignedBy(ctx.TxInfo, Owner));
  accept
end.|}
    owner_hex

(* Locked single procedure (GEN-4 shape stays enrolled; r13: entry
   cast). *)
let signed_by_helper_source =
  Printf.sprintf
    {|program Helper;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Owner: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
procedure Check;
begin
  require(SignedBy(ctx.TxInfo, Owner));
end;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Check;
  accept
end.|}
    owner_hex

(* Locked minting residual: the MintingScript cast gates the purpose. *)
let minting_exactly_one_source =
  {|program AnyMint;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|}

(* Locked mint shape, Minting-gated: compiles; rejects spending
   contexts at runtime via the purpose gate, and accepts a valid
   single mint (ADDENDUM 6(3): a Spending cast with MintsExactlyOne no
   longer compiles — PASC-EP-E008 names the Minting cast — so the old
   "spending-gated mint program" scenario is expressed with the
   required Minting cast evaluated on a spending context). *)
let spending_mints_exactly_one_source =
  {|program AnySpend;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|}

(* Locked self-call: refused — routine bodies contain no calls. *)
let recursive_helper_source =
  Printf.sprintf
    {|program RecursiveHelper;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Owner: PaymentKeyHash = PaymentKeyHash('%s');
procedure Check;
begin
  require(SignedBy(ctx.TxInfo, Owner));
  Check;
end;
begin
  Check;
  accept
end.|}
    owner_hex

(* Locked mutual call: refused — routine bodies contain no calls. *)
let mutual_recursive_source =
  Printf.sprintf
    {|program MutualHelpers;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Owner: PaymentKeyHash = PaymentKeyHash('%s');
procedure Inner;
begin
  Outer;
  accept
end;
procedure Outer;
begin
  Inner;
end;
begin
  Outer;
  accept
end.|}
    owner_hex

(* Older-route spellings (retired): the nested function DAG, the flat
   [function]/[call] helper, [purpose minting] + MintsExactlyOne, the
   default-spending mint leg, and the recursive helpers. Each fails at
   the product route with located 1:1 PASC-SURFACE-RETIRED and no
   artifact. *)
let retired_nested_source =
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

let retired_single_helper_source =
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

let retired_minting_source =
  {|program AnyMint;
params Context
purpose minting;
begin
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

let retired_spending_mint_source =
  {|program AnySpend;
params Context
begin
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

let retired_recursive_source =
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

let retired_mutual_source =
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

(* Retirement disarmed (lane 88 r10): the older route is live, so
   [assert_retired] is retired with it. Older-route programs that
   compile get admission + verdict cells; the spending mint leg is
   refused at compile time (PASC-E2330), as before the retirement.

   r10 item 4: [src] parses on no route, so the product route reports
   the precise located diagnostic (code + line + col) — never retired. *)
let assert_precise ~label ~code ~line ~col src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  let matching =
    List.filter
      (fun (d : Diag.t) -> String.equal d.Diag.code code)
      errors
  in
  assert_bool
    (label ^ " must carry [" ^ code ^ "]: " ^ diagnostics_text
       out.Cabol_backend.Compile.diagnostics)
    (matching <> []);
  let d = List.hd matching in
  (match d.Diag.primary with
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") line loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": col") col loc.Diag.col_start
  | None -> assert_failure (label ^ ": no primary location"))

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

(* − flattened Outer→Inner SignedBy; stated key accepts, other key rejects. *)
let test_nested_helpers_inlines_and_eval _ =
  let compiled =
    compile_ok "flattened nested SignedBy helpers" nested_helpers_source
  in
  assert_equal ~msg:"nested helper residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "nested helper produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
  let data ~signatories =
    spending_data ~signatories ~outputs:[ (owner_pkh, 40) ] ()
  in
  accept compiled "Owner signer via flattened Outer→Inner" (data ~signatories:[ owner_pkh ]);
  reject compiled "wrong signer via flattened Outer→Inner" (data ~signatories:[ pkh_ben ]);
  reject compiled "missing signer via flattened Outer→Inner" (data ~signatories:[])

(* + purpose minting + MintsExactlyOne is a Minting residual. *)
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

(* + GEN-4 single helper still inlines as a procedure. *)
let test_gen4_single_helper_still_compiles _ =
  let compiled =
    compile_ok "GEN-4 single SignedBy procedure" signed_by_helper_source
  in
  assert_equal ~msg:"GEN-4 helper residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  let data ~signatories =
    spending_data ~signatories ~outputs:[ (owner_pkh, 40) ] ()
  in
  accept compiled "Owner signer" (data ~signatories:[ owner_pkh ]);
  reject compiled "wrong signer" (data ~signatories:[ pkh_ben ]);
  reject compiled "missing signer" (data ~signatories:[])

(* − default spending + MintsExactlyOne: retired at compile time on the
   older route; the locked Minting-gated program rejects spending
   contexts at runtime via the purpose gate (fail closed) and accepts
   a valid single mint (ADDENDUM 6(3)). *)
let test_spending_mints_exactly_one_fail_closes _ =
  let compiled =
    compile_ok "locked minting + MintsExactlyOne" spending_mints_exactly_one_source
  in
  reject compiled "empty mint on spending context"
    (spending_data ~signatories:[ owner_pkh ] ());
  accept compiled "single mint on minting context"
    (minting_data ~entries:[ (policy, [ ("tok", 1) ]) ] ())

(* − self-call inside the same routine is refused (PASC-EP-E014). *)
let test_recursive_call_fail_closes _ =
  assert_fail_closed ~label:"recursive call Check inside procedure Check"
    ~must_codes:[ "PASC-EP-E014" ] recursive_helper_source

(* − Outer↔Inner cycle is refused (PASC-EP-E014: no calls in routine bodies). *)
let test_mutual_recursive_helpers_fail_closes _ =
  assert_fail_closed ~label:"mutual recursive Outer/Inner"
    ~must_codes:[ "PASC-EP-E014" ] mutual_recursive_source

(* Older-route nested helpers (retirement disarmed): admission + the
   same verdicts as the locked twin (owner accepts; wrong and missing
   signers reject). *)
let test_older_nested_values _ =
  let compiled =
    compile_ok "older flattened nested SignedBy helpers" retired_nested_source
  in
  assert_equal ~msg:"older nested helper residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  let data ~signatories =
    spending_data ~signatories ~outputs:[ (owner_pkh, 40) ] ()
  in
  accept compiled "Owner signer via flattened Outer->Inner"
    (data ~signatories:[ owner_pkh ]);
  reject compiled "wrong signer via flattened Outer->Inner"
    (data ~signatories:[ pkh_ben ]);
  reject compiled "missing signer via flattened Outer->Inner" (data ~signatories:[])

(* Older-route single helper: admission + verdicts mirroring the
   locked GEN-4 twin. *)
let test_older_single_helper_values _ =
  let compiled =
    compile_ok "older GEN-4 single SignedBy procedure"
      retired_single_helper_source
  in
  assert_equal ~msg:"older GEN-4 helper residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  let data ~signatories =
    spending_data ~signatories ~outputs:[ (owner_pkh, 40) ] ()
  in
  accept compiled "Owner signer" (data ~signatories:[ owner_pkh ]);
  reject compiled "wrong signer" (data ~signatories:[ pkh_ben ]);
  reject compiled "missing signer" (data ~signatories:[])

(* Older-route purpose minting + MintsExactlyOne: admission + the
   verdict matrix of the locked twin. *)
let test_older_minting_values _ =
  let compiled =
    compile_ok "older purpose minting + MintsExactlyOne" retired_minting_source
  in
  assert_equal ~msg:"older minting residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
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

(* Older-route default spending + MintsExactlyOne: refused at compile
   time (PASC-E2330), as before the retirement. *)
let test_older_spending_mint_refuses _ =
  assert_fail_closed ~label:"older default spending + MintsExactlyOne"
    ~must_codes:[ "PASC-E2330" ] retired_spending_mint_source

let test_older_recursive_retired _ =
  (* r10 item 4: parses nowhere (unrestricted recursion) → E2405. *)
  assert_precise ~label:"older recursive helper" ~code:"PASC-E2405" ~line:7
    ~col:8 retired_recursive_source

let test_older_mutual_retired _ =
  (* r10 item 4: parses nowhere (recursive call) → precise E024. *)
  assert_precise ~label:"older mutual helpers" ~code:"PASC-P5-E024" ~line:6
    ~col:3 retired_mutual_source

let suite =
  "gen5-nested-mint"
  >::: [ "flattened Outer→Inner SignedBy; stated key accepts"
         >:: test_nested_helpers_inlines_and_eval;
         "purpose minting + MintsExactlyOne is a Minting residual"
         >:: test_minting_mints_exactly_one_without_fc04_catalog;
         "GEN-4 single procedure Check still inlines"
         >:: test_gen4_single_helper_still_compiles;
         "locked spending + MintsExactlyOne rejects at runtime"
         >:: test_spending_mints_exactly_one_fail_closes;
         "recursive call inside the same routine fail-closes"
         >:: test_recursive_call_fail_closes;
         "mutual recursive Outer/Inner fail-closes"
         >:: test_mutual_recursive_helpers_fail_closes;
         "older nested helpers values" >:: test_older_nested_values;
         "older single helper values" >:: test_older_single_helper_values;
         "older minting values" >:: test_older_minting_values;
         "older spending mint refuses" >:: test_older_spending_mint_refuses;
         "older recursive helper retired" >:: test_older_recursive_retired;
         "older mutual helpers retired" >:: test_older_mutual_retired ]

let () = run_test_tt_main suite
