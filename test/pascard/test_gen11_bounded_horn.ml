(* GEN-11 — helper + Sha256 in one program (no Horn, no FC06 catalog).

   Non-recursive [function] (GEN-4) plus literal Sha256 (GEN-6) compose on
   the public [Pascard.compile_source] path: either the helper inlines an
   enrolled sha256 leg, or a SignedBy helper plus main-body Sha256 compose
   enrolled legs. Matching preimage bytes accept; other bytes reject.
   Extra unexplained require fail-closes. Recursion still fail-closes.
   GEN-4 SignedBy helper and GEN-10 minting+hashlock stay enrolled.
   No seller/buyer/hashlock/fc06/htlc names. *)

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

let helper_sha256_source =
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

let signed_by_helper_plus_sha256_source =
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

let minting_plus_hashlock_source =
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

(* Extra unsupported require after helper unfold — PasCard analog of an
   extra ghost conjunct. Literal StartsAfter is parseable but has no
   teaching residual. *)
let extra_ghost_source =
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

(* − helper + Sha256 compiles; matching preimage accepts, other bytes reject. *)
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
    compile_ok "GEN-11 helper Check + Sha256 via call" helper_sha256_source
  in
  assert_equal ~msg:"helper + Sha256 residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "helper + Sha256 produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
  accept compiled "secret preimage accepts"
    (spending_ctx ~redeemer_bytes:secret_preimage ());
  reject compiled "other bytes reject" (spending_ctx ~redeemer_bytes:"other" ());
  reject compiled "empty redeemer rejects" (spending_ctx ~redeemer_bytes:"" ())

(* + helper SignedBy + main-body Sha256 still compose enrolled legs. *)
let test_signed_by_helper_plus_sha256_compiles _ =
  assert_no_catalog_names ~label:"SignedBy helper + Sha256"
    signed_by_helper_plus_sha256_source;
  let compiled =
    compile_ok "SignedBy helper + main-body Sha256"
      signed_by_helper_plus_sha256_source
  in
  assert_equal ~msg:"SignedBy helper + Sha256 residual mode"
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

(* + GEN-4 SignedBy helper still compiles. *)
let test_gen4_signed_by_helper_still_compiles _ =
  assert_no_catalog_names ~label:"GEN-4 SignedBy helper" signed_by_helper_source;
  let compiled =
    compile_ok "GEN-4 SignedBy helper via call" signed_by_helper_source
  in
  assert_equal ~msg:"GEN-4 SignedBy helper residual mode" (Some Arts.Residual)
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

(* − extra ghost (unsupported require after helper unfold) fail-closes. *)
let test_extra_ghost_fail_closes _ =
  assert_no_catalog_names ~label:"extra ghost" extra_ghost_source;
  assert_fail_closed ~label:"extra ghost StartsAfter in helper + Sha256"
    ~must_codes:[ "PASC-P5-E022" ] extra_ghost_source

(* − recursive call inside the same function fail-closes. *)
let test_recursive_helper_fail_closes _ =
  assert_fail_closed ~label:"recursive call Check inside function Check"
    ~must_codes:[ "PASC-E2405"; "PASC-P5-E024" ] recursive_helper_source

let suite =
  "gen11-bounded-horn"
  >::: [
         "helper + Sha256 compiles; secret accepts, other bytes reject"
         >:: test_helper_sha256_compiles_and_evals;
         "SignedBy helper + main-body Sha256 still compose"
         >:: test_signed_by_helper_plus_sha256_compiles;
         "GEN-4 SignedBy helper still compiles"
         >:: test_gen4_signed_by_helper_still_compiles;
         "GEN-10 minting + hashlock still compiles"
         >:: test_gen10_minting_plus_hashlock_still_compiles;
         "extra ghost StartsAfter in helper + Sha256 fail-closes"
         >:: test_extra_ghost_fail_closes;
         "recursive call inside the same function fail-closes"
         >:: test_recursive_helper_fail_closes;
       ]

let () = run_test_tt_main suite
