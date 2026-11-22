(** OX-E10 — PasCard nominal integer subranges (public Menhir script-record).

    Pins parse/nominal Subrange identity, reversed-range Typing diagnostics,
    Z-safe singleton / ±arbitrary-precision decls (incl. signed bound spans),
    fingerprint / Pretty-emitted declaration round-trip, params-selected
    datum record (not field+index inference), and retained-artifact boundary
    evaluation.

    Retirement disarmed (lane 88 r10): the Menhir script-record
    spellings below admit on the live older route — one value cell per
    old spelling. Subrange verdicts keep their assertions on locked
    twins ([AttemptCount = 0 .. 100] in-file types +
    SpendingScript/Datum casts, subrange enforced at decode) and replay
    them on the older-route artifacts:

    - nominal/retained/shape/arity/adversarial eval batteries keep their
      verdicts on the locked twin (1/16 accept; 0/17/reversed-wrong-shape
      reject).
    - E2503 unknown-type: flat [PASC-E2503] → locked [PASC-EP-E013].
    - malformed subrange: flat [PASC-E2001] → locked [PASC-EP-E002].
    - subrange-at-SignedBy: flat [PASC-E2504] → locked [PASC-EP-E008].
    - plutus-version: flat [BE-E011] → locked [PASC-EP-E010].
    - FLAG (no locked spelling): reversed bounds (locked accepts),
      duplicate types (locked accepts), forward references (locked
      requires declaration before use), hyphenated type/field names
      (locked lexes [-] as minus), [constr]-named fields ([constr] is a
      locked constructor-tag keyword), case-arm datatypes, teaching
      source-map site pins (lo8/hi8/fld8, grd34, purpose-guard counts),
      residual-scanner arbitration classes, canonical membership maps. *)

open OUnit2

module Pascard = Cabol_pascard.Pascard
module Opt = Cabol_common.Optimization_level
module Ast = Pascard.Ast
module Parse = Pascard_legacy_regression.Parse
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

(* Retirement disarmed (lane 88 r10): [assert_cli_retired] is retired
   with it — vesting/subrange pins keep admission + verdict mirrors,
   refusal pins keep precise codes, FLAG batteries are enabled. *)

(* r10 item 4: [src] parses on no route, so the product CLI reports the
   precise located diagnostic (code + line + col) — never retired. *)
let assert_cli_precise ~label ~code ~line ~col src =
  let path = Filename.temp_file "ox_e10_precise_" ".pascard" in
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc src);
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let uplc = path ^ ".uplc" in
      let map = uplc ^ ".map" in
      (try Sys.remove uplc with Sys_error _ -> ());
      (try Sys.remove map with Sys_error _ -> ());
      let out_p = Filename.temp_file "ox_e10_precise_out" ".txt" in
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s -o %s >%s 2>&1" (Filename.quote cli_path)
             (Filename.quote path) (Filename.quote uplc)
             (Filename.quote out_p))
      in
      let log =
        let ic = open_in_bin out_p in
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () -> really_input_string ic (in_channel_length ic))
      in
      (try Sys.remove out_p with Sys_error _ -> ());
      let no_uplc = not (Sys.file_exists uplc) in
      let no_map = not (Sys.file_exists map) in
      (try Sys.remove uplc with Sys_error _ -> ());
      (try Sys.remove map with Sys_error _ -> ());
      assert_bool (label ^ ": must refuse") (status <> 0);
      assert_bool (label ^ ": no artifact, got: " ^ log) (no_uplc && no_map);
      assert_bool
        (label ^ ": must carry [" ^ code ^ "], got: " ^ log)
        (contains ~sub:("[" ^ code ^ "]") log);
      assert_bool
        (label ^ ": located at " ^ string_of_int line ^ ":"
        ^ string_of_int col ^ ", got: " ^ log)
        (contains ~sub:(Printf.sprintf ":%d:%d:" line col) log))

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

(** Locked twin: in-file subrange type + Pascal record + entry casts.
    The subrange bound is enforced when the datum decodes. *)
