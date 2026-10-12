(* EP-ADABASIC M2: any well-typed program lowers.

   - The locked FC01 fixture compiles and its verdicts are proved over a
     context matrix: accept (signed + after, incl. the boundary tick);
     reject (unsigned, early, datum absent, wrong constructor index,
     wrong arity, infinite lower bound, malformed script info, and each
     of the five other purposes). Every verdict equals the older port's
     (examples/family/contracts/FC01-vesting/adabasic/claim.abas).
   - The R2 time lock accepts under all six purposes (R2 lowering lands
     here; the M1 E2401 pin flips).
   - Trivial programs compile: lone REJECT, constant IF, user FUNCTION.
   - LD-A2: a bare Ctx.ValidityEnd outside a fence is refused by the
     checker at its span (ABAS-E2401).
   - check/compile parity on every scope source. *)

open OUnit2

module Ctx = Ep_purpose_context
module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Compile = Cabol_backend.Compile
module Check = Cabol_adabasic.Basic_check
module Syntax = Cabol_adabasic.Syntax
module U = Cabol_uplc.Uplc_ast
module Pv3 = Cabol_common.Plutus_v3
module Purpose = Cabol_kernel.Script_context

let project_root =
  let rec search directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then
        failwith "ep m2 test: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let fixture_path =
  Filename.concat project_root "test/family/locked_fc01/family_vesting_claim.abas"

let older_port_path =
  Filename.concat project_root
    "examples/family/contracts/FC01-vesting/adabasic/claim.abas"

let read_file path = In_channel.with_open_text path In_channel.input_all

(* ------------------------------------------------------------------ *)
(* Context surgery                                                      *)

let constr tag fields = U.Constr (Z.of_int tag, fields)

let finite t = constr Pv3.Interval.Extended.finite_tag [ U.I (Z.of_int t) ]

let neg_inf = constr Pv3.Interval.Extended.neg_inf_tag []

let pos_inf = constr Pv3.Interval.Extended.pos_inf_tag []

let closure closed = constr (if closed then 1 else 0) []

let bound extended is_closed =
  constr Pv3.Interval.Bound.constr_tag [ extended; closure is_closed ]

let interval lower upper =
  constr Pv3.Interval.constr_tag [ lower; upper ]

let closed_finite t = bound (finite t) true

let open_finite t = bound (finite t) false

let default_upper = closed_finite 9_999_999_999

let replace_at index value fields =
  List.mapi (fun i field -> if i = index then value else field) fields

let txinfo_fields = function
  | U.Constr (_, fields) -> fields
  | _ -> assert_failure "expected TxInfo Constr"

let with_valid_range range = function
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match txinfo with
      | U.Constr (tx_tag, fields) ->
          let fields = replace_at Pv3.TxInfo.valid_range range fields in
          U.Constr (tag, [ U.Constr (tx_tag, fields); redeemer; script_info ])
      | _ -> assert_failure "expected TxInfo Constr")
  | _ -> assert_failure "expected ScriptContext Constr"

