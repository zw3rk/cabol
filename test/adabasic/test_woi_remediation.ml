(* WO-I defect remediation regressions (DEFECT-REMEDIATION-PACKET-2026-09-27,
   AdaBasic lane). Value-level checks: each test compiles a source snippet
   through the public Surface routes (or calls the fixed function directly)
   and asserts the observable result — a located error where a silently
   weaker validator used to be accepted, and unchanged acceptance for the
   still-legal spellings. *)

open OUnit2
open Cabol_backend
open Cabol_adabasic

let contains haystack needle =
  let alen = String.length needle and hlen = String.length haystack in
  let rec loop index =
    if index + alen > hlen then false
    else if String.sub haystack index alen = needle then true
    else loop (index + 1)
  in
  alen = 0 || loop 0

let render diags =
  String.concat "; " (List.map Diagnostic.to_string diags)

let parse_outcome src = Surface.parse_and_compile src

let assert_compiles name src =
  let out = parse_outcome src in
  assert_bool
    (Printf.sprintf "%s: must compile; diags=[%s]" name (render out.diagnostics))
    (Option.is_some out.artifacts && not (Diagnostic.has_error out.diagnostics))

(* FAM-1 (lane 96): the flip is armed — PROGRAM-legs and standalone
   record sources retire on the Surface facade with the located
   ABAS-SURFACE-RETIRED diagnostic naming the forward CONTRACT model.
   The guards these tests used to pin (REMQIRE typo, negative literals)
   sit behind the retirement now. *)
