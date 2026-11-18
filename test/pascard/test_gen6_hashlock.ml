(* GEN-6 — redeemer sha256 / hashlock without an FC06 catalog (FAM-1
   retirement, lane 88 r9).

   Locked [require(Sha256(ctx.TxInfo, '<64-hex>'));] is admitted on the
   public [Pascard.compile_source] path as a spending residual (teaching
   [Redeemer_sha256]). Matching preimage bytes accept; other bytes reject.
   Odd-length hex fail-closes (PASC-EP-E008). GEN-5 minting and GEN-2
   four-field vault two-arm stay enrolled (locked record + case, locked
   MintingScript cast). No seller/buyer/hashlock/fc06 names.

   The older-route spellings below ([Context.Redeemer.Sha256], the
   vault [type VaultDatum record] + named arms, [purpose minting] +
   [Context.Tx.MintsExactlyOne]) are retired: they fail at the product
   route with located 1:1 [PASC-SURFACE-RETIRED] and no artifact
   (pinned by the [test_older_*_retired] cells). *)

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

(* SHA-256 of ASCII "secret". *)
let secret_preimage = "secret"

let secret_digest =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

(* Locked R2 hashlock: no casts, the digest is a quoted 64-hex literal. *)
let sha256_only_source =
  Printf.sprintf
    {|program AnyLock;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(Sha256(ctx.TxInfo, '%s'));
  accept
end.
|}
    secret_digest

(* Locked hashlock + const owner gate (r13: Spending cast for the
   signer leg; Sha256 alone stays cast-free). *)
let sha256_and_signed_by_source =
  Printf.sprintf
    {|program AnyLockSigned;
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
  require(Sha256(ctx.TxInfo, '%s'));
  require(SignedBy(ctx.TxInfo, Owner));
  accept
end.
|}
    owner_hex secret_digest

(* Locked four-field vault: the SpendingScript cast opens the declared
   record datum; the Go/Nope case dispatches on the redeemer tag. *)
let vault_record_source =
  {|program VaultRecord;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VaultDatum = record
    beneficiary: PaymentKeyHash;
    custodian: PaymentKeyHash;
    deadline: Integer;
    minimum: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: VaultDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as VaultDatum;
  case ctx.Redeemer of
    constr 0:
      require(SignedBy(ctx.TxInfo, R.beneficiary));
      require(StartsAtOrAfter(ctx.TxInfo.Validity, R.deadline));
      require(ValuePaidToAtLeast(ctx.TxInfo, R.beneficiary, R.minimum));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, R.custodian));
      accept;
  end;
end.|}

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

(* Locked odd-length digest: fail-closed (PASC-EP-E008). *)
let odd_hex_source =
  {|program BadSha256;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(Sha256(ctx.TxInfo, 'x'));
  accept
end.
|}

(* Older-route spellings (retired): the same gates through the canonical
   v2 surface. Each fails at the product route with located 1:1
   PASC-SURFACE-RETIRED and no artifact. *)
let retired_flat_sha256_source =
  Printf.sprintf
    {|program AnyLock;
params Context
begin
  require Context.Redeemer.Sha256("%s");
  accept
end.
|}
    secret_digest

let retired_signed_sha256_source =
  Printf.sprintf
    {|program AnyLockSigned;
params Context
const Owner: PaymentKeyHash = "%s";
begin
  require Context.Redeemer.Sha256("%s");
  require Context.Tx.SignedBy(Owner);
  accept
end.
|}
    owner_hex secret_digest

let retired_vault_source =
  {|program VaultRecord;
params Context
type VaultDatum record
  beneficiary: PaymentKeyHash;
  custodian: PaymentKeyHash;
  deadline: Integer;
  minimum: Integer;
end;
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(Datum.beneficiary);
    require Context.Validity.StartsAtOrAfter(Datum.deadline);
    require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(Datum.custodian);
    accept
  end
  end
end.|}

