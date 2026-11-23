(** Datum-bound vesting: one compiled artifact, every agreement.

    The beneficiary and the deadline are read from the Spending datum at run
    time, so the SAME artifact must decide differently for different datums.
    Compiling once and evaluating many contexts is the whole point: a
    constant-folding frontend that baked the beneficiary in would pass a
    recompile-per-case test while keeping the defect this route removes. *)

open OUnit2
open Cabol_karda

module M = Karda.Surface
module Eval = Cabol_backend.Eval_reference
module Fixture = Cabol_kernel.Sc_fixture

let path = "karda-datum-vesting.karda"

let source =
  "signed: datum`beneficiary in tx`signatories\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   ok: signed & unlocked\n\
   require[\"vesting claim failed\"] ok"

let primary_line diagnostic =
  match diagnostic.Cabol_backend.Diagnostic.primary with
  | Some loc -> Some loc.line_start
  | None -> None

let first_diagnostic (outcome : Cabol_backend.Compile.compile_outcome) =
  if !Surface.retirement_enabled then (

    match outcome.diagnostics with
    | diagnostic :: _ -> diagnostic
    | [] -> assert_failure "expected a diagnostic"

  (* Substring search with the honest boundary: running off the end means NOT
     found. The previous version returned true at the boundary, so every
     `contains needle message` assertion below passed even when the needle was
     absent -- the needle checks were vacuous. Written so they can fail. *)
  ) else (

    match outcome.diagnostics with
    | diagnostic :: _ -> diagnostic
    | [] -> assert_failure "expected a diagnostic"

  (* Substring search with the honest boundary: running off the end means NOT
      found. The previous version returned true at the boundary, so every
      `contains needle message` assertion below passed even when the needle was
      absent -- the needle checks were vacuous. Written so they can fail. *)
  )

let contains needle haystack =
  if !Surface.retirement_enabled then (

    let n = String.length needle in
    let nh = String.length haystack in
    let rec loop i =
      if i + n > nh then false
      else String.sub haystack i n = needle || loop (i + 1)
    in
    n = 0 || loop 0
  ) else (

    let n = String.length needle in
    let nh = String.length haystack in
    let rec loop i =
      if i + n > nh then false
      else String.sub haystack i n = needle || loop (i + 1)
    in
    n = 0 || loop 0
  )


(** FAM-1: the sources below drive the retired canonical array route, so
    each now refuses with KARD-SURFACE-RETIRED naming that shape. *)
let expect_retired src ~needle ~line =
  if !Surface.retirement_enabled then (

    match M.compile_located ~path src with
    | { artifacts = Some _; _ } ->
        assert_failure "retired route unexpectedly compiled"
    | outcome ->
        let diagnostic = first_diagnostic outcome in
        assert_equal ~msg:"code" ~printer:(fun s -> s)
          "KARD-SURFACE-RETIRED" diagnostic.code;
        assert_bool "message names the retired route"
          (contains needle diagnostic.message);
        assert_equal ~msg:"located on the right line"
          ~printer:(function Some l -> string_of_int l | None -> "none")
          (Some line)
          (primary_line diagnostic)
  ) else (

    (* Retirement OFF: the older route runs as on main — it never reports
       KARD-SURFACE-RETIRED. Callers with main counterparts pin the exact
       legacy behaviour in their own OFF branches; this generic pin covers
       the lane-new callers. *)
    match M.compile_located ~path src with
    | { diagnostics; _ } ->
        List.iter
          (fun diagnostic ->
            assert_bool
              ("older route must not retire with retirement OFF, got: "
             ^ Cabol_backend.Diagnostic.to_string diagnostic)
              (diagnostic.code <> "KARD-SURFACE-RETIRED"))
          diagnostics
  )

(** FAM-1 note: the per-datum eval contexts that drove the retired
    route are gone; the source above is what the refusal assertions pin. *)

(** The source parses and the serializer reproduces it exactly, so the
    membership-with-datum-needle spelling is a first-class expression, not a
    special case smuggled through the parser. *)
