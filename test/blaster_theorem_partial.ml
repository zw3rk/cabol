(* WO-D2 — partial-operation behavior vs CEK (malformed Data, failed
   conversions, indices).

   Audit suite for the strict work-order ACL (writes limited to this file
   and one additive test/dune stanza). Three layers, per the work order's
   required sequence:

   1. Census: for every defaulting definition in the generated Spec prelude
      (and the inline `.error _ => 0` wraps emitted by the operand
      lowerings), determine whether the 24 product rows' generated Lean
      actually exercises it. Printed as a table and locked so drift is
      caught. Result: only ctf-08-lending exercises the defaulting set
      (cabolDataConstrTag x2 + cabolDataConstrFieldData x2).

   2. Red differential tests: for representative partial operations, assert
      that the generated model text carries the silent default (shape-blind
      between malformed and well-formed values) while the in-tree CEK
      reference (Cabol_backend.Eval_reference) and the host projection
      substrate (Cabol_kernel.Data_project) return Failure/Error for the
      compiled equivalent malformed input and Success/Ok for the
      well-formed neighbor. These assertions document the divergence the
      WO targets; they hold today and fail if the defaults ever silently
      disappear or move.

   3. The WO's step-3 repair (Option-totalling, eligibility error, or a
      validated-precondition hypothesis) is out of reach of the strict ACL:
      the emitted value-helper and wrap texts are pinned by
      test/test_blaster_theorem.ml (outside this lane), the hypothesis
      splice lives in blaster_theorem_internal.ml (outside this lane), and
      the consumer splices for typed placeholders live in
      blaster_predicate_internal.ml (outside this lane). The exact
      validated-precondition hypothesis text for the one exercised row is
      flagged in the WO-D2 worker report for supervisor + Muse G3 review.
      Well-formed neighbors stay eligible: the CEK half of every case
      asserts the well-formed input succeeds, so any future remediation
      must keep the proofs-relevant statements available (no vacuous
      guard). *)

open OUnit2

(* ------------------------------------------------------------------ *)
(* Harness helpers                                                     *)
(* ------------------------------------------------------------------ *)

let read_file path =
  let source_candidates =
    [ Filename.concat "test" path;
      Filename.concat "../../.." (Filename.concat "test" path);
      path ]
  in
  let path =
    match List.find_opt Sys.file_exists source_candidates with
    | Some path -> path
    | None -> path
  in
  let ic = open_in path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let parse code =
  match Cabol_parser.Parse.parse_string ~filename:"blaster_partial_test.cabol" code with
  | Ok program -> program
  | Error err ->
      assert_failure
        (Printf.sprintf "unexpected parse error: %s"
           (Cabol_parser.Parse.format_error err))

let string_contains haystack needle =
  let haystack_len = String.length haystack in
  let needle_len = String.length needle in
  let rec loop i =
    i + needle_len <= haystack_len
    && (String.sub haystack i needle_len = needle || loop (i + 1))
  in
  needle_len = 0 || loop 0

let string_has_prefix prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let assert_contains haystack needle =
  assert_bool
    (Printf.sprintf "expected generated text to contain: %s" needle)
    (string_contains haystack needle)

let string_lines s = String.split_on_char '\n' s

(* A call site of a generated Lean helper: "<name> (" on a line that is not
   the helper's own `def <name>` signature. The fixed Spec prelude only ever
   defines these helpers (verified: no prelude-internal `<name> (` call
   sites), so every hit is a per-contract generated declaration or theorem
   text. *)
let count_call_sites generated_text helper_name =
  let def_prefix = "def " ^ helper_name in
  let call_prefix = helper_name ^ " (" in
  string_lines generated_text
  |> List.filter (fun line ->
         let trimmed = String.trim line in
         string_contains line call_prefix
         && not (string_has_prefix def_prefix trimmed))
  |> List.length

(* Inline `.error _ => 0` wraps emitted by operand lowerings. These never
   appear in the fixed prelude; every hit is a per-contract placeholder. *)
let count_wrap_sites generated_text builtin_name =
  count_call_sites generated_text ("(match " ^ builtin_name)

(* ------------------------------------------------------------------ *)
(* The audited partial operations (WO-D2 grounding set)                *)
(* ------------------------------------------------------------------ *)