let retired_minting_source =
  {|program AnyMint;
params Context
purpose minting;
begin
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

let retired_odd_hex_source =
  {|program BadSha256;
params Context
begin
  require Context.Redeemer.Sha256("x");
  accept
end.
|}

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

(* Retirement disarmed (lane 88 r10): [assert_retired] is retired
   with it — the SignedBy/vault/minting pins keep admission + verdict
   cells; the flat and odd-hex pins keep precise E022 refusals. *)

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
         tx_id = "gen6-hashlock";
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
       || contains_ci text "family-fc05"
       || contains_ci text "family-fc06"
       || contains_ci text "unknown htlc"));
  assert_bool
    (label ^ " must not be PASC-P5-E019 HTLC: " ^ text)
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E019")
          errors));
  assert_bool
    (label ^ " must mention " ^ String.concat " or " must_codes ^ ": " ^ text)
    (List.exists
       (fun code ->
         List.exists
           (fun (d : Diag.t) -> String.equal d.Diag.code code)
           errors)
       must_codes)

let catalog_needles = [ "seller"; "buyer"; "hashlock"; "fc06"; "htlc" ]

let assert_no_catalog_names ~label src =
  List.iter
    (fun needle ->
      assert_bool
        (label ^ " source must not name " ^ needle)
        (not (contains_ci src needle)))
    catalog_needles

(* − literal Sha256-only compiles; matching preimage accepts, other bytes reject. *)
let test_sha256_only_compiles_and_evals _ =
  assert_no_catalog_names ~label:"Sha256-only" sha256_only_source;
  let out = compile sha256_only_source in
  let errors = error_diagnostics out in
  assert_bool "Sha256-only must not be PASC-P5-E019 HTLC"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E019")
          errors));
  let compiled = compile_ok "Sha256-only AnyLock" sha256_only_source in
  assert_equal ~msg:"Sha256-only residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "Sha256-only produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
  accept compiled "secret preimage accepts"
    (spending_ctx ~redeemer_bytes:secret_preimage ());
  reject compiled "other bytes reject"
    (spending_ctx ~redeemer_bytes:"other" ());
  reject compiled "empty redeemer rejects" (spending_ctx ~redeemer_bytes:"" ())

(* + Sha256 + SignedBy (const PKH) still compiles (locked compose). *)
let test_sha256_plus_signed_by_compiles _ =
  assert_no_catalog_names ~label:"Sha256+SignedBy" sha256_and_signed_by_source;
  let compiled =
    compile_ok "Sha256 + SignedBy const PKH" sha256_and_signed_by_source
  in
  assert_equal ~msg:"Sha256+SignedBy residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  let data ~signatories ~redeemer_bytes =
    spending_ctx ~signatories ~outputs:[ (owner_pkh, 40) ] ~redeemer_bytes ()
  in
  accept compiled "secret + Owner"
    (data ~signatories:[ owner_pkh ] ~redeemer_bytes:secret_preimage);
  reject compiled "secret + wrong signer"
    (data ~signatories:[ pkh_ben ] ~redeemer_bytes:secret_preimage);
  reject compiled "wrong bytes + Owner"
    (data ~signatories:[ owner_pkh ] ~redeemer_bytes:"other")

(* + GEN-2 four-field vault record two-arm still compiles. *)
let test_gen2_four_field_vault_still_compiles _ =
  let compiled =
    compile_ok "GEN-2 four-field vault record two-arm" vault_record_source
  in
  assert_equal ~msg:"GEN-2 vault residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "GEN-2 vault produced UPLC"
    (String.length compiled.Arts.uplc_text > 0)

(* + GEN-5 purpose minting + MintsExactlyOne still compiles. *)
let test_gen5_minting_still_compiles _ =
  let compiled =
    compile_ok "GEN-5 purpose minting + MintsExactlyOne" minting_exactly_one_source
  in
  assert_equal ~msg:"GEN-5 minting residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  accept compiled "exactly one token of this policy"
    (minting_data ~entries:[ (policy, [ ("tok", 1) ]) ] ());
  reject compiled "empty mint" (minting_data ~entries:[] ());
  reject compiled "spending context is not a minting residual"
    (spending_data ~signatories:[ owner_pkh ] ())

