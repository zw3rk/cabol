(* GEN-7 — remaining Plutus V3 purposes as purpose-gated accept
   (Lane 88 r22).

   A locked cast of the matching ScriptInfo variant plus [accept]
   compiles on the public [Pascard.compile_source] path. Residual
   purpose matches the source: matching ScriptInfo accepts; Spending
   (and every other purpose) rejects. No FC00 / always catalog names.
   GEN-5 minting + MintsExactlyOne still compiles. Default spending +
   mint primitive compiles under the locked MintingScript gate but
   rejects at runtime (fail closed).

   The older-route [purpose <kw>] spellings are retired: they fail at
   the product route with located 1:1 [PASC-SURFACE-RETIRED] and no
   artifact (pinned by the [test_older_*] cells). *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module Purpose = Cabol_kernel.Script_context
module U = Cabol_uplc.Uplc_ast
module Pv3 = Cabol_common.Plutus_v3
module Diag = Cabol_backend.Diagnostic

let pkh_ben = "ben"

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

(* Lane 88 r22: [src] is an older-route program. It must refuse at the
   product route with exactly the single located retirement diagnostic
   and no artifact. *)
let retired_code = "PASC-SURFACE-RETIRED"

let retired_message =
  "older PasCard surface is not supported; write the locked surface \
   instead: `uses PlutusV3;` with `plutus v3;`, typed `params`, and entry \
   casts - see examples/pascard/README.md for the supported shape"

let assert_retired ~label src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun s -> s) retired_code
    d.Diag.code;
  assert_equal ~msg:(label ^ ": message") ~printer:(fun s -> s)
    retired_message d.Diag.message;
  (match d.Diag.primary with
  | None -> assert_failure (label ^ ": retirement unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": line_start") 1 loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": line_end") 1 loc.Diag.line_end;
      assert_equal ~msg:(label ^ ": col_start") 1 loc.Diag.col_start;
      assert_equal ~msg:(label ^ ": col_end") 2 loc.Diag.col_end)

let spending_data ?(signatories = []) ?(outputs = [ (pkh_ben, 40) ]) () =
  Fx.to_script_context_data ~signatories ~validity_lower:0 ~output_addrs:outputs
    (Fx.Spending
       {
         tx_id = "gen7-purposes";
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

let known_purposes =
  [
    Purpose.Spending;
    Purpose.Minting;
    Purpose.Rewarding;
    Purpose.Certifying;
    Purpose.Voting;
    Purpose.Proposing;
  ]

let script_info_shape = function
  | Purpose.Spending -> (Pv3.ScriptInfo.spending_tag, 2)
  | Purpose.Minting -> (Pv3.ScriptInfo.minting_tag, 1)
  | Purpose.Rewarding -> (Pv3.ScriptInfo.rewarding_tag, 1)
  | Purpose.Certifying -> (Pv3.ScriptInfo.certifying_tag, 2)
  | Purpose.Voting -> (Pv3.ScriptInfo.voting_tag, 1)
  | Purpose.Proposing -> (Pv3.ScriptInfo.proposing_tag, 2)

let pubkey_credential pkh = U.Constr (Z.zero, [ U.B (Bytes.of_string pkh) ])

let dummy_tx_cert = U.Constr (Z.zero, [ pubkey_credential "cert-cred" ])

let dummy_voter = U.Constr (Z.zero, [ pubkey_credential "voter-pkh" ])

(* Conway ProposalProcedure is 3 fields (deposit, return address,
   governance action); tag 6 with no fields is the Info action. A
   2-field procedure is malformed and the payload gate rejects it, so
   the accept-path fixture carries the action (same fix as the
   ox/gen10 proposing fixtures). *)
let dummy_proposal_procedure =
  U.Constr
    (Z.zero,
      [ U.I Z.zero;
        pubkey_credential "proposal-cred";
        U.Constr (Z.of_int 6, []) ])

let script_info_of_purpose purpose =
  let tag, _arity = script_info_shape purpose in
  match purpose with
  | Purpose.Spending -> (
      match spending_data () with
      | U.Constr (_, [ _; _; ((U.Constr _) as script_info) ]) -> script_info
      | _ -> assert_failure "spending fixture is not a ScriptContext Constr")
  | Purpose.Minting ->
      U.Constr (Z.of_int tag, [ U.B (Bytes.of_string policy) ])
  | Purpose.Rewarding ->
      U.Constr (Z.of_int tag, [ pubkey_credential "reward-cred" ])
  | Purpose.Certifying ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_tx_cert ])
  | Purpose.Voting -> U.Constr (Z.of_int tag, [ dummy_voter ])
  | Purpose.Proposing ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_proposal_procedure ])