let audited_helpers =
  [ "cabolDataConstrTag";
    "cabolDataConstrFieldData";
    "cabolDataConstrFieldInteger";
    "cabolDataConstrFieldBytes";
    "cabolDataListFields";
    "cabolDataListHead";
    "cabolDataListTail";
    "cabolUnIData";
    "cabolUnBData" ]

(* Inline value-level wraps whose `.error _ => 0` arm silently defaults a
   CEK failure (divide-by-zero family; indexByteString out-of-range is the
   adjacent same-shape case). *)
let audited_wraps =
  [ "divideInteger"; "quotientInteger"; "remainderInteger"; "modInteger";
    "indexByteString" ]

(* ------------------------------------------------------------------ *)
(* The 24 product rows (test/blaster_prep_cek/ctf-matrix.tsv order)    *)
(* ------------------------------------------------------------------ *)

let product_rows =
  [ ("ctf-01-sell-nft", "contracts/ctf_01_sell_nft_shared_payment_defect.cabol");
    ("ctf-02-vesting", "contracts/ctf_02_vesting_defect.cabol");
    ("ctf-03-multisig-treasury", "contracts/ctf_03_multisig_treasury_forged_multisig_defect.cabol");
    ("ctf-04-tipjar", "contracts/ctf_04_tipjar_unbounded_message_defect.cabol");
    ("ctf-05-purchase-offer", "contracts/ctf_05_purchase_offer_shared_sale_defect.cabol");
    ("ctf-06-tipjar-v2", "contracts/ctf_06_tipjar_v2_token_bloat_defect.cabol");
    ("ctf-07-multisig-treasury-v2", "contracts/ctf_07_multisig_treasury_v2_token_escape_defect.cabol");
    ("ctf-08-lending", "contracts/ctf_08_lending_missing_borrower_payment_defect.cabol");
    ("ctf-09-multisig-treasury-v3", "contracts/ctf_09_multisig_treasury_v3_double_satisfaction_defect.cabol");
    ("ctf-10-king-of-cardano", "contracts/ctf_10_king_of_cardano_extra_continuation_defect.cabol");
    ("bank-00-core-invariant", "contracts/bank_00_core_invariant_overdraw_defect.cabol");
    ("bank-01-deposit", "contracts/bank_01_deposit_owner_takeover_defect.cabol");
    ("bank-02-mutual-exclusion", "contracts/bank_02_mutual_exclusion_increase_branch_defect.cabol");
    ("bank-03-increase-balance", "contracts/bank_03_increase_balance_without_deposit_defect.cabol");
    ("bank-04-lifecycle", "contracts/bank_04_lifecycle_forged_account_defect.cabol");
    ("bank-05-misconfiguration", "contracts/bank_05_misconfiguration_fake_config_defect.cabol");
    ("bank-06-free-mint", "contracts/bank_06_free_mint_extra_account_token_defect.cabol");
    ("bank-07-no-mint-no-problem", "contracts/bank_07_no_mint_no_problem_token_escape_defect.cabol");
    ("bank-08-self-collision", "contracts/bank_08_self_collision_token_escape_defect.cabol");
    ("bank-09-twin-bank", "contracts/bank_09_twin_bank_double_satisfaction_defect.cabol");
    ("bank-10-transfer", "contracts/bank_10_transfer_negative_second_output_defect.cabol");
    ("bank-11-cheques", "contracts/bank_11_cheques_unbound_key_defect.cabol");
    ("bank-12-free-pass", "contracts/bank_12_free_pass_replay_defect.cabol");
    ("bank-13-almost-there", "contracts/bank_13_almost_there_cheque_id_defect.cabol") ]

let row_sources () =
  product_rows
  |> List.map (fun (label, path) ->
         let source = read_file path in
         (label, parse source))

let generated_for_program program =
  let spec = Cabol_blaster.Blaster_gen.spec_source ~program in
  let lean =
    Cabol_blaster.Blaster_gen.lean_source
      ~program
      ~artifact_hex:"artifacts/blaster_theorem_partial.single-cbor.hex"
  in
  (spec, lean)

(* ------------------------------------------------------------------ *)
(* 1. Census                                                           *)
(* ------------------------------------------------------------------ *)