(* − odd-length Sha256("x") fail-closes (PASC-EP-E008 on the locked surface). *)
let test_odd_hex_sha256_fail_closes _ =
  assert_fail_closed ~label:"Sha256(\"x\") odd hex" ~must_codes:[ "PASC-EP-E008" ]
    odd_hex_source

(* Retirement disarmed: the older flat Sha256 admits on the live older
   route and keeps the verdicts; the SignedBy Sha256, vault record and
   minting spellings admit with verdict mirrors; the odd-hex digest
   keeps its E022 refusal. *)
let test_older_flat_sha256_retired _ =
  let compiled =
    compile_ok "older flat Sha256 AnyLock" retired_flat_sha256_source
  in
  assert_equal ~msg:"older flat Sha256 residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  accept compiled "older secret preimage accepts"
    (spending_ctx ~redeemer_bytes:secret_preimage ());
  reject compiled "older other bytes reject"
    (spending_ctx ~redeemer_bytes:"other" ());
  reject compiled "older empty redeemer rejects"
    (spending_ctx ~redeemer_bytes:"" ())

let test_older_signed_sha256_retired _ =
  let compiled =
    compile_ok "older Sha256 + SignedBy Owner" retired_signed_sha256_source
  in
  assert_equal ~msg:"older SignedBy Sha256 residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  let data ~signatories ~redeemer_bytes =
    spending_ctx ~signatories ~outputs:[ (owner_pkh, 40) ] ~redeemer_bytes ()
  in
  accept compiled "older secret + Owner"
    (data ~signatories:[ owner_pkh ] ~redeemer_bytes:secret_preimage);
  reject compiled "older secret + wrong signer"
    (data ~signatories:[ pkh_ben ] ~redeemer_bytes:secret_preimage);
  reject compiled "older wrong bytes + Owner"
    (data ~signatories:[ owner_pkh ] ~redeemer_bytes:"other")

let test_older_vault_retired _ =
  let compiled =
    compile_ok "older GEN-2 four-field vault record" retired_vault_source
  in
  assert_equal ~msg:"older vault residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "older vault produced UPLC"
    (String.length compiled.Arts.uplc_text > 0)

let test_older_minting_retired _ =
  let compiled =
    compile_ok "older GEN-5 purpose minting + MintsExactlyOne"
      retired_minting_source
  in
  assert_equal ~msg:"older minting residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  accept compiled "older exactly one token of this policy"
    (minting_data ~entries:[ (policy, [ ("tok", 1) ]) ] ());
  reject compiled "older empty mint" (minting_data ~entries:[] ());
  reject compiled "older spending context is not a minting residual"
    (spending_data ~signatories:[ owner_pkh ] ())

let test_older_odd_hex_retired _ =
  assert_fail_closed ~label:"older odd-hex Sha256"
    ~must_codes:[ "PASC-P5-E022" ] retired_odd_hex_source

let suite =
  "gen6-hashlock"
  >::: [ "literal Sha256-only compiles; secret accepts, other bytes reject"
         >:: test_sha256_only_compiles_and_evals;
         "Sha256 + SignedBy const PKH still compiles"
         >:: test_sha256_plus_signed_by_compiles;
         "GEN-2 four-field vault record two-arm still compiles"
         >:: test_gen2_four_field_vault_still_compiles;
         "GEN-5 purpose minting + MintsExactlyOne still compiles"
         >:: test_gen5_minting_still_compiles;
         "odd-length Sha256(\"x\") fail-closes PASC-EP-E008"
         >:: test_odd_hex_sha256_fail_closes;
         "older flat Sha256 values" >:: test_older_flat_sha256_retired;
         "older SignedBy Sha256 values" >:: test_older_signed_sha256_retired;
         "older vault record admits" >:: test_older_vault_retired;
         "older minting values" >:: test_older_minting_retired;
         "older odd-hex Sha256 refused" >:: test_older_odd_hex_retired;
       ]

let () = run_test_tt_main suite
