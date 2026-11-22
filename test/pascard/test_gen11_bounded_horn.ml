(* GEN-11 — helper + Sha256 in one program (FAM-1 retirement, lane 88
   r9; no Horn, no FC06 catalog).

   A locked [procedure] holding the Sha256 leg plus main-body requires
   compose enrolled legs; either the helper inlines an enrolled sha256
   leg, or a SignedBy procedure plus main-body Sha256 compose enrolled
   legs. Matching preimage bytes accept; other bytes reject. An extra
   StartsAfter in the helper compiles on the locked surface (the
   teaching-route ghost composition refusal is retired with the route)
   and evaluates as a second leg. Self-call inside a routine is refused
   (PASC-EP-E014). GEN-4 SignedBy procedure and GEN-10 minting+hashlock
   stay enrolled. No seller/buyer/hashlock/fc06/htlc names.

   The older-route [function]/[call] spellings are retired: they fail
   at the product route with located 1:1 PASC-SURFACE-RETIRED and no
   artifact (pinned by the [test_older_*_retired] cells). *)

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

(* SHA-256 of ASCII "secret" — same fixture as [test_gen6_hashlock]. *)
let secret_preimage = "secret"

let secret_digest =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

(* Locked Sha256 leg inside a procedure called from the main block. *)
let helper_sha256_source =
  Printf.sprintf
    {|program AnyLock;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
procedure Check;
begin
  require(Sha256(ctx.TxInfo, '%s'));
end;
begin
  Check;
  accept
end.
|}
    secret_digest

(* Locked SignedBy procedure + main-body Sha256 (r13: entry Spending
   cast for the signer leg). *)
let signed_by_helper_plus_sha256_source =
  Printf.sprintf
    {|program AnyLockSigned;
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
  require(Sha256(ctx.TxInfo, '%s'));
  Check;
  accept
end.
|}
    owner_hex secret_digest

(* Locked GEN-4 SignedBy procedure (r13: entry Spending cast). *)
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

(* Locked GEN-10 minting + hashlock. *)
let minting_plus_hashlock_source =
  Printf.sprintf
    {|program MintLock;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(MintsExactlyOne(ctx.TxInfo));
  require(Sha256(ctx.TxInfo, '%s'));
  accept
end.
|}
    secret_digest

(* Locked extra leg in the helper: StartsAfter composes with Sha256
   (the older-route ghost refusal is retired with the route; r13: the
   entry carries the Spending cast for the StartsAfter leg). *)
let extra_ghost_source =
  Printf.sprintf
    {|program ExtraGhost;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
procedure Check;
begin
  require(Sha256(ctx.TxInfo, '%s'));
  require(StartsAfter(ctx.TxInfo.Validity, 1000));
end;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Check;
  accept
end.
|}
    secret_digest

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

(* Older-route spellings (retired): flat [function]/[call] helpers,
   [purpose minting] + legs, and the ghost/recursive helpers. Each
   fails at the product route with located 1:1 PASC-SURFACE-RETIRED
   and no artifact. *)
let retired_helper_sha256_source =
  Printf.sprintf
    {|program AnyLock;
params Context
function Check
begin
  require Context.Redeemer.Sha256("%s");
  accept
end-function
begin
  call Check
end.
|}
    secret_digest

let retired_signed_by_plus_sha256_source =
  Printf.sprintf
    {|program AnyLockSigned;
params Context
const Owner: PaymentKeyHash = "%s";
function Check
begin
  require Context.Tx.SignedBy(Owner);
  accept
end-function
begin
  require Context.Redeemer.Sha256("%s");
  call Check
end.
|}
    owner_hex secret_digest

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

let retired_minting_plus_hashlock_source =
  Printf.sprintf
    {|program MintLock;
params Context
purpose minting;
begin
  require Context.Tx.MintsExactlyOne();
  require Context.Redeemer.Sha256("%s");
  accept
end.
|}
    secret_digest

let retired_extra_ghost_source =
  Printf.sprintf
    {|program ExtraGhost;
params Context
function Check
begin
  require Context.Redeemer.Sha256("%s");
  require Context.Validity.StartsAfter(1000);
  accept
end-function
begin
  call Check
end.
|}
    secret_digest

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

(* FAM-1 retirement pin (lane 88 r9): [src] is an older-route program.
   It must fail at the product route with located 1:1
   [PASC-SURFACE-RETIRED] and produce no artifact. *)