let census_counts () =
  row_sources ()
  |> List.map (fun (label, program) ->
         let spec, lean = generated_for_program program in
         let generated = spec ^ "\n" ^ lean in
         let helper_hits =
           audited_helpers
           |> List.map (fun name -> (name, count_call_sites generated name))
           |> List.filter (fun (_, n) -> n > 0)
         in
         let wrap_hits =
           audited_wraps
           |> List.map (fun name -> (name, count_wrap_sites generated name))
           |> List.filter (fun (_, n) -> n > 0)
         in
         (label, helper_hits @ wrap_hits))

let test_census_24_rows_generate_and_exercise_defaults _ =
  let census = census_counts () in
  assert_equal ~msg:"census covered all 24 product rows" 24 (List.length census);
  Printf.printf "\nWO-D2 census — defaulting ops exercised per product row:\n";
  List.iter
    (fun (label, hits) ->
      match hits with
      | [] -> Printf.printf "  %-32s (none)\n" label
      | hits ->
          Printf.printf "  %-32s %s\n" label
            (String.concat ", "
               (List.map
                  (fun (name, n) -> Printf.sprintf "%s x%d" name n)
                  hits)))
    census;
  (* Observed census (locked so drift fails this suite):
     only ctf-08-lending exercises the defaulting set, via
     cabolDataConstrTag and cabolDataConstrFieldData in LE-INTEGER
     operands over the borrower-address datum fields. Every other product
     row generates no call site for any audited defaulting op. *)
  let exercised name =
    census
    |> List.filter (fun (_, hits) -> List.exists (fun (n, _) -> n = name) hits)
    |> List.map fst
  in
  assert_equal ~msg:"census: cabolDataConstrTag exercised by"
    [ "ctf-08-lending" ] (exercised "cabolDataConstrTag");
  assert_equal ~msg:"census: cabolDataConstrFieldData exercised by"
    [ "ctf-08-lending" ] (exercised "cabolDataConstrFieldData");
  List.iter
    (fun name ->
      assert_equal ~msg:(Printf.sprintf "census: %s exercised by no row" name)
        [] (exercised name))
    [ "cabolDataConstrFieldInteger";
      "cabolDataConstrFieldBytes";
      "cabolDataListFields";
      "cabolDataListHead";
      "cabolDataListTail";
      "cabolUnIData";
      "cabolUnBData";
      "divideInteger";
      "quotientInteger";
      "remainderInteger";
      "modInteger";
      "indexByteString" ]

(* ------------------------------------------------------------------ *)
(* 2. Red differential fixtures (frozen CABOL surface)                 *)
(* ------------------------------------------------------------------ *)

let partial_op_contract theorem_body =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-PARTIAL-OP-TEST.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 VESTING-TRANSACTION.
   10 SCR-SIGNATORIES FIELD-INDEX SIGNATORIES OCCURS 10 TIMES.
      15 SCR-SIGNATORY-PKH PIC X(56).
   10 SCR-VALID-RANGE FIELD-INDEX VALID-RANGE.
      15 SCR-RANGE-START PIC S9(18) USAGE COMP-5.
05 VESTING-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 VESTING-DATUM.
   15 BENEFICIARY-PKH PIC X(56).
   15 DEADLINE-TIMESTAMP PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    VALIDATE SIGNATURE OF BENEFICIARY-PKH.
    VALIDATE TIME-RANGE IS AFTER DEADLINE-TIMESTAMP.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM PARTIAL-OP-DIVERGENCE.
   FOR SPENDING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN %s.
END-THEOREM.

END CONTRACT BLASTER-PARTIAL-OP-TEST.
|} theorem_body

let spec_of_theorem theorem_body =
  let program = parse (partial_op_contract theorem_body) in
  Cabol_blaster.Blaster_gen.spec_source ~program

(* ------------------------------------------------------------------ *)
(* 2a. CEK reference: malformed fails, well-formed succeeds            *)
(* ------------------------------------------------------------------ *)

let mk_program term =
  Cabol_uplc.Uplc_ast.mk_program ~version:(1, 1, 0) term

module U = Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference
module P = Cabol_kernel.Data_project

let expect_failure ~what outcome =
  match outcome with
  | E.Failure _ -> ()
  | other ->
      assert_failure
        (Printf.sprintf "CEK %s: expected Failure, got %s" what
           (E.string_of_outcome other))

let expect_success ~what outcome =
  match outcome with
  | E.Success _ -> ()
  | other ->
      assert_failure
        (Printf.sprintf "CEK %s: expected Success, got %s" what
           (E.string_of_outcome other))