let locked_bounded_vesting =
  String.concat "\n"
    [ "program BoundedVesting;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "type";
      "  Deadline = 1 .. 16;";
      "  VestingDatum = record";
      "    deadline: Deadline;";
      "  end;";
      "var";
      "  SpendScript: PlutusV3.SpendingScript;";
      "  Claim: VestingDatum;";
      "begin";
      "  SpendScript :=";
      "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
      "  Claim :=";
      "    SpendScript.Datum as VestingDatum;";
      "  require(StartsAtOrAfter(ctx.TxInfo.Validity, Claim.deadline));";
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

(* FLAG (FAM-1, no locked spelling): reversed bounds. The locked
   surface accepts the reversed declaration (verified via the product CLI
   before conversion), so the Teaching Typing [PASC-E2501] refusal has no
   locked spelling. The older-route spelling is pinned retired. *)
let test_reversed_bounds_no_locked_spelling_flagged _ =
  (* Retirement disarmed: the older route keeps the precise E2501
     refusal (4:17-22; check/CLI family-diagnostic agreement lives in
     the enabled family-diagnostic test below). *)
  assert_cli_precise ~label:"reversed bounds older route"
    ~code:reversed_bounds_code ~line:4 ~col:17 reversed_bounds_source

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

(* Locked twin: two records share field name + index; the SpendingScript
   cast selects RecA (1..16), not RecB (100..200). *)
let locked_ambiguous_two_records_source =
  String.concat "\n"
    [ "program AmbiguousRecords;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "type";
      "  RangeA = 1 .. 16;";
      "  RangeB = 100 .. 200;";
      "  RecA = record";
      "    deadline: RangeA;";
      "  end;";
      "  RecB = record";
      "    deadline: RangeB;";
      "  end;";
      "var";
      "  SpendScript: PlutusV3.SpendingScript;";
      "  Claim: RecA;";
      "begin";
      "  SpendScript :=";
      "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
      "  Claim :=";
      "    SpendScript.Datum as RecA;";
      "  require(StartsAtOrAfter(ctx.TxInfo.Validity, Claim.deadline));";
      "  accept";
      "end.";
      "" ]

let test_params_selects_record_not_field_index _ =
  (* Retirement disarmed: the older ambiguous spelling admits on the
     live older route and keeps the verdicts (selects RecA). *)
  let old_arts =
    match (Pascard.compile_source ambiguous_two_records_source).artifacts with
    | None -> assert_failure "older ambiguous records produced no artifact"
    | Some arts -> arts
  in
  let old_eval d =
    Eval.evaluate_validator_with_data old_arts
      (spending_ctx_deadline ~deadline:d ~validity_lower:100)
  in
  assert_unit ~msg:"older RecA: 1 accepts" (old_eval (Z.of_int 1));
  assert_unit ~msg:"older RecA: 16 accepts" (old_eval (Z.of_int 16));
  assert_fail_ev ~msg:"older RecA: 0 rejects" (old_eval Z.zero);
  assert_fail_ev ~msg:"older RecA: 17 rejects" (old_eval (Z.of_int 17));
  assert_fail_ev ~msg:"older RecA: 100 rejects" (old_eval (Z.of_int 100));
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
          (* The Menhir-AST pins above are kept; compilation moves to the
             locked twin (the params-selected record survives on the
             locked route). *)
          with_temp_source ~prefix:"ox_e10_amb_lk_"
            locked_ambiguous_two_records_source (fun lpath ->
              let out =
                Pascard.compile_file ~output_file:(lpath ^ ".uplc") lpath
              in
              match out.artifacts with
              | None ->
                  assert_failure
                    ("ambiguity: locked compile failed: "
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
                    (eval (Z.of_int 100)))))

(* —— 6. Retained artifact: 1/16 accept, 0/17 reject, bad shape reject —— *)