(* Retirement disarmed (lane 88 r10): [assert_retired] is retired
   with it — the helper pins keep value cells; the extra ghost keeps
   a precise E022 refusal. *)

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

let spending_ctx ?(signatories = [ pkh_ben ]) ?(validity_lower = 0)
    ?(outputs = [ (pkh_ben, 40) ]) ?(redeemer_bytes = "") () =
  let base =
    Fx.to_script_context_data ~signatories ~validity_lower ~output_addrs:outputs
      (Fx.c01_accept_fixture ())
  in
  if redeemer_bytes = "" then base
  else
    match base with
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr
          (tag, [ txinfo; U.B (Bytes.of_string redeemer_bytes); script_info ])
    | data -> data

let spending_data ?(signatories = []) ?(outputs = [ (pkh_ben, 40) ]) () =
  Fx.to_script_context_data ~signatories ~validity_lower:0 ~output_addrs:outputs
    (Fx.Spending
       {
         tx_id = "gen11-bounded-horn";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = pkh_ben;
       })

let policy = String.make 28 'p'

let minting_data ?(entries = []) ?(redeemer_bytes = None) () =
  let base =
    Fx.to_script_context_data
      ~mint:(Fx.data_mint_value entries)
      (Fx.Minting
         {
           currency_symbol = policy;
           redeemer_int = 0;
           lovelace_have = 0;
           lovelace_need = 0;
         })
  in
  match redeemer_bytes with
  | None -> base
  | Some bytes -> (
      match base with
      | U.Constr (tag, [ txinfo; _; script_info ]) ->
          U.Constr (tag, [ txinfo; U.B (Bytes.of_string bytes); script_info ])
      | data -> data)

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

let vault_needles =
  [
    "unknown vault action";
    "unknown recovery action";
    "family-fc05";
    "family-fc06";
    "unknown htlc";
  ]

let assert_not_vault_residual ~label text errors =
  assert_bool
    (label ^ " must not emit a vault residual: " ^ text)
    (not (List.exists (contains_ci text) vault_needles));
  assert_bool
    (label ^ " must not be PASC-P5-E019 HTLC: " ^ text)
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E019")
          errors))

let assert_fail_closed ~label ~must_codes src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors = error_diagnostics out in
  assert_bool
    (label ^ " must error: "
    ^ diagnostics_text out.Cabol_backend.Compile.diagnostics)
    (errors <> []);
  let text = diagnostics_text errors in
  assert_not_vault_residual ~label text errors;
  assert_bool
    (label ^ " must mention " ^ String.concat " or " must_codes ^ ": " ^ text)
    (List.exists
       (fun code ->
         List.exists
           (fun (d : Diag.t) -> String.equal d.Diag.code code)
           errors)
       must_codes)

let catalog_needles =
  [ "seller"; "buyer"; "hashlock"; "fc06"; "htlc"; "fc05"; "fc00" ]

let assert_no_catalog_names ~label src =
  List.iter
    (fun needle ->
      assert_bool
        (label ^ " source must not name " ^ needle)
        (not (contains_ci src needle)))
    catalog_needles

(* − procedure + Sha256 compiles; matching preimage accepts, other bytes reject. *)
let test_helper_sha256_compiles_and_evals _ =
  assert_no_catalog_names ~label:"helper + Sha256" helper_sha256_source;
  let out = compile helper_sha256_source in
  let errors = error_diagnostics out in
  assert_bool "helper + Sha256 must not be PASC-P5-E019 HTLC"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E019")
          errors));
  let compiled =
    compile_ok "GEN-11 procedure Check + Sha256" helper_sha256_source
  in
  assert_equal ~msg:"helper + Sha256 residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "helper + Sha256 produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
  accept compiled "secret preimage accepts"
    (spending_ctx ~redeemer_bytes:secret_preimage ());
  reject compiled "other bytes reject" (spending_ctx ~redeemer_bytes:"other" ());
  reject compiled "empty redeemer rejects" (spending_ctx ~redeemer_bytes:"" ())

