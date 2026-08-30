(** OX purpose / PosixTime-width P0 — enrolled structural routes must refuse
    non-Spending declarations with ABAS-E2402 and out-of-int PosixTime
    literals with ABAS-E2403, without host overflow or value substitution. *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let compile_cli ~filename source =
  Adabasic_canonical_cli.compile_source ~filename source

let compile_surface source = Surface.parse_and_compile source

let lower_code = "ABAS-LOWER"
let e2402_inner = "ABAS-E2402"
let e2402_message = "checked validator purpose has no supported AdaBasic lowering"
let e2403_inner = "ABAS-E2403"
let e2403_message = "integer literal outside the finite backend range"

let spending_ctx ?(signatories = []) ?(lower = 0) () =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
    ~validity_lower:lower ~output_addrs:[ ("ben", 1) ]
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let minting_ctx () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value [])
    ~input_refs:[]
    (Cabol_kernel.Sc_fixture.Minting
       {
         currency_symbol = String.make 28 '\x00';
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let accept_source ~name ~purpose =
  Printf.sprintf
    {|CONTRACT %s
TARGET Cardano.PlutusV3
VALIDATOR Main %s
ACCEPT
END VALIDATOR
END CONTRACT
|}
    name purpose

let validity_source ~name ~deadline =
  Printf.sprintf
    {|CONTRACT %s
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
PARAMETER TxValidityLower AS PosixTime
REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, %s)
ACCEPT
END VALIDATOR
END CONTRACT
|}
    name deadline

let checked_contract ~filename source =
  match Adabasic_canonical_cli.check_source ~filename source with
  | Ok contract -> contract
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: check failed: %s" filename
           (Syntax.error_to_string error))

let sole_validator (contract : Basic_core.contract) =
  match contract.validators with
  | [ validator ] -> validator
  | _ -> assert_failure "expected exactly one checked validator"

let deadline_literal_span (contract : Basic_core.contract) =
  let validator = sole_validator contract in
  let rec find_time (expression : Basic_core.expr) =
    match expression.node with
    | Basic_core.Time _ -> Some expression.span
    | Basic_core.Validity_starts_at_or_after { deadline; _ } -> find_time deadline
    | Basic_core.Parenthesized inner -> find_time inner
    | _ -> None
  in
  match validator.body with
  | { node = Basic_core.Require expression; _ } :: _ -> (
      match find_time expression with
      | Some span -> span
      | None -> assert_failure "expected PosixTime literal in REQUIRE")
  | _ -> assert_failure "expected REQUIRE as first validator statement"

let assert_primary_eq_span ~label (span : Syntax.span) = function
  | None -> assert_failure (label ^ ": expected primary location")
  | Some (loc : Diagnostic.loc) ->
      assert_equal ~msg:(label ^ ": filename") span.start.filename loc.filename;
      assert_equal ~msg:(label ^ ": line_start") span.start.line loc.line_start;
      assert_equal ~msg:(label ^ ": line_end") span.stop.line loc.line_end;
      assert_equal ~msg:(label ^ ": col_start") span.start.column loc.col_start;
      assert_equal ~msg:(label ^ ": col_end") span.stop.column loc.col_end

let assert_exact_lower ~label ~inner ~message ~span out =
  assert_bool (label ^ ": no artifacts") (out.Compile.artifacts = None);
  match out.diagnostics with
  | [] -> assert_failure (label ^ ": expected one diagnostic")
  | d :: rest ->
      assert_equal ~msg:(label ^ ": only one diagnostic") [] rest;
      assert_equal ~msg:(label ^ ": outer ABAS-LOWER") lower_code d.code;
      assert_equal ~msg:(label ^ ": origin Lowering") Diagnostic.Lowering
        d.origin;
      assert_bool (label ^ ": inner code") (includes d.message inner);
      assert_bool (label ^ ": stable message") (includes d.message message);
      assert_primary_eq_span ~label span d.primary

let assert_exact_e2402 ~label ~filename source =
  let contract = checked_contract ~filename source in
  let span = (sole_validator contract).span in
  let out = compile_cli ~filename source in
  assert_exact_lower ~label ~inner:e2402_inner ~message:e2402_message ~span out

let assert_exact_e2403 ~label ~filename source =
  let contract = checked_contract ~filename source in
  let span = deadline_literal_span contract in
  let out = compile_cli ~filename source in
  assert_exact_lower ~label ~inner:e2403_inner ~message:e2403_message ~span out

(* —— Six declared purposes —— *)

let purposes =
  [ "SPENDING"; "MINTING"; "CERTIFYING"; "REWARDING"; "VOTING"; "PROPOSING" ]

let unsupported_purposes =
  [ "MINTING"; "CERTIFYING"; "REWARDING"; "VOTING"; "PROPOSING" ]

let test_spending_accept_compiles_and_gates_purpose _ =
  let src = accept_source ~name:"PurposeAccept" ~purpose:"SPENDING" in
  let out = compile_cli ~filename:"purpose-spending.abas" src in
  let arts =
    match out.artifacts with
    | Some a -> a
    | None ->
        assert_failure
          ("SPENDING ACCEPT must compile: "
          ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))
  in
  assert_bool "Spending context accepts"
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts (spending_ctx ())));
  assert_bool "Minting context rejects"
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts (minting_ctx ())))