let test_parse_and_pretty_round_trip _ =
  match Karda.Syntax.parse source with
  | Error error ->
      assert_failure (Karda.Syntax.string_of_parse_error error)
  | Ok program ->
      assert_equal ~printer:(fun s -> s) source (Karda.Syntax.pretty program)

(** The artifact is a residual program that takes its context as data: no
    beneficiary or deadline appears as a constant. *)
let artifacts_of (outcome : Cabol_backend.Compile.compile_outcome) =
  match outcome.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        ("compile produced no artifacts: "
         ^ String.concat "; "
             (List.map Cabol_backend.Diagnostic.to_string
                outcome.diagnostics))

(* Compile exactly once; every case below evaluates this artifact. *)

let compiled () = artifacts_of (M.compile_located ~path source)

let test_artifact_is_residual _ =
  if !Surface.retirement_enabled then (

    expect_retired source ~needle:"retired canonical array route" ~line:1
  ) else (

    let arts = compiled () in
    assert_bool "artifact stamped residual"
      (arts.Cabol_backend.Backend_artifacts.residual_mode
       = Some Cabol_backend.Backend_artifacts.Residual);
    assert_bool "uplc text present" (String.length arts.uplc_text > 0)
  )


let vesting_context ~beneficiary ~deadline ~signatories ~validity_lower =
  Fixture.to_script_context_data ~signatories ~validity_lower
    (Fixture.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = deadline; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = beneficiary })

