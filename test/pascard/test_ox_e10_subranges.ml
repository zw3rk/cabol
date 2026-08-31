(** OX-E10 — PasCard nominal integer subranges (public Menhir script-record).

    Pins parse/nominal Subrange identity, reversed-range Typing diagnostics,
    Z-safe singleton / ±arbitrary-precision decls (incl. signed bound spans),
    fingerprint / Pretty-emitted declaration round-trip, params-selected
    datum record (not field+index inference), and retained-artifact boundary
    evaluation. *)

open OUnit2

module Pascard = Cabol_pascard.Pascard
module Ast = Pascard.Ast
module Parse = Pascard.Parse
module Pretty = Pascard.Pretty
module Eval = Cabol_backend.Eval_reference
module Diag = Cabol_backend.Diagnostic
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

let reversed_bounds_code = "PASC-E2501"

let contains ~sub s =
  let n = String.length s and m = String.length sub in
  let rec scan i = i + m <= n && (String.sub s i m = sub || scan (i + 1)) in
  m = 0 || scan 0

(** WO required source — public-default Menhir script-record path. *)
let valid_bounded_vesting =
  String.concat "\n"
    [ "program BoundedVesting;";
      "plutus v3";
      "purpose spending";
      "type Deadline = 1..16;";
      "type VestingDatum record deadline:Deadline";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

(** Line 4 is [type Deadline = 16..1;] — range token span columns 17..22
    (1-based half-open over [16..1]). *)
let reversed_bounds_source =
  String.concat "\n"
    [ "program ReversedDeadline;";
      "plutus v3";
      "purpose spending";
      "type Deadline = 16..1;";
      "type VestingDatum record deadline:Deadline";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

let singleton_source =
  String.concat "\n"
    [ "program SingletonRange;";
      "plutus v3";
      "purpose spending";
      "type Exact = 7..7;";
      "type Datum record n:Exact";
      "params Context: ScriptContext of Datum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.n);";
      "  accept";
      "end.";
      "" ]

(** Bounds outside machine [int] (2^63 on 64-bit OCaml): large positive upper
    and large negative lower. *)
let big_hi = Z.pow (Z.of_int 2) 63
let big_lo_neg = Z.neg big_hi

let arbitrary_precision_source =
  String.concat "\n"
    [ "program BigRange;";
      "plutus v3";
      "purpose spending";
      Printf.sprintf "type Wide = 0..%s;" (Z.to_string big_hi);
      "type Datum record n:Wide";
      "params Context: ScriptContext of Datum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.n);";
      "  accept";
      "end.";
      "" ]

(** [type WideNeg = -<2^63>..0;] — negative bound beyond machine int.
    Line 4: [type WideNeg = -...] cols: lower token starts after [= ]. *)
let arbitrary_precision_neg_source =
  String.concat "\n"
    [ "program BigNegRange;";
      "plutus v3";
      "purpose spending";
      Printf.sprintf "type WideNeg = %s..0;" (Z.to_string big_lo_neg);
      "type Datum record n:WideNeg";
      "params Context: ScriptContext of Datum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.n);";
      "  accept";
      "end.";
      "" ]

(** Signed lower/upper on one line for separate token-span pins.
    [type Signed = -3..5;] — lower [-3] and upper [5] half-open cols. *)
let signed_bound_span_source =
  String.concat "\n"
    [ "program SignedSpan;";
      "plutus v3";
      "purpose spending";
      "type Signed = -3..5;";
      "type Datum record n:Signed";
      "params Context: ScriptContext of Datum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.n);";
      "  accept";
      "end.";
      "" ]

(** Plain Integer field — fingerprint must differ from Deadline. *)
let integer_field_source =
  String.concat "\n"
    [ "program PlainInteger;";
      "plutus v3";
      "purpose spending";
      "type VestingDatum record deadline:Integer";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

let mutated_bound_source =
  String.concat "\n"
    [ "program MutatedBound;";
      "plutus v3";
      "purpose spending";
      "type Deadline = 1..17;";
      "type VestingDatum record deadline:Deadline";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

(** Two records share field name + index 0; params selects RecA (1..16),
    not RecB (100..200). *)
let ambiguous_two_records_source =
  String.concat "\n"
    [ "program AmbiguousRecords;";
      "plutus v3";
      "purpose spending";
      "type RangeA = 1..16;";
      "type RangeB = 100..200;";
      "type RecA record deadline:RangeA";
      "type RecB record deadline:RangeB";
      "params Context: ScriptContext of RecA";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

let with_temp_source ~prefix source f =
  let path = Filename.temp_file prefix ".pascard" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out oc;
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with _ -> ())
    (fun () -> f path)

(** Spending ScriptContext whose inline datum is [Constr 0 [I deadline]].
    Validity lower is high so [StartsAtOrAfter] alone accepts for 0..17. *)
let spending_ctx_deadline ~(deadline : Z.t) ~(validity_lower : int) : U.data =
  let datum = U.Constr (Z.zero, [ U.I deadline ]) in
  let base =
    Fx.to_script_context_data ~signatories:[ "unused" ] ~validity_lower
      (Fx.c01_accept_fixture ())
  in
  match base with
  | U.Constr (sc_tag, [ txinfo; redeemer; U.Constr (si_tag, [ ref_; _maybe ]) ])
    ->
      U.Constr
        ( sc_tag,
          [ txinfo;
            redeemer;
            U.Constr (si_tag, [ ref_; U.Constr (Z.zero, [ datum ]) ])
          ] )
  | _ -> assert_failure "ox-e10: unexpected ScriptContext shape from fixture"

let wrong_shape_ctx ~(validity_lower : int) : U.data =
  (* Constr 0 with a bytes field — not an integer deadline. *)
  let datum = U.Constr (Z.zero, [ U.B (Bytes.of_string "nope") ]) in
  let base =
    Fx.to_script_context_data ~signatories:[ "unused" ] ~validity_lower
      (Fx.c01_accept_fixture ())
  in
  match base with
  | U.Constr (sc_tag, [ txinfo; redeemer; U.Constr (si_tag, [ ref_; _ ]) ]) ->
      U.Constr
        ( sc_tag,
          [ txinfo;
            redeemer;
            U.Constr (si_tag, [ ref_; U.Constr (Z.zero, [ datum ]) ])
          ] )
  | _ -> assert_failure "ox-e10: unexpected ScriptContext shape"

let find_subrange name (types : Ast.type_decl list) =
  List.find_map
    (function
      | Ast.Subrange
          {
            name = n;
            lower;
            upper;
            lower_col_start;
            lower_col_end;
            upper_col_start;
            upper_col_end;
            _;
          }
        when String.equal n name ->
          Some
            ( lower,
              upper,
              lower_col_start,
              lower_col_end,
              upper_col_start,
              upper_col_end )
      | _ -> None)
    types

let assert_unit ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected unit; got %s" msg (Eval.string_of_outcome ev))
    (Eval.is_unit_success ev)

let assert_fail_ev ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected Failure; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_failure ev)

(* —— 1. Parse + explicit Subrange nominal identity —— *)

let test_parse_nominal_deadline_subrange _ =
  match Parse.of_string valid_bounded_vesting with
  | Error msg ->
      assert_failure
        ("OX-E10: expected parse Ok for type Deadline = 1..16; got Error: "
       ^ msg)
  | Ok prog -> (
      match find_subrange "Deadline" prog.Ast.types with
      | None ->
          assert_failure
            "expected Ast.Subrange Deadline present in program.types"
      | Some (lower, upper, lo_cs, lo_ce, hi_cs, hi_ce) ->
          assert_bool "Deadline lower = 1" (Z.equal lower (Z.of_int 1));
          assert_bool "Deadline upper = 16" (Z.equal upper (Z.of_int 16));
          assert_equal ~msg:"lower_col_start" ~printer:string_of_int 17 lo_cs;
          assert_equal ~msg:"lower_col_end" ~printer:string_of_int 18 lo_ce;
          assert_equal ~msg:"upper_col_start" ~printer:string_of_int 20 hi_cs;
          assert_equal ~msg:"upper_col_end" ~printer:string_of_int 22 hi_ce;
          let vesting_deadline_field =
            List.find_map
              (function
                | Ast.Record { name = "VestingDatum"; fields } ->
                    List.find_map
                      (fun (fname, tname) ->
                        if String.equal fname "deadline" then Some tname
                        else None)
                      fields
                | _ -> None)
              prog.Ast.types
          in
          assert_equal ~msg:"VestingDatum.deadline field type"
            ~printer:(fun s -> s) "Deadline"
            (Option.value vesting_deadline_field ~default:"");
          (match prog.Ast.body with
           | Ast.Seq
               ( Ast.Require_cardano
                   (Ast.Cardano_validity_datum_record
                     { record; field; index; _ }),
                 _ ) ->
               assert_equal ~msg:"params-selected record" ~printer:(fun s -> s)
                 "VestingDatum" record;
               assert_equal ~msg:"field" ~printer:(fun s -> s) "deadline" field;
               assert_equal ~msg:"index" ~printer:string_of_int 0 index
           | _ ->
               assert_failure
                 "expected Cardano_validity_datum_record on script-record \
                  require");
          List.iter
            (function
              | Ast.Enum { name = "Deadline"; _ }
              | Ast.Variant { name = "Deadline"; _ }
              | Ast.Record { name = "Deadline"; _ } ->
                  assert_failure
                    "Deadline must be Subrange, not Enum/Variant/Record"
              | _ -> ())
            prog.Ast.types)

(* —— 2. Reversed bounds: Typing diagnostic fields —— *)

let test_reversed_bounds_exact_diagnostic _ =
  with_temp_source ~prefix:"ox_e10_rev_" reversed_bounds_source (fun path ->
      let uplc = path ^ ".uplc" in
      let map = path ^ ".uplc.map" in
      let out = Pascard.compile_file ~output_file:uplc path in
      assert_bool "reversed bounds: artifacts empty" (out.artifacts = None);
      assert_bool "reversed bounds: no uplc file" (not (Sys.file_exists uplc));
      assert_bool "reversed bounds: no map file" (not (Sys.file_exists map));
      let errors =
        List.filter (fun d -> d.Diag.severity = Diag.Error) out.diagnostics
      in
      assert_equal ~msg:"reversed bounds: exactly one error"
        ~printer:string_of_int 1 (List.length errors);
      let d = List.hd errors in
      assert_equal ~msg:"reversed bounds code" ~printer:(fun s -> s)
        reversed_bounds_code d.Diag.code;
      assert_equal ~msg:"reversed bounds origin" ~printer:(fun o ->
          match o with
          | Diag.Typing -> "Typing"
          | Diag.Parser -> "Parser"
          | Diag.Resolver -> "Resolver"
          | Diag.Domain -> "Domain"
          | Diag.Lowering -> "Lowering"
          | Diag.Backend -> "Backend"
          | Diag.Artifact -> "Artifact")
        Diag.Typing d.Diag.origin;
      match d.Diag.primary with
      | None -> assert_failure "reversed bounds: missing primary loc"
      | Some loc ->
          assert_equal ~msg:"reversed bounds full path" ~printer:(fun s -> s)
            path loc.Diag.filename;
          assert_equal ~msg:"reversed bounds line" ~printer:string_of_int 4
            loc.Diag.line_start;
          assert_equal ~msg:"reversed bounds col_start (1-based)"
            ~printer:string_of_int 17 loc.Diag.col_start;
          assert_equal ~msg:"reversed bounds col_end half-open"
            ~printer:string_of_int 22 loc.Diag.col_end)

(* —— 3. Singleton + arbitrary-precision (±) parse/type + signed spans —— *)

let test_singleton_subrange _ =
  match Parse.of_string singleton_source with
  | Error msg -> assert_failure ("singleton parse: " ^ msg)
  | Ok prog -> (
      match find_subrange "Exact" prog.Ast.types with
      | Some (lo, hi, _, _, _, _) ->
          assert_bool "singleton 7..7" (Z.equal lo (Z.of_int 7) && Z.equal hi lo)
      | None -> assert_failure "expected Subrange Exact")

let test_arbitrary_precision_subrange _ =
  match Parse.of_string arbitrary_precision_source with
  | Error msg -> assert_failure ("arbitrary-precision parse: " ^ msg)
  | Ok prog -> (
      match find_subrange "Wide" prog.Ast.types with
      | None -> assert_failure "expected Subrange Wide"
      | Some (lo, hi, _, _, _, _) ->
          assert_bool "Wide lower 0" (Z.equal lo Z.zero);
          assert_bool "Wide upper = 2^63" (Z.equal hi big_hi);
          assert_bool "upper outside machine int"
            (Z.compare hi (Z.of_int max_int) > 0))

let test_arbitrary_precision_negative_bound _ =
  match Parse.of_string arbitrary_precision_neg_source
  with
  | Error msg -> assert_failure ("negative arbitrary-precision parse: " ^ msg)
  | Ok prog -> (
      match find_subrange "WideNeg" prog.Ast.types with
      | None -> assert_failure "expected Subrange WideNeg"
      | Some (lo, hi, lo_cs, _, hi_cs, _) ->
          assert_bool "WideNeg lower = -(2^63)" (Z.equal lo big_lo_neg);
          assert_bool "WideNeg upper 0" (Z.equal hi Z.zero);
          assert_bool "lower outside machine int (negative)"
            (Z.compare lo (Z.of_int min_int) < 0);
          (* [type WideNeg = -<digits>..0;] — lower starts at col 17 (=+1). *)
          assert_equal ~msg:"neg lower_col_start" ~printer:string_of_int 16
            lo_cs;
          assert_equal ~msg:"neg upper_col_start distinct from lower"
            ~printer:string_of_int
            (16 + String.length (Z.to_string big_lo_neg) + 2)
            hi_cs)

let test_signed_bound_token_spans _ =
  match Parse.of_string signed_bound_span_source with
  | Error msg -> assert_failure ("signed span parse: " ^ msg)
  | Ok prog -> (
      match find_subrange "Signed" prog.Ast.types with
      | None -> assert_failure "expected Subrange Signed"
      | Some (lo, hi, lo_cs, lo_ce, hi_cs, hi_ce) ->
          assert_bool "Signed = -3..5"
            (Z.equal lo (Z.of_int (-3)) && Z.equal hi (Z.of_int 5));
          (* [type Signed = -3..5;] — "type Signed = " is 14 chars, so
             lower [-3] at 15..17, upper [5] at 19..20 (1-based half-open). *)
          assert_equal ~msg:"signed lower_col_start" ~printer:string_of_int 15
            lo_cs;
          assert_equal ~msg:"signed lower_col_end" ~printer:string_of_int 17
            lo_ce;
          assert_equal ~msg:"signed upper_col_start" ~printer:string_of_int 19
            hi_cs;
          assert_equal ~msg:"signed upper_col_end" ~printer:string_of_int 20
            hi_ce;
          assert_bool "lower/upper spans are distinct"
            (lo_cs <> hi_cs || lo_ce <> hi_ce))

(* —— 4. Fingerprint bound-sensitivity + Pretty declaration round-trip —— *)

let test_fingerprint_and_formatter _ =
  match
    ( Parse.of_string valid_bounded_vesting,
      Parse.of_string mutated_bound_source,
      Parse.of_string integer_field_source )
  with
  | Error e, _, _ | _, Error e, _ | _, _, Error e ->
      assert_failure ("fingerprint fixtures must parse: " ^ e)
  | Ok bounded, Ok mutated, Ok plain -> (
      let deadline_td =
        List.find_map
          (function
            | Ast.Subrange { name = "Deadline"; _ } as td -> Some td
            | _ -> None)
          bounded.Ast.types
      in
      let deadline_mut =
        List.find_map
          (function
            | Ast.Subrange { name = "Deadline"; _ } as td -> Some td
            | _ -> None)
          mutated.Ast.types
      in
      let vesting =
        List.find_map
          (function
            | Ast.Record { name = "VestingDatum"; _ } as td -> Some td
            | _ -> None)
          bounded.Ast.types
      in
      let vesting_plain =
        List.find_map
          (function
            | Ast.Record { name = "VestingDatum"; _ } as td -> Some td
            | _ -> None)
          plain.Ast.types
      in
      match (deadline_td, deadline_mut, vesting, vesting_plain) with
      | Some d1, Some d2, Some v1, Some v2 -> (
          let fp1 = Pascard.record_type_fingerprint d1 in
          let fp2 = Pascard.record_type_fingerprint d2 in
          let fp_rec =
            Pascard.record_type_fingerprint_in_program ~types:bounded.Ast.types
              v1
          in
          let fp_int =
            Pascard.record_type_fingerprint_in_program ~types:plain.Ast.types v2
          in
          (match (fp1, fp2) with
           | Some a, Some b ->
               assert_bool "bound change changes Subrange fingerprint"
                 (not (String.equal a b))
           | _ -> assert_failure "Subrange fingerprint missing");
          (match (fp_rec, fp_int) with
           | Some a, Some b ->
               assert_bool "Deadline field fingerprint ≠ Integer field"
                 (not (String.equal a b))
           | _ -> assert_failure "record fingerprint missing");
          let printed = Pretty.of_program bounded in
          assert_bool "pretty keeps type Deadline = 1..16"
            (contains ~sub:"type Deadline = 1..16" printed);
          (* Round-trip: reparse the *emitted* declaration text from Pretty,
             not a hard-coded scaffold that ignores Pretty.of_program. *)
          let emitted_decl =
            printed |> String.split_on_char '\n'
            |> List.find_opt (fun l -> contains ~sub:"type Deadline =" l)
            |> Option.value ~default:""
          in
          assert_bool "Pretty emitted a Deadline type line"
            (String.length emitted_decl > 0);
          let round =
            String.concat "\n"
              [ "program RoundTrip;";
                "plutus v3";
                "purpose spending";
                emitted_decl;
                "type VestingDatum record deadline:Deadline";
                "params Context: ScriptContext of VestingDatum";
                "redeemer _";
                "begin";
                "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
                "  accept";
                "end.";
                "" ]
          in
          match Parse.of_string round with
          | Error msg ->
              assert_failure
                (Printf.sprintf
                   "formatter round-trip parse of emitted %S failed: %s"
                   emitted_decl msg)
          | Ok prog2 -> (
              match find_subrange "Deadline" prog2.Ast.types with
              | Some (lo, hi, _, _, _, _) ->
                  assert_bool "round-trip bounds"
                    (Z.equal lo (Z.of_int 1) && Z.equal hi (Z.of_int 16))
              | None -> assert_failure "round-trip lost Subrange"))
      | _ -> assert_failure "fingerprint fixtures missing decls")

(* —— 5. Ambiguity: two records, same field+index, params selects RecA —— *)

let test_params_selects_record_not_field_index _ =
  with_temp_source ~prefix:"ox_e10_amb_" ambiguous_two_records_source
    (fun path ->
      match Parse.of_file path with
      | Error msg -> assert_failure ("ambiguity fixture parse: " ^ msg)
      | Ok prog -> (
          (match prog.Ast.body with
           | Ast.Seq
               ( Ast.Require_cardano
                   (Ast.Cardano_validity_datum_record { record; field; index; _ }),
                 _ ) ->
               assert_equal ~msg:"params of RecA" ~printer:(fun s -> s) "RecA"
                 record;
               assert_equal ~msg:"shared field name" ~printer:(fun s -> s)
                 "deadline" field;
               assert_equal ~msg:"shared index 0" ~printer:string_of_int 0 index
           | _ ->
               assert_failure
                 "expected Cardano_validity_datum_record with RecA");
          let out = Pascard.compile_file ~output_file:(path ^ ".uplc") path in
          match out.artifacts with
          | None ->
              assert_failure
                ("ambiguity: compile failed: "
                ^ String.concat "; "
                    (List.map Diag.to_string out.diagnostics))
          | Some arts ->
              let validity_lower = 100 in
              let eval d =
                Eval.evaluate_validator_with_data arts
                  (spending_ctx_deadline ~deadline:d ~validity_lower)
              in
              (* RecA = 1..16 — not RecB = 100..200 *)
              assert_unit ~msg:"RecA in-range 1" (eval (Z.of_int 1));
              assert_unit ~msg:"RecA in-range 16" (eval (Z.of_int 16));
              assert_fail_ev ~msg:"0 out of RecA (would also fail RecB)"
                (eval Z.zero);
              assert_fail_ev ~msg:"17 out of RecA (in RecB — proves RecA)"
                (eval (Z.of_int 17));
              assert_fail_ev ~msg:"100 in RecB but out of RecA"
                (eval (Z.of_int 100))))

(* —— 6. Retained artifact: 1/16 accept, 0/17 reject, bad shape reject —— *)

let test_retained_artifact_boundary_evaluations _ =
  with_temp_source ~prefix:"ox_e10_bound_" valid_bounded_vesting (fun path ->
      let out = Pascard.compile_file ~output_file:(path ^ ".uplc") path in
      match out.artifacts with
      | None ->
          assert_failure
            ("OX-E10: expected compile artifacts; diagnostics="
            ^ String.concat "; " (List.map Diag.to_string out.diagnostics))
      | Some arts ->
          assert_bool "uplc non-empty" (String.length arts.uplc_text > 0);
          let validity_lower = 100 in
          let eval d =
            Eval.evaluate_validator_with_data arts
              (spending_ctx_deadline ~deadline:d ~validity_lower)
          in
          assert_unit ~msg:"deadline 1 accepts" (eval (Z.of_int 1));
          assert_unit ~msg:"deadline 16 accepts" (eval (Z.of_int 16));
          assert_fail_ev ~msg:"deadline 0 rejects (subrange, not validity)"
            (eval Z.zero);
          assert_fail_ev ~msg:"deadline 17 rejects (subrange, not validity)"
            (eval (Z.of_int 17));
          assert_fail_ev ~msg:"wrong datum shape rejects"
            (Eval.evaluate_validator_with_data arts
               (wrong_shape_ctx ~validity_lower)))

(** Interleaved detailed parses must not cross-contaminate type-meta spans.
    Pins exact filename + line + half-open columns (not merely "not 1:1..1"). *)
let duplicate_deadline_source =
  String.concat "\n"
    [ "program Dup;";
      "plutus v3";
      "purpose spending";
      "type Deadline = 1..16;";
      "type Deadline = 2..8;";
      "type VestingDatum record deadline:Deadline";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

let unknown_field_source =
  String.concat "\n"
    [ "program Unknown;";
      "plutus v3";
      "purpose spending";
      "type VestingDatum record deadline:MissingType";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

(** Line 5 [type Deadline = 2..8;] — second name token cols 6..14. *)
let dup_file = "ox_e10_dup_a.pascard"
let unk_file = "ox_e10_unk_b.pascard"

let assert_primary ~msg ~filename ~line ~col_start ~col_end (d : Diag.t) =
  match d.Diag.primary with
  | None -> assert_failure (msg ^ ": missing primary")
  | Some loc ->
      assert_equal ~msg:(msg ^ ": filename") ~printer:(fun s -> s) filename
        loc.Diag.filename;
      assert_equal ~msg:(msg ^ ": line") ~printer:string_of_int line
        loc.Diag.line_start;
      assert_equal ~msg:(msg ^ ": col_start") ~printer:string_of_int col_start
        loc.Diag.col_start;
      assert_equal ~msg:(msg ^ ": col_end") ~printer:string_of_int col_end
        loc.Diag.col_end

let test_parse_meta_no_cross_contamination _ =
  let run_dup () =
    let diags = Pascard.check_source ~filename:dup_file duplicate_deadline_source in
    let hits =
      List.filter (fun d -> String.equal d.Diag.code "PASC-E2502") diags
    in
    assert_equal ~msg:"exactly one duplicate" ~printer:string_of_int 1
      (List.length hits);
    let d = List.hd hits in
    assert_equal ~msg:"duplicate Typing" ~printer:(fun o ->
        match o with Diag.Typing -> "Typing" | _ -> "?")
      Diag.Typing d.Diag.origin;
    assert_primary ~msg:"duplicate" ~filename:dup_file ~line:5 ~col_start:6
      ~col_end:14 d;
    ignore (Parse.of_string "program X;\n")
  in
  let run_unk () =
    let diags = Pascard.check_source ~filename:unk_file unknown_field_source in
    let hits =
      List.filter (fun d -> String.equal d.Diag.code "PASC-E2503") diags
    in
    assert_equal ~msg:"exactly one unknown" ~printer:string_of_int 1
      (List.length hits);
    let d = List.hd hits in
    assert_equal ~msg:"unknown Typing" ~printer:(fun o ->
        match o with Diag.Typing -> "Typing" | _ -> "?")
      Diag.Typing d.Diag.origin;
    (* [type VestingDatum record deadline:MissingType] — MissingType @ 35..46 *)
    assert_primary ~msg:"unknown" ~filename:unk_file ~line:4 ~col_start:35
      ~col_end:46 d
  in
  List.iter
    (fun i -> if i mod 2 = 0 then run_dup () else run_unk ())
    [ 0; 1; 2; 3 ];
  let barrier = Atomic.make 0 in
  let worker f =
    Domain.spawn (fun () ->
        Atomic.incr barrier;
        while Atomic.get barrier < 2 do
          Domain.cpu_relax ()
        done;
        for _ = 1 to 20 do
          f ()
        done;
        true)
  in
  let d1 = worker run_dup in
  let d2 = worker run_unk in
  assert_bool "domain A" (Domain.join d1);
  assert_bool "domain B" (Domain.join d2)

(** Malformed subrange → stable Parser diagnostic with exact primary span;
    library check and CLI check agree on code + half-open columns. *)
let malformed_subrange_source =
  String.concat "\n"
    [ "program Malformed;";
      "plutus v3";
      "purpose spending";
      "type Deadline = 1..;";
      "type VestingDatum record deadline:Deadline";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  accept";
      "end.";
      "" ]

(** Injected by the ox-e10 dune stanza — absence is a hard failure. *)
let cli_path =
  match Sys.getenv_opt "PASCARD_OX_E10_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p ->
      failwith ("PASCARD_OX_E10_CLI set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_OX_E10_CLI unset — run via dune alias ox-e10-subranges \
         (or the injected test stanza)"

let read_text path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

(** [type Deadline = 1..;] — Menhir reports 0-based column at the fault;
    Diagnostics use 1-based half-open [col_start, col_end). *)
let malformed_line = 4
let malformed_col_start = 21
let malformed_col_end = 22

let test_malformed_subrange_check_parser _ =
  let filename = "malformed_subrange.pascard" in
  let lib = Pascard.check_source ~filename malformed_subrange_source in
  let errors = List.filter (fun d -> d.Diag.severity = Diag.Error) lib in
  assert_equal ~msg:"malformed: exactly one error" ~printer:string_of_int 1
    (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:"malformed code" ~printer:(fun s -> s) "PASC-E2001" d.Diag.code;
  assert_equal ~msg:"malformed Parser" ~printer:(fun o ->
      match o with Diag.Parser -> "Parser" | Diag.Typing -> "Typing" | _ -> "?")
    Diag.Parser d.Diag.origin;
  assert_primary ~msg:"malformed lib" ~filename ~line:malformed_line
    ~col_start:malformed_col_start ~col_end:malformed_col_end d;
  with_temp_source ~prefix:"ox_e10_mal_" malformed_subrange_source (fun path ->
      let file_diags = Pascard.check_file path in
      let e2 =
        List.hd (List.filter (fun d -> d.Diag.severity = Diag.Error) file_diags)
      in
      assert_equal ~msg:"check_file code" ~printer:(fun s -> s) "PASC-E2001"
        e2.Diag.code;
      assert_equal ~msg:"check_file origin" ~printer:(fun o ->
          match o with Diag.Parser -> "P" | Diag.Typing -> "T" | _ -> "?")
        Diag.Parser e2.Diag.origin;
      assert_primary ~msg:"malformed file" ~filename:path ~line:malformed_line
        ~col_start:malformed_col_start ~col_end:malformed_col_end e2;
      let out_p = Filename.temp_file "ox_e10_chk_out" ".txt" in
      let err_p = Filename.temp_file "ox_e10_chk_err" ".txt" in
      let uplc = path ^ ".uplc" in
      let map = uplc ^ ".map" in
      let status =
        Sys.command
          (Printf.sprintf "%s check %s >%s 2>%s" (Filename.quote cli_path)
             (Filename.quote path) (Filename.quote out_p) (Filename.quote err_p))
      in
      let stderr = read_text err_p in
      let stdout = read_text out_p in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_p; err_p ];
      assert_bool "cli check nonzero" (status <> 0);
      assert_bool "cli check names PASC-E2001" (contains ~sub:"PASC-E2001" stderr);
      assert_equal ~msg:"cli check empty stdout" ~printer:(fun s -> s) ""
        (String.trim stdout);
      assert_bool "cli check no uplc" (not (Sys.file_exists uplc));
      assert_bool "cli check no map" (not (Sys.file_exists map));
      (* --family-diagnostic: exact code + 4:21-4:22 span, empty stdout. *)
      let out_fd = Filename.temp_file "ox_e10_mal_fd_out" ".txt" in
      let err_fd = Filename.temp_file "ox_e10_mal_fd_err" ".txt" in
      let status_fd =
        Sys.command
          (Printf.sprintf "%s check --family-diagnostic %s >%s 2>%s"
             (Filename.quote cli_path) (Filename.quote path)
             (Filename.quote out_fd) (Filename.quote err_fd))
      in
      let stderr_fd = read_text err_fd in
      let stdout_fd = read_text out_fd in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_fd; err_fd ];
      assert_bool "malformed family-diagnostic nonzero" (status_fd <> 0);
      assert_equal ~msg:"family-diagnostic empty stdout" ~printer:(fun s -> s)
        "" stdout_fd;
      assert_bool "family-diagnostic JSON code"
        (contains ~sub:"\"code\":\"PASC-E2001\"" stderr_fd
        || contains ~sub:"\"code\": \"PASC-E2001\"" stderr_fd);
      assert_bool "family-diagnostic line_start 4"
        (contains ~sub:"\"line_start\":4" stderr_fd
        || contains ~sub:"\"line_start\": 4" stderr_fd);
      assert_bool "family-diagnostic column_start 21"
        (contains ~sub:"\"column_start\":21" stderr_fd
        || contains ~sub:"\"column_start\": 21" stderr_fd);
      assert_bool "family-diagnostic column_end 22"
        (contains ~sub:"\"column_end\":22" stderr_fd
        || contains ~sub:"\"column_end\": 22" stderr_fd);
      assert_bool "family-diagnostic no uplc" (not (Sys.file_exists uplc));
      assert_bool "family-diagnostic no map" (not (Sys.file_exists map)))

(** Nominal-subrange misuse only: Deadline at SignedBy → Typing PASC-E2504.
    Built-in PubKeyHash/PosixTime mismatches remain Parser PASC-E2202
    (preserved by pre-existing test_pascard). *)
let invalid_subrange_use_source =
  String.concat "\n"
    [ "program BadSubrangeUse;";
      "plutus v3";
      "purpose spending";
      "type Deadline = 1..16;";
      "type VestingDatum record deadline:Deadline";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Tx.SignedBy(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

let test_invalid_subrange_use_typing _ =
  let filename = "invalid_subrange_use.pascard" in
  let diags = Pascard.check_source ~filename invalid_subrange_use_source in
  let hits =
    List.filter (fun d -> String.equal d.Diag.code "PASC-E2504") diags
  in
  assert_equal ~msg:"exactly one PASC-E2504" ~printer:string_of_int 1
    (List.length hits);
  let d = List.hd hits in
  assert_equal ~msg:"invalid subrange use Typing" ~printer:(fun o ->
      match o with Diag.Typing -> "Typing" | _ -> "?")
    Diag.Typing d.Diag.origin;
  (* [  require Context.Tx.SignedBy(Context.Datum.deadline);] → deadline 45..53 *)
  assert_primary ~msg:"invalid subrange use" ~filename ~line:9 ~col_start:45
    ~col_end:53 d

(** Built-in mismatch on the script-record route stays Parser PASC-E2202. *)
let builtin_mismatch_source =
  String.concat "\n"
    [ "program BadBuiltin;";
      "plutus v3";
      "purpose spending";
      "type VestingDatum record deadline:PubKeyHash";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

let test_builtin_mismatch_remains_e2202 _ =
  match Parse.of_string builtin_mismatch_source with
  | Ok _ -> assert_failure "builtin mismatch must fail at parse (PASC-E2202)"
  | Error msg ->
      assert_bool "builtin PASC-E2202" (contains ~sub:"PASC-E2202" msg);
      assert_bool "builtin located line 8" (contains ~sub:"line 8" msg)

(** Forward reference: record before Subrange decl is OK. *)
let forward_ref_source =
  String.concat "\n"
    [ "program Forward;";
      "plutus v3";
      "purpose spending";
      "type VestingDatum record deadline:Deadline";
      "type Deadline = 1..16;";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

let test_forward_ref_ok _ =
  with_temp_source ~prefix:"ox_e10_fwd_" forward_ref_source (fun path ->
      let diags = Pascard.check_file path in
      assert_bool "forward-ref check clean"
        (not (Diag.has_error diags));
      let out = Pascard.compile_file ~output_file:(path ^ ".uplc") path in
      assert_bool "forward-ref compiles" (out.artifacts <> None))

(** Wrong Constr tag / arity / shape against one retained artifact. *)
let wrong_tag_ctx ~(validity_lower : int) : U.data =
  let datum = U.Constr (Z.one, [ U.I (Z.of_int 8) ]) in
  let base =
    Fx.to_script_context_data ~signatories:[ "unused" ] ~validity_lower
      (Fx.c01_accept_fixture ())
  in
  match base with
  | U.Constr (sc_tag, [ txinfo; redeemer; U.Constr (si_tag, [ ref_; _ ]) ]) ->
      U.Constr
        ( sc_tag,
          [ txinfo;
            redeemer;
            U.Constr (si_tag, [ ref_; U.Constr (Z.zero, [ datum ]) ])
          ] )
  | _ -> assert_failure "unexpected SC shape"

let wrong_arity_zero_ctx ~(validity_lower : int) : U.data =
  let datum = U.Constr (Z.zero, []) in
  let base =
    Fx.to_script_context_data ~signatories:[ "unused" ] ~validity_lower
      (Fx.c01_accept_fixture ())
  in
  match base with
  | U.Constr (sc_tag, [ txinfo; redeemer; U.Constr (si_tag, [ ref_; _ ]) ]) ->
      U.Constr
        ( sc_tag,
          [ txinfo;
            redeemer;
            U.Constr (si_tag, [ ref_; U.Constr (Z.zero, [ datum ]) ])
          ] )
  | _ -> assert_failure "unexpected SC shape"

let wrong_arity_extra_ctx ~(validity_lower : int) : U.data =
  let datum = U.Constr (Z.zero, [ U.I (Z.of_int 8); U.I Z.zero ]) in
  let base =
    Fx.to_script_context_data ~signatories:[ "unused" ] ~validity_lower
      (Fx.c01_accept_fixture ())
  in
  match base with
  | U.Constr (sc_tag, [ txinfo; redeemer; U.Constr (si_tag, [ ref_; _ ]) ]) ->
      U.Constr
        ( sc_tag,
          [ txinfo;
            redeemer;
            U.Constr (si_tag, [ ref_; U.Constr (Z.zero, [ datum ]) ])
          ] )
  | _ -> assert_failure "unexpected SC shape"

let test_retained_shape_and_arity_rejects _ =
  with_temp_source ~prefix:"ox_e10_shape_" valid_bounded_vesting (fun path ->
      let out = Pascard.compile_file ~output_file:(path ^ ".uplc") path in
      match out.artifacts with
      | None -> assert_failure "shape suite needs artifact"
      | Some arts ->
          let vl = 100 in
          let eval ctx =
            Eval.evaluate_validator_with_data arts ctx
          in
          assert_unit ~msg:"in-range still accepts"
            (eval (spending_ctx_deadline ~deadline:(Z.of_int 8) ~validity_lower:vl));
          assert_fail_ev ~msg:"wrong Constr tag"
            (eval (wrong_tag_ctx ~validity_lower:vl));
          assert_fail_ev ~msg:"arity zero"
            (eval (wrong_arity_zero_ctx ~validity_lower:vl));
          assert_fail_ev ~msg:"arity extra"
            (eval (wrong_arity_extra_ctx ~validity_lower:vl));
          assert_fail_ev ~msg:"wrong field shape"
            (eval (wrong_shape_ctx ~validity_lower:vl)))

(** Two-field declared record, only the first (subrange) field is used.
    Arity must be declaration-derived (2), not max-used-index+1 (1). *)
let two_field_subrange_source =
  String.concat "\n"
    [ "program TwoField;";
      "plutus v3";
      "purpose spending";
      "type Deadline = 1..16;";
      "type VestingDatum record deadline:Deadline note:Integer";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

let spending_ctx_fields ~(fields : U.data list) ~(validity_lower : int) : U.data =
  let datum = U.Constr (Z.zero, fields) in
  let base =
    Fx.to_script_context_data ~signatories:[ "unused" ] ~validity_lower
      (Fx.c01_accept_fixture ())
  in
  match base with
  | U.Constr (sc_tag, [ txinfo; redeemer; U.Constr (si_tag, [ ref_; _ ]) ]) ->
      U.Constr
        ( sc_tag,
          [ txinfo;
            redeemer;
            U.Constr (si_tag, [ ref_; U.Constr (Z.zero, [ datum ]) ])
          ] )
  | _ -> assert_failure "unexpected SC shape"

let test_declared_arity_two_field_record _ =
  with_temp_source ~prefix:"ox_e10_arity2_" two_field_subrange_source (fun path ->
      let out = Pascard.compile_file ~output_file:(path ^ ".uplc") path in
      match out.artifacts with
      | None -> assert_failure "two-field compile failed"
      | Some arts ->
          let vl = 100 in
          let eval fields =
            Eval.evaluate_validator_with_data arts
              (spending_ctx_fields ~fields ~validity_lower:vl)
          in
          assert_unit ~msg:"declared arity 2 accepts"
            (eval [ U.I (Z.of_int 8); U.I Z.zero ]);
          assert_fail_ev ~msg:"arity 1 rejects (used only field 0)"
            (eval [ U.I (Z.of_int 8) ]);
          assert_fail_ev ~msg:"arity 3 rejects"
            (eval [ U.I (Z.of_int 8); U.I Z.zero; U.I Z.one ]))

(** Adversarial: rename type/field; mutate bounds; comments/filename/program. *)
let renamed_source =
  String.concat "\n"
    [ "program TotallyDifferentName;";
      "plutus v3";
      "purpose spending";
      "(* comment must not select semantics *)";
      "type Window = 1..16;";
      "type Payload record instant:Window";
      "params Context: ScriptContext of Payload";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.instant);";
      "  accept";
      "end.";
      "" ]

let mutated_lower_source =
  String.concat "\n"
    [ "program MutLo;";
      "plutus v3";
      "purpose spending";
      "type Deadline = 2..16;";
      "type VestingDatum record deadline:Deadline";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

let test_adversarial_rename_and_bounds _ =
  with_temp_source ~prefix:"ox_e10_ren_" renamed_source (fun path ->
      let out = Pascard.compile_file ~output_file:(path ^ ".uplc") path in
      match out.artifacts with
      | None -> assert_failure "renamed compile failed"
      | Some arts ->
          let vl = 100 in
          let eval d =
            Eval.evaluate_validator_with_data arts
              (spending_ctx_deadline ~deadline:d ~validity_lower:vl)
          in
          assert_unit ~msg:"renamed 1" (eval (Z.of_int 1));
          assert_unit ~msg:"renamed 16" (eval (Z.of_int 16));
          assert_fail_ev ~msg:"renamed 0" (eval Z.zero);
          assert_fail_ev ~msg:"renamed 17" (eval (Z.of_int 17)));
  with_temp_source ~prefix:"ox_e10_mulo_" mutated_lower_source (fun path ->
      let out = Pascard.compile_file ~output_file:(path ^ ".uplc") path in
      match out.artifacts with
      | None -> assert_failure "mutated-lower compile failed"
      | Some arts ->
          let vl = 100 in
          let eval d =
            Eval.evaluate_validator_with_data arts
              (spending_ctx_deadline ~deadline:d ~validity_lower:vl)
          in
          assert_fail_ev ~msg:"lower mut: 1 now rejects" (eval (Z.of_int 1));
          assert_unit ~msg:"lower mut: 2 accepts" (eval (Z.of_int 2)));
  with_temp_source ~prefix:"ox_e10_muhi_" mutated_bound_source (fun path ->
      let out = Pascard.compile_file ~output_file:(path ^ ".uplc") path in
      match out.artifacts with
      | None -> assert_failure "mutated-upper compile failed"
      | Some arts ->
          let vl = 100 in
          let eval d =
            Eval.evaluate_validator_with_data arts
              (spending_ctx_deadline ~deadline:d ~validity_lower:vl)
          in
          assert_unit ~msg:"upper mut: 17 accepts" (eval (Z.of_int 17));
          assert_fail_ev ~msg:"upper mut: 18 rejects" (eval (Z.of_int 18)))

(** Source Map v3: decode with Source_map_v3_reader; pin exact named
    mappings (path + declaration/use coordinates) and validate every
    generated coordinate against emitted UPLC.

    Residual sites use injective category+length names [lo8.Deadline],
    [hi8.Deadline], [fld8.deadline]; the writer encodes those into
    generated binder names. [Source_map_v3_writer] stores [loc.col_start]
    as the VLQ original column (same integer the site used) and
    [line_start - 1] as the original line. *)
module SMap = Cabol_backend.Source_map_v3_reader

let deadline_lower_site = "lo8.Deadline"
let deadline_upper_site = "hi8.Deadline"
let datum_deadline_site = "fld8.deadline"

(** Same byte encoding [Residual_sc_fragment] uses inside generated names. *)
let encode_site_fragment (text : string) : string =
  let b = Buffer.create (String.length text * 3) in
  String.iter
    (fun c -> Buffer.add_string b (Printf.sprintf "x%02x" (Char.code c)))
    text;
  Buffer.contents b

let name_mentions_site ~site name =
  String.equal name site || contains ~sub:(encode_site_fragment site) name

let find_site_mappings ~site (decoded : SMap.decoded) =
  List.filter
    (fun (m : SMap.named_mapping) -> name_mentions_site ~site m.name)
    decoded.named_mappings

(** [col_start]/[col_end] are human 1-based half-open (AST/Diagnostic).
    Decoded [original_column] is the raw zero-based start the writer stored
    after script_record conversion ([17,18) → site cols [16,17) → VLQ 16).
    Every mapping for the site must share the exact path and raw start.
    Also slice the actual source line at that zero-based column and demand
    the exact token spelling (not only width). *)
let assert_site_mapping ~msg ~path ~line ~col_start ~col_end ~token ~source
    (decoded : SMap.decoded) site =
  let hits = find_site_mappings ~site decoded in
  assert_bool (msg ^ ": mapping for " ^ site ^ " present") (hits <> []);
  let raw_col = col_start - 1 in
  let lines = String.split_on_char '\n' source in
  let source_line =
    match List.nth_opt lines (line - 1) with
    | Some l -> l
    | None -> assert_failure (msg ^ ": missing source line " ^ string_of_int line)
  in
  let sliced =
    let len = String.length token in
    if raw_col < 0 || raw_col + len > String.length source_line then
      assert_failure
        (Printf.sprintf "%s: slice OOB line=%d raw_col=%d token=%S line=%S" msg
           line raw_col token source_line)
    else String.sub source_line raw_col len
  in
  assert_equal ~msg:(msg ^ ": source slice at decoded column")
    ~printer:(fun s -> s) token sliced;
  List.iter
    (fun (m : SMap.named_mapping) ->
      assert_equal ~msg:(msg ^ ": source path") ~printer:(fun s -> s) path
        m.source;
      assert_equal ~msg:(msg ^ ": human line") ~printer:string_of_int line
        (m.original_line + 1);
      assert_equal ~msg:(msg ^ ": raw zero-based col") ~printer:string_of_int
        raw_col m.original_column)
    hits;
  assert_equal ~msg:(msg ^ ": half-open token width") ~printer:string_of_int
    (col_end - col_start) (String.length token)

let assert_map_pins ~msg ~path ~uplc_text ~source map_text =
  match
    SMap.validate_generated_text ~empty_policy:SMap.Require_nonempty
      ~generated_text:uplc_text map_text
  with
  | Error e -> assert_failure (msg ^ ": " ^ SMap.error_to_string e)
  | Ok decoded ->
      assert_bool (msg ^ ": has named mappings")
        (decoded.stats.named_segment_count > 0);
      (* Human pins: L4 C17 / C20 and L9 C58 (1-based). *)
      assert_site_mapping ~msg:(msg ^ "/lower") ~path ~line:4 ~col_start:17
        ~col_end:18 ~token:"1" ~source decoded deadline_lower_site;
      assert_site_mapping ~msg:(msg ^ "/upper") ~path ~line:4 ~col_start:20
        ~col_end:22 ~token:"16" ~source decoded deadline_upper_site;
      assert_site_mapping ~msg:(msg ^ "/use") ~path ~line:9 ~col_start:58
        ~col_end:66 ~token:"deadline" ~source decoded datum_deadline_site

let test_source_map_v3_library_and_cli _ =
  with_temp_source ~prefix:"ox_e10_map_" valid_bounded_vesting (fun path ->
      let uplc = path ^ ".uplc" in
      let out = Pascard.compile_file ~output_file:uplc path in
      match out.artifacts with
      | None -> assert_failure "map compile failed"
      | Some arts -> (
          (match arts.source_map_v3 with
           | None -> assert_failure "library source_map_v3 missing"
           | Some map ->
               let uplc_text = arts.uplc_text in
               assert_map_pins ~msg:"library" ~path ~uplc_text
                 ~source:valid_bounded_vesting map);
          (* Library compile_file returns artifacts in-memory; CLI -o writes. *)
          let map_path = uplc ^ ".map" in
          (try Sys.remove uplc with _ -> ());
          (try Sys.remove map_path with _ -> ());
          let out_p = Filename.temp_file "ox_e10_cmp_out" ".txt" in
          let err_p = Filename.temp_file "ox_e10_cmp_err" ".txt" in
          let status =
            Sys.command
              (Printf.sprintf "%s compile %s -o %s --source-map >%s 2>%s"
                 (Filename.quote cli_path) (Filename.quote path)
                 (Filename.quote uplc) (Filename.quote out_p)
                 (Filename.quote err_p))
          in
          let stderr = read_text err_p in
          List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_p; err_p ];
          assert_equal ~msg:("cli compile ok: " ^ stderr) ~printer:string_of_int
            0 status;
          assert_bool "cli wrote uplc" (Sys.file_exists uplc);
          assert_bool "cli wrote map" (Sys.file_exists map_path);
          let cli_map = read_text map_path in
          let cli_uplc = read_text uplc in
          assert_map_pins ~msg:"cli" ~path ~uplc_text:cli_uplc
            ~source:valid_bounded_vesting cli_map;
          (try Sys.remove uplc with _ -> ());
          (try Sys.remove map_path with _ -> ());
          with_temp_source ~prefix:"ox_e10_revcli_" reversed_bounds_source
            (fun rpath ->
              let ruplc = rpath ^ ".uplc" in
              let rmap = ruplc ^ ".map" in
              let status =
                Sys.command
                  (Printf.sprintf
                     "%s compile %s -o %s --source-map >/dev/null 2>/dev/null"
                     (Filename.quote cli_path) (Filename.quote rpath)
                     (Filename.quote ruplc))
              in
              assert_bool "reversed cli nonzero" (status <> 0);
              assert_bool "reversed no uplc" (not (Sys.file_exists ruplc));
              assert_bool "reversed no map" (not (Sys.file_exists rmap)))))

(** Valid [pascard check]: exit 0, no UPLC/map artifacts, library parity. *)
let test_cli_check_valid_no_artifacts _ =
  with_temp_source ~prefix:"ox_e10_chkok_" valid_bounded_vesting (fun path ->
      let src_diags = Pascard.check_source ~filename:path valid_bounded_vesting in
      let file_diags = Pascard.check_file path in
      assert_bool "check_source clean" (not (Diag.has_error src_diags));
      assert_bool "check_file clean" (not (Diag.has_error file_diags));
      let uplc = path ^ ".uplc" in
      let map = uplc ^ ".map" in
      let out_p = Filename.temp_file "ox_e10_ok_out" ".txt" in
      let err_p = Filename.temp_file "ox_e10_ok_err" ".txt" in
      let status =
        Sys.command
          (Printf.sprintf "%s check %s >%s 2>%s" (Filename.quote cli_path)
             (Filename.quote path) (Filename.quote out_p)
             (Filename.quote err_p))
      in
      let stdout = read_text out_p in
      let stderr = read_text err_p in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_p; err_p ];
      assert_equal ~msg:("valid check exit: " ^ stderr) ~printer:string_of_int 0
        status;
      assert_bool "valid check stdout ok" (contains ~sub:"ok:" stdout);
      assert_bool "valid check no uplc" (not (Sys.file_exists uplc));
      assert_bool "valid check no map" (not (Sys.file_exists map)))

(** Reversed bounds: [check_source]/[check_file]/CLI --family-diagnostic
    agree on code + path + half-open columns; no artifacts. *)
let test_cli_check_reversed_family_diagnostic _ =
  with_temp_source ~prefix:"ox_e10_revchk_" reversed_bounds_source (fun path ->
      let src_diags =
        Pascard.check_source ~filename:path reversed_bounds_source
      in
      let file_diags = Pascard.check_file path in
      let pick diags =
        match
          List.filter
            (fun d ->
              d.Diag.severity = Diag.Error
              && String.equal d.Diag.code reversed_bounds_code)
            diags
        with
        | [ d ] -> d
        | _ -> assert_failure "expected exactly one PASC-E2501"
      in
      let d_src = pick src_diags in
      let d_file = pick file_diags in
      assert_equal ~msg:"check_source origin" ~printer:(fun o ->
          match o with Diag.Typing -> "Typing" | _ -> "?")
        Diag.Typing d_src.Diag.origin;
      assert_primary ~msg:"check_source" ~filename:path ~line:4 ~col_start:17
        ~col_end:22 d_src;
      assert_equal ~msg:"check_file origin" ~printer:(fun o ->
          match o with Diag.Typing -> "Typing" | _ -> "?")
        Diag.Typing d_file.Diag.origin;
      assert_primary ~msg:"check_file" ~filename:path ~line:4 ~col_start:17
        ~col_end:22 d_file;
      let uplc = path ^ ".uplc" in
      let map = uplc ^ ".map" in
      let out_p = Filename.temp_file "ox_e10_fd_out" ".txt" in
      let err_p = Filename.temp_file "ox_e10_fd_err" ".txt" in
      let status =
        Sys.command
          (Printf.sprintf "%s check --family-diagnostic %s >%s 2>%s"
             (Filename.quote cli_path) (Filename.quote path)
             (Filename.quote out_p) (Filename.quote err_p))
      in
      let stdout = read_text out_p in
      let stderr = read_text err_p in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_p; err_p ];
      assert_bool "reversed family-diagnostic nonzero" (status <> 0);
      assert_equal ~msg:"family-diagnostic empty stdout" ~printer:(fun s -> s)
        "" stdout;
      assert_bool "family-diagnostic JSON has code"
        (contains ~sub:("\"code\":\"" ^ reversed_bounds_code ^ "\"") stderr
        || contains ~sub:("\"code\": \"" ^ reversed_bounds_code ^ "\"") stderr);
      assert_bool "family-diagnostic span line_start"
        (contains ~sub:"\"line_start\":4" stderr
        || contains ~sub:"\"line_start\": 4" stderr);
      assert_bool "family-diagnostic span column_start"
        (contains ~sub:"\"column_start\":17" stderr
        || contains ~sub:"\"column_start\": 17" stderr);
      assert_bool "family-diagnostic span column_end"
        (contains ~sub:"\"column_end\":22" stderr
        || contains ~sub:"\"column_end\": 22" stderr);
      (* Path is carried on the library primary (machine FD has no filename). *)
      assert_bool "check_file primary path" (String.equal path
          (match d_file.Diag.primary with
           | Some loc -> loc.Diag.filename
           | None -> ""));
      assert_bool "reversed check no uplc" (not (Sys.file_exists uplc));
      assert_bool "reversed check no map" (not (Sys.file_exists map)))

(** Parseable-but-not-lowerable: literal StartsAfter (teaching E022).
    Same owned diagnostic from [check_source] and [compile_source]; check
    never creates uplc/map and does not need CLI compile. *)
let unsupported_teaching_code = "PASC-P5-E022"

let starts_after_literal_source =
  {|program BadStartsAfter;
params Context
begin
  require Context.Validity.StartsAfter(1000);
  accept
end.|}

let test_starts_after_literal_check_matches_compile _ =
  with_temp_source ~prefix:"ox_e10_e022_" starts_after_literal_source
    (fun path ->
      let uplc = path ^ ".uplc" in
      let map = uplc ^ ".map" in
      assert_bool "pre: no uplc" (not (Sys.file_exists uplc));
      assert_bool "pre: no map" (not (Sys.file_exists map));
      let check_diags =
        Pascard.check_source ~filename:path starts_after_literal_source
      in
      assert_bool "check created no uplc" (not (Sys.file_exists uplc));
      assert_bool "check created no map" (not (Sys.file_exists map));
      let compile_out = Pascard.compile_source starts_after_literal_source in
      let check_errors =
        List.filter (fun d -> d.Diag.severity = Diag.Error) check_diags
      in
      let compile_errors =
        List.filter
          (fun d -> d.Diag.severity = Diag.Error)
          compile_out.Cabol_backend.Compile.diagnostics
      in
      assert_equal ~msg:"check: exactly one error" ~printer:string_of_int 1
        (List.length check_errors);
      assert_equal ~msg:"compile: exactly one error" ~printer:string_of_int 1
        (List.length compile_errors);
      assert_equal ~msg:"compile artifacts=None" None
        compile_out.Cabol_backend.Compile.artifacts;
      let d_check = List.hd check_errors in
      let d_comp = List.hd compile_errors in
      assert_equal ~msg:"check code" ~printer:(fun s -> s)
        unsupported_teaching_code d_check.Diag.code;
      assert_equal ~msg:"compile code" ~printer:(fun s -> s)
        unsupported_teaching_code d_comp.Diag.code;
      assert_equal ~msg:"check/compile code agree" ~printer:(fun s -> s)
        d_check.Diag.code d_comp.Diag.code;
      (* check uses real path; compile_source defaults filename to "<input>" —
         line/col half-open span must still agree (4:3-4:46). *)
      assert_primary ~msg:"check span" ~filename:path ~line:4 ~col_start:3
        ~col_end:46 d_check;
      (match d_comp.Diag.primary with
      | None -> assert_failure "compile: missing primary"
      | Some loc ->
          assert_equal ~msg:"compile line" ~printer:string_of_int 4
            loc.Diag.line_start;
          assert_equal ~msg:"compile col_start" ~printer:string_of_int 3
            loc.Diag.col_start;
          assert_equal ~msg:"compile col_end" ~printer:string_of_int 46
            loc.Diag.col_end);
      assert_bool "check does not need CLI" (Diag.has_error check_diags))

(** Field named [constr] must not collide with the residual site
    [pascard.script-record.datum-constr]. Compile and check stay clean;
    both the field site and the constructor-guard site appear in the map. *)
let constr_field_source =
  String.concat "\n"
    [ "program ConstrFieldOk;";
      "plutus v3";
      "purpose spending";
      "type Deadline = 1..16;";
      "type VestingDatum record constr:Deadline";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.constr);";
      "  accept";
      "end.";
      "" ]

let datum_constr_guard_site = "grd34.pascard.script-record.datum-constr"
let datum_constr_field_site = "fld6.constr"

let test_constr_field_no_site_collision _ =
  with_temp_source ~prefix:"ox_e10_constr_" constr_field_source (fun path ->
      let check_diags =
        Pascard.check_source ~filename:path constr_field_source
      in
      assert_bool "constr-field check clean" (not (Diag.has_error check_diags));
      let uplc = path ^ ".uplc" in
      let out = Pascard.compile_file ~output_file:uplc path in
      match out.artifacts with
      | None -> assert_failure "constr-field compile produced no artifact"
      | Some arts -> (
          match arts.source_map_v3 with
          | None -> assert_failure "constr-field missing source_map_v3"
          | Some map -> (
              match
                SMap.validate_generated_text ~empty_policy:SMap.Require_nonempty
                  ~generated_text:arts.uplc_text map
              with
              | Error e ->
                  assert_failure
                    ("constr-field map: " ^ SMap.error_to_string e)
              | Ok decoded ->
                  let guard_hits =
                    find_site_mappings ~site:datum_constr_guard_site decoded
                  in
                  let field_hits =
                    find_site_mappings ~site:datum_constr_field_site decoded
                  in
                  assert_bool "guard site present" (guard_hits <> []);
                  assert_bool "field site present" (field_hits <> []);
                  List.iter
                    (fun (m : SMap.named_mapping) ->
                      assert_bool "guard name is not bare datum-constr"
                        (not (String.equal m.name datum_constr_field_site)))
                    guard_hits;
                  (try Sys.remove uplc with _ -> ());
                  (try Sys.remove (uplc ^ ".map") with _ -> ()))))

(** V2 residual arbitration: scanner line earlier than structured V2 diagnostic.
    Public compile must keep the original V2 code/span (not rebuild PC-PARSE)
    as primary, annotate it, and append the scanner diagnostic. *)
let arb_scanner_earlier_source =
  {|program ScannerOpinion;
params ctx
let x = 1
require-tx-signed-by ben
garble nonsense
accept
|}

let arb_canonical_code = "PASC-P5-E010"

let test_v2_arb_scanner_earlier_keeps_canonical _ =
  let filename = "arb_earlier.pascard" in
  let v2 =
    Cabol_pascard.Canonical_v2.compile_source ~filename
      arb_scanner_earlier_source
  in
  let scan =
    Cabol_pascard.Residual_sc_surface.try_compile arb_scanner_earlier_source
  in
  let v2_line =
    match v2.Cabol_backend.Compile.diagnostics with
    | d :: _ -> (
        match d.Diag.primary with
        | Some p -> p.Diag.line_start
        | None -> assert_failure "v2 missing primary")
    | [] -> assert_failure "v2 missing diagnostics"
  in
  let scan_line =
    match scan with
    | None -> assert_failure "expected residual scanner hit"
    | Some s -> (
        match s.diagnostics with
        | d :: _ -> (
            match d.Diag.primary with
            | Some p -> p.Diag.line_start
            | None -> assert_failure "scanner missing primary")
        | [] -> assert_failure "scanner missing diagnostics")
  in
  assert_bool "fixture: scanner earlier than v2" (scan_line < v2_line);
  let v2_first = List.hd v2.diagnostics in
  assert_equal ~msg:"fixture v2 code" ~printer:(fun s -> s) arb_canonical_code
    v2_first.Diag.code;
  with_temp_source ~prefix:"ox_e10_arb_early_" arb_scanner_earlier_source
    (fun path ->
      let uplc = path ^ ".uplc" in
      let out = Pascard.compile_file ~output_file:uplc path in
      assert_equal ~msg:"no artifacts" None out.artifacts;
      assert_bool "at least two diagnostics"
        (List.length out.diagnostics >= 2);
      let first = List.hd out.diagnostics in
      let second = List.nth out.diagnostics 1 in
      assert_equal ~msg:"primary retains V2 code" ~printer:(fun s -> s)
        arb_canonical_code first.Diag.code;
      assert_bool "primary is not rebuilt PC-PARSE"
        (not (String.equal first.Diag.code "PC-PARSE"));
      assert_primary ~msg:"canonical span" ~filename:path ~line:3 ~col_start:1
        ~col_end:4 first;
      assert_bool "scanner note on first"
        (List.exists (contains ~sub:"line-scanner") first.Diag.notes);
      assert_equal ~msg:"scanner secondary code" ~printer:(fun s -> s)
        "PC-RESIDUAL-SC" second.Diag.code;
      (try Sys.remove uplc with _ -> ());
      (try Sys.remove (uplc ^ ".map") with _ -> ()))

(** V2 residual arbitration: same-line tie keeps scanner primary and appends
    the full structured V2 diagnostics (code + half-open span intact). *)
let arb_same_line_source =
  {|program V
mode nonsense
require-tx-signed-by ben
accept
|}

let test_v2_arb_same_line_appends_canonical _ =
  let filename = "arb_same.pascard" in
  let v2 =
    Cabol_pascard.Canonical_v2.compile_source ~filename arb_same_line_source
  in
  let scan =
    Cabol_pascard.Residual_sc_surface.try_compile arb_same_line_source
  in
  let v2_line =
    match v2.Cabol_backend.Compile.diagnostics with
    | d :: _ -> (
        match d.Diag.primary with
        | Some p -> p.Diag.line_start
        | None -> assert_failure "v2 missing primary")
    | [] -> assert_failure "v2 missing diagnostics"
  in
  let scan_line =
    match scan with
    | None -> assert_failure "expected residual scanner hit"
    | Some s -> (
        match s.diagnostics with
        | d :: _ -> (
            match d.Diag.primary with
            | Some p -> p.Diag.line_start
            | None -> assert_failure "scanner missing primary")
        | [] -> assert_failure "scanner missing diagnostics")
  in
  assert_equal ~msg:"fixture: same line" ~printer:string_of_int v2_line
    scan_line;
  let v2_first = List.hd v2.diagnostics in
  assert_equal ~msg:"fixture v2 code" ~printer:(fun s -> s) arb_canonical_code
    v2_first.Diag.code;
  with_temp_source ~prefix:"ox_e10_arb_same_" arb_same_line_source (fun path ->
      let uplc = path ^ ".uplc" in
      let out = Pascard.compile_file ~output_file:uplc path in
      assert_equal ~msg:"no artifacts" None out.artifacts;
      assert_bool "at least two diagnostics"
        (List.length out.diagnostics >= 2);
      let first = List.hd out.diagnostics in
      let second = List.nth out.diagnostics 1 in
      assert_equal ~msg:"scanner stays primary" ~printer:(fun s -> s)
        "PC-RESIDUAL-SC" first.Diag.code;
      assert_equal ~msg:"appended V2 code" ~printer:(fun s -> s)
        arb_canonical_code second.Diag.code;
      assert_bool "appended is not rebuilt PC-PARSE"
        (not (String.equal second.Diag.code "PC-PARSE"));
      assert_primary ~msg:"appended V2 span" ~filename:path ~line:2
        ~col_start:1 ~col_end:5 second;
      (try Sys.remove uplc with _ -> ());
      (try Sys.remove (uplc ^ ".map") with _ -> ()))

(** PC-ID-05 characterization: legacy [accept @] without Wirth [begin] uses
    RD fallback ("accept takes no arguments"), not retained E1001. *)
let test_pc_id05_legacy_accept_at_rd_fallback _ =
  match Pascard.Parse.of_string "program Legacy\nparams ctx\naccept @\n" with
  | Ok _ -> assert_failure "legacy accept @ parsed"
  | Error msg ->
      assert_bool ("want RD: " ^ msg) (contains ~sub:"accept takes no arguments" msg);
      assert_bool ("no E1001: " ^ msg) (not (contains ~sub:"PASC-E1001" msg))

(** PC-ID-05: [# begin end] comment must not count as Wirth framing. *)
let test_pc_id05_comment_begin_still_rd _ =
  match
    Pascard.Parse.of_string
      "program Legacy\nparams ctx\n# begin end\naccept @\n"
  with
  | Ok _ -> assert_failure "comment begin/end parsed"
  | Error msg ->
      assert_bool ("want RD: " ^ msg) (contains ~sub:"accept takes no arguments" msg);
      assert_bool ("no E1001: " ^ msg) (not (contains ~sub:"PASC-E1001" msg))

(** Real Wirth begin/end keeps located E1001 for [accept @]. *)
let test_pc_id05_wirth_begin_keeps_e1001 _ =
  match
    Pascard.Parse.of_string
      "program Bad;\nparams ctx\nbegin\naccept @\nend.\n"
  with
  | Ok _ -> assert_failure "wirth accept @ parsed"
  | Error msg ->
      assert_bool ("want E1001: " ^ msg) (contains ~sub:"PASC-E1001" msg)

(** V1 residual arbitration: scanner-earlier keeps grammar [PC-PARSE] primary
    with structured span + scanner note (adv0821 contract). *)
let test_v1_arb_scanner_earlier_pc_parse _ =
  let src =
    {|program ScannerOpinion;
params ctx
let x = 1
require-tx-signed-by ben
garble nonsense
accept
|}
  in
  let out = Pascard.compile_source ~surface_version:Pascard.V1 src in
  assert_equal ~msg:"no artifacts" None out.artifacts;
  (match out.diagnostics with
  | first :: _ ->
      assert_equal ~msg:"primary PC-PARSE" ~printer:(fun s -> s) "PC-PARSE"
        first.Diag.code;
      assert_bool "scanner note"
        (List.exists (contains ~sub:"line-scanner") first.Diag.notes);
      (match first.Diag.primary with
      | None -> assert_failure "missing primary span"
      | Some loc ->
          assert_equal ~msg:"grammar line" ~printer:string_of_int 3
            loc.Diag.line_start)
  | [] -> assert_failure "no diagnostics")

(** V1 extra-params scaffolding: grammar-route [PC-PARSE] remains visible
    (PC-ID-01), even on a same-line scanner tie. *)
let test_v1_extra_params_grammar_route_pc_parse _ =
  let out =
    Pascard.compile_source ~surface_version:Pascard.V1
      "program S\nparams ctx extra\nrequire-tx-signed-by alice\naccept\n"
  in
  assert_equal ~msg:"no artifacts" None out.artifacts;
  assert_bool "PC-PARSE present"
    (List.exists (fun d -> String.equal d.Diag.code "PC-PARSE") out.diagnostics)

(** Blocker 1 — HEAD line/tuple AST constructors remain, with located twins. *)
let test_b1_head_ast_ctors_and_located_twins _ =
  let signed = Ast.Cardano_signed_by_name ("ben", 11) in
  let validity = Ast.Cardano_validity_name ("dl", 12) in
  let path = Ast.Narrow_path { root = "ctx"; selector = "script"; line = 13 } in
  let name = Ast.Narrow_name { name = "datum"; line = 14 } in
  (match signed with
  | Ast.Cardano_signed_by_name (n, ln) when n = "ben" && ln = 11 -> ()
  | _ -> assert_failure "Cardano_signed_by_name");
  (match validity with
  | Ast.Cardano_validity_name (n, ln) when n = "dl" && ln = 12 -> ()
  | _ -> assert_failure "Cardano_validity_name");
  (match path with
  | Ast.Narrow_path { root; selector; line }
    when root = "ctx" && selector = "script" && line = 13 ->
      ()
  | _ -> assert_failure "Narrow_path");
  (match name with
  | Ast.Narrow_name { name = n; line } when n = "datum" && line = 14 -> ()
  | _ -> assert_failure "Narrow_name");
  let _ =
    Ast.Cardano_signed_by_name_located
      { name = "x"; start_p = Lexing.dummy_pos; end_p = Lexing.dummy_pos }
  in
  let _ =
    Ast.Cardano_validity_name_located
      { name = "y"; start_p = Lexing.dummy_pos; end_p = Lexing.dummy_pos }
  in
  let _ =
    Ast.Narrow_path_located
      {
        root = "ctx";
        selector = "redeemer";
        start_p = Lexing.dummy_pos;
        end_p = Lexing.dummy_pos;
      }
  in
  let _ =
    Ast.Narrow_name_located
      { name = "d"; start_p = Lexing.dummy_pos; end_p = Lexing.dummy_pos }
  in
  ()

(** Blocker 2 — Script_record check and compile share BE-E011 target admission. *)
let test_b2_script_record_v1_check_compile_be_e011 _ =
  let filename = "ox_e10_be_e011_v1.pascard" in
  let source =
    String.concat "\n"
      [ "program OldTarget;";
        "plutus v1";
        "purpose spending";
        "params Context: ScriptContext";
        "redeemer Claimant: bytes";
        "begin";
        "  require Context.Tx.SignedBy(Claimant);";
        "  accept";
        "end.";
        "" ]
  in
  let purpose = Cabol_kernel.Script_context.Spending in
  let target = Cabol_pascard.Ast.Cardano_uplc_v1 in
  let redeemer =
    Cabol_pascard.Ast.Redeemer_bound
      { name = "Claimant"; element = Cabol_pascard.Ast.Redelem_bytes }
  in
  let signer = Cabol_pascard.Lower.Op_redeemer in
  let validity = Cabol_pascard.Lower.Op_none in
  let check_diags =
    Cabol_pascard.Script_record.check_with_source_located ~purpose ~target
      ~redeemer ~gated:false ~signer ~validity ~filename ~output_file:"out.uplc"
      ~source
      ~plutus_primary:
        {
          Diag.filename;
          line_start = 2;
          line_end = 2;
          col_start = 1;
          col_end = 10;
        }
      ()
  in
  let compile_out =
    Cabol_pascard.Script_record.compile_with_source_located ~purpose ~target
      ~redeemer ~gated:false ~signer ~validity ~filename ~output_file:"out.uplc"
      ~source
      ~plutus_primary:
        {
          Diag.filename;
          line_start = 2;
          line_end = 2;
          col_start = 1;
          col_end = 10;
        }
      ()
  in
  let be_e011 (d : Diag.t) =
    d.Diag.severity = Diag.Error && String.equal d.Diag.code "BE-E011"
  in
  let check_hits = List.filter be_e011 check_diags in
  let compile_hits = List.filter be_e011 compile_out.diagnostics in
  assert_equal ~msg:"check one BE-E011" ~printer:string_of_int 1
    (List.length check_hits);
  assert_equal ~msg:"compile one BE-E011" ~printer:string_of_int 1
    (List.length compile_hits);
  assert_equal ~msg:"no compile artifact" None compile_out.artifacts;
  let assert_span label (d : Diag.t) =
    match d.Diag.primary with
    | None -> assert_failure (label ^ ": missing primary")
    | Some loc ->
        assert_equal ~msg:(label ^ ": file") ~printer:(fun s -> s) filename
          loc.Diag.filename;
        assert_equal ~msg:(label ^ ": plutus line") ~printer:string_of_int 2
          loc.Diag.line_start;
        assert_bool (label ^ ": useful cols") (loc.Diag.col_end > loc.Diag.col_start)
  in
  assert_span "check" (List.hd check_hits);
  assert_span "compile" (List.hd compile_hits);
  assert_equal ~msg:"same message" ~printer:(fun s -> s)
    (List.hd check_hits).Diag.message (List.hd compile_hits).Diag.message

(** Blocker 3 — Menhir PASC-E1001 kept when RD would accept [program X@…]. *)
let test_b3_at_sign_program_keeps_menhir_e1001 _ =
  let src = "program X@\nparams ctx\naccept\n" in
  match Parse.of_string src with
  | Ok prog ->
      assert_failure
        (Printf.sprintf "must reject, got program name %S" prog.name)
  | Error msg ->
      assert_bool ("want E1001: " ^ msg) (contains ~sub:"PASC-E1001" msg);
      assert_bool ("not silent X@: " ^ msg)
        (not (contains ~sub:"program name \"X@\"" msg))

(** Blocker 3 — lexer message must not duplicate the code prefix. *)
let test_b3_lexer_e1001_message_no_dup_prefix _ =
  match Parse.of_string "program Bad;\nparams ctx\nbegin\naccept @\nend.\n" with
  | Ok _ -> assert_failure "accept @ should fail"
  | Error msg ->
      assert_bool ("want E1001: " ^ msg) (contains ~sub:"PASC-E1001" msg);
      assert_bool ("no duplicated code prefix: " ^ msg)
        (not (contains ~sub:"PASC-E1001: PASC-E1001" msg))

(** Blocker 4 — public parse is syntax-only; Typing owns duplicate types. *)
let test_b4_duplicate_types_parse_ok_check_e2502 _ =
  let filename = "ox_e10_b4_dup.pascard" in
  (match Parse.of_string duplicate_deadline_source with
  | Error msg -> assert_failure ("parse must succeed: " ^ msg)
  | Ok prog ->
      assert_bool "two Deadline decls present"
        (List.length
           (List.filter
              (function
                | Ast.Subrange { name = "Deadline"; _ } -> true | _ -> false)
              prog.types)
         = 2));
  (match Parse.menhir_of_string duplicate_deadline_source with
  | Error msg -> assert_failure ("menhir parse must succeed: " ^ msg)
  | Ok _ -> ());
  let diags = Pascard.check_source ~filename duplicate_deadline_source in
  let hits =
    List.filter (fun d -> String.equal d.Diag.code "PASC-E2502") diags
  in
  assert_equal ~msg:"one E2502" ~printer:string_of_int 1 (List.length hits);
  let d = List.hd hits in
  assert_equal ~msg:"Typing origin" ~printer:(fun o ->
      match o with Diag.Typing -> "Typing" | _ -> "?")
    Diag.Typing d.Diag.origin;
  assert_primary ~msg:"dup span" ~filename ~line:5 ~col_start:6 ~col_end:14 d

(** Blocker 5 — public Parse_rd keeps the complete HEAD interface (mli freeze)
    including historical [err]; core stays private. *)
let test_b5_parse_rd_public_exports _ =
  let (_ : ?line:int -> string -> ('a, string) result) =
    Cabol_pascard.Parse_rd.err
  in
  let (_ : string -> (Cabol_pascard.Ast.program, string) result) =
    Cabol_pascard.Parse_rd.of_string
  in
  let (_ : string -> (Cabol_pascard.Ast.program, string) result) =
    Cabol_pascard.Parse_rd.of_file
  in
  let (_ : string -> bool) = Cabol_pascard.Parse_rd.source_has_begin_kw in
  let (_ : string -> bool) = Cabol_pascard.Parse_rd.looks_like_wirth in
  let (_ : string -> (Cabol_pascard.Ast.program, string) result) =
    Cabol_pascard.Parse_rd.wirth_of_string
  in
  let (_ : string -> (Cabol_pascard.Ast.program, string) result) =
    Cabol_pascard.Parse_rd.line_oriented_of_string
  in
  let (_ : Cabol_pascard.Parse_rd.nline -> string option) =
    Cabol_pascard.Parse_rd.first_kw
  in
  let (_ : Cabol_pascard.Parse_rd.body_item list -> (Cabol_pascard.Ast.stmt, string) result) =
    Cabol_pascard.Parse_rd.assemble_body
  in
  (match Cabol_pascard.Parse_rd.err "boom" with
  | Error msg ->
      assert_equal ~msg:"byte-exact no-line" ~printer:(fun s -> s)
        "PasCard parse: boom" msg
  | Ok _ -> assert_failure "err should Error");
  (match Cabol_pascard.Parse_rd.err ~line:3 "boom" with
  | Error msg ->
      assert_equal ~msg:"byte-exact lined" ~printer:(fun s -> s)
        "PasCard parse: line 3: boom" msg
  | Ok _ -> assert_failure "err ~line should Error");
  assert_bool "begin kw"
    (Cabol_pascard.Parse_rd.source_has_begin_kw "begin\naccept\nend.\n");
  match Cabol_pascard.Parse_rd.of_string "program Rd;\nparams ctx\naccept\n" with
  | Error msg -> assert_failure msg
  | Ok p ->
      assert_bool ("got name " ^ p.name)
        (String.equal p.name "Rd" || String.equal p.name "Rd;")

(** B1 — leading line comment must not change CanonicalThresholdV2 check/compile. *)
let test_b1_comment_neutrals_threshold_v2_route _ =
  let base =
    String.concat "\n"
      [ "program CanonicalThresholdV2;";
        "params Context";
        "type AuthorizerSet = set of PaymentKeyHash max 3;";
        "const Authorizers: AuthorizerSet = set(a1, a2, a3);";
        "begin";
        "  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;";
        "  accept";
        "end.";
        "" ]
  in
  let commented = "# plutus v comment only\n" ^ base in
  let check_base = Pascard.check_source base in
  let check_cmt = Pascard.check_source commented in
  assert_bool "base check clean" (not (Diag.has_error check_base));
  assert_bool "commented check clean" (not (Diag.has_error check_cmt));
  let out_base = Pascard.compile_source base in
  let out_cmt = Pascard.compile_source commented in
  assert_bool "base compiles" (Option.is_some out_base.artifacts);
  assert_bool "commented compiles" (Option.is_some out_cmt.artifacts)

(** B1 — identical residual programs differ only by name: same success. *)
let test_b1_program_name_does_not_route _ =
  let body name =
    Printf.sprintf "program %s\nrequire-always-accept\naccept\n" name
  in
  let out_a = Pascard.compile_source (body "CanonicalClaim") in
  let out_b = Pascard.compile_source (body "RenamedClaim") in
  assert_bool "CanonicalClaim compiles" (Option.is_some out_a.artifacts);
  assert_bool "RenamedClaim compiles" (Option.is_some out_b.artifacts);
  assert_bool "CanonicalClaim has no PASC-P5-E010"
    (not
       (List.exists
          (fun d -> String.equal d.Diag.code "PASC-P5-E010")
          out_a.diagnostics))

(** B1 — legacy line-form flagship residual bodies reject on public V2 for
    every program name; explicit V1 may still accept. *)
let test_b1_flagship_line_form_fail_closed_all_names _ =
  let fc01 name =
    Printf.sprintf
      "program %s\nrequire-tx-signed-by ben\nrequire-tx-lower-bound 1000\n\
       require-tx-value-paid-to ben 40\naccept\n"
      name
  in
  let thr name =
    Printf.sprintf "program %s\nrequire-eq 1 1\naccept\n" name
  in
  let names =
    [ "CanonicalClaim"; "CanonicalThreshold"; "LegacyClaim"; "RenamedClaim" ]
  in
  List.iter
    (fun name ->
      let src = fc01 name in
      let v2 = Pascard.compile_source src in
      assert_equal ~msg:(name ^ " FC01 public V2 rejects") None v2.artifacts;
      assert_bool (name ^ " FC01 public V2 has error")
        (Diag.has_error v2.diagnostics);
      let v1 = Pascard.compile_source ~surface_version:Pascard.V1 src in
      assert_bool (name ^ " FC01 V1 accepts") (Option.is_some v1.artifacts))
    names;
  List.iter
    (fun name ->
      let src = thr name in
      let v2 = Pascard.compile_source src in
      assert_equal ~msg:(name ^ " require-eq public V2 rejects") None
        v2.artifacts;
      assert_bool (name ^ " require-eq public V2 has error")
        (Diag.has_error v2.diagnostics);
      let v1 = Pascard.compile_source ~surface_version:Pascard.V1 src in
      assert_bool (name ^ " require-eq V1 accepts")
        (Option.is_some v1.artifacts))
    names

(** B1 — literal mutations of legacy require-tx-* line-form still fail closed
    on public V2 (no exact ben/1000/40 or 2/a1/a2/a3 fixture matching). *)
let test_b1_require_tx_literal_mutation_fail_closed _ =
  let amount_41 =
    "program CanonicalClaim\n\
     require-tx-signed-by ben\n\
     require-tx-lower-bound 1000\n\
     require-tx-value-paid-to ben 41\n\
     accept\n"
  in
  let threshold_3 =
    "program CanonicalThreshold\n\
     require-tx-signer-count 3 a1 a2 a3\n\
     accept\n"
  in
  let renamed_amount =
    "program RenamedClaim\n\
     require-tx-signed-by alice\n\
     require-tx-lower-bound 999\n\
     require-tx-value-paid-to bob 7\n\
     accept\n"
  in
  List.iter
    (fun (label, src) ->
      let v2 = Pascard.compile_source src in
      assert_equal ~msg:(label ^ " public V2 rejects") None v2.artifacts;
      assert_bool (label ^ " public V2 has error")
        (Diag.has_error v2.diagnostics);
      let check = Pascard.check_source src in
      assert_bool (label ^ " public check has error") (Diag.has_error check);
      let v1 = Pascard.compile_source ~surface_version:Pascard.V1 src in
      assert_bool (label ^ " explicit V1 accepts")
        (Option.is_some v1.artifacts))
    [
      ("amount 41", amount_41);
      ("threshold 3", threshold_3);
      ("renamed non-fixture operands", renamed_amount);
    ]

(** B1 — plutus span from tokens: comment text must not steal BE-E011 primary. *)
let test_b1_plutus_span_ignores_comment_text _ =
  let filename = "ox_e10_plutus_comment_span.pascard" in
  let source =
    String.concat "\n"
      [ "program PlutusSpanComment;";
        "(* plutus v2 comment *)";
        "plutus v1";
        "purpose spending";
        "params Context: ScriptContext";
        "redeemer Claimant: bytes";
        "begin";
        "  require Context.Tx.SignedBy(Claimant);";
        "  accept";
        "end.";
        "" ]
  in
  let diags = Pascard.check_source ~filename source in
  let hits =
    List.filter
      (fun d -> d.Diag.severity = Diag.Error && String.equal d.Diag.code "BE-E011")
      diags
  in
  assert_equal ~msg:"one BE-E011" ~printer:string_of_int 1 (List.length hits);
  (match (List.hd hits).Diag.primary with
  | None -> assert_failure "missing primary"
  | Some loc ->
      assert_equal ~msg:"real plutus line" ~printer:string_of_int 3
        loc.Diag.line_start;
      assert_bool "not the comment line" (loc.Diag.line_start <> 2))

(** B1 — string literal with "plutus v" must not force script-argument route. *)
let test_b1_string_literal_plutus_neutral _ =
  let src =
    "program StrNeut;\n\
     begin\n\
     require (1 = 1);\n\
     accept\n\
     end.\n"
  in
  let decoy =
    "program StrNeut;\n\
     (* \"plutus v3\" decoy in comment *)\n\
     begin\n\
     require (1 = 1);\n\
     accept\n\
     end.\n"
  in
  let out_a = Pascard.compile_source src in
  let out_b = Pascard.compile_source decoy in
  (* Both stay on the same non-script-argument refusal class (no BE-E011). *)
  assert_bool "plain no BE-E011"
    (not
       (List.exists (fun d -> String.equal d.Diag.code "BE-E011") out_a.diagnostics));
  assert_bool "decoy no BE-E011"
    (not
       (List.exists (fun d -> String.equal d.Diag.code "BE-E011") out_b.diagnostics))

(** B2 — hyphenated type/field must not collide site namespaces. *)
let test_b2_site_namespace_cross_category _ =
  let filename = "ox_e10_site_collide.pascard" in
  let source =
    String.concat "\n"
      [ "program SiteCollide;";
        "plutus v3";
        "purpose spending";
        "type datum-X = 1..16;";
        "type VestingDatum record X-subrange-lower:datum-X";
        "params Context: ScriptContext of VestingDatum";
        "redeemer _";
        "begin";
        "  require Context.Validity.StartsAtOrAfter(Context.Datum.X-subrange-lower);";
        "  accept";
        "end.";
        "" ]
  in
  let diags = Pascard.check_source ~filename source in
  assert_bool "check clean" (not (Diag.has_error diags));
  with_temp_source ~prefix:"ox_e10_site_" source (fun path ->
      let uplc = path ^ ".uplc" in
      let out = Pascard.compile_file ~output_file:uplc path in
      (match out.artifacts with
      | None ->
          let msg =
            String.concat "; " (List.map Diag.to_string out.diagnostics)
          in
          assert_failure ("compile failed: " ^ msg)
      | Some arts ->
          assert_bool "no A4G-E-DUPLICATE-NAME"
            (not
               (List.exists
                  (fun d -> String.equal d.Diag.code "A4G-E-DUPLICATE-NAME")
                  out.diagnostics));
          (match arts.source_map_v3 with
          | None -> assert_failure "missing map"
          | Some map -> (
              match
                SMap.validate_generated_text ~empty_policy:SMap.Require_nonempty
                  ~generated_text:arts.uplc_text map
              with
              | Error e -> assert_failure (SMap.error_to_string e)
              | Ok decoded ->
                  let lo = find_site_mappings ~site:"lo7.datum-X" decoded in
                  let fld =
                    find_site_mappings ~site:"fld16.X-subrange-lower" decoded
                  in
                  assert_bool "lower site" (lo <> []);
                  assert_bool "field site" (fld <> []))));
      (try Sys.remove uplc with _ -> ());
      (try Sys.remove (uplc ^ ".map") with _ -> ()))

let suite =
  "ox-e10-subranges"
  >::: [ "parse_nominal_deadline_subrange" >:: test_parse_nominal_deadline_subrange;
         "reversed_bounds_exact_diagnostic"
         >:: test_reversed_bounds_exact_diagnostic;
         "singleton_subrange" >:: test_singleton_subrange;
         "arbitrary_precision_subrange" >:: test_arbitrary_precision_subrange;
         "arbitrary_precision_negative_bound"
         >:: test_arbitrary_precision_negative_bound;
         "signed_bound_token_spans" >:: test_signed_bound_token_spans;
         "fingerprint_and_formatter" >:: test_fingerprint_and_formatter;
         "params_selects_record_not_field_index"
         >:: test_params_selects_record_not_field_index;
         "retained_artifact_boundary_evaluations"
         >:: test_retained_artifact_boundary_evaluations;
         "parse_meta_no_cross_contamination"
         >:: test_parse_meta_no_cross_contamination;
         "malformed_subrange_check_parser"
         >:: test_malformed_subrange_check_parser;
         "invalid_subrange_use_typing" >:: test_invalid_subrange_use_typing;
         "builtin_mismatch_remains_e2202" >:: test_builtin_mismatch_remains_e2202;
         "forward_ref_ok" >:: test_forward_ref_ok;
         "retained_shape_and_arity_rejects"
         >:: test_retained_shape_and_arity_rejects;
         "declared_arity_two_field_record"
         >:: test_declared_arity_two_field_record;
         "adversarial_rename_and_bounds" >:: test_adversarial_rename_and_bounds;
         "source_map_v3_library_and_cli" >:: test_source_map_v3_library_and_cli;
         "cli_check_valid_no_artifacts" >:: test_cli_check_valid_no_artifacts;
         "cli_check_reversed_family_diagnostic"
         >:: test_cli_check_reversed_family_diagnostic;
         "starts_after_literal_check_matches_compile"
         >:: test_starts_after_literal_check_matches_compile;
         "constr_field_no_site_collision"
         >:: test_constr_field_no_site_collision;
         "v2_arb_scanner_earlier_keeps_canonical"
         >:: test_v2_arb_scanner_earlier_keeps_canonical;
         "v2_arb_same_line_appends_canonical"
         >:: test_v2_arb_same_line_appends_canonical;
         "pc_id05_legacy_accept_at_rd_fallback"
         >:: test_pc_id05_legacy_accept_at_rd_fallback;
         "pc_id05_comment_begin_still_rd"
         >:: test_pc_id05_comment_begin_still_rd;
         "pc_id05_wirth_begin_keeps_e1001"
         >:: test_pc_id05_wirth_begin_keeps_e1001;
         "v1_arb_scanner_earlier_pc_parse"
         >:: test_v1_arb_scanner_earlier_pc_parse;
         "v1_extra_params_grammar_route_pc_parse"
         >:: test_v1_extra_params_grammar_route_pc_parse;
         "b1_head_ast_ctors_and_located_twins"
         >:: test_b1_head_ast_ctors_and_located_twins;
         "b2_script_record_v1_check_compile_be_e011"
         >:: test_b2_script_record_v1_check_compile_be_e011;
         "b3_at_sign_program_keeps_menhir_e1001"
         >:: test_b3_at_sign_program_keeps_menhir_e1001;
         "b3_lexer_e1001_message_no_dup_prefix"
         >:: test_b3_lexer_e1001_message_no_dup_prefix;
         "b4_duplicate_types_parse_ok_check_e2502"
         >:: test_b4_duplicate_types_parse_ok_check_e2502;
         "b5_parse_rd_public_exports"
         >:: test_b5_parse_rd_public_exports;
         "b1_comment_neutrals_threshold_v2_route"
         >:: test_b1_comment_neutrals_threshold_v2_route;
         "b1_program_name_does_not_route"
         >:: test_b1_program_name_does_not_route;
         "b1_flagship_line_form_fail_closed_all_names"
         >:: test_b1_flagship_line_form_fail_closed_all_names;
         "b1_require_tx_literal_mutation_fail_closed"
         >:: test_b1_require_tx_literal_mutation_fail_closed;
         "b1_plutus_span_ignores_comment_text"
         >:: test_b1_plutus_span_ignores_comment_text;
         "b1_string_literal_plutus_neutral"
         >:: test_b1_string_literal_plutus_neutral;
         "b2_site_namespace_cross_category"
         >:: test_b2_site_namespace_cross_category
       ]

let () = run_test_tt_main suite