let test_unsupported_purpose_e2402 purpose =
  purpose >:: fun _ ->
    let src = accept_source ~name:"PurposeAccept" ~purpose in
    assert_exact_e2402
      ~label:(purpose ^ " ACCEPT")
      ~filename:("purpose-" ^ String.lowercase_ascii purpose ^ ".abas")
      src

let test_minting_e2402_via_surface _ =
  let src = accept_source ~name:"PurposeAccept" ~purpose:"MINTING" in
  let contract = checked_contract ~filename:"<input>" src in
  let span = (sole_validator contract).span in
  let out = compile_surface src in
  assert_exact_lower ~label:"surface MINTING ACCEPT" ~inner:e2402_inner
    ~message:e2402_message ~span out

let test_all_six_purposes_are_checked_source_owned _ =
  List.iter
    (fun purpose ->
      let src = accept_source ~name:"PurposeAccept" ~purpose in
      let filename = "purpose-check-" ^ purpose ^ ".abas" in
      let contract = checked_contract ~filename src in
      let validator = sole_validator contract in
      assert_equal ~msg:(purpose ^ " keeps a located validator span") true
        (validator.span.start.line > 0);
      match purpose with
      | "SPENDING" ->
          let out = compile_cli ~filename src in
          assert_bool (purpose ^ " compiles") (Option.is_some out.artifacts)
      | _ ->
          assert_exact_e2402 ~label:(purpose ^ " owned refusal") ~filename src)
    purposes

(* —— PosixTime width —— *)

let z_of_int = Z.of_int
let min_int_z = z_of_int min_int
let max_int_z = z_of_int max_int
let min_int_minus_one = Z.pred min_int_z
let max_int_plus_one = Z.succ max_int_z
let huge_positive = Z.pow (Z.of_int 10) 40
let huge_negative = Z.neg huge_positive

let test_boundary_int_compiles_without_substitution bound label =
  label >:: fun _ ->
    let literal = Z.to_string bound in
    let src = validity_source ~name:"WidthBoundary" ~deadline:literal in
    let filename = "width-" ^ label ^ ".abas" in
    let contract = checked_contract ~filename src in
    let expected = deadline_literal_span contract in
    let out = compile_cli ~filename src in
    let arts =
      match out.artifacts with
      | Some a -> a
      | None ->
          assert_failure
            (label ^ " must compile: "
            ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))
    in
    (* Retained boundary semantics: evaluate with validity_lower = bound.
       Never compare through host overflow of the literal. *)
    let lower =
      try Z.to_int bound
      with Z.Overflow -> assert_failure (label ^ ": bound must fit int")
    in
    assert_bool (label ^ " accepts at matching lower")
      (Eval_reference.is_unit_success
         (Eval_reference.evaluate_validator_with_data arts
            (spending_ctx ~lower ())));
    if lower > min_int then
      assert_bool (label ^ " rejects below deadline")
        (Eval_reference.is_failure
           (Eval_reference.evaluate_validator_with_data arts
              (spending_ctx ~lower:(lower - 1) ())));
    (* Literal span remains the checked Time span (no rewritten value site). *)
    assert_equal ~msg:(label ^ " keeps checked literal span") expected
      (deadline_literal_span (checked_contract ~filename src))

let test_overflow_literal_e2403 bound label =
  label >:: fun _ ->
    let src =
      validity_source ~name:"WidthOverflow" ~deadline:(Z.to_string bound)
    in
    assert_exact_e2403 ~label ~filename:("width-" ^ label ^ ".abas") src

let test_overflow_via_surface _ =
  let src =
    validity_source ~name:"WidthOverflow"
      ~deadline:(Z.to_string max_int_plus_one)
  in
  let contract = checked_contract ~filename:"<input>" src in
  let span = deadline_literal_span contract in
  let out = compile_surface src in
  assert_exact_lower ~label:"surface max_int+1" ~inner:e2403_inner
    ~message:e2403_message ~span out

let suite =
  "ox-purpose-overflow-p0"
  >::: [
         "SPENDING ACCEPT compiles and purpose-gates"
         >:: test_spending_accept_compiles_and_gates_purpose;
         "all six purposes are checked-source-owned"
         >:: test_all_six_purposes_are_checked_source_owned;
         "MINTING E2402 via Surface.parse_and_compile"
         >:: test_minting_e2402_via_surface;
       ]
      @ List.map test_unsupported_purpose_e2402 unsupported_purposes
      @ [
          test_boundary_int_compiles_without_substitution min_int_z "min_int";
          test_boundary_int_compiles_without_substitution max_int_z "max_int";
          test_overflow_literal_e2403 min_int_minus_one "min_int-1";
          test_overflow_literal_e2403 max_int_plus_one "max_int+1";
          test_overflow_literal_e2403 huge_positive "huge-positive";
          test_overflow_literal_e2403 huge_negative "huge-negative";
          "max_int+1 E2403 via Surface.parse_and_compile"
          >:: test_overflow_via_surface;
        ]

let () = run_test_tt_main suite
