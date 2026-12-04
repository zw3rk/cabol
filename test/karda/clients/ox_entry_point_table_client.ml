(* Installed entry-point table client for lane 90 r30 B3.

   Built against installed [cabol.karda] only (after `dune build @install`)
   inside a fresh temp directory by test_installed_entry_points. It
   enumerates every installed public entry and proves:

   - every older-surface ingestion entry refuses with the located
     KARD-SURFACE-RETIRED diagnostic (code + point span + surface
     needle) and ships no artifact;
   - no installed entry compiles an older canonical source;
   - no locked entry accepts a non-56-hex key or a non-64-hex txid;
   - the locked forward surface still compiles (control).

   Entries that take unconstructible abstract values (plan/compiled/
   checked_plan/artifact) cannot be invoked; they are enumerated by the
   existence pins at the bottom (compile-time proof they ship with
   their shape; shape drift is caught by installed_api_baseline.json).
   Output is a TABLE of `module.entry|class|verdict` rows; any violation
   exits 1. *)

open Cabol_karda

let fail message =
  prerr_endline ("entry-point-table FAIL: " ^ message);
  exit 1

let includes text part =
  let n = String.length part in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = part || loop (i + 1))
  in
  n = 0 || loop 0

let span_text span = Syntax.string_of_span span

let point_span_text = "line 1, column 1-line 1, column 1"

let row module_ entry class_ verdict =
  Printf.printf "TABLE|%s|%s|%s|%s\n" module_ entry class_ verdict

let expect_retired_result ~needle module_ entry f =
  (match f () with
  | Ok _ -> fail (module_ ^ "." ^ entry ^ ": retired route compiled")
  | Error (error : Typed.error) ->
      if error.Typed.code <> "KARD-SURFACE-RETIRED" then
        fail
          (module_ ^ "." ^ entry ^ ": code " ^ error.Typed.code
         ^ ", want KARD-SURFACE-RETIRED")
      else if span_text error.Typed.span <> point_span_text then
        fail
          (module_ ^ "." ^ entry ^ ": span "
          ^ span_text error.Typed.span
          ^ ", want " ^ point_span_text)
      else if not (includes error.Typed.message needle) then
        fail (module_ ^ "." ^ entry ^ ": message names no surface");
      row module_ entry "retired-ingest" "refuses-KARD-SURFACE-RETIRED")

module Diag = Cabol_backend.Diagnostic
module Outcome = Cabol_backend.Compile

let outcome_of label f =
  try f () with
  | Typed.Refuse (error : Typed.error) ->
      fail (label ^ ": raised Refuse " ^ error.Typed.code)
  | Invalid_argument message -> fail (label ^ ": raised " ^ message)

let has_error outcome =
  List.exists
    (fun d -> d.Diag.severity = Diag.Error)
    outcome.Outcome.diagnostics

let diag_text outcome =
  String.concat "; " (List.map Diag.to_string outcome.Outcome.diagnostics)

(* compile_located-class entries report via outcome records: retired means
   no artifacts plus exactly one KARD-SURFACE-RETIRED diagnostic whose
   primary loc sits at line 1 (the retired point span). *)
let expect_located_retired ~needle module_ entry f =
  let outcome = outcome_of (module_ ^ "." ^ entry) f in
  (match outcome.Outcome.artifacts with
  | Some _ -> fail (module_ ^ "." ^ entry ^ ": retired route has artifacts")
  | None -> (
      match outcome.Outcome.diagnostics with
      | [ d ] ->
          if d.Diag.code <> "KARD-SURFACE-RETIRED" then
            fail (module_ ^ "." ^ entry ^ ": code " ^ d.Diag.code);
          (match d.Diag.primary with
          | Some loc when loc.Diag.line_start = 1 -> ()
          | _ ->
              fail (module_ ^ "." ^ entry ^ ": diagnostic not at line 1"));
          if not (includes d.Diag.message needle) then
            fail (module_ ^ "." ^ entry ^ ": message names no surface")
      | _ ->
          fail
            (module_ ^ "." ^ entry ^ ": want one diagnostic, got: "
            ^ diag_text outcome)));
  row module_ entry "retired-ingest" "refuses-KARD-SURFACE-RETIRED"

let compile_ok label f =
  let outcome = outcome_of label f in
  if has_error outcome then
    fail (label ^ ": error diagnostics: " ^ diag_text outcome);
  outcome

let compile_refused_contains label subs f =
  let outcome = outcome_of label f in
  if has_error outcome then (
    let text = diag_text outcome in
    List.iter
      (fun sub ->
        if not (includes text sub) then
          fail (label ^ ": missing " ^ sub ^ " in: " ^ text))
      subs;
    (match outcome.Outcome.artifacts with
    | Some _ -> fail (label ^ ": refusal shipped artifacts")
    | None -> ());
    text)
  else fail (label ^ ": unexpectedly compiled clean")