let with_signatories pkhs context =
  match context with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) ->
      let fields = txinfo_fields txinfo in
      let signatories =
        U.DataList (List.map (fun pkh -> U.B (Bytes.of_string pkh)) pkhs)
      in
      let fields = replace_at Pv3.TxInfo.signatories signatories fields in
      U.Constr (tag, [ U.Constr (Z.zero, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext Constr"

let vesting_datum ~beneficiary ~deadline =
  constr 0 [ U.B (Bytes.of_string beneficiary); U.I (Z.of_int deadline) ]

let with_maybe_datum maybe = function
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match script_info with
      | U.Constr (si_tag, [ outref; _ ]) ->
          let script_info = U.Constr (si_tag, [ outref; maybe ]) in
          U.Constr (tag, [ txinfo; redeemer; script_info ])
      | _ -> assert_failure "expected Spending ScriptInfo Constr")
  | _ -> assert_failure "expected ScriptContext Constr"

let just datum = constr Pv3.Maybe.just_tag [ datum ]

let nothing = constr Pv3.Maybe.nothing_tag []

(* The M2 matrix contexts. Deadline 1_000; beneficiary "ben". *)
let deadline = 1_000

let beneficiary = "ben"

let base_spending =
  Ctx.spending_data ~signatories:[ beneficiary ] ~outputs:[ (beneficiary, 40) ] ()

let vesting_ctx ?(signatories = [ beneficiary ]) ?(lower = closed_finite deadline)
    ?(upper = default_upper) ?(maybe = just (vesting_datum ~beneficiary ~deadline)) () =
  base_spending
  |> with_signatories signatories
  |> with_valid_range (interval lower upper)
  |> with_maybe_datum maybe

let accept_ctx = vesting_ctx ()

let boundary_ctx = vesting_ctx ~lower:(closed_finite deadline) ()

let open_boundary_ctx = vesting_ctx ~lower:(open_finite (deadline - 1)) ()

let unsigned_ctx = vesting_ctx ~signatories:[] ()

let early_ctx = vesting_ctx ~lower:(closed_finite (deadline - 1)) ()

let no_datum_ctx = vesting_ctx ~maybe:nothing ()

let wrong_tag_ctx =
  vesting_ctx
    ~maybe:
      (just
         (constr 1
            [ U.B (Bytes.of_string beneficiary); U.I (Z.of_int deadline) ]))
    ()

let wrong_arity_ctx =
  vesting_ctx
    ~maybe:(just (constr 0 [ U.B (Bytes.of_string beneficiary) ]))
    ()

let infinite_lower_ctx =
  vesting_ctx ~lower:(bound neg_inf true) ()

let pos_inf_lower_ctx =
  vesting_ctx ~lower:(bound pos_inf true) ()

let infinite_upper_ctx =
  vesting_ctx ~upper:(bound pos_inf false) ()

(* ------------------------------------------------------------------ *)
(* The locked fixture                                                   *)

let fixture_source () =
  assert_bool "locked fixture exists" (Sys.file_exists fixture_path);
  read_file fixture_path

let older_port_source () =
  assert_bool "older port exists" (Sys.file_exists older_port_path);
  read_file older_port_path

let test_fixture_checks _ =
  match Check.check_source ~filename:"family_vesting_claim.abas" (fixture_source ()) with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        ("fixture check failed: " ^ Syntax.error_to_string error)

let compile_fixture () =
  Ctx.compile_ok "locked fixture" ~filename:"family_vesting_claim.abas"
    (fixture_source ())

let compile_older_port () =
  Ctx.compile_ok "older port claim.abas" ~filename:"claim.abas"
    (older_port_source ())

let assert_same_verdict label new_arts old_arts context =
  let open Cabol_backend.Eval_reference in
  let verdict arts =
    match evaluate_validator_with_data arts context with
    | Success _ -> true
    | Failure _ -> false
    | Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  in
  assert_equal ~msg:("older-port equality: " ^ label) ~printer:string_of_bool
    (verdict old_arts) (verdict new_arts)

let test_fixture_matrix _ =
  let arts = compile_fixture () in
  Ctx.accept arts "fixture accepts signed+after" accept_ctx;
  Ctx.accept arts "fixture accepts the boundary tick" boundary_ctx;
  Ctx.accept arts "fixture accepts open (deadline-1)" open_boundary_ctx;
  Ctx.accept arts "fixture ignores an infinite upper bound" infinite_upper_ctx;
  Ctx.reject arts "fixture rejects unsigned" unsigned_ctx;
  Ctx.reject arts "fixture rejects early" early_ctx;
  Ctx.reject arts "fixture rejects datum absent" no_datum_ctx;
  Ctx.reject arts "fixture rejects wrong constructor index" wrong_tag_ctx;
  Ctx.reject arts "fixture rejects wrong arity" wrong_arity_ctx;
  Ctx.reject arts "fixture rejects infinite (neg) lower" infinite_lower_ctx;
  Ctx.reject arts "fixture rejects infinite (pos) lower" pos_inf_lower_ctx;
  Ctx.reject arts "fixture rejects malformed script info"
    (Ctx.malformed_context ());
  List.iter
    (fun purpose ->
      if purpose <> Purpose.Spending then
        Ctx.reject arts
          (Printf.sprintf "fixture rejects under %s" (Ctx.purpose_name purpose))
          (Ctx.context_of_purpose purpose))
    Ctx.known_purposes

let test_fixture_equals_older_port _ =
  let arts = compile_fixture () in
  let old = compile_older_port () in
  let cases =
    [ ("signed+after", accept_ctx); ("boundary tick", boundary_ctx);
      ("open boundary", open_boundary_ctx); ("infinite upper", infinite_upper_ctx);
      ("unsigned", unsigned_ctx); ("early", early_ctx);
      ("datum absent", no_datum_ctx); ("wrong tag", wrong_tag_ctx);
      ("wrong arity", wrong_arity_ctx); ("neg lower", infinite_lower_ctx);
      ("pos lower", pos_inf_lower_ctx);
      ("malformed script info", Ctx.malformed_context ()) ]
    @ List.map
        (fun purpose -> (Ctx.purpose_name purpose, Ctx.context_of_purpose purpose))
        Ctx.known_purposes
  in
  List.iter
    (fun (label, context) -> assert_same_verdict label arts old context)
    cases

(* ------------------------------------------------------------------ *)
(* The R2 time lock                                                     *)

let r2_time_lock =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V"; "  ANY CONTEXT Ctx";
      "  REQUIRE Ctx.ValidityStart >= 1790000000"; "  ACCEPT";
      "END VALIDATOR"; "END CONTRACT"; "" ]

let with_lower_time low context =
  with_valid_range (interval (closed_finite low) default_upper) context

let test_r2_time_lock _ =
  ignore
    (match Check.check_source ~filename:"m2.abas" r2_time_lock with
    | Ok contract -> contract
    | Error error ->
        assert_failure
          ("R2 time lock check failed: " ^ Syntax.error_to_string error));
  let arts = Ctx.compile_ok "R2 time lock" ~filename:"m2.abas" r2_time_lock in
  (* Accepts under all six purposes once the lower bound passes. *)
  List.iter
    (fun purpose ->
      Ctx.accept arts
        (Printf.sprintf "R2 time lock accepts under %s" (Ctx.purpose_name purpose))
        (Ctx.context_of_purpose purpose |> with_lower_time 1790000000))
    Ctx.known_purposes;
  (* ... and rejects when early, under every purpose too. *)
  List.iter
    (fun purpose ->
      Ctx.reject arts
        (Printf.sprintf "R2 time lock rejects early under %s"
           (Ctx.purpose_name purpose))
        (Ctx.context_of_purpose purpose |> with_lower_time 1789999999))
    Ctx.known_purposes

(* ------------------------------------------------------------------ *)
(* Trivial programs compile                                             *)

let spending_source lines =
  String.concat "\n"
    ([ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
       "CONTEXT Ctx AS SCRIPTCONTEXT" ]
    @ lines
    @ [ "END VALIDATOR"; "END CONTRACT"; "" ])

let test_lone_reject _ =
  let src = spending_source [ "REJECT \"no\"" ] in
  let arts = Ctx.compile_ok "lone REJECT" ~filename:"m2.abas" src in
  Ctx.reject_all_six_plus_malformed arts "lone REJECT"

let test_const_if _ =
  let src =
    spending_source [ "IF 1 < 2 THEN"; "  ACCEPT"; "ELSE"; "  REJECT \"no\"";
      "END IF" ]
  in
  let arts = Ctx.compile_ok "const IF" ~filename:"m2.abas" src in
  (* A SPENDING validator: accepts under Spending, rejects elsewhere. *)
  Ctx.accept_only arts "const IF" Purpose.Spending

let test_user_function _ =
  let src =
    String.concat "\n"
      [ "CONTRACT T"; "TARGET PlutusV3";
        "FUNCTION Positive(X AS Integer) AS Boolean"; "  RETURN X > 0";
        "END FUNCTION"; "VALIDATOR V SPENDING";
        "CONTEXT Ctx AS SCRIPTCONTEXT"; "REQUIRE Positive(3)"; "ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let arts = Ctx.compile_ok "user FUNCTION" ~filename:"m2.abas" src in
  Ctx.accept_only arts "user FUNCTION" Purpose.Spending

(* ------------------------------------------------------------------ *)
(* LD-A2: no lowering, no check                                         *)

let test_bare_validity_end_refused _ =
  (* A fence checks ... *)
  let fence =
    spending_source [ "REQUIRE Ctx.ValidityEnd <= 9000"; "ACCEPT" ]
  in
  (match Check.check_source ~filename:"m2.abas" fence with
  | Ok _ -> ()
  | Error error ->
      assert_failure ("fence check failed: " ^ Syntax.error_to_string error));
  (* ... but a bare read is refused by the checker at its span. *)
  let bare =
    spending_source [ "COMPUTE E AS PosixTime = Ctx.ValidityEnd"; "ACCEPT" ]
  in
  (match Check.check_source ~filename:"m2.abas" bare with
  | Ok _ -> assert_failure "bare Ctx.ValidityEnd unexpectedly checked"
  | Error error ->
      assert_equal ~msg:"LD-A2 code" ~printer:(fun s -> s) "ABAS-E2401"
        error.Syntax.code;
      assert_equal ~msg:"LD-A2 line" ~printer:string_of_int 5
        error.Syntax.span.start.line)

let test_parity _ =
  (* check passes on exactly the set that compiles, for every M2 scope
     source. *)
  let passing =
    [ ("fixture", fixture_source ()); ("R2 time lock", r2_time_lock);
      ("lone REJECT", spending_source [ "REJECT \"no\"" ]);
      ("const IF", spending_source [ "IF 1 < 2 THEN"; "  ACCEPT"; "ELSE";
        "  REJECT \"no\""; "END IF" ]) ]
  in
  List.iter
    (fun (label, src) ->
      (match Check.check_source ~filename:"m2.abas" src with
      | Ok _ -> ()
      | Error error ->
          assert_failure
            (label ^ " check failed: " ^ Syntax.error_to_string error));
      let out = Canonical.compile_source ~filename:"m2.abas" src in
      assert_bool (label ^ " compiles")
        (Option.is_some out.Compile.artifacts))
    passing;
  let bare =
    spending_source [ "COMPUTE E AS PosixTime = Ctx.ValidityEnd"; "ACCEPT" ]
  in
  (match Check.check_source ~filename:"m2.abas" bare with
  | Ok _ -> assert_failure "bare read unexpectedly checked"
  | Error _ -> ());
  let out = Canonical.compile_source ~filename:"m2.abas" bare in
  assert_bool "bare read does not compile"
    (Option.is_none out.Compile.artifacts)

(* ------------------------------------------------------------------ *)

let suite =
  "EP-ADABASIC M2 (general lowering)"
  >::: [
         "fixture checks" >:: test_fixture_checks;
         "fixture matrix" >:: test_fixture_matrix;
         "fixture equals older port" >:: test_fixture_equals_older_port;
         "R2 time lock" >:: test_r2_time_lock;
         "lone REJECT" >:: test_lone_reject;
         "const IF" >:: test_const_if;
         "user FUNCTION" >:: test_user_function;
         "LD-A2 bare ValidityEnd" >:: test_bare_validity_end_refused;
         "check/compile parity" >:: test_parity;
       ]

let () = run_test_tt_main suite