let accepts arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  assert_bool
    (Printf.sprintf "expected accept, got: %s" (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let rejects arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  assert_bool
    (Printf.sprintf "expected reject, got: %s" (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

(** The source parses and the serializer reproduces it exactly, so the
    membership-with-datum-needle spelling is a first-class expression, not a
    special case smuggled through the parser. *)

let test_one_artifact_many_datums _ =
  if !Surface.retirement_enabled then (

    expect_retired source ~needle:"retired canonical array route" ~line:1
  ) else (

    let arts = compiled () in
    (* ben's agreement, ben signs: accept. *)
    accepts arts
      (vesting_context ~beneficiary:"ben" ~deadline:1000
         ~signatories:[ "ben" ] ~validity_lower:2000);
    (* The datum now names cust while ben still signs: the same artifact must
       reject, which a baked-in "ben" could not do. *)
    rejects arts
      (vesting_context ~beneficiary:"cust" ~deadline:1000
         ~signatories:[ "ben" ] ~validity_lower:2000);
    (* cust's agreement, cust signs: accept. *)
    accepts arts
      (vesting_context ~beneficiary:"cust" ~deadline:1000
         ~signatories:[ "cust" ] ~validity_lower:2000);
    (* The deadline is read the same way: raising it in the datum makes the
       same transaction too early, and a later one accepts. *)
    rejects arts
      (vesting_context ~beneficiary:"ben" ~deadline:5000
         ~signatories:[ "ben" ] ~validity_lower:2000);
    accepts arts
      (vesting_context ~beneficiary:"ben" ~deadline:5000
         ~signatories:[ "ben" ] ~validity_lower:5000);
    (* An unsigned beneficiary rejects even when the deadline is met. *)
    rejects arts
      (vesting_context ~beneficiary:"ben" ~deadline:1000
         ~signatories:[ "other" ] ~validity_lower:2000)
  )


(** The datum walk is the V3 Spending one, so a Minting context has no datum
    to read and must fail closed through the S-02 purpose gate. *)
let test_minting_context_rejects _ =
  if !Surface.retirement_enabled then (

    expect_retired source ~needle:"retired canonical array route" ~line:1
  ) else (

    let arts = compiled () in
    rejects arts
      (Fixture.to_script_context_data ~signatories:[ "ben" ] ~validity_lower:2000
         (Fixture.Minting
            { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
              lovelace_need = 0 }))
  )


(** A datum field the checker cannot bind (not a signatories needle and not
    a validity bound) is refused where it is written, not silently dropped
    as Constr 0 field 0. GEN-2 makes [datum.<name> in tx.signatories] a
    legal signer field, so the fail-closed case is a standalone projection. *)
let expect_diagnostic src ~code ~needle ~line =
  match M.compile_located ~path src with
  | { artifacts = Some _; _ } ->
      assert_failure (code ^ " source unexpectedly compiled")
  | outcome ->
      let diagnostic = first_diagnostic outcome in
      assert_equal ~msg:"code" ~printer:(fun s -> s) code diagnostic.code;
      assert_bool "message names the offending field"
        (contains needle diagnostic.message);
      assert_equal ~msg:"located on the right line"
        ~printer:(function Some l -> string_of_int l | None -> "none")
        (Some line)
        (primary_line diagnostic)

(** A datum field the checker cannot bind (not a signatories needle and not
    a validity bound) is refused where it is written, not silently dropped
    as Constr 0 field 0. GEN-2 makes [datum.<name> in tx.signatories] a
    legal signer field, so the fail-closed case is a standalone projection. *)

let test_unknown_datum_field_is_located _ =
  if !Surface.retirement_enabled then (

    expect_retired
      "held: datum`unknown\n\
       require[\"x\"] held"
      ~needle:"retired canonical array route" ~line:1;
    (* The same mistake further down reports its own line, not the first. The
       preceding binding is one the default schema accepts, because the route
       fallback re-checks under THAT schema and would otherwise stop at line 1
       on the first datum reference it sees. *)
    expect_retired
      "count: +/ [1; 2]\n\
       held: datum`later\n\
       require[\"x\"] held"
      ~needle:"retired canonical array route" ~line:1
  ) else (

    expect_diagnostic
      "held: datum`unknown\n\
       require[\"x\"] held"
      ~code:"KARD-E2001" ~needle:"datum.unknown" ~line:1;
    (* The same mistake further down reports its own line, not the first. The
       preceding binding is one the default schema accepts, because the route
       fallback re-checks under THAT schema and would otherwise stop at line 1
       on the first datum reference it sees. *)
    expect_diagnostic
      "count: +/ [1; 2]\n\
       held: datum`later\n\
       require[\"x\"] held"
      ~code:"KARD-E2001" ~needle:"datum.later" ~line:2
  )


(** A datum field used at the wrong type is a located checker error under the
    route's schema. ([compile_located] itself reports the default schema's
    E2001 for these -- the family schema only runs on the recognition path --
    which is located too but calls the field "unknown" rather than mistyped;
    the typed error is the honest one, so that is what is pinned here.) *)
let test_wrong_type_is_located _ =
  if !Surface.retirement_enabled then (

    let schema =
      match
        Karda.Typed.family_policy_schema ~guard_id:"datum-bound-test"
          ~source:"tx.signatories length" ~maximum:(Z.of_int 8) ()
      with
      | Ok schema -> schema
      | Error error ->
          assert_failure (Karda.Typed.string_of_schema_error error)
    in
    let located_error src =
      match Karda.Syntax.parse src with
      | Error error ->
          assert_failure (Karda.Syntax.string_of_parse_error error)
      | Ok program -> (
          match Karda.Typed.check_program ~schema program with
          | Error error -> error
          | Ok _ -> assert_failure "mistyped datum field unexpectedly checked")
    in
    (* The deadline is a time, not a signer. *)
    let as_time = located_error "signed: datum`deadline in tx`signatories\n" in
    assert_equal ~msg:"membership code" "KARD-E2003" as_time.code;
    assert_equal ~msg:"membership line" 1 as_time.span.start_pos.line;
    (* The beneficiary is a key hash, not a time. *)
    let as_key =
      located_error "unlocked: tx`validity`from >= datum`beneficiary\n"
    in
    assert_equal ~msg:"greater-equal code" "KARD-E2013" as_key.code;
    assert_equal ~msg:"greater-equal line" 1 as_key.span.start_pos.line;
    (* And the whole-source route still fails closed on the same mistake. *)
    expect_retired
      "signed: datum`deadline in tx`signatories\n\
       require[\"x\"] signed"
      ~needle:"retired canonical array route" ~line:1
  ) else (

    let schema =
      match
        Karda.Typed.family_policy_schema ~guard_id:"datum-bound-test"
          ~source:"tx.signatories length" ~maximum:(Z.of_int 8) ()
      with
      | Ok schema -> schema
      | Error error ->
          assert_failure (Karda.Typed.string_of_schema_error error)
    in
    let located_error src =
      match Karda.Syntax.parse src with
      | Error error ->
          assert_failure (Karda.Syntax.string_of_parse_error error)
      | Ok program -> (
          match Karda.Typed.check_program ~schema program with
          | Error error -> error
          | Ok _ -> assert_failure "mistyped datum field unexpectedly checked")
    in
    (* The deadline is a time, not a signer. *)
    let as_time = located_error "signed: datum`deadline in tx`signatories\n" in
    assert_equal ~msg:"membership code" "KARD-E2003" as_time.code;
    assert_equal ~msg:"membership line" 1 as_time.span.start_pos.line;
    (* The beneficiary is a key hash, not a time. *)
    let as_key =
      located_error "unlocked: tx`validity`from >= datum`beneficiary\n"
    in
    assert_equal ~msg:"greater-equal code" "KARD-E2013" as_key.code;
    assert_equal ~msg:"greater-equal line" 1 as_key.span.start_pos.line;
    (* And the whole-source route still fails closed on the same mistake. *)
    expect_diagnostic
      "signed: datum`deadline in tx`signatories\n\
       require[\"x\"] signed"
      ~code:"KARD-E2001" ~needle:"datum.deadline" ~line:1
  )


(** A literal deadline still works beside the datum beneficiary: the same
    route, one bound operand and one constant. *)
let test_literal_deadline_still_compiles _ =
  if !Surface.retirement_enabled then (

    let src =
      "signed: datum`beneficiary in tx`signatories\n\
       unlocked: tx`validity`from >= 1000\n\
       ok: signed & unlocked\n\
       require[\"vesting claim failed\"] ok"
    in
    expect_retired src ~needle:"retired canonical array route" ~line:1
  ) else (

    let src =
      "signed: datum`beneficiary in tx`signatories\n\
       unlocked: tx`validity`from >= 1000\n\
       ok: signed & unlocked\n\
       require[\"vesting claim failed\"] ok"
    in
    let arts = artifacts_of (M.compile_located ~path src) in
    accepts arts
      (vesting_context ~beneficiary:"ben" ~deadline:0
         ~signatories:[ "ben" ] ~validity_lower:1000);
    rejects arts
      (vesting_context ~beneficiary:"ben" ~deadline:0
         ~signatories:[ "ben" ] ~validity_lower:999)
  )


(** The existing literal forms keep working untouched. *)
let test_literal_forms_unchanged _ =
  if !Surface.retirement_enabled then (

    expect_retired
      "authorized: [\"ben\"]\n\
       signed: authorized in tx`signatories\n\
       votes: int' signed\n\
       count: +/ votes\n\
       enough: count >= 1\n\
       require[\"x\"] enough"
      ~needle:"retired canonical array route" ~line:1
  ) else (

    let arts =
      artifacts_of
        (M.compile_located ~path
           "authorized: [\"ben\"]\n\
            signed: authorized in tx`signatories\n\
            votes: int' signed\n\
            count: +/ votes\n\
            enough: count >= 1\n\
            require[\"x\"] enough")
    in
    accepts arts
      (vesting_context ~beneficiary:"ignored" ~deadline:0
         ~signatories:[ "ben" ] ~validity_lower:0);
    rejects arts
      (vesting_context ~beneficiary:"ignored" ~deadline:0
         ~signatories:[ "other" ] ~validity_lower:0)
  )


let suite =
  "datum bound" >::: [
    "parse and pretty round trip" >:: test_parse_and_pretty_round_trip;
    "artifact is residual" >:: test_artifact_is_residual;
    "one artifact, many datums" >:: test_one_artifact_many_datums;
    "minting context rejects" >:: test_minting_context_rejects;
    "unknown datum field is located" >:: test_unknown_datum_field_is_located;
    "wrong type is located" >:: test_wrong_type_is_located;
    "literal deadline still compiles" >:: test_literal_deadline_still_compiles;
    "literal forms unchanged" >:: test_literal_forms_unchanged;
  ]

let () = run_test_tt_main suite