(* ---------------- sources ---------------- *)

let fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let fc03_source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let fc05_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let locked_membership_source =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3`VestingDatumV1;";
      "claimLogic:{[tx;datum]";
      "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];";
      "  1b";
      " };";
      "";
      "/ The combinator fixes purpose, raw ABI, datum presence, and datum type.";
      "compiledValidator:PlutusV3.spendingValidator[";
      "  VestingDatumV1.VestingDatum;";
      "  claimLogic";
      " ];";
      "";
      "/ Entry selection is explicit; the binding name has no special meaning.";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let mint_diag_source line3 =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  " ^ line3;
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let good_key = String.make 56 'a'
let good_txid = String.make 64 '1'

let pkh_of name = Cabol_kernel.Types.Pub_key_hash.of_string name

(* ---------------- retired ingestion entries ---------------- *)

let () =
  let spec_a =
    { Fc01_live.beneficiary = pkh_of "installed-a";
      minimum = Z.of_int 5;
      deadline = Z.of_int 10 }
  in
  expect_retired_result ~needle:"retired FC01 canonical surface" "Fc01_live"
    "lower_source" (fun () ->
      Fc01_live.lower_source ~path:"ep.karda" ~guard_id:"ep"
        ~maximum:(Z.of_int 8) ~specialization:spec_a fc01_source);
  let spec_b =
    { Fc05_live.beneficiary = pkh_of "installed-b";
      custodian = pkh_of "installed-c";
      minimum = Z.of_int 5;
      deadline = Z.of_int 10 }
  in
  expect_retired_result ~needle:"retired FC05 canonical surface" "Fc05_live"
    "lower_source" (fun () ->
      Fc05_live.lower_source ~path:"ep.karda" ~output_guard_id:"ep-o"
        ~signer_guard_id:"ep-s" ~output_maximum:(Z.of_int 8)
        ~signer_maximum:(Z.of_int 8) ~specialization:spec_b fc05_source);
  expect_retired_result ~needle:"retired FC03 canonical surface" "Fc03_live"
    "lower_source" (fun () ->
      Fc03_live.lower_source ~path:"ep.karda" ~guard_id:"ep"
        ~maximum:(Z.of_int 8) fc03_source);
  expect_retired_result ~needle:"retired FC01 canonical surface"
    "Fc01_residual" "lower_source" (fun () ->
      Fc01_residual.lower_source ~guard_id:"ep" ~source_guard:"ep-sg"
        ~maximum:(Z.of_int 8) fc01_source);
  expect_retired_result ~needle:"retired FC03 canonical surface"
    "Fc03_residual" "lower_source" (fun () ->
      Fc03_residual.lower_source ~guard_id:"ep" ~maximum:(Z.of_int 8)
        fc03_source);
  expect_retired_result ~needle:"retired FC03 canonical surface"
    "Fc03_residual" "compile_source" (fun () ->
      Fc03_residual.compile_source ~path:"ep.karda" ~guard_id:"ep"
        ~maximum:(Z.of_int 8) ~signers:[ "alice"; "bob" ] fc03_source);
  expect_retired_result ~needle:"retired FC03 canonical surface"
    "Fc03_residual" "compile_artifact" (fun () ->
      Fc03_residual.compile_artifact ~path:"ep.karda" ~guard_id:"ep"
        ~maximum:(Z.of_int 8) ~signers:[ "alice" ] fc03_source);
  expect_retired_result ~needle:"retired FC05 canonical surface" "Fc05"
    "lower_source" (fun () ->
      Fc05.lower_source ~output_guard_id:"ep-o" ~signer_guard_id:"ep-s"
        ~output_source:"tx.outputs length"
        ~signer_source:"tx.signatories length"
        ~output_maximum:(Z.of_int 8) ~signer_maximum:(Z.of_int 8)
        fc05_source);
  expect_retired_result ~needle:"retired FC05 canonical surface"
    "Fc05_residual" "lower_source" (fun () ->
      Fc05_residual.lower_source ~output_guard_id:"ep-o"
        ~signer_guard_id:"ep-s" ~output_source:"tx.outputs length"
        ~signer_source:"tx.signatories length"
        ~output_maximum:(Z.of_int 8) ~signer_maximum:(Z.of_int 8)
        fc05_source)

(* Fc01 validator/lowerer: checked programs never reach lowering. *)
let () =
  let checked =
    match
      Typed.check_program
        (match Syntax.parse fc01_source with
        | Ok program -> program
        | Error error -> fail ("parse: " ^ Syntax.string_of_parse_error error))
    with
    | Ok checked -> checked
    | Error _ -> []
  in
  expect_retired_result ~needle:"retired FC01 canonical surface" "Fc01"
    "validate_checked_plan" (fun () -> Fc01.validate_checked_plan checked);
  expect_retired_result ~needle:"retired FC01 canonical surface" "Fc01"
    "require_message" (fun () -> Fc01.require_message checked);
  expect_retired_result ~needle:"retired FC01 canonical surface" "Fc01"
    "lower" (fun () -> Fc01.lower checked);
  row "Fc01" "validate_plan" "retired-abstract-plan"
    "pin-only(no Array_ir.plan constructor on retired route)"

(* ---------------- retired entries fed hostile shapes ---------------- *)

let () =
  let short_source =
    "authorized: [\"alice\"]\n\
     signed: authorized in tx`signatories\n\
     votes: int' signed\n\
     count: +/ votes\n\
     enough: count >= 1\n\
     require[\"one\"] enough"
  in
  (* A 5-byte signer key still retires first: no key is accepted anywhere. *)
  expect_retired_result ~needle:"retired FC03 canonical surface" "Fc03_live"
    "lower_source(short-key)" (fun () ->
      Fc03_live.lower_source ~path:"ep.karda" ~guard_id:"ep"
        ~maximum:(Z.of_int 8) short_source);
  expect_retired_result ~needle:"retired FC03 canonical surface"
    "Fc03_residual" "compile_source(short-key)" (fun () ->
      Fc03_residual.compile_source ~path:"ep.karda" ~guard_id:"ep"
        ~maximum:(Z.of_int 8) ~signers:[ "alice" ] short_source);
  (* Locked compile of the canonical array shape refuses as non-locked. The
     Surface layer names the retired canonical array route (first
     statement's span); module entries name the FC0X surface. *)
  expect_located_retired ~needle:"retired canonical array route" "Surface"
    "compile_located(canonical)" (fun () ->
      Surface.compile_located ~path:"ep.karda" fc03_source)

(* ---------------- strict extract tree (alive, artifact-less) ---------------- *)

let () =
  let checked, plan =
    match Syntax.parse fc03_source with
    | Error error -> fail ("parse: " ^ Syntax.string_of_parse_error error)
    | Ok program -> (
        match
          Typed.fc03_schema ~guard_id:"fc03-signers"
            ~source:"tx.signatories length" ~maximum:(Z.of_int 3) ()
        with
        | Error error ->
            fail ("schema: " ^ Typed.string_of_schema_error error)
        | Ok schema -> (
            match Typed.validate_plan_program ~schema program with
            | Error error -> fail ("check: " ^ Typed.string_of_error error)
            | Ok checked -> (
                match Array_ir.lower checked with
                | Error error ->
                    fail ("lower: " ^ Typed.string_of_error error)
                | Ok plan -> (checked, plan))))
  in
  (match Fc03_residual.extract ~guard_id:"wrong-guard" plan with
  | Ok _ -> fail "Fc03_residual.extract: wrong guard extracted"
  | Error (error : Typed.error) ->
      if error.Typed.code <> "KARD-E2213" then
        fail ("extract: code " ^ error.Typed.code ^ ", want KARD-E2213");
      row "Fc03_residual" "extract(wrong-guard)" "strict-no-artifact"
        "refuses-KARD-E2213");
  (match Fc03_residual.extract plan with
  | Error (error : Typed.error) ->
      fail ("extract: conforming plan refused: " ^ error.Typed.code)
  | Ok extracted -> (
      row "Fc03_residual" "extract(conforming)" "strict-no-artifact"
        "extracts-no-artifact";
      ignore (Fc03_residual.plan extracted);
      ignore (Fc03_residual.authorized extracted);
      ignore (Fc03_residual.threshold extracted);
      ignore (Fc03_residual.require_message extracted);
      ignore (Fc03_residual.source_span extracted);
      row "Fc03_residual" "extract-accessors" "strict-no-artifact"
        "project-without-artifact";
      (* compile_extracted is core-internal (not re-exported by the
         installed facade): no public entry compiles an extraction. The
         public compile family funnels through lower_source and refuses
         (probed above). *)
      row "Fc03_residual" "compile_extracted" "retired-internal"
        "not-installed-no-public-compile-entry";
      ignore
        (expect_retired_result ~needle:"retired FC05 canonical surface"
           "Fc05" "validate_plan" (fun () -> Fc05.validate_plan plan));
      (match Array_ir.lower_program checked with
      | Error (error : Typed.error) ->
          fail ("lower_program: " ^ error.Typed.code)
      | Ok _ ->
          row "Array_ir" "lower_program" "lowering" "lowers-canonical");
      let shapes, bounds = Audit_plan.axis_shapes_and_bounds plan in
      let rows = Audit_plan.operation_rows plan in
      let counts = Audit_plan.symbolic_operation_counts plan in
      Printf.printf "TABLE|Audit_plan|views|retained-view|shapes=%d,bounds=%d,rows=%d,costs=%d\n"
        (List.length shapes) (List.length bounds) (List.length rows)
        (List.length counts)))

(* ---------------- locked surface: keys, txids, control ---------------- *)

let () =
  (* Control: the locked forward surface compiles. *)
  let outcome =
    compile_ok "Surface.compile_located(locked)" (fun () ->
        Surface.compile_located ~path:"ep-locked.karda"
          locked_membership_source)
  in
  (match outcome.Cabol_backend.Compile.artifacts with
  | None -> fail "locked control: no artifacts"
  | Some _ ->
      row "Surface" "compile_located(locked)" "locked-control"
        "compiles-with-artifact");
  (* A 64-hex txid literal checks on the locked surface. *)
  let good_txid_source =
    mint_diag_source
      ("n: ctx`tx[`inputs;`txid] = \"" ^ good_txid ^ "\";")
  in
  let _ = compile_ok "locked-64hex-txid" (fun () ->
      Surface.compile_located ~path:"ep-txid.karda" good_txid_source) in
  row "Surface" "compile_located(64hex-txid)" "locked-shape"
    "accepts-64hex-txid";
  (* A 63-hex txid literal refuses located KARD-E2823. *)
  let bad_txid_source =
    mint_diag_source
      ("n: ctx`tx[`inputs;`txid] = \"" ^ String.make 63 '1' ^ "\";")
  in
  ignore
    (compile_refused_contains "locked-63hex-txid" [ "KARD-E2823" ] (fun () ->
         Surface.compile_located ~path:"ep-badtxid.karda" bad_txid_source));
  row "Surface" "compile_located(63hex-txid)" "locked-shape"
    "refuses-KARD-E2823";
  (* A non-hex 64-char txid refuses KARD-E2823 (does-not-decode wording). *)
  let nonhex_txid_source =
    mint_diag_source
      ("n: ctx`tx[`inputs;`txid] = \"" ^ String.make 64 'z' ^ "\";")
  in
  ignore
    (compile_refused_contains "locked-nonhex-txid" [ "KARD-E2823" ]
       (fun () ->
         Surface.compile_located ~path:"ep-nonhex.karda" nonhex_txid_source));
  row "Surface" "compile_located(nonhex-txid)" "locked-shape"
    "refuses-KARD-E2823";
  (* A short 0x key literal refuses on the locked surface (never accepted). *)
  let short_key_source =
    String.concat "\n"
      [ "/ short key."; "imports:`PlutusV3`VestingDatumV1;";
        "claimLogic:{[tx;datum]";
        "  require[\"member\";0xabc in tx`signatories];"; "  1b"; " };";
        "compiledValidator:PlutusV3.spendingValidator[";
        "  VestingDatumV1.VestingDatum;"; "  claimLogic"; " ];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  ignore
    (compile_refused_contains "locked-short-key" [ "KARD-E" ] (fun () ->
         Surface.compile_located ~path:"ep-shortkey.karda" short_key_source));
  row "Surface" "compile_located(short-key)" "locked-shape"
    "refuses-located";
  (* A 56-hex key literal checks on the locked surface. *)
  let good_key_source =
    String.concat "\n"
      [ "/ good key."; "imports:`PlutusV3`VestingDatumV1;";
        "claimLogic:{[tx;datum]";
        "  require[\"member\";0x" ^ good_key ^ " in tx`signatories];";
        "  1b"; " };";
        "compiledValidator:PlutusV3.spendingValidator[";
        "  VestingDatumV1.VestingDatum;"; "  claimLogic"; " ];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  let _ = compile_ok "locked-56hex-key" (fun () ->
      Surface.compile_located ~path:"ep-goodkey.karda" good_key_source) in
  row "Surface" "compile_located(56hex-key)" "locked-shape"
    "accepts-56hex-key"

(* ---------------- classifiers, migration, facade ---------------- *)

let () =
  (match Narrowing.split "karda vector: empty" with
  | Ok _ -> row "Narrowing" "split" "classifier" "no-refusal-on-empty"
  | Error _ -> row "Narrowing" "split" "classifier" "refuses-vector");
  (match Script_argument.split "imports:`PlutusV3;" with
  | Ok _ -> row "Script_argument" "split" "classifier" "no-refusal"
  | Error _ -> row "Script_argument" "split" "classifier" "refuses");
  (* Family_policy.recognise takes a canonical Syntax.parse program, not a
     locked source: probe it with a canonical signer threshold. *)
  let canonical_signer_source =
    "authorized: [\"alice\"]\n\
     signed: authorized in tx`signatories\n\
     flags: int' signed\n\
     count: +/ flags\n\
     ok: count >= 1\n\
     require[\"one\"] ok"
  in
  (match Syntax.parse canonical_signer_source with
  | Error _ -> fail "parse canonical"
  | Ok program -> (
      match Family_policy.recognise program with
      | None -> fail "Family_policy.recognise: canonical signer unrecognised"
      | Some _ ->
          row "Family_policy" "recognise" "classifier"
            "recognises-canonical"));
  (match Migration.detect "TABLE a\nROW 1\n" with
  | None -> fail "Migration.detect: tabular dialect not detected"
  | Some _ -> row "Migration" "detect" "retired-dialect" "detects-tabular");
  row "Karda" "language_id" "facade"
    ("id=" ^ Karda.language_id);
  row "Karda" "language_version" "facade"
    ("version=" ^ Karda.language_version);
  ignore (Karda.smoke_program ());
  row "Karda" "smoke_program" "facade" "constructs";
  print_endline "ENTRY-POINT-TABLE-OK"

(* ---------------- existence pins: every installed public value
   ships with a compatible shape (shape drift is caught by
   installed_api_baseline.json digests). *)

let _ = Array_core.empty
let _ = Array_core.make_row
let _ = Array_core.row_of_lovelace
let _ = Array_core.asset_class
let _ = Array_core.row_of_value
let _ = Array_core.add
let _ = Array_core.map
let _ = Array_core.filter
let _ = Array_core.reduce
let _ = Array_core.group_by
let _ = Array_core.length
let _ = Array_core.sum_lovelace
let _ = Array_core.sum_values
let _ = Array_core.sum_asset
let _ = Array_core.row_lovelace_int
let _ = Array_core.lookup
let _ = Array_core.lookup_all
let _ = Array_core.lookup_lovelace
let _ = Array_core.lookup_value
let _ = Array_core.lookup_token_amount
let _ = Array_core.lovelace_conserved
let _ = Array_core.value_conserved
let _ = Array_core.obligation_covered
let _ = Array_core.compile_decision
let _ = Array_core.compile_decision_with
let _ = Array_core.compile_conservation_decision
let _ = Array_core.compile_conservation_decision_with
let _ = Array_core.compile_obligation_decision
let _ = Array_core.compile_obligation_decision_with
let _ = Array_core.mint_payout_residual_program
let _ = Array_core.compile_mint_payout_residual
let _ = Array_core.compile_mint_payout_residual_with
let _ = Array_core.max_bulk_residual_n
let _ = Array_core.lovelace_amounts
let _ = Array_core.bulk_sum_residual_program
let _ = Array_core.compile_bulk_sum_residual
let _ = Array_core.compile_bulk_sum_residual_with
let _ = Array_core.bulk_sum_list_walk_residual_program
let _ = Array_core.compile_bulk_sum_list_walk_residual
let _ = Array_core.compile_bulk_sum_list_walk_residual_with
let _ = Array_core.bulk_filter_sum_list_walk_residual_program
let _ = Array_core.compile_bulk_filter_sum_list_walk_residual
let _ = Array_core.compile_bulk_filter_sum_list_walk_residual_with
let _ = Array_core.tagged_sum_list_walk_residual_program
let _ = Array_core.compile_tagged_sum_list_walk_residual
let _ = Array_core.compile_tagged_sum_list_walk_residual_with
let _ = Array_core.bulk_map_sum_list_walk_residual_program
let _ = Array_core.compile_bulk_map_sum_list_walk_residual
let _ = Array_core.compile_bulk_map_sum_list_walk_residual_with
let _ = Array_core.bulk_filter_map_sum_list_walk_residual_program
let _ = Array_core.compile_bulk_filter_map_sum_list_walk_residual
let _ = Array_core.compile_bulk_filter_map_sum_list_walk_residual_with
let _ = Array_core.table_sum_list_walk_residual_program
let _ = Array_core.compile_table_sum_list_walk_residual
let _ = Array_core.compile_table_sum_list_walk_residual_with
let _ = Array_core.bulk_scan_sum_list_walk_residual_program
let _ = Array_core.compile_bulk_scan_sum_list_walk_residual
let _ = Array_core.compile_bulk_scan_sum_list_walk_residual_with
let _ = Array_core.bulk_table_row_sum_residual_program
let _ = Array_core.compile_bulk_table_row_sum_residual
let _ = Array_core.compile_bulk_table_row_sum_residual_with
let _ = Array_core.bulk_table_row_multicol_sum_residual_program
let _ = Array_core.compile_bulk_table_row_multicol_sum_residual
let _ = Array_core.compile_bulk_table_row_multicol_sum_residual_with
let _ = Array_core.bulk_table_row_biloc_sum_residual_program
let _ = Array_core.compile_bulk_table_row_biloc_sum_residual
let _ = Array_core.compile_bulk_table_row_biloc_sum_residual_with
let _ = Array_core.build_ncol_field_list
let _ = Array_core.build_constr_ncol_rows_data
let _ = Array_core.ncol_column_sum_residual_program
let _ = Array_core.compile_ncol_column_sum_residual
let _ = Array_core.compile_ncol_column_sum_residual_with
let _ = Array_core.compile_table_sum_recursive_residual
let _ = Array_core.compile_table_sum_recursive_residual_with
let _ = Array_core.eval_table_sum_recursive_residual
let _ = Array_core.eval_table_sum_recursive_residual_with
let _ = Array_core.constr_row_recursive_sum_residual_program
let _ = Array_core.compile_constr_row_recursive_sum_residual
let _ = Array_core.compile_constr_row_recursive_sum_residual_with
let _ = Array_core.eval_constr_row_recursive_sum_residual
let _ = Array_core.eval_constr_row_recursive_sum_residual_with
let _ = Array_core.group_pool
let _ = Array_core.group_pool_amounts
let _ = Array_core.group_sum_residual_program
let _ = Array_core.compile_group_sum_residual
let _ = Array_core.compile_group_sum_residual_with
let _ = Array_core.group_sum_list_walk_residual_program
let _ = Array_core.compile_group_sum_list_walk_residual
let _ = Array_core.compile_group_sum_list_walk_residual_with
let _ = Array_core.group_pool_totals
let _ = Array_core.treasury_residual_program
let _ = Array_core.compile_treasury_residual
let _ = Array_core.compile_treasury_residual_with
let _ = Array_core.max_join_cardinality
let _ = Array_core.join_on
let _ = Array_core.join_amounts
let _ = Array_core.join_amounts_on
let _ = Array_core.join_sum_residual_program
let _ = Array_core.compile_join_sum_residual
let _ = Array_core.compile_join_sum_residual_with
let _ = Array_core.join_sum_list_walk_residual_program
let _ = Array_core.compile_join_sum_list_walk_residual
let _ = Array_core.compile_join_sum_list_walk_residual_with
let _ = Array_core.max_matrix_dim
let _ = Array_core.validate_matrix
let _ = Array_core.matrix_row_sums
let _ = Array_core.matrix_row_cells
let _ = Array_core.matrix_row_sum_residual_program
let _ = Array_core.compile_matrix_row_sum_residual
let _ = Array_core.compile_matrix_row_sum_residual_with
let _ = Array_core.matrix_row_sum_list_walk_residual_program
let _ = Array_core.compile_matrix_row_sum_list_walk_residual
let _ = Array_core.compile_matrix_row_sum_list_walk_residual_with
let _ = Array_core.string_of_row
let _ = Array_core.string_of_table
let _ = Array_core.row_of_string
let _ = Array_core.table_of_string
let _ = Array_core.string_of_decision
let _ = Array_core.pluc_on_path
let _ = Array_core.parse_pluc_cost
let _ = Array_core.pluc_cost_of_uplc
let _ = Array_core.pluc_cost_of_residual
let _ = Array_core.pluc_cost_of_residual_with
let _ = Array_core.pluc_cost_of_table_row_residual
let _ = Array_core.pluc_cost_of_table_row_residual_with
let _ = Array_core.pluc_cost_of_group_residual
let _ = Array_core.pluc_cost_of_group_residual_with
let _ = Array_core.pluc_cost_of_fusion_residual
let _ = Array_core.pluc_cost_of_fusion_residual_with
let _ = Array_core.pluc_cost_of_scan_residual
let _ = Array_core.pluc_cost_of_scan_residual_with
let _ = Array_core.string_of_pluc_cost
let _ = Array_core.string_of_axis_severity
let _ = Array_core.axis_findings
let _ = Array_core.diagnostic_axis_key
let _ = Array_core.fixture_inputs
let _ = Array_core.fixture_outputs_conserved
let _ = Array_core.fixture_outputs_minted
let _ = Array_core.fixture_obligation
let _ = Array_core.fixture_covering_bag
let _ = Array_core.fixture_short_bag
let _ = Array_ir.node
let _ = Array_ir.typ
let _ = Array_ir.span
let _ = Array_ir.lower
let _ = Array_ir.lower_checked_expr
let _ = Array_ir.lower_output_mask
let _ = Array_ir.lower_program
let _ = Array_ir.audit_lowerable
let _ = Array_ir.operations
let _ = Array_ir.root
let _ = Array_ir.operation_sequence
let _ = Array_ir.string_of_operation
let _ = Array_ir.checked_program
let _ = Array_ir.evaluate
let _ = Array_live.lower_source
let _ = Array_live.compile
let _ = Array_live.compile_with
let _ = Array_live.array_plan
let _ = Array_live.checked_program
let _ = Array_live.source
let _ = Array_live.path
let _ = Array_live.artifact
let _ = Array_live.plan
let _ = Array_live.string_of_error
let _ = Array_live.recognises_program
let _ = Array_live.family_policy_declines
let _ = Audit_plan.checked_expr_text
let _ = Audit_plan.axis_shapes_and_bounds
let _ = Audit_plan.operation_rows
let _ = Audit_plan.symbolic_operation_counts
let _ = Compatibility.arrays
let _ = Compatibility.bounds
let _ = Compatibility.guards
let _ = Compatibility.lookups
let _ = Compatibility.of_typed_error
let _ = Compatibility.of_schema_error
let _ = Compatibility.of_reference_error
let _ = Compatibility.of_checked_program
let _ = Compatibility.to_text
let _ = Compatibility.to_compact_json
let _ = Constr_case.owns
let _ = Constr_dispatch.build_fragment
let _ = Family_policy.recognise
let _ = Fc01.validate_checked_plan
let _ = Fc01.require_message
let _ = Fc01.lower
let _ = Fc01.validate_plan
let _ = Fc01_live.lower_source
let _ = Fc01_live.array_plan
let _ = Fc01_live.checked_program
let _ = Fc01_live.specialization
let _ = Fc01_live.source
let _ = Fc01_live.path
let _ = Fc01_live.guard_id
let _ = Fc01_live.maximum
let _ = Fc01_live.compile
let _ = Fc01_live.compile_with
let _ = Fc01_live.plan
let _ = Fc01_live.cps_program
let _ = Fc01_live.input
let _ = Fc01_live.artifact
let _ = Fc01_live.evaluate
let _ = Fc01_live.probe_context
let _ = Fc01_live.cross_validate_specialization
let _ = Fc01_live.string_of_error
let _ = Fc01_residual.string_of_error
let _ = Fc01_residual.checked_program
let _ = Fc01_residual.array_plan
let _ = Fc01_residual.source_span
let _ = Fc01_residual.checked
let _ = Fc01_residual.target
let _ = Fc01_residual.pairs
let _ = Fc01_residual.fixture
let _ = Fc01_residual.cps_program
let _ = Fc01_residual.input
let _ = Fc01_residual.outcome
let _ = Fc01_residual.lower_source
let _ = Fc01_residual.eval_reference
let _ = Fc01_residual.eval_array_ir
let _ = Fc01_residual.compile
let _ = Fc01_residual.compile_with
let _ = Fc01_residual.eval_residual
let _ = Fc03_live.lower_source
let _ = Fc03_live.array_plan
let _ = Fc03_live.checked_program
let _ = Fc03_live.authorized
let _ = Fc03_live.threshold
let _ = Fc03_live.require_message
let _ = Fc03_live.source
let _ = Fc03_live.path
let _ = Fc03_live.guard_id
let _ = Fc03_live.maximum
let _ = Fc03_live.compile
let _ = Fc03_live.compile_with
let _ = Fc03_live.plan
let _ = Fc03_live.cps_program
let _ = Fc03_live.input
let _ = Fc03_live.artifact
let _ = Fc03_live.evaluate
let _ = Fc03_live.string_of_error
let _ = Fc03_residual.plan
let _ = Fc03_residual.authorized
let _ = Fc03_residual.threshold
let _ = Fc03_residual.require_message
let _ = Fc03_residual.source_span
let _ = Fc03_residual.compile_artifact
let _ = Fc03_residual.compile_artifact_with
let _ = Fc03_residual.backend_artifact
let _ = Fc03_residual.compiled_plan
let _ = Fc03_residual.extract
let _ = Fc03_residual.lower_source
let _ = Fc03_residual.compile_source
let _ = Fc03_residual.compile_source_with
let _ = Fc05.lower_source
let _ = Fc05.validate_checked_plan
let _ = Fc05.validate_plan
let _ = Fc05.lower
let _ = Fc05.checked
let _ = Fc05.plan
let _ = Fc05.source_span
let _ = Fc05.source
let _ = Fc05_live.lower_source
let _ = Fc05_live.array_plan
let _ = Fc05_live.checked_program
let _ = Fc05_live.specialization
let _ = Fc05_live.action_tags
let _ = Fc05_live.source
let _ = Fc05_live.path
let _ = Fc05_live.output_guard_id
let _ = Fc05_live.signer_guard_id
let _ = Fc05_live.output_maximum
let _ = Fc05_live.signer_maximum
let _ = Fc05_live.compile
let _ = Fc05_live.compile_with
let _ = Fc05_live.plan
let _ = Fc05_live.cps_program
let _ = Fc05_live.input
let _ = Fc05_live.artifact
let _ = Fc05_live.evaluate
let _ = Fc05_live.probe_context
let _ = Fc05_live.cancel_probe_context
let _ = Fc05_live.cross_validate_specialization
let _ = Fc05_live.string_of_error
let _ = Fc05_residual.lower_source
let _ = Fc05_residual.checked
let _ = Fc05_residual.array_plan
let _ = Fc05_residual.source_span
let _ = Fc05_residual.fixture
let _ = Fc05_residual.output_pairs
let _ = Fc05_residual.signer_pairs
let _ = Fc05_residual.action_tag
let _ = Fc05_residual.cps_program
let _ = Fc05_residual.input
let _ = Fc05_residual.outcome
let _ = Fc05_residual.string_of_error
let _ = Fc05_residual.checked_bound
let _ = Fc05_residual.eval_reference
let _ = Fc05_residual.eval_array_ir
let _ = Fc05_residual.compile
let _ = Fc05_residual.compile_with
let _ = Fc05_residual.eval_residual
let _ = Flagship_envelope.string_of_flagship
let _ = Flagship_envelope.string_of_decision
let _ = Flagship_envelope.string_of_ceiling_metric
let _ = Flagship_envelope.string_of_artifact_size
let _ = Flagship_envelope.string_of_source_map
let _ = Flagship_envelope.string_of_exunits
let _ = Flagship_envelope.make
let _ = Flagship_envelope.make_evidence
let _ = Flagship_envelope.report
let _ = Flagship_envelope.validate_evidence
let _ = Flagship_envelope.source_map_of_text
let _ = Flagship_envelope.ceilings
let _ = Flagship_envelope.ceiling_checks
let _ = Flagship_envelope.string_of_ceiling_check
let _ = Flagship_envelope.to_compact_json
let _ = Flagship_envelope.to_text
let _ = Karda.language_id
let _ = Karda.language_version
let _ = Karda.smoke_program
let _ = Karda.make_input
let _ = Karda.default_config
let _ = Karda.compile_smoke
let _ = Karda_tooling.join_source_map_sites
let _ = Karda_tooling.run
let _ = Migration.code
let _ = Migration.detect
let _ = Migration.message
let _ = Migration.error
let _ = Migration.located
let _ = Narrowing.split
let _ = Output_mask.validate_checked_plan
let _ = Reference.scalar_string
let _ = Reference.scalar_integer
let _ = Reference.scalar_boolean
let _ = Reference.scalar_address
let _ = Reference.scalar_value
let _ = Reference.scalar_lovelace
let _ = Reference.scalar_posix_time
let _ = Reference.scalar_payment_key_hash
let _ = Reference.string_of_scalar
let _ = Reference.scalar_equal
let _ = Reference.string_of_runtime
let _ = Reference.array
let _ = Reference.bounded_array
let _ = Reference.mask
let _ = Reference.keyed_array
let _ = Reference.lookup_scalar
let _ = Reference.lookup_vector
let _ = Reference.align
let _ = Reference.empty_environment
let _ = Reference.of_bindings
let _ = Reference.add
let _ = Reference.default_environment
let _ = Reference.eval_checked_expr
let _ = Reference.eval_checked_program
let _ = Reference.eval_checked_program_result
let _ = Reference.string_of_error
let _ = Script_argument.split
let _ = Surface.public_fc03_guard_id
let _ = Surface.public_fc03_default_path
let _ = Surface.public_fc01_guard_id
let _ = Surface.public_fc05_output_guard_id
let _ = Surface.public_fc05_signer_guard_id
let _ = Surface.parse_vector_sc_legs
let _ = Surface.parse_vector_sc
let _ = Surface.compile_auto
let _ = Surface.compile_auto_with
let _ = Surface.compile_located
let _ = Surface.compile_located_with
let _ = Surface.compile_located_for_output
let _ = Surface.compile_located_for_output_with
let _ = Surface.compile_expected_route
let _ = Surface.compile_expected_route_with
let _ = Surface.canonical_route
let _ = Surface.decode_hex
let _ = Surface.vector_shape_error
let _ = Surface.compile_without_header
let _ = Surface.compile_without_header_with
let _ = Surface.source_declares_params
let _ = Surface.resolve_check_policy
let _ = Surface.with_check_policy
let _ = Surface.refusal_text
let _ = Syntax.parse
let _ = Syntax.serialize
let _ = Syntax.format_source
let _ = Syntax.pretty
let _ = Syntax.string_of_position
let _ = Syntax.string_of_span
let _ = Syntax.string_of_parse_error
let _ = Syntax.source_purpose_name
let _ = Syntax.declared_purpose
let _ = Syntax.declared_params
let _ = Syntax.declared_params_exn
let _ = Typed.string_of_bound
let _ = Typed.string_of_shape
let _ = Typed.string_of_axis
let _ = Typed.string_of_element_type
let _ = Typed.string_of_type
let _ = Typed.default_schema
let _ = Typed.add_projection
let _ = Typed.add_scalar_projection
let _ = Typed.update_projection_bound
let _ = Typed.add_keyed_projection
let _ = Typed.with_scalar_equality
let _ = Typed.fc05_schema
let _ = Typed.check_expr
let _ = Typed.check_binding
let _ = Typed.check_program
let _ = Typed.fc03_schema
let _ = Typed.family_policy_schema
let _ = Typed.minting_array_schema
let _ = Typed.output_mask_schema
let _ = Typed.fc01_scalar_schema
let _ = Typed.validate_plan_program
let _ = Typed.validate_checked_plan
let _ = Typed.validate_checked_program_layout
let _ = Typed.string_of_schema_error
let _ = Typed.string_of_error
let _ = Value_view.mentions
let _ = Value_view.compile
let _ = Value_view.compile_with