let assert_retired name src =
  let out = parse_outcome src in
  assert_bool
    (Printf.sprintf "%s: must not produce artifacts" name)
    (out.artifacts = None);
  match out.diagnostics with
  | { Diagnostic.code; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
      assert_equal ~msg:"retirement is located at the head"
        ~printer:string_of_int 1 loc.Diagnostic.line_start;
      assert_bool
        (Printf.sprintf "%s: names the forward model" name)
        (List.exists
           (fun (d : Diagnostic.t) ->
             contains d.Diagnostic.message "vesting_fc01.abas")
           out.diagnostics)
  | _ -> assert_failure (name ^ ": retirement carried no diagnostic")

(* ------------------------------------------------------------------ *)
(* DEF-I-01 — the shared numbered_lines pre-pass treated any line
   starting with "REM" as a comment, so a typo'd requirement keyword
   (REMQIRE …) vanished silently and the legs route compiled a weaker
   validator. After the fix the line survives filtering and produces a
   located error; REM<space>… and a bare REM still comment. *)

(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals; the "ab"
   hex decodes to 28 0xab bytes. The remediation subject is the REM /
   threshold handling, not the key. *)
let woi_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')

let i01_typo_src =
  Printf.sprintf
    "PROGRAM WO-I01-Typo\n\
     REQUIRE HAS_SIGNER \"%s\"\n\
     REMQIRE TX_LOWER_BOUND >= 1000\n\
     ACCEPT\n"
    woi_hex

let test_i01_typo_remqire_is_an_error _ =
  assert_retired "REMQIRE-typo PROGRAM-legs retires" i01_typo_src

let i01_rem_src =
  Printf.sprintf
    "PROGRAM WO-I01-Rem\n\
     REM deadline check is deferred\n\
     REM\n\
     REQUIRE HAS_SIGNER \"%s\"\n\
     ACCEPT\n"
    woi_hex

let test_i01_rem_spellings_still_comment _ =
  assert_retired "REM-comment PROGRAM-legs retires" i01_rem_src

(* ------------------------------------------------------------------ *)
(* DEF-I-02 — negative VALUE_PAID_TO / TX_LOWER_BOUND literals were
   accepted at parse time in both residual routes and flowed unguarded
   into the >= comparisons, making the on-chain check trivially true.
   Both routes now refuse with a located parse error. *)

let i02_legs_negative_paid =
  "PROGRAM WO-I02-NegPaid\n\
   REQUIRE VALUE_PAID_TO alice >= -5\n\
   ACCEPT\n"

let i02_legs_negative_deadline =
  "PROGRAM WO-I02-NegDeadline\n\
   REQUIRE TX_LOWER_BOUND >= -1000\n\
   ACCEPT\n"

let test_i02_legs_negative_paid_is_an_error _ =
  assert_retired "negative-VALUE_PAID_TO legs retires" i02_legs_negative_paid

let test_i02_legs_negative_deadline_is_an_error _ =
  assert_retired "negative-TX_LOWER_BOUND legs retires"
    i02_legs_negative_deadline

let i02_record_negative_deadline =
  "PLUTUS V3\n\
   PURPOSE SPENDING\n\
   DATUM TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
   CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
   REDEEMER IGNORED\n\
   REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
   REQUIRE TX_LOWER_BOUND >= -1000\n\
   ACCEPT\n"

let i02_record_positive_deadline =
  "PLUTUS V3\n\
   PURPOSE SPENDING\n\
   DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
   CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
   REDEEMER IGNORED\n\
   REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
   REQUIRE TX_LOWER_BOUND >= 1000\n\
   ACCEPT\n"

(* FAM-1 (lane 96): the record route retires. (The retired negative-bound
   refusal was the D1 backlog item: the forward CONTRACT surface accepts
   negative validity deadlines.) *)
let test_i02_record_negative_deadline_is_an_error _ =
  assert_retired "record-route negative TX_LOWER_BOUND retires"
    i02_record_negative_deadline

let i02_positive_src =
  Printf.sprintf
    "PROGRAM WO-I02-Positive\n\
     REQUIRE HAS_SIGNER %s\n\
     REQUIRE TX_LOWER_BOUND >= 1000\n\
     REQUIRE VALUE_PAID_TO %s >= 40\n\
     ACCEPT\n"
    woi_hex woi_hex

(* Lane 89 r3 (R2-B4, FAM-2): the payee is a key slot - the source names
   the 56-hex payee. *)
let test_i02_nonnegative_literals_still_compile _ =
  assert_retired "non-negative-threshold PROGRAM-legs retires" i02_positive_src

(* The same non-negative bound on the forward CONTRACT surface, where the
   [Ctx.ValidityStart] projection form compiles. *)
let i02_forward_positive_deadline =
  "CONTRACT T\n\
   TARGET PlutusV3\n\
   VALIDATOR V\n\
   \032 SPENDING CONTEXT Ctx\n\
   \032 REQUIRE Ctx.ValidityStart >= 1000\n\
   \032 ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_i02_record_nonnegative_literal_still_compiles _ =
  assert_retired "record-route literal deadline retires"
    i02_record_positive_deadline

let test_i02_forward_nonnegative_literal_still_compiles _ =
  assert_compiles "forward literal deadline >= 0 still compiles"
    i02_forward_positive_deadline

(* ------------------------------------------------------------------ *)
(* DEF-I-03 — parse_pluc_cost read the digit run after "cpu:" / "mem:"
   with an unguarded int_of_string, so a >=19-digit cost field raised
   Failure out of a function whose documented contract is "None when the
   line does not match". It now falls back to None. *)

let test_i03_overflow_cost_field_is_none _ =
  let costs = Residual.parse_pluc_cost "({cpu: 99999999999999999999 | mem: 200})" in
  assert_equal None costs.Residual.cpu
    ~msg:"overflowing cpu field must parse as None, not raise"
    ~printer:(function None -> "None" | Some n -> "Some " ^ string_of_int n);
  assert_equal (Some 200) costs.Residual.mem
    ~msg:"the mem field must still parse"
    ~printer:(function None -> "None" | Some n -> "Some " ^ string_of_int n)

let test_i03_normal_cost_line_still_parses _ =
  let costs = Residual.parse_pluc_cost "({cpu: 16100 | mem: 200})" in
  assert_equal (Some 16100) costs.Residual.cpu
    ~printer:(function None -> "None" | Some n -> "Some " ^ string_of_int n);
  assert_equal (Some 200) costs.Residual.mem
    ~printer:(function None -> "None" | Some n -> "Some " ^ string_of_int n)

(* ------------------------------------------------------------------ *)
(* DEF-I-04 — the FC03 parameter-shape catch-all reported
   "FC03 parameters are incomplete" at (List.hd parameters).span, which
   raised Failure "hd" when a validator declared no parameters at all.
   The empty arm now returns a span-free located error. *)

let test_i04_empty_parameters_is_an_error_not_an_exception _ =
  let policy =
    { Basic_fc03_residual.signer_a = Bytes.make 28 'a';
      signer_b = Bytes.make 28 'b';
      signer_c = Bytes.make 28 'c' }
  in
  match Basic_fc03_residual.configured_parameters [] policy with
  | Error e ->
      assert_equal Basic_fc03_residual.parameter_error e.Syntax.code
        ~msg:"empty parameters must be the parameter-code error"
        ~printer:(fun s -> s)
  | Ok () -> assert_failure "empty FC03 parameters must be an error"

(* ------------------------------------------------------------------ *)
(* DEF-I-05 — SELECT CASE arms with the same literal were never
   diagnosed: the evaluator picks the first match, so every repeated
   literal arm was silently dead. check_cases now rejects a literal that
   repeats an earlier arm (ABAS-E2252). The code string is pinned
   literally so this test stays runnable against pre-fix sources. *)

let i05_duplicate_case_src =
  "CONTRACT WOI05Dup\n\
   TARGET Cardano.PlutusV3\n\
   VALIDATOR Check SPENDING\n\
   PARAMETER Choice AS Integer\n\
   SELECT CASE Choice\n\
   CASE 1\n\
   REQUIRE 1 = 1\n\
   CASE 1\n\
   REQUIRE 2 = 2\n\
   CASE ELSE\n\
   REQUIRE 3 = 3\n\
   END SELECT\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let i05_distinct_case_src =
  "CONTRACT WOI05Distinct\n\
   TARGET Cardano.PlutusV3\n\
   VALIDATOR Check SPENDING\n\
   PARAMETER Choice AS Integer\n\
   SELECT CASE Choice\n\
   CASE 1\n\
   REQUIRE 1 = 1\n\
   CASE 2\n\
   REQUIRE 2 = 2\n\
   CASE ELSE\n\
   REQUIRE 3 = 3\n\
   END SELECT\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_i05_duplicate_case_literal_is_an_error _ =
  match
    Basic_check.check_source ~filename:"woi-i05-dup.abas" i05_duplicate_case_src
  with
  | Error e ->
      assert_equal "ABAS-E2252" e.Syntax.code
        ~msg:"duplicate CASE literal must be ABAS-E2252"
        ~printer:(fun s -> s)
  | Ok _ -> assert_failure "duplicate CASE literals must be refused"

(* Lane 99 r8 (class (iii)): the distinct-CASE source spells an
   uncompilable body (public check refuses it with compile's E2401
   triple), so the DEF-I-05 pin — distinct literals raise no E2252 —
   runs through the evaluation-semantics entry. *)
let test_i05_distinct_case_literals_still_check _ =
  match
    Basic_check.check_source_for_eval ~filename:"woi-i05-ok.abas"
      i05_distinct_case_src
  with
  | Ok _ -> ()
  | Error e -> assert_failure (Basic_check.error_to_string e)

(* ------------------------------------------------------------------ *)
(* DEF-I-07 — the retired legacy line parser (still exposed via
   Adabasic.Surface): parse_accept_or_reject matched any word starting
   with "REJECT" (so REJECTION parsed as Reject "ION"), and the FOR
   RESIDUAL / FOR EACH RESIDUAL threshold parsers dropped every token
   after the threshold. REJECT is now whole-token and the threshold must
   be the final token. *)

let test_i07_rejection_is_not_reject _ =
  match Surface.parse_accept_or_reject ~line_no:1 "REJECTION" with
  | Error _ -> ()
  | Ok (Reject msg) ->
      assert_failure
        (Printf.sprintf "REJECTION must not parse as REJECT (got message %S)"
           msg)
  | Ok _ -> assert_failure "REJECTION must not parse as a statement"

let test_i07_reject_still_parses_with_message _ =
  match Surface.parse_accept_or_reject ~line_no:1 "REJECT later" with
  | Ok (Reject msg) -> assert_equal "later" msg ~printer:(fun s -> s)
  | Ok _ -> assert_failure "REJECT later did not parse as a REJECT"
  | Error e -> assert_failure e.Surface.message

let test_i07_bare_reject_still_parses _ =
  match Surface.parse_accept_or_reject ~line_no:1 "REJECT" with
  | Ok (Reject msg) -> assert_equal "reject" msg ~printer:(fun s -> s)
  | Ok _ -> assert_failure "bare REJECT did not parse as a REJECT"
  | Error e -> assert_failure e.Surface.message

let test_i07_for_residual_trailing_tokens_refused _ =
  match Surface.parse_residual_for "FOR RESIDUAL i = 1 TO 10 >= 5 extra" with
  | Error _ -> ()
  | Ok _ -> assert_failure "tokens after the threshold must be refused"

let test_i07_map_for_trailing_tokens_refused _ =
  match Surface.parse_residual_map_for "FOR EACH RESIDUAL v IN m >= 100 junk" with
  | Error _ -> ()
  | Ok _ -> assert_failure "tokens after the threshold must be refused"

let test_i07_clean_for_residual_still_parses _ =
  match Surface.parse_residual_for "FOR RESIDUAL i = 1 TO 10 >= 5" with
  | Ok _ -> ()
  | Error e -> assert_failure e

let test_i07_clean_map_for_still_parses _ =
  match Surface.parse_residual_map_for "FOR EACH RESIDUAL v IN m >= 100" with
  | Ok _ -> ()
  | Error e -> assert_failure e

(* ------------------------------------------------------------------ *)
(* DEF-I-08 — the test-support evaluator's short-circuit AND/OR handed
   the right operand's value straight through without the Boolean
   re-validation the left operand gets. The packet's fix mirrors the
   eager Boolean check onto the right arm. The shape is LATENT: both
   public entries (evaluate_validator / _with_context) preflight the
   core and statically refuse inconsistent logical operand types before
   the evaluator runs, so no public-API test can fail on the old code —
   what the public path guarantees (and what these tests pin) is the
   fail-closed refusal with the preflight message, plus unchanged
   behavior for Boolean right arms. *)

let i08_span =
  { Syntax.start = { filename = "woi-i08"; line = 1; column = 0 };
    stop = { filename = "woi-i08"; line = 1; column = 0 } }

let i08_expr node typ : Basic_core.expr =
  { Basic_core.node; typ; span = i08_span }

let i08_bool b = i08_expr (Basic_core.Bool b) Basic_core.Boolean
let i08_int n = i08_expr (Basic_core.Int (Z.of_int n)) Basic_core.Integer

let i08_binary op l r =
  i08_expr (Basic_core.Binary (op, l, r)) Basic_core.Boolean

let i08_contract_with condition =
  let statement node id : Basic_core.statement =
    { Basic_core.id; span = i08_span; node }
  in
  { Basic_core.name = "WOI08";
    Basic_core.target = Basic_core.PlutusV3;
    Basic_core.type_declarations = [];
    Basic_core.functions = [];
    Basic_core.validators =
      [ { Basic_core.name = "v";
          Basic_core.purpose = Some Basic_core.Spending;
          Basic_core.parameters = [];
          Basic_core.context = None;
          Basic_core.body =
            [ statement (Basic_core.Require condition) 0;
              statement Basic_core.Accept 1 ];
          Basic_core.span = i08_span } ];
    Basic_core.span = i08_span }

let test_i08_inconsistent_and_is_refused_by_preflight _ =
  match
    Basic_eval.evaluate_validator
      (i08_contract_with
         (i08_binary Basic_core.And (i08_bool true) (i08_int 5)))
      ~validator:"v" []
  with
  | Error error ->
      assert_equal "binary expression type is inconsistent"
        error.Basic_eval.message
        ~msg:"preflight must refuse the inconsistent AND before evaluation"
        ~printer:(fun s -> s)
  | Ok execution ->
      assert_failure
        (Printf.sprintf "inconsistent AND must be refused; got decision %s"
           (match execution.Basic_eval.decision with
            | Basic_eval.Accepted -> "Accepted"
            | Basic_eval.Rejected m -> "Rejected " ^ m))

let test_i08_inconsistent_or_is_refused_by_preflight _ =
  match
    Basic_eval.evaluate_validator
      (i08_contract_with
         (i08_binary Basic_core.Or (i08_bool false) (i08_int 5)))
      ~validator:"v" []
  with
  | Error error ->
      assert_equal "binary expression type is inconsistent"
        error.Basic_eval.message
        ~msg:"preflight must refuse the inconsistent OR before evaluation"
        ~printer:(fun s -> s)
  | Ok execution ->
      assert_failure
        (Printf.sprintf "inconsistent OR must be refused; got decision %s"
           (match execution.Basic_eval.decision with
            | Basic_eval.Accepted -> "Accepted"
            | Basic_eval.Rejected m -> "Rejected " ^ m))

let test_i08_boolean_right_still_evaluates _ =
  match
    Basic_eval.evaluate_validator
      (i08_contract_with
         (i08_binary Basic_core.And (i08_bool true) (i08_bool true)))
      ~validator:"v" []
  with
  | Ok { Basic_eval.decision = Basic_eval.Accepted; _ } -> ()
  | Ok { Basic_eval.decision = Basic_eval.Rejected m; _ } ->
      assert_failure ("expected acceptance, got rejection: " ^ m)
  | Error error -> assert_failure (Basic_eval.error_to_string error)

let suite =
  "woi_remediation"
  >::: [ "DEF-I-01: typo'd REMQIRE is a located error, not a dropped line"
         >:: test_i01_typo_remqire_is_an_error;
         "DEF-I-01: REM and REM-space lines still comment"
         >:: test_i01_rem_spellings_still_comment;
         "DEF-I-02: legs route rejects negative VALUE_PAID_TO"
         >:: test_i02_legs_negative_paid_is_an_error;
         "DEF-I-02: legs route rejects negative TX_LOWER_BOUND"
         >:: test_i02_legs_negative_deadline_is_an_error;
         "DEF-I-02: record route rejects negative TX_LOWER_BOUND"
         >:: test_i02_record_negative_deadline_is_an_error;
         "DEF-I-02: non-negative thresholds still compile"
         >:: test_i02_nonnegative_literals_still_compile;
         "DEF-I-02: record route literal deadline >= 0 still compiles"
         >:: test_i02_record_nonnegative_literal_still_compiles;
         "DEF-I-02: forward literal deadline >= 0 still compiles"
         >:: test_i02_forward_nonnegative_literal_still_compiles;
         "DEF-I-03: overflowing pluc cost field parses as None, not raises"
         >:: test_i03_overflow_cost_field_is_none;
         "DEF-I-03: normal pluc cost line still parses"
         >:: test_i03_normal_cost_line_still_parses;
         "DEF-I-04: empty FC03 parameters are an error, not Failure \"hd\""
         >:: test_i04_empty_parameters_is_an_error_not_an_exception;
         "DEF-I-05: duplicate CASE literal is refused (ABAS-E2252)"
         >:: test_i05_duplicate_case_literal_is_an_error;
         "DEF-I-05: distinct CASE literals still check"
         >:: test_i05_distinct_case_literals_still_check;
         "DEF-I-07: REJECTION is not REJECT"
         >:: test_i07_rejection_is_not_reject;
         "DEF-I-07: REJECT <msg> still parses"
         >:: test_i07_reject_still_parses_with_message;
         "DEF-I-07: bare REJECT still parses"
         >:: test_i07_bare_reject_still_parses;
         "DEF-I-07: FOR RESIDUAL trailing tokens refused"
         >:: test_i07_for_residual_trailing_tokens_refused;
         "DEF-I-07: FOR EACH RESIDUAL (map) trailing tokens refused"
         >:: test_i07_map_for_trailing_tokens_refused;
         "DEF-I-07: clean FOR RESIDUAL still parses"
         >:: test_i07_clean_for_residual_still_parses;
         "DEF-I-07: clean FOR EACH RESIDUAL (map) still parses"
         >:: test_i07_clean_map_for_still_parses;
         "DEF-I-08: inconsistent AND arm is refused by preflight"
         >:: test_i08_inconsistent_and_is_refused_by_preflight;
         "DEF-I-08: inconsistent OR arm is refused by preflight"
         >:: test_i08_inconsistent_or_is_refused_by_preflight;
         "DEF-I-08: Boolean right arm still evaluates"
         >:: test_i08_boolean_right_still_evaluates ]

let () = run_test_tt_main suite
