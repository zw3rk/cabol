(** GEN-7 — user-head always-accept without an FC00 catalog.

    A nullary user fact/query [go.] compiles as Spending always-accept, the
    same residual as line-oriented [always_accept.]. The English name is not
    required. GEN-5 mint-only still compiles. Extra ghost fail-closes.

    The typed Horn family port cannot state Certifying / Rewarding / Voting /
    Proposing: there is no purpose fact, and [residual_sc_surface] only wires
    [:- purpose(spending).] / [:- purpose(minting).]. This slice therefore
    proves user-head Spending always-accept plus GEN-5 mint-only. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

let current_policy_hex = "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let decode_hex hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let current_policy = decode_hex current_policy_hex

let diagnostic_codes (out : Compile.compile_outcome) =
  String.concat " "
    (List.map (fun (d : Diagnostic.t) -> d.code) out.diagnostics)

let diagnostic_text (out : Compile.compile_outcome) =
  String.concat "; " (List.map Diagnostic.to_string out.diagnostics)

let compile_surface ~name source =
  try Surface.compile ~name source
  with Invalid_argument message ->
    {
      Compile.artifacts = None;
      diagnostics =
        [
          Diagnostic.error ~code:"CLOG-LC2-E-SHAPE" ~message
            ~origin:Diagnostic.Lowering ~language_id:"cardalog" ();
        ];
    }

let assert_not_shape ~label source =
  let out = compile_surface ~name:label source in
  assert_bool (label ^ ": must not refuse as CLOG-LC2-E-SHAPE")
    (not (includes (diagnostic_codes out) "CLOG-LC2-E-SHAPE"));
  out

let assert_arts ~label source =
  let out = assert_not_shape ~label source in
  match out.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": compile failed: " ^ diagnostic_codes out ^ " "
       ^ diagnostic_text out)

let write path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)

let with_temp_pair ~prefix source k =
  let input = Filename.temp_file prefix ".clog" in
  let output = Filename.temp_file prefix ".uplc" in
  write input source;
  (try Sys.remove output with Sys_error _ -> ());
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        [ input; output; output ^ ".map" ])
    (fun () -> k input output)

let go_query_source = "pred go() is semidet.\n:- go.\n"

let go_always_accept_source =
  "pred always_accept() is semidet.\n\
   pred go() is semidet.\n\
   go :- always_accept.\n"

let mint_go_source =
  "pred mints_exactly_one() is semidet.\n\
   pred go() is semidet.\n\
   go :- mints_exactly_one.\n"

let extra_ghost_fact_source =
  "pred go() is semidet.\n\
   pred ghost(integer::in) is semidet.\n\
   go.\n\
   ghost(1).\n"

let extra_ghost_goal_source =
  "pred always_accept() is semidet.\n\
   pred ghost() is semidet.\n\
   pred go() is semidet.\n\
   go :- always_accept, ghost.\n"