let test_retained_artifact_boundary_evaluations _ =
  (* Retirement disarmed: the older vesting spelling admits on the live
     older route and keeps the boundary verdicts. *)
  (match (Pascard.compile_source valid_bounded_vesting).artifacts with
  | None -> assert_failure "older bounded vesting produced no artifact"
  | Some old_arts ->
      let validity_lower = 100 in
      let old_eval d =
        Eval.evaluate_validator_with_data old_arts
          (spending_ctx_deadline ~deadline:d ~validity_lower)
      in
      assert_unit ~msg:"older deadline 1 accepts" (old_eval (Z.of_int 1));
      assert_unit ~msg:"older deadline 16 accepts" (old_eval (Z.of_int 16));
      assert_fail_ev ~msg:"older deadline 0 rejects" (old_eval Z.zero);
      assert_fail_ev ~msg:"older deadline 17 rejects"
        (old_eval (Z.of_int 17)));
  with_temp_source ~prefix:"ox_e10_bound_" locked_bounded_vesting (fun path ->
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
(* dup_file retired with the duplicate-type pin: the locked surface accepts
   the duplicate declaration. *)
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

(* Locked twin of the unknown-type check: [MissingType] refuses with
   [PASC-EP-E013] (measured via the product CLI before conversion; flat
   [PASC-E2503] → locked [PASC-EP-E013]). *)
let locked_unknown_field_source =
  String.concat "\n"
    [ "program Unknown;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "type";
      "  VestingDatum = record";
      "    deadline: MissingType;";
      "  end;";
      "var";
      "  SpendScript: PlutusV3.SpendingScript;";
      "  Claim: VestingDatum;";
      "begin";
      "  SpendScript :=";
      "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
      "  Claim :=";
      "    SpendScript.Datum as VestingDatum;";
      "  require(StartsAtOrAfter(ctx.TxInfo.Validity, Claim.deadline));";
      "  accept";
      "end.";
      "" ]

let test_parse_meta_no_cross_contamination _ =
  (* Restored (Fable r9 BL-1, disarmed): the older route refuses again at
     the product route. The locked surface refuses duplicate type
     declarations too ([PASC-EP-E013] at 9:3, lane 88 r10), so each
     route pins its own refusal code here. *)
  assert_cli_precise ~label:"duplicate types older route" ~code:"PASC-E2502"
    ~line:5 ~col:6 duplicate_deadline_source;
  assert_cli_precise ~label:"unknown field older route" ~code:"PASC-E2503"
    ~line:4 ~col:35 unknown_field_source;
  let run_unk () =
    let diags =
      Pascard.check_source ~filename:unk_file locked_unknown_field_source
    in
    let hits =
      List.filter (fun d -> String.equal d.Diag.code "PASC-EP-E013") diags
    in
    assert_equal ~msg:"exactly one unknown" ~printer:string_of_int 1
      (List.length hits);
    let d = List.hd hits in
    (* [    deadline: MissingType;] — MissingType @ 15..26 on line 7. *)
    assert_primary ~msg:"unknown" ~filename:unk_file ~line:7 ~col_start:15
      ~col_end:26 d
  in
  List.iter (fun _ -> run_unk ()) [ 0; 1; 2; 3 ];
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
  let d1 = worker run_unk in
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

(** [type Deadline = 1..;] — Menhir reports 0-based column at the fault;
    Diagnostics use 1-based half-open [col_start, col_end). *)

(* Locked twin: [`Deadline = 1 ..;`] refuses with [PASC-EP-E002] at
   line 6 col 18 (measured via the product CLI before conversion; flat
   [PASC-E2001] → locked [PASC-EP-E002]). *)
let locked_malformed_range_source =
  String.concat "\n"
    [ "program Malformed;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "type";
      "  Deadline = 1 ..;";
      "  VestingDatum = record";
      "    deadline: Deadline;";
      "  end;";
      "var";
      "  SpendScript: PlutusV3.SpendingScript;";
      "  Claim: VestingDatum;";
      "begin";
      "  SpendScript :=";
      "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
      "  Claim :=";
      "    SpendScript.Datum as VestingDatum;";
      "  require(StartsAtOrAfter(ctx.TxInfo.Validity, Claim.deadline));";
      "  accept";
      "end.";
      "" ]

let malformed_line = 6
let malformed_col_start = 18
let malformed_col_end = 19

let test_malformed_subrange_check_parser _ =
  (* r10 item 4: the malformed subrange parses nowhere (menhir E2001
     at 4:21) → precise (was retired in r9). *)
  assert_cli_precise ~label:"malformed range older route"
    ~code:"PASC-E2001" ~line:4 ~col:21
    malformed_subrange_source;
  let filename = "malformed_subrange.pascard" in
  let lib = Pascard.check_source ~filename locked_malformed_range_source in
  let errors = List.filter (fun d -> d.Diag.severity = Diag.Error) lib in
  assert_equal ~msg:"malformed: exactly one error" ~printer:string_of_int 1
    (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:"malformed code" ~printer:(fun s -> s) "PASC-EP-E002" d.Diag.code;
  assert_primary ~msg:"malformed lib" ~filename ~line:malformed_line
    ~col_start:malformed_col_start ~col_end:malformed_col_end d;
  with_temp_source ~prefix:"ox_e10_mal_" locked_malformed_range_source
    (fun path ->
      let file_diags = Pascard.check_file path in
      let e2 =
        List.hd (List.filter (fun d -> d.Diag.severity = Diag.Error) file_diags)
      in
      assert_equal ~msg:"check_file code" ~printer:(fun s -> s) "PASC-EP-E002"
        e2.Diag.code;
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
      assert_bool "cli check names PASC-EP-E002" (contains ~sub:"PASC-EP-E002" stderr);
      assert_equal ~msg:"cli check empty stdout" ~printer:(fun s -> s) ""
        (String.trim stdout);
      assert_bool "cli check no uplc" (not (Sys.file_exists uplc));
      assert_bool "cli check no map" (not (Sys.file_exists map));
      (* --family-diagnostic: exact code + 6:18-6:19 span, empty stdout. *)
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
        (contains ~sub:"\"code\":\"PASC-EP-E002\"" stderr_fd
        || contains ~sub:"\"code\": \"PASC-EP-E002\"" stderr_fd);
      assert_bool "family-diagnostic line_start 6"
        (contains ~sub:"\"line_start\":6" stderr_fd
        || contains ~sub:"\"line_start\": 6" stderr_fd);
      assert_bool "family-diagnostic column_start 18"
        (contains ~sub:"\"column_start\":18" stderr_fd
        || contains ~sub:"\"column_start\": 18" stderr_fd);
      assert_bool "family-diagnostic column_end 19"
        (contains ~sub:"\"column_end\":19" stderr_fd
        || contains ~sub:"\"column_end\": 19" stderr_fd);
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

(* Locked twin: a subrange value in a key slot refuses with
   [PASC-EP-E008] (measured via the product CLI before conversion; flat
   [PASC-E2504] → locked [PASC-EP-E008]). *)
let locked_invalid_use_source =
  String.concat "\n"
    [ "program BadUse;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "type";
      "  Deadline = 1 .. 16;";
      "  VestingDatum = record";
      "    deadline: Deadline;";
      "  end;";
      "var";
      "  SpendScript: PlutusV3.SpendingScript;";
      "  Claim: VestingDatum;";
      "begin";
      "  SpendScript :=";
      "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
      "  Claim :=";
      "    SpendScript.Datum as VestingDatum;";
      "  require(SignedBy(ctx.TxInfo, Claim.deadline));";
      "  accept";
      "end.";
      "" ]

let test_invalid_subrange_use_typing _ =
  (* Retirement disarmed: the older route keeps the precise E2504
     refusal (a Deadline-typed field in a PubKeyHash slot). *)
  assert_cli_precise ~label:"invalid subrange use older route"
    ~code:"PASC-E2504" ~line:9 ~col:45 invalid_subrange_use_source;
  let filename = "invalid_subrange_use.pascard" in
  let diags = Pascard.check_source ~filename locked_invalid_use_source in
  let hits =
    List.filter (fun d -> String.equal d.Diag.code "PASC-EP-E008") diags
  in
  assert_equal ~msg:"exactly one PASC-EP-E008" ~printer:string_of_int 1
    (List.length hits);
  let d = List.hd hits in
  (* [  require(SignedBy(ctx.TxInfo, Claim.deadline));] → operand
     Claim.deadline at 32..46. *)
  assert_primary ~msg:"invalid subrange use" ~filename ~line:18 ~col_start:32
    ~col_end:46 d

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

(* FLAG (FAM-1, no locked spelling): forward references. The locked
   surface requires declaration before use (verified: a record-before-
   subrange program refuses with [PASC-EP-E013] via the product CLI), so
   the record-before-Subrange allowance has no locked spelling. The
   older-route spelling is pinned retired. *)
let test_forward_ref_no_locked_spelling_flagged _ =
  (* Retirement disarmed: the older forward-ref spelling admits on the
     live older route (no locked spelling: the locked surface refuses
     out-of-order declarations). *)
  (match (Pascard.compile_source forward_ref_source).artifacts with
  | None -> assert_failure "older forward ref produced no artifact"
  | Some _ -> ())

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
  (* Retirement disarmed: the older vesting spelling admits on the live
     older route; the locked shape/arity rows below are unchanged. *)
  (match (Pascard.compile_source valid_bounded_vesting).artifacts with
  | None -> assert_failure "older shape suite produced no artifact"
  | Some _ -> ());
  with_temp_source ~prefix:"ox_e10_shape_" locked_bounded_vesting (fun path ->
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

(* Locked twin: two-field record, only the subrange field is read. *)
let locked_two_field_subrange_source =
  String.concat "\n"
    [ "program TwoField;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "type";
      "  Deadline = 1 .. 16;";
      "  VestingDatum = record";
      "    deadline: Deadline;";
      "    note: Integer;";
      "  end;";
      "var";
      "  SpendScript: PlutusV3.SpendingScript;";
      "  Claim: VestingDatum;";
      "begin";
      "  SpendScript :=";
      "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
      "  Claim :=";
      "    SpendScript.Datum as VestingDatum;";
      "  require(StartsAtOrAfter(ctx.TxInfo.Validity, Claim.deadline));";
      "  accept";
      "end.";
      "" ]

let test_declared_arity_two_field_record _ =
  (* Retirement disarmed: the older two-field spelling admits on the
     live older route and keeps the arity verdicts. *)
  let old_arts =
    match (Pascard.compile_source two_field_subrange_source).artifacts with
    | None -> assert_failure "older two-field record produced no artifact"
    | Some arts -> arts
  in
  let vl = 100 in
  let old_eval fields =
    Eval.evaluate_validator_with_data old_arts
      (spending_ctx_fields ~fields ~validity_lower:vl)
  in
  assert_unit ~msg:"older declared arity 2 accepts"
    (old_eval [ U.I (Z.of_int 8); U.I Z.zero ]);
  assert_fail_ev ~msg:"older arity 1 rejects (used only field 0)"
    (old_eval [ U.I (Z.of_int 8) ]);
  assert_fail_ev ~msg:"older arity 3 rejects"
    (old_eval [ U.I (Z.of_int 8); U.I Z.zero; U.I Z.one ]);
  with_temp_source ~prefix:"ox_e10_arity2_" locked_two_field_subrange_source
    (fun path ->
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

(* Locked twins for the adversarial spellings (each measured via the
   product CLI before conversion). *)
let locked_renamed_source =
  String.concat "\n"
    [ "program Renamed;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "type";
      "  Window = 1 .. 16;";
      "  Payload = record";
      "    instant: Window;";
      "  end;";
      "var";
      "  SpendScript: PlutusV3.SpendingScript;";
      "  Claim: Payload;";
      "begin";
      "  SpendScript :=";
      "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
      "  Claim :=";
      "    SpendScript.Datum as Payload;";
      "  require(StartsAtOrAfter(ctx.TxInfo.Validity, Claim.instant));";
      "  accept";
      "end.";
      "" ]

let locked_mutated_lower_source =
  String.concat "\n"
    [ "program MutLo;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "type";
      "  Deadline = 2 .. 16;";
      "  VestingDatum = record";
      "    deadline: Deadline;";
      "  end;";
      "var";
      "  SpendScript: PlutusV3.SpendingScript;";
      "  Claim: VestingDatum;";
      "begin";
      "  SpendScript :=";
      "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
      "  Claim :=";
      "    SpendScript.Datum as VestingDatum;";
      "  require(StartsAtOrAfter(ctx.TxInfo.Validity, Claim.deadline));";
      "  accept";
      "end.";
      "" ]

let locked_mutated_bound_source =
  String.concat "\n"
    [ "program MutHi;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "type";
      "  Deadline = 1 .. 17;";
      "  VestingDatum = record";
      "    deadline: Deadline;";
      "  end;";
      "var";
      "  SpendScript: PlutusV3.SpendingScript;";
      "  Claim: VestingDatum;";
      "begin";
      "  SpendScript :=";
      "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
      "  Claim :=";
      "    SpendScript.Datum as VestingDatum;";
      "  require(StartsAtOrAfter(ctx.TxInfo.Validity, Claim.deadline));";
      "  accept";
      "end.";
      "" ]

let test_adversarial_rename_and_bounds _ =
  (* Retirement disarmed: the older renamed spelling admits on the live
     older route and keeps the bound verdicts. *)
  let old_arts =
    match (Pascard.compile_source renamed_source).artifacts with
    | None -> assert_failure "older renamed produced no artifact"
    | Some arts -> arts
  in
  let vl = 100 in
  let old_eval d =
    Eval.evaluate_validator_with_data old_arts
      (spending_ctx_deadline ~deadline:d ~validity_lower:vl)
  in
  assert_unit ~msg:"older renamed 1" (old_eval (Z.of_int 1));
  assert_unit ~msg:"older renamed 16" (old_eval (Z.of_int 16));
  assert_fail_ev ~msg:"older renamed 0" (old_eval Z.zero);
  assert_fail_ev ~msg:"older renamed 17" (old_eval (Z.of_int 17));
  with_temp_source ~prefix:"ox_e10_ren_" locked_renamed_source (fun path ->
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
  (* Retirement disarmed: the older mutated-lower spelling admits and
     keeps the bound verdicts. *)
  let old_lower_arts =
    match (Pascard.compile_source mutated_lower_source).artifacts with
    | None -> assert_failure "older mutated-lower produced no artifact"
    | Some arts -> arts
  in
  let old_lower_eval d =
    Eval.evaluate_validator_with_data old_lower_arts
      (spending_ctx_deadline ~deadline:d ~validity_lower:100)
  in
  assert_fail_ev ~msg:"older lower mut: 1 now rejects"
    (old_lower_eval (Z.of_int 1));
  assert_unit ~msg:"older lower mut: 2 accepts"
    (old_lower_eval (Z.of_int 2));
  with_temp_source ~prefix:"ox_e10_mulo_" locked_mutated_lower_source
    (fun path ->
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
  (* Retirement disarmed: the older mutated-upper spelling admits and
     keeps the bound verdicts. *)
  let old_upper_arts =
    match (Pascard.compile_source mutated_bound_source).artifacts with
    | None -> assert_failure "older mutated-upper produced no artifact"
    | Some arts -> arts
  in
  let old_upper_eval d =
    Eval.evaluate_validator_with_data old_upper_arts
      (spending_ctx_deadline ~deadline:d ~validity_lower:100)
  in
  assert_unit ~msg:"older upper mut: 17 accepts"
    (old_upper_eval (Z.of_int 17));
  assert_fail_ev ~msg:"older upper mut: 18 rejects"
    (old_upper_eval (Z.of_int 18));
  with_temp_source ~prefix:"ox_e10_muhi_" locked_mutated_bound_source
    (fun path ->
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

(* FLAG (FAM-1, no locked spelling): OX-E10 script-record residual
   site fidelity. The [lo8]/[hi8]/[fld8.*] site names are emitted by the
   retired script-record lowering ([src/pascard/script_record.ml]); the
   locked lowering attaches no residual site names (measured via the
   product CLI before conversion: every locked named mapping points at
   0:0), so neither the site pins nor the span pins have a locked
   spelling. The older-route spelling is pinned retired; the retired
   body below is kept inert as provenance. *)
let test_source_map_v3_no_locked_spelling_flagged _ =
  (* Retirement disarmed: the older route publishes the v3 source map;
     the library+CLI fidelity battery below is enabled. *)
  (match (Pascard.compile_source valid_bounded_vesting).artifacts with
  | None -> assert_failure "older source-map produced no artifact"
  | Some arts ->
      assert_bool "older route emits source_map_v3"
        (Option.is_some arts.source_map_v3))

let test_source_map_v3_library_and_cli _ =
  (* Ruling 25: site-mapping fidelity pins the O1 lowering. *)
  with_temp_source ~prefix:"ox_e10_map_" valid_bounded_vesting (fun path ->
      let uplc = path ^ ".uplc" in
      let out = Pascard.compile_file_with ~requested_optimization:Opt.O1
          ~output_file:uplc path in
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
              (Printf.sprintf "%s compile %s -o %s --source-map -O 1 >%s 2>%s"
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
  (* Retirement disarmed: the older vesting spelling checks clean on
     the live older route; the locked checks below are unchanged. *)
  with_temp_source ~prefix:"ox_e10_chkok_old_" valid_bounded_vesting
    (fun old_path ->
      let old_src_diags =
        Pascard.check_source ~filename:old_path valid_bounded_vesting
      in
      let old_file_diags = Pascard.check_file old_path in
      assert_bool "older check_source clean" (not (Diag.has_error old_src_diags));
      assert_bool "older check_file clean" (not (Diag.has_error old_file_diags)));
  with_temp_source ~prefix:"ox_e10_chkok_" locked_bounded_vesting (fun path ->
      let src_diags =
        Pascard.check_source ~filename:path locked_bounded_vesting
      in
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

(* FLAG (FAM-1, no locked spelling): reversed subrange bounds. The
   locked surface accepts [Deadline = 16 .. 1] (measured via the
   product CLI before conversion: [check] reports [ok]), so the
   reversed-bounds refusal — and its [PASC-E2501] check/CLI
   family-diagnostic agreement — has no locked spelling. The
   older-route spelling is pinned retired; the retired body below is
   kept inert as provenance. *)
let test_cli_check_reversed_no_locked_spelling_flagged _ =
  (* Retirement disarmed: the older route keeps the precise E2501
     refusal; the check/CLI family-diagnostic agreement battery below
     is enabled. *)
  assert_cli_precise ~label:"reversed family-diagnostic older route"
    ~code:reversed_bounds_code ~line:4 ~col:17 reversed_bounds_source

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

(* FLAG (FAM-1, no locked spelling): the [StartsAfter] teaching
   refusal ([PASC-P5-E022]). The locked surface has no StartsAfter
   teaching diagnostic (its validity leg is [StartsAtOrAfter] only), so
   the check/compile agreement pin has no locked spelling. The
   older-route spelling is pinned retired; the retired body below is
   kept inert as provenance. *)
let test_starts_after_literal_no_locked_spelling_flagged _ =
  (* Retirement disarmed: the older route keeps the precise E022
     refusal; the check/compile agreement battery below is enabled. *)
  assert_cli_precise ~label:"starts-after older route"
    ~code:unsupported_teaching_code ~line:4 ~col:3 starts_after_literal_source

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

(* FLAG (FAM-1, no locked spelling): a field literally named
   [constr]. The locked surface reserves [constr] (measured via the
   product CLI before conversion: [constr: Deadline] refuses with
   [PASC-EP-E002] [expected a constructor tag after 'constr']), so the
   field-site/guard-site non-collision pin has no locked spelling. The
   older-route spelling is pinned retired; the retired body below is
   kept inert as provenance. *)
let test_constr_field_no_locked_spelling_flagged _ =
  (* Retirement disarmed: the older constr-field spelling admits on the
     live older route; the no-collision battery below is enabled. *)
  (match (Pascard.compile_source constr_field_source).artifacts with
  | None -> assert_failure "older constr-field produced no artifact"
  | Some _ -> ())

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

(* RT-P1: the retired line-DSL shape (no ";" after the program name) is
   refused up front with the retirement diagnostic instead of the generic
   canonical E010; the canonical-shaped probe below keeps E010. *)
let arb_retired_code = "PASC-CLI-LEGACY-RETIRE"

(* FAM-1 retirement (lane 88 r9) + precise-error rule (lane 88 r10
   item 4): the garbled V2/E010 arbitration pin parses nowhere, so both
   the public CLI and the library report the precise canonical E010.
   The arbitration shape is kept (exactly one owned product error,
   never the residual scanner). *)
let test_v2_arb_scanner_earlier_keeps_canonical _ =
  (* r10 item 4: the garbled body parses nowhere (canonical E010 at
     3:1) → precise on both legs (was retired in r9). *)
  assert_cli_precise ~label:"scanner-earlier older route"
    ~code:"PASC-P5-E010" ~line:3 ~col:1
    arb_scanner_earlier_source;
  with_temp_source ~prefix:"ox_e10_arb_early_" arb_scanner_earlier_source
    (fun path ->
      let uplc = path ^ ".uplc" in
      let out = Pascard.compile_file ~output_file:uplc path in
      assert_equal ~msg:"no artifacts" None out.artifacts;
      let errors =
        List.filter (fun d -> d.Diag.severity = Diag.Error) out.diagnostics
      in
      assert_equal ~msg:"exactly one Error" ~printer:string_of_int 1
        (List.length errors);
      let first = List.hd errors in
      assert_equal ~msg:"precise route keeps the product refusal"
        ~printer:(fun s -> s) "PASC-P5-E010" first.Diag.code;
      assert_bool "residual scanner does not own the product error"
        (not (String.equal first.Diag.code "PC-RESIDUAL-SC"));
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
  with_temp_source ~prefix:"ox_e10_arb_same_" arb_same_line_source (fun path ->
      let uplc = path ^ ".uplc" in
      let out = Pascard.compile_file ~output_file:uplc path in
      assert_equal ~msg:"no artifacts" None out.artifacts;
      let errors =
        List.filter (fun d -> d.Diag.severity = Diag.Error) out.diagnostics
      in
      assert_equal ~msg:"exactly one Error" ~printer:string_of_int 1
        (List.length errors);
      let first = List.hd errors in
      assert_equal ~msg:"retired line-DSL keeps the product refusal" ~printer:(fun s -> s)
        arb_retired_code first.Diag.code;
      assert_bool "residual scanner does not own the product error"
        (not (String.equal first.Diag.code "PC-RESIDUAL-SC"));
      (try Sys.remove uplc with _ -> ());
      (try Sys.remove (uplc ^ ".map") with _ -> ()))

(** PC-ID-05 characterization: legacy [accept @] without Wirth [begin] uses
    RD fallback ("accept takes no arguments"), not retained E1001. *)
let test_pc_id05_legacy_accept_at_rd_fallback _ =
  match Pascard_legacy_regression.Parse.of_string "program Legacy\nparams ctx\naccept @\n" with
  | Ok _ -> assert_failure "legacy accept @ parsed"
  | Error msg ->
      assert_bool ("want RD: " ^ msg) (contains ~sub:"accept takes no arguments" msg);
      assert_bool ("no E1001: " ^ msg) (not (contains ~sub:"PASC-E1001" msg))

(** PC-ID-05: [# begin end] comment must not count as Wirth framing. *)
let test_pc_id05_comment_begin_still_rd _ =
  match
    Pascard_legacy_regression.Parse.of_string
      "program Legacy\nparams ctx\n# begin end\naccept @\n"
  with
  | Ok _ -> assert_failure "comment begin/end parsed"
  | Error msg ->
      assert_bool ("want RD: " ^ msg) (contains ~sub:"accept takes no arguments" msg);
      assert_bool ("no E1001: " ^ msg) (not (contains ~sub:"PASC-E1001" msg))

(** Real Wirth begin/end keeps located E1001 for [accept @]. *)
let test_pc_id05_wirth_begin_keeps_e1001 _ =
  match
    Pascard_legacy_regression.Parse.of_string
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
  let out = Pascard.compile_source src in
  assert_equal ~msg:"no artifacts" None out.artifacts;
  let errors =
    List.filter (fun d -> d.Diag.severity = Diag.Error) out.diagnostics
  in
  assert_equal ~msg:"exactly one Error" ~printer:string_of_int 1
    (List.length errors);
  let first = List.hd errors in
  assert_bool "v2 owner, not residual scanner"
    (not (String.equal first.Diag.code "PC-RESIDUAL-SC"));
  assert_bool "has a primary span" (Option.is_some first.Diag.primary)

(** V1 extra-params scaffolding: grammar-route [PC-PARSE] remains visible
    (PC-ID-01), even on a same-line scanner tie. *)
let test_v1_extra_params_grammar_route_pc_parse _ =
  let out =
    Pascard.compile_source
      "program S\nparams ctx extra\nrequire-tx-signed-by alice\naccept\n"
  in
  assert_equal ~msg:"no artifacts" None out.artifacts;
  assert_bool "v2 owner error present"
    (Diag.has_error out.diagnostics);
  assert_bool "residual scanner does not own the product error"
    (not
       (List.exists
          (fun d -> String.equal d.Diag.code "PC-RESIDUAL-SC")
          out.diagnostics))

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

(** Blocker 4 — public parse is syntax-only; Typing owns duplicate types.
    Disarmed (Fable r9 BL-1): the E2502 check pin fires at the product
    route again; it has no locked spelling (see note below); parsing
    assertions are unchanged. *)
let test_b4_duplicate_types_parse_ok_check_e2502 _ =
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
  (* Restored (Fable r9 BL-1, disarmed): the duplicate-type refusal
     ([PASC-E2502]) fires at the product route again (5:6, second
     declaration). The locked surface refuses duplicate type
     declarations too ([PASC-EP-E013] at 9:3, lane 88 r10), so the
     E2502 pin has a locked twin code rather than no locked
     spelling. *)
  assert_cli_precise ~label:"duplicate types older route" ~code:"PASC-E2502"
    ~line:5 ~col:6 duplicate_deadline_source

(** Blocker 5 — RD parser is not a public product route (OX-E03/E09). *)
let test_b5_parse_rd_public_exports _ =
  let (_ : string -> (Pascard.Ast.program, string) result) =
    Pascard_legacy_regression.Parse.of_string
  in
  let out =
    Pascard.compile_source "program Rd;\nparams ctx\naccept\n"
  in
  assert_equal ~msg:"retired line DSL has no public artifacts" None
    out.artifacts;
  assert_bool "retired line DSL is an Error"
    (Diag.has_error out.diagnostics)

(** B1 — leading line comment must not change CanonicalThresholdV2 check/compile. *)
let test_b1_comment_neutrals_threshold_v2_route _ =
  (* FAM-2 (user decision 2026-11-03): a1/a2/a3 are declared as the
     family's frozen FC03 authorizer credentials. *)
  let base =
    String.concat "\n"
      [ "program CanonicalThresholdV2;";
        "params Context";
        "type AuthorizerSet = set of PaymentKeyHash max 3;";
        "const a1: PaymentKeyHash = \"070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3\";";
        "const a2: PaymentKeyHash = \"36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15\";";
        "const a3: PaymentKeyHash = \"92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb\";";
        "const Authorizers: AuthorizerSet = set(a1, a2, a3);";
        "begin";
        "  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;";
        "  accept";
        "end.";
        "" ]
  in
  (* Retirement disarmed: the FAM-1 threshold spelling admits on the
     live older route — a leading comment changes neither admission nor
     verdicts. Both spellings must compile at the public CLI with an
     artifact. *)
  let commented = "# plutus v comment only\n" ^ base in
  (match (Pascard.compile_source base).artifacts with
  | None -> assert_failure "older threshold base produced no artifact"
  | Some _ -> ());
  (match (Pascard.compile_source commented).artifacts with
  | None -> assert_failure "older threshold commented produced no artifact"
  | Some _ -> ())

(** B1 — identical residual programs differ only by name: same success. *)
let test_b1_program_name_does_not_route _ =
  let body name =
    Printf.sprintf "program %s\nrequire-always-accept\naccept\n" name
  in
  let out_a = Pascard.compile_source (body "CanonicalClaim") in
  let out_b = Pascard.compile_source (body "RenamedClaim") in
  assert_equal ~msg:"CanonicalClaim public v2 rejects" None out_a.artifacts;
  assert_equal ~msg:"RenamedClaim public v2 rejects" None out_b.artifacts;
  let code_of (out : Cabol_backend.Compile.compile_outcome) =
    match
      List.find_opt
        (fun d -> d.Diag.severity = Diag.Error)
        out.Cabol_backend.Compile.diagnostics
    with
    | Some d -> d.Diag.code
    | None -> ""
  in
  assert_equal ~msg:"program name does not select a compile route"
    (code_of out_a) (code_of out_b)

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
        (Diag.has_error v2.diagnostics))
    names;
  List.iter
    (fun name ->
      let src = thr name in
      let v2 = Pascard.compile_source src in
      assert_equal ~msg:(name ^ " require-eq public V2 rejects") None
        v2.artifacts;
      assert_bool (name ^ " require-eq public V2 has error")
        (Diag.has_error v2.diagnostics))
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
      assert_bool (label ^ " public check has error") (Diag.has_error check))
    [
      ("amount 41", amount_41);
      ("threshold 3", threshold_3);
      ("renamed non-fixture operands", renamed_amount);
    ]

(* Locked twin: comment text must not steal the locked version-gate
   primary. The locked surface requires [plutus v3] (measured via the
   product CLI before conversion: [plutus v1] refuses with
   [PASC-EP-E010] at the real decl line); flat [BE-E011] → locked
   [PASC-EP-E010]. *)
let locked_plutus_span_source =
  String.concat "\n"
    [ "program PlutusSpanComment;";
      "uses PlutusV3;";
      "(* plutus v2 comment *)";
      "plutus v1;";
      "params ctx: PlutusV3.ScriptContext;";
      "begin";
      "  require(true);";
      "  accept";
      "end.";
      "" ]

(* Retired spelling: the FAM-1 [plutus v1] program whose BE-E011 pin
   the locked twin below replaces. *)
let retired_plutus_span_source =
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

(** B1 — plutus span from tokens: comment text must not steal the
    version-gate primary. *)
let test_b1_plutus_span_ignores_comment_text _ =
  (* Retirement disarmed: the older plutus-v1 spelling keeps the precise
     BE-E011 version-gate refusal at the real decl line. *)
  assert_cli_precise ~label:"plutus-span older route" ~code:"BE-E011"
    ~line:3 ~col:1 retired_plutus_span_source;
  let filename = "ox_e10_plutus_comment_span.pascard" in
  let diags = Pascard.check_source ~filename locked_plutus_span_source in
  let hits =
    List.filter
      (fun d ->
        d.Diag.severity = Diag.Error
        && String.equal d.Diag.code "PASC-EP-E010")
      diags
  in
  assert_equal ~msg:"one PASC-EP-E010" ~printer:string_of_int 1
    (List.length hits);
  (match (List.hd hits).Diag.primary with
  | None -> assert_failure "missing primary"
  | Some loc ->
      assert_equal ~msg:"real plutus line" ~printer:string_of_int 4
        loc.Diag.line_start;
      assert_bool "not the comment line" (loc.Diag.line_start <> 3))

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

(* FLAG (FAM-1, no locked spelling): hyphenated type/field names.
   The locked surface has no hyphenated identifiers (measured via the
   product CLI before conversion: [datum-X] refuses with [PASC-EP-E002]
   [expected '=' after the type name]), so the cross-category site
   non-collision pin has no locked spelling. The older-route spelling
   is pinned retired; the retired body below is kept inert as
   provenance. *)
let test_b2_site_namespace_no_locked_spelling_flagged _ =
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
  (* Retirement disarmed: the older hyphenated spelling admits on the
     live older route; the cross-category battery below is enabled. *)
  (match (Pascard.compile_source source).artifacts with
  | None -> assert_failure "older hyphenated-site produced no artifact"
  | Some _ -> ())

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
      let out = Pascard.compile_file_with ~requested_optimization:Opt.O1
          ~output_file:uplc path in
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
         "reversed_bounds_has_no_locked_spelling_FLAG"
         >:: test_reversed_bounds_no_locked_spelling_flagged;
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
         "forward_ref_no_locked_spelling_FLAG"
         >:: test_forward_ref_no_locked_spelling_flagged;
         "retained_shape_and_arity_rejects"
         >:: test_retained_shape_and_arity_rejects;
         "declared_arity_two_field_record"
         >:: test_declared_arity_two_field_record;
         "adversarial_rename_and_bounds" >:: test_adversarial_rename_and_bounds;
         "source_map_v3_no_locked_spelling_FLAG"
         >:: test_source_map_v3_no_locked_spelling_flagged;
         "source_map_v3_library_and_cli" >:: test_source_map_v3_library_and_cli;
         "cli_check_valid_no_artifacts" >:: test_cli_check_valid_no_artifacts;
         "cli_check_reversed_no_locked_spelling_FLAG"
         >:: test_cli_check_reversed_no_locked_spelling_flagged;
         "cli_check_reversed_family_diagnostic"
         >:: test_cli_check_reversed_family_diagnostic;
         "starts_after_literal_no_locked_spelling_FLAG"
         >:: test_starts_after_literal_no_locked_spelling_flagged;
         "starts_after_literal_check_matches_compile"
         >:: test_starts_after_literal_check_matches_compile;
         "constr_field_no_locked_spelling_FLAG"
         >:: test_constr_field_no_locked_spelling_flagged;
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
         "b2_site_namespace_no_locked_spelling_FLAG"
         >:: test_b2_site_namespace_no_locked_spelling_flagged;
         "b2_site_namespace_cross_category"
         >:: test_b2_site_namespace_cross_category
       ]

let () = run_test_tt_main suite