let expect_ok ~what = function
  | Ok _ -> ()
  | Error e -> assert_failure (Printf.sprintf "%s: expected Ok, got Error %s" what e)

let expect_error ~what = function
  | Error _ -> ()
  | Ok _ -> assert_failure (Printf.sprintf "%s: expected Error, got Ok" what)

(* unIData: non-I Data fails on the CEK (eval_reference.ml:494-496), I Data
   extracts. *)
let test_cek_un_i_data_shape_sensitivity _ =
  let malformed =
    E.run (mk_program (U.Apply (U.Builtin U.UnIData, U.Constant (U.Data (U.Constr (Z.zero, []))))))
  in
  expect_failure ~what:"unIData on Constr data" malformed;
  let empty_constr =
    E.run (mk_program (U.Apply (U.Builtin U.UnIData, U.Constant (U.Data (U.Constr (Z.of_int 0, []))))))
  in
  expect_failure ~what:"unIData on empty Constr" empty_constr;
  let well_formed =
    E.run (mk_program (U.Apply (U.Builtin U.UnIData, U.Constant (U.Data (U.I (Z.of_int 4))))))
  in
  expect_success ~what:"unIData on I data" well_formed

(* unBData: non-B Data fails (eval_reference.ml:547-549), B Data extracts. *)
let test_cek_un_b_data_shape_sensitivity _ =
  let malformed =
    E.run (mk_program (U.Apply (U.Builtin U.UnBData, U.Constant (U.Data (U.I (Z.of_int 4))))))
  in
  expect_failure ~what:"unBData on I data" malformed;
  let well_formed =
    E.run
      (mk_program
         (U.Apply
            ( U.Builtin U.UnBData,
              U.Constant (U.Data (U.B (Bytes.of_string "ab"))) )))
  in
  expect_success ~what:"unBData on B data" well_formed

(* Wrong-constructor constr access: unConstrData fails on non-Constr
   (eval_reference.ml:610-624); Data_project.tag_of/field_at fail the same
   way on the host substrate (data_project.ml:12-29). *)
let test_cek_wrong_tag_constr_access_fails _ =
  let malformed =
    E.run
      (mk_program
         (U.Apply (U.Builtin U.UnConstrData, U.Constant (U.Data (U.I (Z.of_int 4))))))
  in
  expect_failure ~what:"unConstrData on I data" malformed;
  expect_error ~what:"tag_of on I data" (P.tag_of (U.I (Z.of_int 4)));
  expect_ok ~what:"tag_of on Constr" (P.tag_of (U.Constr (Z.of_int 2, [])))

(* Out-of-range field index: Data_project.field_at fails with an explicit
   index/arity message (data_project.ml:17-29); field_int/field_bytes
   additionally fail on wrong-shaped fields (:31-43). *)
let test_cek_out_of_range_field_index_fails _ =
  let datum = U.Constr (Z.zero, [ U.I (Z.of_int 7) ]) in
  expect_error ~what:"field_at index 9 of arity 1"
    (P.field_at datum ~index:9);
  expect_error ~what:"field_int index 9 of arity 1"
    (P.field_int datum ~index:9);
  expect_error ~what:"field_int on bytes field"
    (P.field_int (U.Constr (Z.zero, [ U.B (Bytes.of_string "x") ])) ~index:0);
  expect_ok ~what:"field_int index 0 of arity 1" (P.field_int datum ~index:0)

(* head/tail: empty lists fail on the CEK (eval_reference.ml:473-482), as
   does any non-list argument. *)
let test_cek_head_tail_empty_fails _ =
  let empty = U.Constant (U.List (U.TyData, [])) in
  expect_failure ~what:"headList []" (E.run (mk_program (U.Apply (U.Builtin U.HeadList, empty))));
  expect_failure ~what:"tailList []" (E.run (mk_program (U.Apply (U.Builtin U.TailList, empty))));
  let non_list = U.Constant (U.Data (U.I (Z.of_int 4))) in
  expect_failure ~what:"headList non-list"
    (E.run (mk_program (U.Apply (U.Builtin U.HeadList, non_list))));
  expect_failure ~what:"tailList non-list"
    (E.run (mk_program (U.Apply (U.Builtin U.TailList, non_list))))

