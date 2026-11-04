(* GEN-10 — remaining-purpose accept, minting, and hashlock still compose.

   Characterization on the public [Pascard.compile_source] path. GEN-7
   purpose-gated empty accept, GEN-5 minting + MintsExactlyOne, and GEN-6
   sha256-only stay enrolled. No FC00 / FC04 / FC06 catalog names. No
   --flagship. Default spending + mint primitive still fail-closes. Extra
   unsupported (ghost) require still fail-closes. Minting + hashlock
   compose as one Minting residual. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module Purpose = Cabol_kernel.Script_context
module U = Cabol_uplc.Uplc_ast
module Pv3 = Cabol_common.Plutus_v3
module Diag = Cabol_backend.Diagnostic

let pkh_ben = "ben"

(* SHA-256 of ASCII "secret" — same fixture as [test_gen6_hashlock]. *)
let secret_preimage = "secret"

let secret_digest =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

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
         tx_id = "gen10-context-purpose";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = pkh_ben;
       })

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

(* Conway ProposalProcedure is (deposit, return address, governance
   action): the 3-field shape the canonical payload gate enforces (lane
   48r2 S3), as in the CardaLog fixtures. *)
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
  [ "fc00"; "fc04"; "fc06"; "always"; "seller"; "buyer"; "hashlock"; "htlc" ]

let purpose_accept_source ~name ~purpose =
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
params Context
purpose minting;
begin
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

let sha256_only_source =
  Printf.sprintf
    {|program AnyLock;
params Context
begin
  require Context.Redeemer.Sha256("%s");
  accept
end.
|}
    secret_digest

let spending_mints_exactly_one_source =
  {|program AnySpend;
params Context
begin
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

(* Extra unsupported require on a remaining-purpose accept — the PasCard
   analog of an extra ghost conjunct. Literal StartsAfter is parseable
   but has no teaching residual. *)
let extra_ghost_source =
  {|program ExtraGhost;
params Context
purpose certifying;
begin
  require Context.Validity.StartsAfter(1000);
  accept
end.
|}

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

let assert_purpose_gated_accept ~name ~purpose_kw selected =
  let src = purpose_accept_source ~name ~purpose:purpose_kw in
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

(* − purpose certifying + empty accept still compiles; matching Certifying
   accepts; Spending (and every other purpose) rejects. *)
let test_certifying_accept_purpose_gate _ =
  assert_purpose_gated_accept ~name:"AnyCert" ~purpose_kw:"certifying"
    Purpose.Certifying

(* + one more remaining purpose still gates. *)
let test_proposing_accept_purpose_gate _ =
  assert_purpose_gated_accept ~name:"AnyPropose" ~purpose_kw:"proposing"
    Purpose.Proposing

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

(* + GEN-6 sha256-only still compiles. *)
let test_gen6_sha256_only_still_compiles _ =
  assert_no_catalog_names ~label:"GEN-6 sha256-only" sha256_only_source;
  let out = compile sha256_only_source in
  let errors = error_diagnostics out in
  assert_bool "Sha256-only must not be PASC-P5-E019 HTLC"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E019")
          errors));
  let compiled = compile_ok "GEN-6 Sha256-only AnyLock" sha256_only_source in
  assert_equal ~msg:"GEN-6 Sha256-only residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "GEN-6 Sha256-only produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
  accept compiled "secret preimage accepts"
    (spending_ctx ~redeemer_bytes:secret_preimage ());
  reject compiled "other bytes reject" (spending_ctx ~redeemer_bytes:"other" ());
  reject compiled "empty redeemer rejects" (spending_ctx ~redeemer_bytes:"" ())

(* − default spending + mint primitive still fail-closes, now with the
   located purpose refusal [PASC-E2330] naming Spending (lane 49 P2). *)
let test_spending_mints_exactly_one_fail_closes _ =
  assert_fail_closed ~label:"default spending + MintsExactlyOne"
    ~must_codes:[ "PASC-E2330" ] spending_mints_exactly_one_source

(* Lane 49 P2 cell: the census bad02 shape (mint leg under an explicit
   [purpose spending]) refuses with the specific located [PASC-E2330]
   purpose refusal that names the purpose — not the generic E022. *)
let purpose_spending_mint_source =
  {|program BadPurpose;
params Context
purpose spending;
begin
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

let test_mint_under_spending_names_purpose _ =
  let out = compile purpose_spending_mint_source in
  assert_equal ~msg:"mint under spending: no artifacts" None
    out.Cabol_backend.Compile.artifacts;
  let matching =
    List.filter
      (fun (d : Diag.t) ->
        d.Diag.severity = Diag.Error
        && String.equal d.Diag.code "PASC-E2330")
      out.Cabol_backend.Compile.diagnostics
  in
  (match matching with
  | [ d ] ->
      let line =
        match d.Diag.primary with
        | None -> assert_failure "mint refusal: missing primary span"
        | Some loc -> loc.Diag.line_start
      in
      assert_equal ~msg:"mint refusal line" 5 line;
      assert_bool
        ("mint refusal names Spending: "
        ^ diagnostics_text out.Cabol_backend.Compile.diagnostics)
        (contains_ci d.Diag.message "Spending")
  | _ ->
      assert_failure
        ("mint under spending: exactly one PASC-E2330 expected: "
        ^ diagnostics_text out.Cabol_backend.Compile.diagnostics))

(* − extra ghost (unsupported require on remaining-purpose accept) fail-closes. *)
let test_extra_ghost_fail_closes _ =
  assert_no_catalog_names ~label:"extra ghost" extra_ghost_source;
  assert_fail_closed ~label:"extra ghost StartsAfter on certifying accept"
    ~must_codes:[ "PASC-P5-E022" ] extra_ghost_source

(* + minting + hashlock in one program: teaching wraps both enrolled
   legs. Matching mint + preimage accepts; empty mint, wrong preimage,
   and Spending reject. Not a vault residual. *)
let test_minting_plus_hashlock_composes _ =
  assert_no_catalog_names ~label:"minting + hashlock" minting_plus_hashlock_source;
  let out = compile minting_plus_hashlock_source in
  let errors = error_diagnostics out in
  assert_bool "minting + hashlock must not be PASC-P5-E019 HTLC"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E019")
          errors));
  let compiled =
    compile_ok "minting + MintsExactlyOne + Sha256" minting_plus_hashlock_source
  in
  assert_equal ~msg:"minting + hashlock residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "minting + hashlock produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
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

let suite =
  "gen10-context-purpose"
  >::: [
         "purpose certifying + accept is a Certifying residual"
         >:: test_certifying_accept_purpose_gate;
         "purpose proposing + accept is a Proposing residual"
         >:: test_proposing_accept_purpose_gate;
         "GEN-5 minting + MintsExactlyOne still compiles"
         >:: test_gen5_minting_still_compiles;
         "GEN-6 sha256-only still compiles"
         >:: test_gen6_sha256_only_still_compiles;
         "default spending + MintsExactlyOne still fail-closes"
         >:: test_spending_mints_exactly_one_fail_closes;
         "mint under purpose spending refuses E2330 naming Spending"
         >:: test_mint_under_spending_names_purpose;
         "extra ghost StartsAfter on certifying accept fail-closes"
         >:: test_extra_ghost_fail_closes;
         "minting + hashlock still compose as one Minting residual"
         >:: test_minting_plus_hashlock_composes;
       ]

let () = run_test_tt_main suite