let spending_ctx () =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
    ~output_addrs:[] ~validity_lower:0
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let minting_ctx ~entries ~input_refs =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
    ~input_refs
    (Cabol_kernel.Sc_fixture.Minting
       {
         currency_symbol = current_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let eval_ok arts ctx = Eval_reference.evaluate_validator_with_data arts ctx

let assert_spending_always_accept ~label arts =
  assert_equal ~msg:(label ^ " residual mode")
    (Some Backend_artifacts.Residual) arts.Backend_artifacts.residual_mode;
  let uplc = String.lowercase_ascii arts.Backend_artifacts.uplc_text in
  assert_bool (label ^ ": UPLC must not bake FC00 catalog names")
    (not (includes uplc "fc00"));
  assert_bool (label ^ ": spending accepts")
    (Eval_reference.is_unit_success (eval_ok arts (spending_ctx ())));
  assert_bool (label ^ ": minting purpose rejects a spending always-accept")
    (Eval_reference.is_failure
       (eval_ok arts (minting_ctx ~entries:[] ~input_refs:[])))

let assert_refused ~label source =
  let surface = compile_surface ~name:label source in
  assert_equal ~msg:(label ^ " surface publishes no artifact") None
    surface.Compile.artifacts;
  with_temp_pair ~prefix:("cardalog-gen7-" ^ label ^ "-") source
    (fun input output ->
      match
        Cardalog_tooling.compile_public_structured ~input_file:input
          ~output_file:output
      with
      | Ok _ -> assert_failure (label ^ " public compile unexpectedly succeeded")
      | Error failure ->
          assert_bool (label ^ " public compile must not emit UPLC")
            (not (Sys.file_exists output));
          assert_bool
            (label ^ " must not lower an FC00 catalog residual")
            (not
               (includes (String.lowercase_ascii failure.Cardalog_tooling.message)
                  "fc00")))

(** Lane 94 r25 (ADDENDUM 12(3)(7)): the nullary-go typed route is
    retired. Spending always-accept is a grounded locked shape (empty
    body on the spending purpose); the same two-way gate (spending
    accepts, minting rejects) now runs on the locked module. *)
let go_accept_locked_source =
  ":- module(go_accept, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   \n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   \n\
   go(script_context(_Tx, _Redeemer, spending_script(_Ref, _Datum))).\n"

let locked_arts ~label source =
  match Locked_lower.compile ~filename:(label ^ ".clog") source with
  | Error error -> assert_failure (label ^ ": locked refused " ^ error.code)
  | Ok lowered -> (
      match lowered.Locked_lower.outcome.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let test_user_head_go_fact_compiles_and_evals_spending _ =
  let arts = locked_arts ~label:"go-accept" go_accept_locked_source in
  assert_spending_always_accept ~label:"go-accept" arts;
  with_temp_pair ~prefix:"cardalog-gen7-go-accept-" go_accept_locked_source
    (fun input output ->
      match
        Cardalog_tooling.compile_public_structured ~input_file:input
          ~output_file:output
      with
      | Error failure ->
          assert_failure
            ("go-accept locked public compile failed: "
           ^ failure.Cardalog_tooling.code ^ " "
           ^ failure.Cardalog_tooling.message)
      | Ok artifact ->
          assert_bool "public compile emitted UPLC"
            (String.length artifact.Cardalog_tooling.uplc_text > 0);
          assert_bool "public compile is residual"
            (artifact.residual_mode = Some Backend_artifacts.Residual);
          assert_bool "public UPLC must not bake FC00 catalog names"
            (not
               (includes
                  (String.lowercase_ascii artifact.Cardalog_tooling.uplc_text)
                  "fc00")))

let test_user_head_go_query_and_always_accept_rule _ =
  let query_arts = assert_arts ~label:"go-query" go_query_source in
  assert_spending_always_accept ~label:"go-query" query_arts;
  let rule_arts = assert_arts ~label:"go-always-accept" go_always_accept_source in
  assert_spending_always_accept ~label:"go-always-accept" rule_arts

let test_line_always_accept_still_evals_spending _ =
  let arts = assert_arts ~label:"line-always-accept" "always_accept.\n" in
  assert_spending_always_accept ~label:"line-always-accept" arts

let test_gen5_mint_only_still_compiles _ =
  let arts = assert_arts ~label:"mint-go" mint_go_source in
  assert_equal ~msg:"mint residual mode" (Some Backend_artifacts.Residual)
    arts.Backend_artifacts.residual_mode;
  let one_token = [ (current_policy, [ ("nft", 1) ]) ] in
  assert_bool "GEN-5 mint-only one-token mint accepts"
    (Eval_reference.is_unit_success
       (eval_ok arts (minting_ctx ~entries:one_token ~input_refs:[])));
  assert_bool "GEN-5 mint-only empty mint rejects"
    (Eval_reference.is_failure
       (eval_ok arts (minting_ctx ~entries:[] ~input_refs:[])));
  assert_bool "GEN-5 mint-only spending purpose rejects"
    (Eval_reference.is_failure (eval_ok arts (spending_ctx ())))

let test_extra_ghost_fail_closes _ =
  assert_refused ~label:"extra-ghost-fact" extra_ghost_fact_source;
  assert_refused ~label:"extra-ghost-goal" extra_ghost_goal_source

let test_typed_surface_cannot_state_non_spending_purpose _ =
  (* Documented skip: typed Horn has no purpose/certifying/rewarding fact.
     residual_sc_surface purpose() only wires spending and minting. GEN-7
     does not invent a catalog name to claim those purposes. *)
  let source =
    "pred go() is semidet.\n\
     pred purpose(string::in) is semidet.\n\
     purpose(\"certifying\").\n\
     go.\n"
  in
  assert_refused ~label:"typed-purpose-certifying" source

let () =
  run_test_tt_main
    ("GEN-7 user-head always-accept without FC00"
    >::: [
           "nullary go. fact compiles; eval spending accept"
           >:: test_user_head_go_fact_compiles_and_evals_spending;
           "nullary :- go. query and go :- always_accept compile"
           >:: test_user_head_go_query_and_always_accept_rule;
           "line-oriented always_accept. still evals spending accept"
           >:: test_line_always_accept_still_evals_spending;
           "GEN-5 mint-only mints_exactly_one still compiles"
           >:: test_gen5_mint_only_still_compiles;
           "extra ghost fact / extra ghost goal fail-close"
           >:: test_extra_ghost_fail_closes;
           "typed Horn cannot state certifying/rewarding purpose"
           >:: test_typed_surface_cannot_state_non_spending_purpose;
         ])