let with_script_info script_info =
  match spending_data () with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "spending fixture is not a ScriptContext Constr"

let context_of_purpose purpose =
  match purpose with
  | Purpose.Spending -> spending_data ()
  | Purpose.Minting -> minting_data ()
  | Purpose.Rewarding | Purpose.Certifying | Purpose.Voting | Purpose.Proposing
    ->
      with_script_info (script_info_of_purpose purpose)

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

let catalog_needles = [ "fc00"; "always" ]

(* Locked purpose-gated accept: the matching ScriptInfo cast gates. *)
let purpose_accept_source ~name ~cast =
  Printf.sprintf
    {|program %s;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Si: PlutusV3.%s;
begin
  Si :=
    ctx.ScriptInfo as PlutusV3.%s;
  accept
end.
|}
    name cast cast

(* Older-route purpose accept (retired). *)
let retired_purpose_source ~name ~purpose =
  Printf.sprintf
    {|program %s;
params Context
purpose %s;
begin
  accept
end.
|}
    name purpose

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

let retired_minting_source =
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

let retired_spending_mint_source =
  {|program AnySpend;
params Context
begin
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

let assert_no_catalog_names ~label src =
  List.iter
    (fun needle ->
      assert_bool
        (label ^ " source must not name " ^ needle)
        (not (contains_ci src needle)))
    catalog_needles

let assert_purpose_matrix ~label artifact selected =
  List.iter
    (fun purpose ->
      let data = context_of_purpose purpose in
      let name = Purpose.purpose_to_string purpose in
      if Purpose.purpose_equal purpose selected then
        accept artifact (label ^ " accepts " ^ name) data
      else reject artifact (label ^ " rejects " ^ name) data)
    known_purposes

let assert_purpose_gated_accept ~name ~cast ~purpose_kw selected =
  let src = purpose_accept_source ~name ~cast in
  assert_no_catalog_names ~label:purpose_kw src;
  let out = compile src in
  let errors = error_diagnostics out in
  assert_bool
    (purpose_kw ^ " must not be PASC-P5-E013")
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E013")
          errors));
  let check = Cabol_pascard.Pascard.check_source src in
  assert_bool
    (purpose_kw ^ " check_source must be clean: " ^ diagnostics_text check)
    (not (Diag.has_error check));
  let compiled = compile_ok ("purpose " ^ purpose_kw ^ " + accept") src in
  assert_equal ~msg:(purpose_kw ^ " residual mode") (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool (purpose_kw ^ " produced UPLC")
    (String.length compiled.Arts.uplc_text > 0);
  assert_purpose_matrix ~label:("purpose " ^ purpose_kw) compiled selected

(* − locked certifying cast + accept; matching ScriptInfo accepts;
   Spending (and every other purpose) rejects. *)
let test_certifying_accept_purpose_gate _ =
  assert_purpose_gated_accept ~name:"AnyCert" ~cast:"CertifyingScript"
    ~purpose_kw:"certifying" Purpose.Certifying

(* + remaining purposes are the same cast-gated residual. *)
let test_rewarding_accept_purpose_gate _ =
  assert_purpose_gated_accept ~name:"AnyReward" ~cast:"RewardingScript"
    ~purpose_kw:"rewarding" Purpose.Rewarding

let test_voting_accept_purpose_gate _ =
  assert_purpose_gated_accept ~name:"AnyVote" ~cast:"VotingScript"
    ~purpose_kw:"voting" Purpose.Voting

let test_proposing_accept_purpose_gate _ =
  assert_purpose_gated_accept ~name:"AnyPropose" ~cast:"ProposingScript"
    ~purpose_kw:"proposing" Purpose.Proposing

(* + GEN-5 minting + MintsExactlyOne still compiles. *)
let test_gen5_minting_still_compiles _ =
  assert_no_catalog_names ~label:"GEN-5 minting" minting_exactly_one_source;
  let compiled =
    compile_ok "GEN-5 purpose minting + MintsExactlyOne"
      minting_exactly_one_source
  in
  assert_equal ~msg:"GEN-5 minting residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  accept compiled "exactly one token of this policy"
    (minting_data ~entries:[ (policy, [ ("tok", 1) ]) ] ());
  reject compiled "empty mint" (minting_data ~entries:[] ());
  reject compiled "spending context is not a minting residual" (spending_data ())

(* − default spending + MintsExactlyOne: the older-route compile-time
   purpose refusal is retired; the locked Minting-gated program rejects
   spending contexts at runtime via the purpose gate (fail closed) and
   accepts a valid single mint (ADDENDUM 6(3)). *)
let test_spending_mints_exactly_one_fail_closes _ =
  let compiled =
    compile_ok "locked minting + MintsExactlyOne"
      spending_mints_exactly_one_source
  in
  reject compiled "empty mint on spending context" (spending_data ());
  accept compiled "single mint on minting context"
    (minting_data ~entries:[ (policy, [ ("tok", 1) ]) ] ())

(* Lane 88 r22: the older-route purpose accept spellings retire with
   located 1:1 PASC-SURFACE-RETIRED and no artifact. *)
let test_older_certifying_values _ =
  assert_retired ~label:"older purpose certifying"
    (retired_purpose_source ~name:"AnyCert" ~purpose:"certifying")

let test_older_rewarding_values _ =
  assert_retired ~label:"older purpose rewarding"
    (retired_purpose_source ~name:"AnyReward" ~purpose:"rewarding")

let test_older_voting_values _ =
  assert_retired ~label:"older purpose voting"
    (retired_purpose_source ~name:"AnyVote" ~purpose:"voting")

let test_older_proposing_values _ =
  assert_retired ~label:"older purpose proposing"
    (retired_purpose_source ~name:"AnyPropose" ~purpose:"proposing")

(* Lane 88 r22: the older-route purpose minting retires. *)
let test_older_minting_values _ =
  assert_retired ~label:"older purpose minting" retired_minting_source

(* Lane 88 r22: the older-route default spending mint mix retires. *)
let test_older_spending_mint_refuses _ =
  assert_retired ~label:"older spending mint" retired_spending_mint_source

let suite =
  "gen7-purposes"
  >::: [
         "purpose certifying + accept is a Certifying residual"
         >:: test_certifying_accept_purpose_gate;
         "purpose rewarding + accept is a Rewarding residual"
         >:: test_rewarding_accept_purpose_gate;
         "purpose voting + accept is a Voting residual"
         >:: test_voting_accept_purpose_gate;
         "purpose proposing + accept is a Proposing residual"
         >:: test_proposing_accept_purpose_gate;
         "GEN-5 minting + MintsExactlyOne still compiles"
         >:: test_gen5_minting_still_compiles;
         "locked spending + MintsExactlyOne rejects at runtime"
         >:: test_spending_mints_exactly_one_fail_closes;
         "older purpose certifying retired" >:: test_older_certifying_values;
         "older purpose rewarding retired" >:: test_older_rewarding_values;
         "older purpose voting retired" >:: test_older_voting_values;
         "older purpose proposing retired" >:: test_older_proposing_values;
         "older minting retired" >:: test_older_minting_values;
         "older spending mint retired" >:: test_older_spending_mint_refuses;
       ]

let () = run_test_tt_main suite