(* + procedure SignedBy + main-body Sha256 still compose enrolled legs. *)
let test_signed_by_helper_plus_sha256_compiles _ =
  assert_no_catalog_names ~label:"SignedBy procedure + Sha256"
    signed_by_helper_plus_sha256_source;
  let compiled =
    compile_ok "SignedBy procedure + main-body Sha256"
      signed_by_helper_plus_sha256_source
  in
  assert_equal ~msg:"SignedBy procedure + Sha256 residual mode"
    (Some Arts.Residual) compiled.Arts.residual_mode;
  let data ~signatories ~redeemer_bytes =
    spending_ctx ~signatories ~outputs:[ (owner_pkh, 40) ] ~redeemer_bytes ()
  in
  accept compiled "secret + Owner"
    (data ~signatories:[ owner_pkh ] ~redeemer_bytes:secret_preimage);
  reject compiled "secret + wrong signer"
    (data ~signatories:[ pkh_ben ] ~redeemer_bytes:secret_preimage);
  reject compiled "wrong bytes + Owner"
    (data ~signatories:[ owner_pkh ] ~redeemer_bytes:"other")

(* + GEN-4 SignedBy procedure still compiles. *)
let test_gen4_signed_by_helper_still_compiles _ =
  assert_no_catalog_names ~label:"GEN-4 SignedBy procedure" signed_by_helper_source;
  let compiled =
    compile_ok "GEN-4 SignedBy procedure" signed_by_helper_source
  in
  assert_equal ~msg:"GEN-4 SignedBy procedure residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  let data ~signatories =
    spending_data ~signatories ~outputs:[ (owner_pkh, 40) ] ()
  in
  accept compiled "Owner signer" (data ~signatories:[ owner_pkh ]);
  reject compiled "wrong signer" (data ~signatories:[ pkh_ben ]);
  reject compiled "missing signer" (data ~signatories:[])

(* + GEN-10 minting + hashlock in one program still compiles. *)
let test_gen10_minting_plus_hashlock_still_compiles _ =
  assert_no_catalog_names ~label:"GEN-10 minting + hashlock"
    minting_plus_hashlock_source;
  let out = compile minting_plus_hashlock_source in
  let errors = error_diagnostics out in
  assert_bool "minting + hashlock must not be PASC-P5-E019 HTLC"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E019")
          errors));
  let compiled =
    compile_ok "GEN-10 minting + MintsExactlyOne + Sha256"
      minting_plus_hashlock_source
  in
  assert_equal ~msg:"GEN-10 minting + hashlock residual mode"
    (Some Arts.Residual) compiled.Arts.residual_mode;
  accept compiled "exactly one token and secret preimage"
    (minting_data
       ~entries:[ (policy, [ ("tok", 1) ]) ]
       ~redeemer_bytes:(Some secret_preimage) ());
  reject compiled "matching mint, wrong preimage"
    (minting_data
       ~entries:[ (policy, [ ("tok", 1) ]) ]
       ~redeemer_bytes:(Some "other") ());
  reject compiled "empty mint, secret preimage"
    (minting_data ~entries:[] ~redeemer_bytes:(Some secret_preimage) ());
  reject compiled "spending context is not a minting residual"
    (spending_ctx ~redeemer_bytes:secret_preimage ())

(* + extra StartsAfter leg in the helper: retired refusal becomes a
   second locked leg — the secret and the open bound must both hold. *)
let test_extra_ghost_composes _ =
  assert_no_catalog_names ~label:"extra ghost" extra_ghost_source;
  let compiled = compile_ok "extra StartsAfter in procedure + Sha256" extra_ghost_source in
  accept compiled "secret + validity past the bound"
    (spending_ctx ~validity_lower:1001 ~redeemer_bytes:secret_preimage ());
  reject compiled "secret + validity at the bound"
    (spending_ctx ~validity_lower:1000 ~redeemer_bytes:secret_preimage ());
  reject compiled "wrong bytes + validity past the bound"
    (spending_ctx ~validity_lower:1001 ~redeemer_bytes:"other" ())

(* − self-call inside the same routine is refused (PASC-EP-E014). *)
let test_recursive_helper_fail_closes _ =
  assert_fail_closed ~label:"recursive call Check inside procedure Check"
    ~must_codes:[ "PASC-EP-E014" ] recursive_helper_source

(* Retirement disarmed: the older helper spellings admit on the live
   older route and keep the verdicts; the extra-ghost mix has no
   teaching lowerer (precise E022). *)