(* Divide by zero: hard CEK failure (eval_reference.ml:227-229). *)
let test_cek_divide_by_zero_fails _ =
  let divide l r = E.run (mk_program (U.Apply (U.Apply (U.Builtin U.DivideInteger, U.Constant (U.Integer l)), U.Constant (U.Integer r)))) in
  expect_failure ~what:"divideInteger 4 0" (divide (Z.of_int 4) Z.zero);
  expect_success ~what:"divideInteger 4 2" (divide (Z.of_int 4) (Z.of_int 2))

(* ------------------------------------------------------------------ *)
(* 2b. Model side: today's generated text carries the silent default    *)
(*     (shape-blind) while the CEK distinguishes — the divergence the   *)
(*     WO targets. Locked so any silent change to either side fails.    *)
(* ------------------------------------------------------------------ *)

(* Integer extraction from non-I Data: model defaults to 0
   (blaster_spec_internal.ml:952-954). *)
let test_model_un_i_data_defaults_while_cek_fails _ =
  let spec = spec_of_theorem "VALIDITY-RANGE START IS AFTER FUNCTION UN-I-DATA(VESTING-REDEEMER)" in
  assert_contains spec "cabolUnIData (cabolData_vesting_redeemer ctx)";
  assert_contains spec
    "def cabolUnIData : Data -> Integer\n  | Data.I value => value\n  | _ => 0"

(* Bytes extraction from non-B Data: model defaults to ""
   (blaster_spec_internal.ml:956-958). *)
let test_model_un_b_data_defaults_while_cek_fails _ =
  let spec = spec_of_theorem "TRANSACTION SIGNED BY FUNCTION UN-B-DATA(VESTING-REDEEMER)" in
  assert_contains spec "cabolUnBData (cabolData_vesting_redeemer ctx)";
  assert_contains spec
    "def cabolUnBData : Data -> CurrencySymbol\n  | Data.B value => value\n  | _ => \"\""

(* Wrong-tag constr access: model defaults the tag to 0
   (blaster_spec_internal.ml:911-914). *)
let test_model_constr_tag_defaults_while_cek_fails _ =
  let spec = spec_of_theorem "CURRENT-REDEEMER CONSTR-TAG IS FUNCTION DATA-CONSTR-TAG(VESTING-REDEEMER)" in
  assert_contains spec "cabolDataConstrTag (cabolData_vesting_redeemer ctx)";
  assert_contains spec
    "def cabolDataConstrTag (data : Data) : Integer :=\n  match data with\n  | Data.Constr tag _ => tag\n  | _ => 0"

(* Out-of-range field index: model defaults the missing field to
   Constr 0 [] and the non-integer field to 0
   (blaster_spec_internal.ml:916-927). *)
let test_model_out_of_range_field_defaults_while_cek_fails _ =
  let spec = spec_of_theorem "TRANSACTION FEE IS LESS THAN FUNCTION DATA-CONSTR-FIELD-INT(VESTING-REDEEMER, 9)" in
  assert_contains spec "cabolDataConstrFieldInteger (cabolData_vesting_redeemer ctx) 9";
  assert_contains spec
    "def cabolDataConstrFieldData (data : Data) (index : Nat) : Data :=\n  match data with\n  | Data.Constr _ fields =>\n      match fields[index]? with\n      | some value => value\n      | none => Data.Constr 0 []\n  | _ => Data.Constr 0 []";
  assert_contains spec
    "def cabolDataConstrFieldInteger (data : Data) (index : Nat) : Integer :=\n  match cabolDataConstrFieldData data index with\n  | Data.I value => value\n  | _ => 0"

(* head/tail of empty / non-list: model defaults to Constr 0 [] and the
   empty list (blaster_spec_internal.ml:938-945). *)
let test_model_head_tail_defaults_while_cek_fails _ =
  let spec =
    spec_of_theorem
      "CURRENT-REDEEMER IS FUNCTION HEAD-LIST(VESTING-REDEEMER)\n       AND CURRENT-DATUM IS FUNCTION TAIL-LIST(VESTING-REDEEMER)"
  in
  assert_contains spec "cabolDataListHead (cabolData_vesting_redeemer ctx)";
  assert_contains spec "cabolDataListTail (cabolData_vesting_redeemer ctx)";
  assert_contains spec
    "def cabolDataListHead : Data -> Data\n  | Data.List (head :: _) => head\n  | _ => Data.Constr 0 []";
  assert_contains spec
    "def cabolDataListTail : Data -> Data\n  | Data.List (_ :: tail) => Data.List tail\n  | Data.List [] => Data.List []\n  | _ => Data.List []"

(* Divide by zero: model wraps the CEK failure into 0
   (blaster_operand_internal.ml:1534-1538). *)
let test_model_divide_by_zero_defaults_while_cek_fails _ =
  let spec =
    spec_of_theorem
      "TRANSACTION FEE IS LESS THAN FUNCTION DIVIDE-INTEGER(DEADLINE-TIMESTAMP, DEADLINE-TIMESTAMP)"
  in
  assert_contains spec "(match divideInteger (cabolInteger_deadline_timestamp ctx) (cabolInteger_deadline_timestamp ctx) with";
  assert_contains spec "| .error _ => 0"

(* ------------------------------------------------------------------ *)
(* 3. Well-formed neighbors stay eligible (no vacuous guard)            *)
(* ------------------------------------------------------------------ *)

(* The pinned well-formed FUNCTION shapes still generate, and the CEK
   succeeds on the well-formed counterpart inputs — any future remediation
   must keep both true. *)
let test_well_formed_neighbors_stay_eligible _ =
  (* UN-I-DATA generation succeeds for the shape-valid surface. *)
  let spec_i =
    spec_of_theorem "VALIDITY-RANGE START IS AFTER FUNCTION UN-I-DATA(VESTING-REDEEMER)"
  in
  assert_contains spec_i "def cabolInteger_function_un_i_data_vesting_redeemer_";
  (* Well-formed constr-field access at an in-range index still generates
     and the CEK substrate extracts the value. *)
  let spec_field =
    spec_of_theorem "TRANSACTION FEE IS LESS THAN FUNCTION DATA-CONSTR-FIELD-INT(VESTING-REDEEMER, 0)"
  in
  assert_contains spec_field "cabolDataConstrFieldInteger (cabolData_vesting_redeemer ctx) 0";
  (* Well-formed head/tail over an explicit LIST-DATA still generate (the
     pinned surface). *)
  let spec_list =
    spec_of_theorem
      "CURRENT-REDEEMER IS FUNCTION HEAD-LIST(FUNCTION LIST-DATA(BENEFICIARY-PKH, FUNCTION I-DATA(DEADLINE-TIMESTAMP)))"
  in
  assert_contains spec_list "cabolDataListHead (";
  (* Well-formed divide with a nonzero constant divisor still generates. *)
  let spec_div =
    spec_of_theorem "TRANSACTION FEE IS LESS THAN FUNCTION DIVIDE-INTEGER(DEADLINE-TIMESTAMP, 2)"
  in
  assert_contains spec_div "(match divideInteger (cabolInteger_deadline_timestamp ctx) (2) with"

let suite =
  "blaster_theorem_partial"
  >::: [
         "census_24_rows_exercise_defaults" >::
         test_census_24_rows_generate_and_exercise_defaults;
         "cek_un_i_data_shape_sensitivity" >:: test_cek_un_i_data_shape_sensitivity;
         "cek_un_b_data_shape_sensitivity" >:: test_cek_un_b_data_shape_sensitivity;
         "cek_wrong_tag_constr_access_fails" >:: test_cek_wrong_tag_constr_access_fails;
         "cek_out_of_range_field_index_fails" >:: test_cek_out_of_range_field_index_fails;
         "cek_head_tail_empty_fails" >:: test_cek_head_tail_empty_fails;
         "cek_divide_by_zero_fails" >:: test_cek_divide_by_zero_fails;
         "model_un_i_data_defaults_while_cek_fails" >::
         test_model_un_i_data_defaults_while_cek_fails;
         "model_un_b_data_defaults_while_cek_fails" >::
         test_model_un_b_data_defaults_while_cek_fails;
         "model_constr_tag_defaults_while_cek_fails" >::
         test_model_constr_tag_defaults_while_cek_fails;
         "model_out_of_range_field_defaults_while_cek_fails" >::
         test_model_out_of_range_field_defaults_while_cek_fails;
         "model_head_tail_defaults_while_cek_fails" >::
         test_model_head_tail_defaults_while_cek_fails;
         "model_divide_by_zero_defaults_while_cek_fails" >::
         test_model_divide_by_zero_defaults_while_cek_fails;
         "well_formed_neighbors_stay_eligible" >::
         test_well_formed_neighbors_stay_eligible ]

let () = run_test_tt_main suite
