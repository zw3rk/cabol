(* GEN-1 — case-arm legality is the supported-require conjunction, not
   Claim/Cancel/Refund English labels. Two SignedBy+accept arms dispatch on
   the user's constructor tags. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Diag = Cabol_backend.Diagnostic

(* FAM-2 (user decision 2026-11-03): ben/cust are the family's frozen
   credentials; vectors carry the decoded 28-byte keys. *)
let decode_frozen_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad frozen hex " ^ hex)

(* The dispatch pair uses synthetic keys (gen-scaffolding, not family
   credentials). *)
let pkh_ben = decode_frozen_hex "b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1"
let pkh_cust = decode_frozen_hex "c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1"

let consts_block =
  "const ben: PaymentKeyHash = \
   \"b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1\";\n\
   const cust: PaymentKeyHash = \
   \"c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1\";\n"

let go_stop_source =
  {|program GoStop;
params Context
type Action = (Go, Stop);
|}
  ^ consts_block
  ^ {|begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(ben);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(cust);
    accept
  end
  end
end.|}

let unsupported_arm_source =
  {|program GoStopUnsupported;
params Context
type Action = (Go, Stop);
|}
  ^ consts_block
  ^ {|begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(ben);
    require Context.Tx.MintsExactlyOne();
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(cust);
    accept
  end
  end
end.|}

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

let mentions_claim_cancel (d : Diag.t) =
  let text = d.Diag.message ^ " " ^ d.Diag.code in
  contains_ci text "claim" || contains_ci text "cancel" || contains_ci text "refund"

let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let spending_data ~signatories =
  Fx.to_script_context_data ~signatories ~validity_lower:0
    ~output_addrs:[ (pkh_ben, 40) ]
    (Fx.Spending
       { tx_id = "gen1-go-stop"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = pkh_ben })

let with_redeemer redeemer = function
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let go_redeemer = data_constr 0 []
let stop_redeemer = data_constr 1 []

let ctx ~redeemer ~signatories =
  spending_data ~signatories |> with_redeemer redeemer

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

(* − Go/Stop must not be PASC-P5-E019 about claim/cancel. *)
let test_go_stop_is_not_claim_cancel_e019 _ =
  let out = compile go_stop_source in
  let e019 =
    List.filter
      (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E019")
      out.Cabol_backend.Compile.diagnostics
  in
  List.iter
    (fun (d : Diag.t) ->
      assert_bool
        ("Go/Stop must not be PASC-P5-E019 about claim/cancel: " ^ d.Diag.message)
        (not (mentions_claim_cancel d)))
    e019;
  assert_bool
    ("Go/Stop must not fail as a claim/cancel catalog: "
    ^ diagnostics_text out.Cabol_backend.Compile.diagnostics)
    (match out.Cabol_backend.Compile.artifacts with
     | Some _ -> true
     | None ->
         not
           (List.exists
              (fun (d : Diag.t) ->
                String.equal d.Diag.code "PASC-P5-E019" && mentions_claim_cancel d
                || String.equal d.Diag.code "PASC-P5-E016"
                   && mentions_claim_cancel d)
              out.Cabol_backend.Compile.diagnostics))

(* + compile_source produces artifacts; matching Constr tag accepts. *)
let test_go_stop_compiles_and_dispatches_on_tags _ =
  let compiled = compile_ok "Go/Stop SignedBy+accept" go_stop_source in
  assert_equal ~msg:"Go/Stop residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "Go/Stop produced UPLC" (String.length compiled.Arts.uplc_text > 0);
  accept compiled "Go + ben" (ctx ~redeemer:go_redeemer ~signatories:[ pkh_ben ]);
  reject compiled "Go + cust" (ctx ~redeemer:go_redeemer ~signatories:[ pkh_cust ]);
  accept compiled "Stop + cust"
    (ctx ~redeemer:stop_redeemer ~signatories:[ pkh_cust ]);
  reject compiled "Stop + ben"
    (ctx ~redeemer:stop_redeemer ~signatories:[ pkh_ben ]);
  reject compiled "unknown Constr 2"
    (ctx ~redeemer:(data_constr 2 []) ~signatories:[ pkh_ben ]);
  reject compiled "int redeemer is not a constructor"
    (ctx ~redeemer:(U.I Z.zero) ~signatories:[ pkh_ben ])

(* − unsupported statement in an arm fail-closes; no vault residual. *)
let test_unsupported_arm_statement_fail_closes _ =
  let out = compile unsupported_arm_source in
  assert_equal ~msg:"unsupported arm must not emit artifacts" None
    out.Cabol_backend.Compile.artifacts;
  assert_bool
    ("unsupported arm must error: "
    ^ diagnostics_text out.Cabol_backend.Compile.diagnostics)
    (Diag.has_error out.Cabol_backend.Compile.diagnostics);
  let text = diagnostics_text out.Cabol_backend.Compile.diagnostics in
  assert_bool "unsupported arm is not a vault residual"
    (not
       (contains_ci text "unknown vault action"
       || contains_ci text "unknown recovery action"
       || contains_ci text "family-fc05"))

let suite =
  "gen1-case-arms"
  >::: [ "Go/Stop is not PASC-P5-E019 about claim/cancel"
         >:: test_go_stop_is_not_claim_cancel_e019;
         "Go/Stop compiles and dispatches on constructor tags"
         >:: test_go_stop_compiles_and_dispatches_on_tags;
         "unsupported arm statement fail-closes, no vault residual"
         >:: test_unsupported_arm_statement_fail_closes ]

let () = run_test_tt_main suite