let test_older_helper_sha256_retired _ =
  let compiled =
    compile_ok "older helper + Sha256" retired_helper_sha256_source
  in
  assert_equal ~msg:"older helper + Sha256 residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  accept compiled "older secret preimage accepts"
    (spending_ctx ~redeemer_bytes:secret_preimage ());
  reject compiled "older other bytes reject"
    (spending_ctx ~redeemer_bytes:"other" ());
  reject compiled "older empty redeemer rejects"
    (spending_ctx ~redeemer_bytes:"" ())

let test_older_signed_by_plus_sha256_retired _ =
  let compiled =
    compile_ok "older SignedBy helper + Sha256"
      retired_signed_by_plus_sha256_source
  in
  assert_equal ~msg:"older SignedBy helper + Sha256 residual mode"
    (Some Arts.Residual) compiled.Arts.residual_mode;
  let data ~signatories ~redeemer_bytes =
    spending_ctx ~signatories ~outputs:[ (owner_pkh, 40) ] ~redeemer_bytes ()
  in
  accept compiled "older secret + Owner"
    (data ~signatories:[ owner_pkh ] ~redeemer_bytes:secret_preimage);
  reject compiled "older secret + wrong signer"
    (data ~signatories:[ pkh_ben ] ~redeemer_bytes:secret_preimage);
  reject compiled "older wrong bytes + Owner"
    (data ~signatories:[ owner_pkh ] ~redeemer_bytes:"other")

let test_older_single_helper_retired _ =
  let compiled =
    compile_ok "older single helper" retired_single_helper_source
  in
  assert_equal ~msg:"older single helper residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  let data ~signatories =
    spending_data ~signatories ~outputs:[ (owner_pkh, 40) ] ()
  in
  accept compiled "older Owner signer" (data ~signatories:[ owner_pkh ]);
  reject compiled "older wrong signer" (data ~signatories:[ pkh_ben ]);
  reject compiled "older missing signer" (data ~signatories:[])

let test_older_minting_plus_hashlock_retired _ =
  let compiled =
    compile_ok "older minting + hashlock" retired_minting_plus_hashlock_source
  in
  assert_equal ~msg:"older minting + hashlock residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  accept compiled "older exactly one token and secret preimage"
    (minting_data
       ~entries:[ (policy, [ ("tok", 1) ]) ]
       ~redeemer_bytes:(Some secret_preimage) ());
  reject compiled "older matching mint, wrong preimage"
    (minting_data
       ~entries:[ (policy, [ ("tok", 1) ]) ]
       ~redeemer_bytes:(Some "other") ());
  reject compiled "older empty mint, secret preimage"
    (minting_data ~entries:[] ~redeemer_bytes:(Some secret_preimage) ());
  reject compiled "older spending context is not a minting residual"
    (spending_ctx ~redeemer_bytes:secret_preimage ())

let test_older_extra_ghost_retired _ =
  assert_fail_closed ~label:"older extra ghost" ~must_codes:[ "PASC-P5-E022" ]
    retired_extra_ghost_source

let test_older_recursive_retired _ =
  (* r10 item 4: parses nowhere (unrestricted recursion) → E2405. *)
  assert_precise ~label:"older recursive helper" ~code:"PASC-E2405" ~line:7
    ~col:8 retired_recursive_source

let suite =
  "gen11-bounded-horn"
  >::: [
         "procedure + Sha256 compiles; secret accepts, other bytes reject"
         >:: test_helper_sha256_compiles_and_evals;
         "SignedBy procedure + main-body Sha256 still compose"
         >:: test_signed_by_helper_plus_sha256_compiles;
         "GEN-4 SignedBy procedure still compiles"
         >:: test_gen4_signed_by_helper_still_compiles;
         "GEN-10 minting + hashlock still compiles"
         >:: test_gen10_minting_plus_hashlock_still_compiles;
         "extra StartsAfter in procedure + Sha256 composes"
         >:: test_extra_ghost_composes;
         "self-call inside the same routine fail-closes"
         >:: test_recursive_helper_fail_closes;
         "older helper Sha256 values" >:: test_older_helper_sha256_retired;
         "older SignedBy helper + Sha256 values"
         >:: test_older_signed_by_plus_sha256_retired;
         "older single helper values" >:: test_older_single_helper_retired;
         "older minting + hashlock values"
         >:: test_older_minting_plus_hashlock_retired;
         "older extra ghost refused" >:: test_older_extra_ghost_retired;
         "older recursive helper refused" >:: test_older_recursive_retired;
       ]

let () = run_test_tt_main suite
