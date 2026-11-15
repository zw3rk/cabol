(** FL-W2 native structured [Surface.compile_located] regressions.
    New tests only; does not edit audit goldens or existing suites. *)

open OUnit2

module Surface = Cabol_karda.Surface
module Narrowing = Cabol_karda.Narrowing
module Script_argument = Cabol_karda.Script_argument
module Family_policy = Cabol_karda.Family_policy
module Syntax = Cabol_karda.Syntax
module Compile = Cabol_backend.Compile
module Diag = Cabol_backend.Diagnostic
module Migration = Cabol_karda.Migration
module Artifacts = Cabol_backend.Backend_artifacts
module SMap = Cabol_backend.Source_map_v3_reader
module Eval = Cabol_backend.Eval_reference
module Fixture = Cabol_kernel.Sc_fixture

let assert_no_artifacts (out : Compile.compile_outcome) =
  assert_equal ~msg:"no artifacts on controlled failure" None out.artifacts

let sole_error (out : Compile.compile_outcome) : Diag.t =
  match out.diagnostics with
  | [ d ] when d.severity = Diag.Error -> d
  | ds ->
      assert_failure
        (Printf.sprintf "expected exactly one Error diagnostic, got %d (%s)"
           (List.length ds)
           (String.concat "; " (List.map Diag.to_string ds)))

let assert_primary ?(allow_zero = false) ~path ~line ~col_start ~col_end
    (d : Diag.t) =
  match d.primary with
  | None -> assert_failure "missing primary"
  | Some loc ->
      assert_equal ~msg:"filename" path loc.filename;
      assert_equal ~msg:"line_start" line loc.line_start;
      assert_equal ~msg:"line_end" line loc.line_end;
      assert_equal ~msg:"col_start" col_start loc.col_start;
      assert_equal ~msg:"col_end" col_end loc.col_end;
      if not allow_zero then
        assert_bool "half-open span" (loc.col_end > loc.col_start)
      else assert_bool "zero-width or half-open" (loc.col_end >= loc.col_start)

let assert_no_exception_escape f =
  try f () with
  | Invalid_argument msg ->
      assert_failure ("compile_located raised Invalid_argument: " ^ msg)
  | exn ->
      assert_failure
        ("compile_located raised " ^ Printexc.to_string exn)

let auto_message src =
  try
    ignore (Surface.compile_auto ~path:"auto.karda" src);
    assert_failure "compile_auto must raise Invalid_argument"
  with Invalid_argument msg -> msg

let contains_sub ~sub text =
  let n = String.length sub in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = sub || loop (i + 1))
  in
  n = 0 || loop 0

(* FAM-1: every non-locked route is retired. Sources that used to compile
   (or refuse with a leg diagnostic) now refuse with KARD-SURFACE-RETIRED:
   compile_auto raises Invalid_argument; compile_located reports one located
   Error diagnostic with no artifacts. The [shape] phrase names the retired
   route (e.g. "retired canonical array route"). *)
let assert_retired_auto ?(path = "auto.karda") ?residual_mode ~label src ~shape
    =
  (try
     ignore (Surface.compile_auto ?residual_mode ~path src);
     assert_failure (label ^ ": retired route must not compile")
   with Invalid_argument msg ->
     assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ msg)
       (contains_sub ~sub:"KARD-SURFACE-RETIRED" msg);
     assert_bool (label ^ ": expected shape " ^ shape ^ ", got: " ^ msg)
       (contains_sub ~sub:shape msg))

let assert_retired_located ?residual_mode ~label ~path src ~shape =
  let out = Surface.compile_located ?residual_mode ~path src in
  assert_equal ~msg:(label ^ ": retired route must not emit artifacts") None
    out.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      out.Compile.diagnostics
  in
  (match errors with
   | [ diag ] ->
       assert_equal ~msg:(label ^ ": diagnostic code") "KARD-SURFACE-RETIRED"
         diag.Diag.code;
       assert_bool
         (label ^ ": expected shape " ^ shape ^ ", got: "
         ^ Diag.to_string diag)
         (contains_sub ~sub:shape (Diag.to_string diag))
   | _ ->
       assert_failure
         (label ^ ": expected exactly one Error, got "
         ^ string_of_int (List.length errors) ^ ": "
         ^ String.concat "; "
             (List.map Diag.to_string out.Compile.diagnostics)))

(** Exact 334beefb2 legacy strings (literal equality). *)
let legacy_narrow_missing_version =
  "KARD-E2601 line 1, column 1-line 1, column 1: a narrowing source must \
   state its Plutus version: `plutus: v3`"

let legacy_sa_missing_version =
  "KARD-E2501 line 1, column 1-line 1, column 1: a source with a declaration \
   header must state its Plutus version: `plutus: v3`"

let threshold_validity_src =
  "authorized: [\"a1\"; \"a2\"; \"a3\"]\n\
   signed: authorized in tx`signatories\n\
   flags: int' signed\n\
   count: +/ flags\n\
   signer_ok: count >= 2\n\
   unlocked: tx`validity`from >= 1000\n\
   ok: signer_ok & unlocked\n\
   require[\"x\"] ok\n"

let threshold_validity_decoy_src =
  "authorized: [\"a1\"; \"a2\"; \"a3\"]\n\
   signed: authorized in tx`signatories\n\
   flags: int' signed\n\
   count: +/ flags\n\
   signer_ok: count >= 2\n\
   unlocked: tx`validity`from >= 999\n\
   time_ok: tx`validity`from >= 1000\n\
   ok: signer_ok & time_ok\n\
   require[\"x\"] ok\n"

let parse src =
  match Syntax.parse src with
  | Ok program -> program
  | Error error -> assert_failure (Syntax.string_of_parse_error error)

(* G2 (class 5, DEBT-DEFECTS-4): [auto_message] compiles via
   [~path:"auto.karda"], so bridge legacy strings carry the file prefix. *)
let legacy_table_e1008 =
  "auto.karda:1:1: KARD-E1008: the tabular dialect is not Karda: \"TABLE\" \
   belongs to the retired TABLE/ROW/SCHEMA/THRESHOLD/CONSTRAINT surface, \
   which the public Karda route no longer accepts. Karda is an APL/K/q-inspired \
   array language; rewrite this program with array syntax. A SQL-like table \
   language (CardaSQL) is separate future work and is not part of Karda."

let hashlock_bad_digest = "zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz"

let hashlock_src digest =
  String.concat "\n"
    [ "authorized: [\"ben\"]";
      "signed: authorized in tx`signatories";
      "flags: int' signed";
      "count: +/ flags";
      "signer_ok: count >= 1";
      "hash_ok: sha256' redeemer`message = \"" ^ digest ^ "\"";
      "ok: signer_ok & hash_ok";
      "require[\"claim\"] ok" ]

let narrowing_success_src =
  "plutus: v3\nctx: ScriptContext\n\
   VaultDatum: [beneficiary: PaymentKeyHash]\n\
   s: Spending $ ctx`script\n\
   d: VaultDatum $ s`datum\n\
   require[\"claim\"] d`beneficiary in ctx`tx`signatories\n"

let script_argument_success_src =
  "plutus: v3\npurpose: spending\n\
   datum: [beneficiary: PaymentKeyHash]\n\
   redeemer: _\n\
   require[\"claim\"] datum`beneficiary in tx`signatories\n"

let narrowing_refuse_src =
  "plutus: v3\nctx: ScriptContext\ns: Spending $ ctx`script\n\
   require[\"x\"] 1\n"

let script_argument_refuse_src =
  "plutus: v3\npurpose: spending\ndatum: _\nredeemer: _\n\
   require[\"x\"] 1\n"

let legacy_empty = "karda vector: empty"


let test_auto_legacy_vector_empty _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the empty source retires before the legacy vector diagnostic. *)
    assert_retired_auto ~label:"auto-legacy-vector-empty" ""
      ~shape:"not the locked module form"
  ) else (

    assert_equal ~printer:Fun.id legacy_empty (auto_message "")
  )


let test_auto_vector_redeemer_validity_composes _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the residual-vector route retires on compile_auto. *)
    let src = "REDEEMER-IS \"x\"\nVALID-LOWER >= 1\n" in
    assert_retired_auto ~label:"auto-redeemer-validity-composes" src
      ~shape:"retired residual-vector route"
  ) else (

    let src = "REDEEMER-IS \"x\"\nVALID-LOWER >= 1\n" in
    let out = Surface.compile_auto ~path:"auto.karda" src in
    (match out.Compile.artifacts with
     | Some arts when not (Diag.has_error out.diagnostics) ->
         assert_bool "REDEEMER-IS + VALID-LOWER UPLC is nonempty"
           (String.length arts.uplc_text > 0)
     | _ ->
         assert_failure
           ("REDEEMER-IS + VALID-LOWER must compile, got: "
           ^ String.concat "; " (List.map Diag.to_string out.diagnostics)))
  )


let legacy_redeemer_paid =
  "karda vector redeemer: REDEEMER-IS composes with ASSERT ... IN SIGNERS \
   and VALID-LOWER; PAID-TO and SIGNER-COUNT are not yet wired to this route"


let test_auto_legacy_vector_redeemer_paid _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the residual-vector route retires before the old leg diagnostic. *)
    let src = "REDEEMER-IS \"x\"\nPAID-TO \"addr\" >= 1\n" in
    assert_retired_auto ~label:"auto-legacy-redeemer-paid" src
      ~shape:"retired residual-vector route"
  ) else (

    let src = "REDEEMER-IS \"x\"\nPAID-TO \"addr\" >= 1\n" in
    assert_equal ~printer:Fun.id legacy_redeemer_paid (auto_message src)
  )


let contains_fc06_name text =
  let lower = String.lowercase_ascii text in
  let find haystack needle =
    let n = String.length needle in
    let rec loop i =
      i + n <= String.length haystack
      && (String.sub haystack i n = needle || loop (i + 1))
    in
    loop 0
  in
  List.exists (find lower) [ "fc06"; "htlc"; "hashlock"; "buyer"; "seller" ]


let spending ~signatories ~validity_lower =
  Fixture.to_script_context_data ~signatories ~validity_lower
    (Fixture.c01_accept_fixture ())


let eval arts ctx = Eval.evaluate_validator_with_data arts ctx


let assert_accept ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)


let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)


let assert_n_of_m_validity_eval ~label (arts : Artifacts.t) =
  assert_bool (label ^ ": UPLC is nonempty")
    (String.length arts.Artifacts.uplc_text > 0);
  assert_bool
    (label ^ ": must not name an FC06 factory, got: " ^ arts.Artifacts.uplc_text)
    (not (contains_fc06_name arts.Artifacts.uplc_text));
  assert_accept ~label:(label ^ ": 2 signers and validity_lower >= 1000") arts
    (spending ~signatories:[ "a1"; "a2" ] ~validity_lower:1000);
  assert_reject ~label:(label ^ ": 1 signer even when time is late") arts
    (spending ~signatories:[ "a1" ] ~validity_lower:1000);
  assert_reject ~label:(label ^ ": 2 signers but validity_lower < 1000") arts
    (spending ~signatories:[ "a1"; "a2" ] ~validity_lower:999)


let test_auto_legacy_threshold_validity _ =
  if !Surface.retirement_enabled then (

    let src = threshold_validity_src in
    (match Family_policy.recognise (parse src) with
     | None ->
         assert_failure "2-of-3 + literal validity must be recognised"
     | Some legs ->
         assert_equal ~msg:"threshold is 2" 2 legs.Family_policy.threshold;
         assert_equal ~msg:"literal validity bound" (Some 1000)
           legs.Family_policy.deadline);
    (* FAM-1: the canonical array route retires. *)
    assert_retired_auto ~label:"auto-legacy-threshold-validity" src
      ~shape:"retired canonical array route"
  ) else (

    let src = threshold_validity_src in
    (match Family_policy.recognise (parse src) with
     | None ->
         assert_failure "2-of-3 + literal validity must be recognised"
     | Some legs ->
         assert_equal ~msg:"threshold is 2" 2 legs.Family_policy.threshold;
         assert_equal ~msg:"literal validity bound" (Some 1000)
           legs.Family_policy.deadline);
    let out = Surface.compile_auto ~path:"auto.karda" src in
    match out.Compile.artifacts with
    | Some arts when not (Diag.has_error out.diagnostics) ->
        assert_n_of_m_validity_eval ~label:"auto 2-of-3 + validity" arts
    | _ ->
        assert_failure
          ("2-of-3 + validity must compile, got: "
          ^ String.concat "; " (List.map Diag.to_string out.diagnostics))
  )


let legacy_syntax =
  "auto.karda:karda syntax line 1, column 13-line 1, column 13: expected an expression"


let test_auto_legacy_syntax _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: unparsable sources retire before syntax diagnostics. *)
    assert_retired_auto ~label:"auto-legacy-syntax" "authorized: [\n"
      ~shape:"not the locked module form"
  ) else (

    assert_equal ~printer:Fun.id legacy_syntax
      (auto_message "authorized: [\n")
  )


let legacy_typing_e2304 =
  "auto.karda:KARD-E2304 line 1, column 4-line 1, column 9: scalar equality \
   is not available on this route; equality needs a bounded \
   Output/Input/Asset vector and a matching scalar"


let test_auto_legacy_typing _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the canonical array route retires before typing diagnostics. *)
    assert_retired_auto ~label:"auto-legacy-typing" "x: 1 = 1\nrequire[\"x\"] x\n"
      ~shape:"retired canonical array route"
  ) else (

    assert_equal ~printer:Fun.id legacy_typing_e2304
      (auto_message "x: 1 = 1\nrequire[\"x\"] x\n")
  )


let test_auto_legacy_narrowing_missing_version _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    let src = "ctx: ScriptContext\nrequire[\"x\"] 1\n" in
    assert_retired_auto ~label:"auto-legacy-narrowing" src
      ~shape:"retired narrowing surface"
  ) else (

    let src = "ctx: ScriptContext\nrequire[\"x\"] 1\n" in
    assert_equal ~printer:Fun.id
      ("auto.karda:" ^ legacy_narrow_missing_version)
      (auto_message src)
  )


let test_auto_legacy_script_argument_missing_version _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the malformed script-argument source retires before leg diagnostics. *)
    let src = "purpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n" in
    assert_retired_auto ~label:"auto-legacy-script-argument" src
      ~shape:"retired script-argument surface"
  ) else (

    let src = "purpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n" in
    (* The public split returns [Error _] (item 4 split contract), so the
       auto bridge raises [Typed.Refuse]; the pre-existing G2 rendering
       names the non-sentinel path. The message body is unchanged. *)
    assert_equal ~printer:Fun.id
      ("auto.karda:" ^ legacy_sa_missing_version)
      (auto_message src)
  )


let test_narrowing_split_error_legacy _ =
  let src = "ctx: ScriptContext\nrequire[\"x\"] 1\n" in
  match Narrowing.split src with
  | Ok _ -> assert_failure "expected Error Typed.error"
  | Error e ->
      assert_equal ~printer:Fun.id legacy_narrow_missing_version
        (Cabol_karda.Typed.string_of_error e);
      assert_equal ~printer:Fun.id "KARD-E2601" e.code;
      assert_equal 1 e.span.start_pos.line;
      assert_equal 1 e.span.start_pos.column;
      assert_equal 1 e.span.end_pos.line;
      assert_equal 1 e.span.end_pos.column

let test_script_argument_split_ia_legacy _ =
  let src = "purpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n" in
  (* Lane 84 item 4: the public split returns [Error _] — located — for a
     malformed header instead of raising; the surface handler adds the
     compiling file. *)
  match Script_argument.split src with
  | Ok _ -> assert_failure "expected Error Typed.error"
  | Error e ->
      assert_equal ~printer:Fun.id legacy_sa_missing_version
        (Cabol_karda.Typed.string_of_error e);
      assert_equal ~printer:Fun.id "KARD-E2501" e.code;
      assert_equal 1 e.span.start_pos.line;
      assert_equal 1 e.span.start_pos.column;
      assert_equal 1 e.span.end_pos.line;
      assert_equal 1 e.span.end_pos.column

let test_auto_legacy_table _ =
  assert_equal ~printer:Fun.id legacy_table_e1008 (auto_message "TABLE t\n")

let legacy_e2215 =
  "KARD-E2215 line 7, column 17-line 7, column 24: sha256' digest must be \
   64 hex characters (32 bytes), got \"" ^ hashlock_bad_digest ^ "\""


let test_auto_legacy_e2215 _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the hashlock canonical source retires before the E2215 diagnostic. *)
    assert_retired_auto ~label:"auto-legacy-e2215"
      (hashlock_src hashlock_bad_digest)
      ~shape:"retired canonical array route"
  ) else (

    assert_equal ~printer:Fun.id legacy_e2215
      (auto_message (hashlock_src hashlock_bad_digest))
  )


(** Public Family_policy.recognise keeps the name-use sha256 span (hash_ok in
    the final ok conjunction). compile_located uses the bound expression. *)
let test_family_policy_public_sha_span_vs_located _ =
  if !Surface.retirement_enabled then (

    let src = hashlock_src hashlock_bad_digest in
    (match Syntax.parse src with
     | Error e -> assert_failure ("parse: " ^ e.Syntax.message)
     | Ok prog -> (
         match Family_policy.recognise prog with
         | None -> assert_failure "recognise must accept hashlock shape"
         | Some legs -> (
             match legs.Family_policy.sha256 with
             | None -> assert_failure "sha256 leg required"
             | Some (_hex, span) ->
                 assert_equal ~msg:"public name-use line" 7
                   span.Syntax.start_pos.Syntax.line;
                 assert_equal ~msg:"public name-use col_start" 17
                   span.Syntax.start_pos.Syntax.column;
                 assert_equal ~msg:"public name-use col_end" 24
                   span.Syntax.end_pos.Syntax.column)));
    let path = "hashlock-bad.karda" in
    (* FAM-1: the hashlock canonical source retires before the E2215 diagnostic. *)
    assert_retired_located ~label:"family-policy-sha-public-vs-located"
      ~path src ~shape:"retired canonical array route"
  ) else (

    let src = hashlock_src hashlock_bad_digest in
    (match Syntax.parse src with
     | Error e -> assert_failure ("parse: " ^ e.Syntax.message)
     | Ok prog -> (
         match Family_policy.recognise prog with
         | None -> assert_failure "recognise must accept hashlock shape"
         | Some legs -> (
             match legs.Family_policy.sha256 with
             | None -> assert_failure "sha256 leg required"
             | Some (_hex, span) ->
                 assert_equal ~msg:"public name-use line" 7
                   span.Syntax.start_pos.Syntax.line;
                 assert_equal ~msg:"public name-use col_start" 17
                   span.Syntax.start_pos.Syntax.column;
                 assert_equal ~msg:"public name-use col_end" 24
                   span.Syntax.end_pos.Syntax.column)));
    let path = "hashlock-bad.karda" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2215" d.code;
    assert_equal Diag.Lowering d.origin;
    (* bound expression on the hash_ok binding line *)
    assert_primary ~path ~line:6 ~col_start:10 ~col_end:71 d
  )

let test_located_narrowing_e2615 _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the narrowing route retires before the E2615 leg diagnostic. *)
    assert_retired_located ~label:"located-narrowing-e2615"
      ~path:"narrow-refuse.karda" narrowing_refuse_src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-refuse.karda" in
    let out =
      assert_no_exception_escape (fun () ->
          Surface.compile_located ~path narrowing_refuse_src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2615" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_primary ~path ~line:4 ~col_start:14 ~col_end:15 d
  )

let test_located_script_argument_e2511 _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the script-argument route retires before the E2511 diagnostic. *)
    assert_retired_located ~label:"located-script-argument-e2511"
      ~path:"sa-refuse.karda" script_argument_refuse_src
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-refuse.karda" in
    let out =
      assert_no_exception_escape (fun () ->
          Surface.compile_located ~path script_argument_refuse_src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2511" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_primary ~path ~line:5 ~col_start:14 ~col_end:15 d
  )

let narrowing_two_validity_src =
  "plutus: v3\nctx: ScriptContext\ns: Spending $ ctx`script\n\
     early: ctx`tx`validity`from >= 1000\n\
     late: ctx`tx`validity`from >= 2000\n\
   require[\"x\"] early & late\n"

let legacy_narrowing_two_validity =
  "KARD-E2615 line 4, column 8-line 4, column 36: at most one validity lower \
   bound; two bounds is a different program than one"


let test_narrowing_two_validity_indented _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-two-validity.karda" in
    let src = narrowing_two_validity_src in
    (* FAM-1: see above. *)
    assert_retired_located ~label:"located-narrow-two-validity"
      ~path src ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-two-validity.karda" in
    let src = narrowing_two_validity_src in
    assert_equal ~printer:Fun.id legacy_narrowing_two_validity (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2615" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id
      "at most one validity lower bound; two bounds is a different program than \
       one"
      d.message;
    (* second validity binding expression (line 5) *)
    assert_primary ~path ~line:5 ~col_start:7 ~col_end:35 d
  )

let script_argument_two_validity_src =
  "plutus: v3\npurpose: spending\ndatum: _\nredeemer: _\n\
     early: tx`validity`from >= 1000\n\
     late: tx`validity`from >= 2000\n\
   require[\"x\"] early & late\n"

let legacy_script_argument_two_validity =
  "KARD-E2511 line 5, column 8-line 5, column 32: at most one validity lower \
   bound; two bounds is a different program than one"


let test_script_argument_two_validity_indented _ =
  if !Surface.retirement_enabled then (

    let path = "sa-two-validity.karda" in
    let src = script_argument_two_validity_src in
    (* FAM-1: see above. *)
    assert_retired_located ~label:"located-sa-two-validity"
      ~path src
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-two-validity.karda" in
    let src = script_argument_two_validity_src in
    assert_equal ~printer:Fun.id legacy_script_argument_two_validity
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2511" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id
      "at most one validity lower bound; two bounds is a different program than \
       one"
      d.message;
    (* second validity binding expression (line 6) *)
    assert_primary ~path ~line:6 ~col_start:7 ~col_end:31 d
  )

let test_success_parity_narrowing _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the narrowing route retires on both entries. *)
    assert_retired_auto ~label:"success-parity-narrowing" narrowing_success_src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"success-parity-narrowing"
      ~path:"narrow-ok.karda" narrowing_success_src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-ok.karda" in
    let auto = Surface.compile_auto ~path narrowing_success_src in
    let located =
      assert_no_exception_escape (fun () ->
          Surface.compile_located ~path narrowing_success_src)
    in
    match (auto.artifacts, located.artifacts) with
    | Some a, Some b ->
        assert_equal ~printer:Fun.id a.Artifacts.uplc_text b.Artifacts.uplc_text;
        assert_equal ~msg:"source_map"
          a.Artifacts.source_map_v3 b.Artifacts.source_map_v3
    | _ -> assert_failure "both routes must emit artifacts"
  )

let test_success_parity_script_argument _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the script-argument route retires on both entries. *)
    assert_retired_auto ~label:"success-parity-script-argument"
      script_argument_success_src ~shape:"retired script-argument surface";
    assert_retired_located ~label:"success-parity-script-argument"
      ~path:"sa-ok.karda" script_argument_success_src
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-ok.karda" in
    let auto = Surface.compile_auto ~path script_argument_success_src in
    let located =
      assert_no_exception_escape (fun () ->
          Surface.compile_located ~path script_argument_success_src)
    in
    match (auto.artifacts, located.artifacts) with
    | Some a, Some b ->
        assert_equal ~printer:Fun.id a.Artifacts.uplc_text b.Artifacts.uplc_text;
        assert_equal ~msg:"source_map"
          a.Artifacts.source_map_v3 b.Artifacts.source_map_v3
    | _ -> assert_failure "both routes must emit artifacts"
  )

let test_located_table_retirement_native _ =
  let path = "retire-table.karda" in
  let src = "TABLE t\nROW a 1\n" in
  let out =
    assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
  in
  assert_no_artifacts out;
  let d = sole_error out in
  assert_equal ~printer:Fun.id Migration.code d.code;
  assert_equal Diag.Parser d.origin;
  assert_primary ~path ~line:1 ~col_start:1 ~col_end:6 d

(** Empty source: legacy auto string; located uses real zero-width EOF. *)
let test_located_empty_vector_shape _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the empty source retires before the legacy vector diagnostic. *)
    assert_retired_located ~label:"located-empty-vector" ~path:"empty.karda" ""
      ~shape:"not the locked module form"
  ) else (

    let path = "empty.karda" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path "")
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2400" d.code;
    assert_equal Diag.Parser d.origin;
    assert_equal ~printer:Fun.id legacy_empty d.message;
    assert_primary ~allow_zero:true ~path ~line:1 ~col_start:1 ~col_end:1 d
  )

let test_located_redeemer_with_validity _ =
  if !Surface.retirement_enabled then (

    let path = "redeemer-validity.karda" in
    let src = "REDEEMER-IS \"x\"\nVALID-LOWER >= 1\n" in
    (* FAM-1: the residual-vector route retires. *)
    assert_retired_located ~label:"located-redeemer-validity" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "redeemer-validity.karda" in
    let src = "REDEEMER-IS \"x\"\nVALID-LOWER >= 1\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    (match out.Compile.artifacts with
     | Some arts when not (Diag.has_error out.diagnostics) ->
         assert_bool "located REDEEMER-IS + VALID-LOWER UPLC is nonempty"
           (String.length arts.uplc_text > 0)
     | _ ->
         assert_failure
           ("located REDEEMER-IS + VALID-LOWER must compile, got: "
           ^ String.concat "; " (List.map Diag.to_string out.diagnostics)))
  )

let test_located_redeemer_with_paid _ =
  if !Surface.retirement_enabled then (

    let path = "redeemer-paid.karda" in
    let src = "REDEEMER-IS \"x\"\nPAID-TO \"addr\" >= 1\n" in
    (* FAM-1: the residual-vector route retires before the old leg diagnostic. *)
    assert_retired_located ~label:"located-redeemer-paid" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "redeemer-paid.karda" in
    let src = "REDEEMER-IS \"x\"\nPAID-TO \"addr\" >= 1\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2400" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id legacy_redeemer_paid d.message;
    (* Failing conjunct is PAID-TO on line 2. *)
    assert_primary ~path ~line:2 ~col_start:1 ~col_end:8 d
  )

let compiled_artifacts ~label ~path src : Artifacts.t =
  let out =
    assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
  in
  match out.Compile.artifacts with
  | Some arts when not (Diag.has_error out.diagnostics) -> arts
  | _ ->
      assert_failure
        (label ^ " must compile, got: "
        ^ String.concat "; " (List.map Diag.to_string out.diagnostics))

(* G2 (class 5, DEBT-DEFECTS-4): [auto_message] compiles via
   [~path:"auto.karda"], so bridge legacy strings carry the file prefix. *)

let test_located_threshold_with_validity _ =
  if !Surface.retirement_enabled then (

    let path = "threshold-validity.karda" in
    let src = threshold_validity_src in
    (* FAM-1: the canonical array route retires. *)
    assert_retired_located ~label:"located-threshold-validity" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "threshold-validity.karda" in
    let src = threshold_validity_src in
    let arts =
      compiled_artifacts ~label:"located 2-of-3 + validity" ~path src
    in
    assert_n_of_m_validity_eval ~label:"located 2-of-3 + validity" arts
  )

let test_located_redeemer_with_signer_threshold _ =
  if !Surface.retirement_enabled then (

    let path = "redeemer-threshold.karda" in
    let src =
      "authorized: [\"a1\"; \"a2\"; \"a3\"]\n\
       signed: authorized in tx`signatories\n\
       flags: int' signed\n\
       count: +/ flags\n\
       signer_ok: count >= 2\n\
       msg_ok: redeemer`message = \"hi\"\n\
       ok: signer_ok & msg_ok\n\
       require[\"x\"] ok\n"
    in
    (* FAM-1: the canonical array route retires before the old E2216 diagnostic. *)
    assert_retired_located ~label:"located-redeemer-threshold" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "redeemer-threshold.karda" in
    let src =
      "authorized: [\"a1\"; \"a2\"; \"a3\"]\n\
       signed: authorized in tx`signatories\n\
       flags: int' signed\n\
       count: +/ flags\n\
       signer_ok: count >= 2\n\
       msg_ok: redeemer`message = \"hi\"\n\
       ok: signer_ok & msg_ok\n\
       require[\"x\"] ok\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2216" d.code;
    assert_equal Diag.Lowering d.origin;
    (* M43: the refusal names the exact unsupported composition. *)
    assert_equal ~printer:Fun.id
      ("karda: a redeemer leg with a signer threshold is not yet lowered; \
        this program composes a redeemer message or sha256' leg with an N-of-M \
        threshold, which has no lowering - the threshold lowers alone (or with \
        a literal validity bound), without a redeemer leg beside it")
      d.message;
    (* threshold expression `count >= 2` on signer_ok binding *)
    assert_primary ~path ~line:5 ~col_start:12 ~col_end:22 d
  )

let test_located_threshold_decoy_ignored _ =
  if !Surface.retirement_enabled then (

    let path = "redeemer-threshold-decoy.karda" in
    let src =
      "authorized: [\"a1\"; \"a2\"; \"a3\"]\n\
       signed: authorized in tx`signatories\n\
       flags: int' signed\n\
       count: +/ flags\n\
       signer_decoy: count >= 1\n\
       signer_ok: count >= 2\n\
       msg_ok: redeemer`message = \"hi\"\n\
       ok: signer_ok & msg_ok\n\
       require[\"x\"] ok\n"
    in
    (* FAM-1: the canonical array route retires before the old E2216 diagnostic. *)
    assert_retired_located ~label:"located-threshold-decoy" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "redeemer-threshold-decoy.karda" in
    let src =
      "authorized: [\"a1\"; \"a2\"; \"a3\"]\n\
       signed: authorized in tx`signatories\n\
       flags: int' signed\n\
       count: +/ flags\n\
       signer_decoy: count >= 1\n\
       signer_ok: count >= 2\n\
       msg_ok: redeemer`message = \"hi\"\n\
       ok: signer_ok & msg_ok\n\
       require[\"x\"] ok\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2216" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_primary ~path ~line:6 ~col_start:12 ~col_end:22 d
  )

let test_located_validity_decoy_ignored _ =
  if !Surface.retirement_enabled then (

    let path = "threshold-validity-decoy.karda" in
    let src = threshold_validity_decoy_src in
    (match Family_policy.recognise (parse src) with
     | None ->
         assert_failure "decoy 2-of-3 + validity must still be recognised"
     | Some legs ->
         assert_equal ~msg:"selected conjunct is time_ok >= 1000, not unlocked >= 999"
           (Some 1000) legs.Family_policy.deadline);
    (* FAM-1: the canonical array route retires. *)
    assert_retired_located ~label:"located-validity-decoy" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "threshold-validity-decoy.karda" in
    let src = threshold_validity_decoy_src in
    (match Family_policy.recognise (parse src) with
     | None ->
         assert_failure "decoy 2-of-3 + validity must still be recognised"
     | Some legs ->
         assert_equal ~msg:"selected conjunct is time_ok >= 1000, not unlocked >= 999"
           (Some 1000) legs.Family_policy.deadline);
    let arts =
      compiled_artifacts ~label:"located validity decoy" ~path src
    in
    assert_n_of_m_validity_eval ~label:"located validity decoy" arts
  )


(** Missing-version: native compile_located uses real first token span;
    public legacy facades keep exact 1:1-1:1 strings (tested separately). *)
let test_script_argument_missing_version _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the malformed script-argument source retires before leg diagnostics. *)
    assert_retired_located ~label:"located-sa-missing-version"
      ~path:"sa-missing-version.karda"
      "purpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-missing-version.karda" in
    let src = "purpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2501" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:1 ~col_start:1 ~col_end:8 d
  )

let test_script_argument_missing_version_indented _ =
  if !Surface.retirement_enabled then (

    let path = "sa-missing-version-indented.karda" in
    let src = "  purpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n" in
    (* FAM-1: the malformed script-argument source retires before leg diagnostics. *)
    assert_retired_auto ~label:"located-sa-missing-version-indented" src
      ~shape:"retired script-argument surface";
    assert_retired_located ~label:"located-sa-missing-version-indented" ~path src
      ~shape:"retired script-argument surface";
    (* Lane 84 item 4: the public split returns [Error _] — located — instead
       of raising; the Error carries the public legacy projection (1:1, pinned
       by the legacy CLI text), while compile_located above carries native. *)
    match Script_argument.split src with
    | Ok _ -> assert_failure "expected Error Typed.error"
    | Error e ->
        assert_equal ~printer:Fun.id "KARD-E2501" e.code;
        assert_equal 1 e.span.start_pos.line;
        assert_equal 1 e.span.start_pos.column;
        assert_equal 1 e.span.end_pos.line;
        assert_equal 1 e.span.end_pos.column
  ) else (

    let path = "sa-missing-version-indented.karda" in
    let src = "  purpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2501" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:1 ~col_start:3 ~col_end:10 d;
    assert_equal ~printer:Fun.id
      ("auto.karda:" ^ legacy_sa_missing_version)
      (auto_message src);
    (* Lane 84 item 4: the public split returns [Error _] — located — instead
       of raising; the Error carries the public legacy projection (1:1, pinned
       by the legacy CLI text), while compile_located above carries native. *)
    match Script_argument.split src with
    | Ok _ -> assert_failure "expected Error Typed.error"
    | Error e ->
        assert_equal ~printer:Fun.id "KARD-E2501" e.code;
        assert_equal 1 e.span.start_pos.line;
        assert_equal 1 e.span.start_pos.column;
        assert_equal 1 e.span.end_pos.line;
        assert_equal 1 e.span.end_pos.column
  )

let test_narrowing_missing_version _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the retired route refuses before leg diagnostics. *)
    assert_retired_located ~label:"located-narrow-missing-version"
      ~path:"narrow-missing-version.karda" "ctx: ScriptContext\nrequire[\"x\"] 1\n"
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-missing-version.karda" in
    let src = "ctx: ScriptContext\nrequire[\"x\"] 1\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2601" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:1 ~col_start:1 ~col_end:4 d
  )

let test_narrowing_malformed_plutus_version _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the retired route refuses before leg diagnostics. *)
    assert_retired_located ~label:"located-narrow-bad-plutus"
      ~path:"narrow-bad-plutus.karda" "plutus: v4\nctx: ScriptContext\nrequire[\"x\"] 1\n"
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-bad-plutus.karda" in
    let src = "plutus: v4\nctx: ScriptContext\nrequire[\"x\"] 1\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2602" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:1 ~col_start:9 ~col_end:11 d
  )

let test_narrowing_malformed_plutus_version_indented _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the retired route refuses before leg diagnostics. *)
    assert_retired_located ~label:"located-narrow-bad-plutus-indented"
      ~path:"narrow-bad-plutus-indented.karda" "  plutus: v4\nctx: ScriptContext\nrequire[\"x\"] 1\n"
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-bad-plutus-indented.karda" in
    let src = "  plutus: v4\nctx: ScriptContext\nrequire[\"x\"] 1\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2602" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:1 ~col_start:11 ~col_end:13 d
  )

let test_script_argument_malformed_purpose _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the retired route refuses before leg diagnostics. *)
    assert_retired_located ~label:"located-sa-bad-purpose"
      ~path:"sa-bad-purpose.karda" "plutus: v3\npurpose: nope\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-bad-purpose.karda" in
    let src =
      "plutus: v3\npurpose: nope\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2502" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:2 ~col_start:10 ~col_end:14 d
  )

let test_script_argument_malformed_purpose_indented _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the retired route refuses before leg diagnostics. *)
    assert_retired_located ~label:"located-sa-bad-purpose-indented"
      ~path:"sa-bad-purpose-indented.karda" "plutus: v3\n  purpose: nope\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-bad-purpose-indented.karda" in
    let src =
      "plutus: v3\n  purpose: nope\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2502" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:2 ~col_start:12 ~col_end:16 d
  )

let test_script_argument_declaration_after_body_indented _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the retired route refuses before leg diagnostics. *)
    assert_retired_located ~label:"located-sa-purpose-after-body-indented"
      ~path:"sa-purpose-after-body-indented.karda" "plutus: v3\npurpose: spending\ndatum: _\nredeemer: _\n\
       signed: \"ben\" in tx`signatories\n  purpose: minting\n\
       require[\"x\"] signed\n"
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-purpose-after-body-indented.karda" in
    let src =
      "plutus: v3\npurpose: spending\ndatum: _\nredeemer: _\n\
       signed: \"ben\" in tx`signatories\n  purpose: minting\n\
       require[\"x\"] signed\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2504" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:6 ~col_start:3 ~col_end:10 d
  )

let test_script_argument_missing_purpose_indented _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the retired route refuses before leg diagnostics. *)
    assert_retired_located ~label:"located-sa-missing-purpose-indented"
      ~path:"sa-missing-purpose-indented.karda" "  plutus: v3\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-missing-purpose-indented.karda" in
    let src =
      "  plutus: v3\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2505" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:1 ~col_start:3 ~col_end:9 d
  )

let test_narrowing_missing_argument_indented _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the retired route refuses before leg diagnostics. *)
    assert_retired_located ~label:"located-narrow-missing-arg-indented"
      ~path:"narrow-missing-arg-indented.karda" "  plutus: v3\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-missing-arg-indented.karda" in
    let src =
      "  plutus: v3\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2605" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:1 ~col_start:3 ~col_end:9 d
  )

let test_narrowing_removed_purpose_indented _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the retired route refuses before leg diagnostics. *)
    assert_retired_located ~label:"located-narrow-removed-purpose-indented"
      ~path:"narrow-removed-purpose-indented.karda" "plutus: v3\n  purpose: spending\nctx: ScriptContext\n\
       s: Spending $ ctx`script\nrequire[\"x\"] \"ben\" in ctx`tx`signatories\n"
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-removed-purpose-indented.karda" in
    let src =
      "plutus: v3\n  purpose: spending\nctx: ScriptContext\n\
       s: Spending $ ctx`script\nrequire[\"x\"] \"ben\" in ctx`tx`signatories\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2617" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:2 ~col_start:3 ~col_end:10 d
  )

let test_public_split_malformed_plutus_legacy _ =
  if !Surface.retirement_enabled then (

    let src = "  plutus: v4\nctx: ScriptContext\nrequire[\"x\"] 1\n" in
    let legacy =
      "KARD-E2602 line 1, column 9-line 1, column 9: unknown Plutus version \
       `v4`; expected v1, v2, or v3"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let path = "narrow-bad-plutus-indented.karda" in
    (* FAM-1: the malformed narrowing source retires before leg diagnostics;
       the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"public-split-bad-plutus-legacy" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let src = "  plutus: v4\nctx: ScriptContext\nrequire[\"x\"] 1\n" in
    let legacy =
      "KARD-E2602 line 1, column 9-line 1, column 9: unknown Plutus version \
       `v4`; expected v1, v2, or v3"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let path = "narrow-bad-plutus-indented.karda" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2602" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:1 ~col_start:11 ~col_end:13 d
  )

let test_public_split_malformed_purpose_legacy _ =
  if !Surface.retirement_enabled then (

    let src =
      "plutus: v3\n  purpose: nope\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 2, column 10-line 2, column 10: unknown purpose `nope`; \
       this route lowers spending and minting"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    let path = "sa-bad-purpose-indented.karda" in
    (* FAM-1: the malformed script-argument source retires before leg
       diagnostics; the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"public-split-bad-purpose-legacy" ~path src
      ~shape:"retired script-argument surface"
  ) else (

    let src =
      "plutus: v3\n  purpose: nope\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 2, column 10-line 2, column 10: unknown purpose `nope`; \
       this route lowers spending and minting"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    let path = "sa-bad-purpose-indented.karda" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2502" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:2 ~col_start:12 ~col_end:16 d
  )

let test_no_module_level_split_native_refs _ =
  let root =
    let rec loop directory =
      if Sys.file_exists (Filename.concat directory "dune-project") then
        directory
      else
        let parent = Filename.dirname directory in
        if parent = directory then failwith "project root"
        else loop parent
    in
    loop (Sys.getcwd ())
  in
  List.iter
    (fun rel ->
      let path = Filename.concat root rel in
      let ch = open_in path in
      let len = in_channel_length ch in
      let body = really_input_string ch len in
      close_in ch;
      assert_bool
        (rel ^ " must not declare last_split_native")
        (not
           (let n = String.length "last_split_native" in
            let rec scan i =
              i + n <= String.length body
              && (String.sub body i n = "last_split_native" || scan (i + 1))
            in
            scan 0)))
    [
      "src/karda/narrowing_impl.ml";
      "src/karda/script_argument_impl.ml";
    ]

let test_constr_case_origin_typing _ =
  let path = "probe-purpose.karda" in
  let src =
    {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash]
VaultAction: Constr 0 Claim [] | Constr 1 Cancel []
s: Spending $ ctx`script
d: VaultDatum $ s`datum
r: VaultAction $ ctx`redeemer
case r of
| Claim ->
    signed: d`beneficiary in ctx`tx`signatories
    require["claim"] signed
| Cancel ->
    require["cancel"] 1
|}
  in
  let out =
    assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
  in
  assert_no_artifacts out;
  let d = sole_error out in
  (* Constr declaration shape is header syntax ownership (Parser), not Typing. *)
  assert_equal Diag.Parser d.origin;
  match d.primary with
  | None -> assert_failure "primary"
  | Some loc -> assert_equal path loc.filename

let test_malformed_assert_in_signers_vector _ =
  if !Surface.retirement_enabled then (

    let path = "assert-miss.karda" in
    let src = "ASSERT IN SIGNERS\n" in
    (* Public Migration.detect stays base: empty credential is tabular E1008. *)
    let hit =
      match Migration.detect src with
      | None -> assert_failure "base Migration.detect must own empty ASSERT"
      | Some hit ->
          assert_equal ~printer:Fun.id "ASSERT" hit.Migration.token;
          hit
    in
    assert_equal ~printer:Fun.id
      (Migration.located ~path:"auto.karda" hit)
      (auto_message src);
    (* FAM-1: the malformed residual-vector source retires before the old
       E2410 leg diagnostic runs. *)
    assert_retired_located ~label:"malformed-assert-vector" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "assert-miss.karda" in
    let src = "ASSERT IN SIGNERS\n" in
    (* Public Migration.detect stays base: empty credential is tabular E1008. *)
    let hit =
      match Migration.detect src with
      | None -> assert_failure "base Migration.detect must own empty ASSERT"
      | Some hit ->
          assert_equal ~printer:Fun.id "ASSERT" hit.Migration.token;
          hit
    in
    assert_equal ~printer:Fun.id
      (Migration.located ~path:"auto.karda" hit)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2410" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:1 ~col_start:1 ~col_end:18 d
  )

let test_malformed_assert_indent_span _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the malformed residual-vector source retires before the old
       E2410 leg diagnostic runs. *)
    assert_retired_located ~label:"malformed-assert-indent"
      ~path:"assert-indent.karda" "  ASSERT IN SIGNERS\n"
      ~shape:"retired residual-vector route"
  ) else (

    let path = "assert-indent.karda" in
    let src = "  ASSERT IN SIGNERS\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2410" d.code;
    assert_equal Diag.Parser d.origin;
    (* token ASSERT begins at column 3 *)
    assert_primary ~path ~line:1 ~col_start:3 ~col_end:20 d
  )

let test_malformed_assert_percent_comment _ =
  if !Surface.retirement_enabled then (

    let path = "assert-percent-comment.karda" in
    let src = "  ASSERT IN SIGNERS % trailing prose\n" in
    let hit =
      match Migration.detect src with
      | None -> assert_failure "Migration.detect must own empty ASSERT"
      | Some hit ->
          assert_equal ~printer:Fun.id "ASSERT" hit.Migration.token;
          hit
    in
    assert_equal ~printer:Fun.id
      (Migration.located ~path:"auto.karda" hit)
      (auto_message src);
    (* FAM-1: the malformed residual-vector source retires before the old
       E2410 leg diagnostic runs. *)
    assert_retired_located ~label:"malformed-assert-percent-comment" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "assert-percent-comment.karda" in
    let src = "  ASSERT IN SIGNERS % trailing prose\n" in
    let hit =
      match Migration.detect src with
      | None -> assert_failure "Migration.detect must own empty ASSERT"
      | Some hit ->
          assert_equal ~printer:Fun.id "ASSERT" hit.Migration.token;
          hit
    in
    assert_equal ~printer:Fun.id
      (Migration.located ~path:"auto.karda" hit)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2410" d.code;
    assert_equal Diag.Parser d.origin;
    (* Strip leaves `  ASSERT IN SIGNERS ` (space before %); ASSERT at 3,
       half-open end through trailing blank = 21. *)
    assert_primary ~path ~line:1 ~col_start:3 ~col_end:21 d
  )

let test_malformed_assert_slash_comment _ =
  if !Surface.retirement_enabled then (

    let path = "assert-slash-comment.karda" in
    let src = "  ASSERT IN SIGNERS // trailing prose\n" in
    let hit =
      match Migration.detect src with
      | None -> assert_failure "Migration.detect must own empty ASSERT"
      | Some hit ->
          assert_equal ~printer:Fun.id "ASSERT" hit.Migration.token;
          hit
    in
    assert_equal ~printer:Fun.id
      (Migration.located ~path:"auto.karda" hit)
      (auto_message src);
    (* FAM-1: the malformed residual-vector source retires before the old
       E2410 leg diagnostic runs. *)
    assert_retired_located ~label:"malformed-assert-slash-comment" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "assert-slash-comment.karda" in
    let src = "  ASSERT IN SIGNERS // trailing prose\n" in
    let hit =
      match Migration.detect src with
      | None -> assert_failure "Migration.detect must own empty ASSERT"
      | Some hit ->
          assert_equal ~printer:Fun.id "ASSERT" hit.Migration.token;
          hit
    in
    assert_equal ~printer:Fun.id
      (Migration.located ~path:"auto.karda" hit)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2410" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:1 ~col_start:3 ~col_end:21 d
  )

let test_assert_table_decoy_keeps_e1008 _ =
  let path = "assert-table-decoy.karda" in
  let src = "ASSERT x TABLE y IN SIGNERS\nASSERT IN SIGNERS\n" in
  let hit =
    match Migration.detect src with
    | None -> assert_failure "Migration.detect must own the TABLE credential"
    | Some hit -> hit
  in
  assert_equal ~printer:Fun.id "ASSERT" hit.Migration.token;
  assert_equal ~printer:string_of_int 1 hit.Migration.line;
  assert_equal ~printer:Fun.id
    (Migration.located ~path:"auto.karda" hit)
    (auto_message src);
  let out =
    assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
  in
  assert_no_artifacts out;
  let d = sole_error out in
  assert_equal ~printer:Fun.id Migration.code d.code;
  assert_equal Diag.Parser d.origin;
  assert_primary ~path ~line:1 ~col_start:1 ~col_end:7 d

(** Public legacy SA field-type refusal stays a point span (base 334beefb2);
    compile_located alone gets the half-open type token. *)
let test_public_split_unknown_field_type_point _ =
  if !Surface.retirement_enabled then (

    let src =
      "plutus: v3\npurpose: spending\n  datum: [x: Nope]\nredeemer: _\n\
       require[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 3, column 12-line 3, column 12: unknown type `Nope`; \
       expected PaymentKeyHash, PosixTime, Lovelace, Integer, or String"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    let path = "sa-bad-field-type.karda" in
    (* FAM-1: the malformed script-argument source retires before leg
       diagnostics; the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"public-split-unknown-field-type-point" ~path
      src
      ~shape:"retired script-argument surface"
  ) else (

    let src =
      "plutus: v3\npurpose: spending\n  datum: [x: Nope]\nredeemer: _\n\
       require[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 3, column 12-line 3, column 12: unknown type `Nope`; \
       expected PaymentKeyHash, PosixTime, Lovelace, Integer, or String"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    let path = "sa-bad-field-type.karda" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2502" d.code;
    assert_equal Diag.Parser d.origin;
    (* Absolute: two-space indent; `Nope` token cols 14–18
       (trimmed type starts at col 12; +2 indent). *)
    assert_primary ~path ~line:3 ~col_start:14 ~col_end:18 d
  )

let test_narrowing_duplicate_field_second_token _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-dup-field.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [x: Integer; x: Integer]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2603 line 3, column 8-line 3, column 8: duplicate field `x` in \
       the Vault record"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics;
       the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"located-narrow-dup-field-second" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-dup-field.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [x: Integer; x: Integer]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2603 line 3, column 8-line 3, column 8: duplicate field `x` in \
       the Vault record"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2603" d.code;
    assert_equal Diag.Parser d.origin;
    (* Absolute: two-space indent; second `x` cols 23–24. *)
    assert_primary ~path ~line:3 ~col_start:23 ~col_end:24 d
  )

let test_script_argument_duplicate_field_second_token _ =
  if !Surface.retirement_enabled then (

    let path = "sa-dup-field.karda" in
    let src =
      "plutus: v3\npurpose: spending\n  datum: [x: Integer; x: Integer]\n\
       redeemer: _\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 3, column 8-line 3, column 8: duplicate field `x` in \
       the datum record"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    (* FAM-1: the malformed script-argument source retires before leg
       diagnostics; the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"located-sa-dup-field-second" ~path src
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-dup-field.karda" in
    let src =
      "plutus: v3\npurpose: spending\n  datum: [x: Integer; x: Integer]\n\
       redeemer: _\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 3, column 8-line 3, column 8: duplicate field `x` in \
       the datum record"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2502" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:23 ~col_end:24 d
  )

let array_live_txid = String.make 64 '1'

let array_live_minting_tail body =
  Printf.sprintf
    "by_txid: tx`inputs`txid = \"%s\"\n\
     by_index: tx`inputs`index = 0\n\
     authority_matches: by_txid & by_index\n\
     authority_once: (+/ int' authority_matches) = 1\n\
     under_current: tx`mint`policy = script_info`current_policy\n\
     current_asset_count: (+/ int' under_current) = 1\n\
     selected_qty: tx`mint`quantity where under_current\n\
     current_quantity: +/ selected_qty\n\
     mint_exactly_one: current_asset_count & (current_quantity = 1)\n\
     %s"
    array_live_txid body

let test_array_live_duplicate_mint_compile_lowering _ =
  if !Surface.retirement_enabled then (

    let path = "array-dup-mint.karda" in
    let src =
      array_live_minting_tail
        "ok: mint_exactly_one & mint_exactly_one\n\
         require[\"dup mint\"] ok\n"
    in
    (* FAM-1: the canonical array route retires before the old E2620 diagnostic. *)
    assert_retired_located ~label:"located-array-dup-mint-lowering" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "array-dup-mint.karda" in
    let src =
      array_live_minting_tail
        "ok: mint_exactly_one & mint_exactly_one\n\
         require[\"dup mint\"] ok\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2620" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_bool "mentions duplicate-idiom message"
      (let m = d.message and part = "at most one" in
       let n = String.length part in
       let rec loop i =
         i + n <= String.length m
         && (String.sub m i n = part || loop (i + 1))
       in
       loop 0);
    match d.primary with
    | None -> assert_failure "require/predicate primary required"
    | Some loc ->
        assert_equal path loc.filename;
        assert_equal 11 loc.line_start;
        assert_bool "real half-open primary" (loc.col_end > loc.col_start)
  )

let test_script_argument_unused_field_indented _ =
  if !Surface.retirement_enabled then (

    let path = "sa-unused-field.karda" in
    let src =
      "plutus: v3\npurpose: spending\n\
       \  datum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
       redeemer: _\n\
       signed: datum`beneficiary in tx`signatories\n\
       require[\"x\"] signed\n"
    in
    let legacy =
      "KARD-E2509 line 3, column 38-line 3, column 38: field `deadline` is \
       declared in the datum record but never read"
    in
    (match Script_argument.split src with
     | Error _ -> assert_failure "split should succeed; unused field is compile"
     | Ok None -> assert_failure "expected Some split"
     | Ok (Some sp) -> (
         try
           ignore (Script_argument.compile ~path sp);
           assert_failure "compile must raise Invalid_argument"
         with Invalid_argument msg ->
           assert_equal ~printer:Fun.id legacy msg));
    (* FAM-1: the script-argument route retires before leg diagnostics. *)
    assert_retired_auto ~label:"located-sa-unused-field-indented" src
      ~shape:"retired script-argument surface";
    (* FAM-1: see above. *)
    assert_retired_located ~label:"located-sa-unused-field-indented" ~path src
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-unused-field.karda" in
    let src =
      "plutus: v3\npurpose: spending\n\
       \  datum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
       redeemer: _\n\
       signed: datum`beneficiary in tx`signatories\n\
       require[\"x\"] signed\n"
    in
    let legacy =
      "KARD-E2509 line 3, column 38-line 3, column 38: field `deadline` is \
       declared in the datum record but never read"
    in
    (match Script_argument.split src with
     | Error _ -> assert_failure "split should succeed; unused field is compile"
     | Ok None -> assert_failure "expected Some split"
     | Ok (Some sp) -> (
         try
           ignore (Script_argument.compile ~path sp);
           assert_failure "compile must raise Invalid_argument"
         with Invalid_argument msg ->
           assert_equal ~printer:Fun.id legacy msg));
    assert_equal ~printer:Fun.id legacy (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2509" d.code;
    assert_equal Diag.Typing d.origin;
    (* Absolute: indent 2; trimmed `deadline` at 38 → native 40–48 *)
    assert_primary ~path ~line:3 ~col_start:40 ~col_end:48 d
  )

let family_threshold_src ?(indent = "") ~authorized ~threshold () =
  Printf.sprintf
    "%sauthorized: [%s]\n\
     signed: authorized in tx`signatories\n\
     flags: int' signed\n\
     count: +/ flags\n\
     signer_ok: count >= %d\n\
     dead: 1\n\
     require[\"x\"] signer_ok\n"
    indent authorized threshold

let assert_family_threshold_case ~path ~authorized ~threshold ~ia_exact
    ~expect_line ~col_start ~col_end =
  let src = family_threshold_src ~authorized ~threshold () in
  assert_equal ~printer:Fun.id ia_exact (auto_message src);
  let out =
    assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
  in
  assert_no_artifacts out;
  let d = sole_error out in
  assert_equal Diag.Lowering d.origin;
  assert_equal ~printer:Fun.id ia_exact d.message;
  assert_primary ~path ~line:expect_line ~col_start ~col_end d


let test_family_threshold_le0_lowering _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the family N-of-M fallback is a retired canonical array route. *)
    assert_retired_located ~label:"located-family-threshold-le0"
      ~path:"fam-th0.karda" (family_threshold_src ~authorized:"\"a1\"; \"a2\"" ~threshold:0 ())
      ~shape:"retired canonical array route"
  ) else (

    (* Threshold expression `count >= 0` on signer_ok line. *)
    assert_family_threshold_case ~path:"fam-th0.karda" ~authorized:"\"a1\"; \"a2\""
      ~threshold:0
      ~ia_exact:"signer count threshold must be greater than 0 (got 0)"
      ~expect_line:5 ~col_start:12 ~col_end:22
  )

let test_family_threshold_gt_m_lowering _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the family N-of-M fallback is a retired canonical array route. *)
    assert_retired_located ~label:"located-family-threshold-gt-m"
      ~path:"fam-th-gt.karda" (family_threshold_src ~authorized:"\"a1\"; \"a2\"" ~threshold:3 ())
      ~shape:"retired canonical array route"
  ) else (

    assert_family_threshold_case ~path:"fam-th-gt.karda" ~authorized:"\"a1\"; \"a2\""
      ~threshold:3
      ~ia_exact:
        "signer count threshold 3 exceeds number of authorized signers M=2"
      ~expect_line:5 ~col_start:12 ~col_end:22
  )

let test_family_duplicate_authorized_lowering _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the family N-of-M fallback is a retired canonical array route. *)
    assert_retired_located ~label:"located-family-dup-authorized"
      ~path:"fam-dup.karda" (family_threshold_src ~authorized:"\"a1\"; \"a1\"" ~threshold:1 ())
      ~shape:"retired canonical array route"
  ) else (

    (* Later duplicate `"a1"` token on the authorized line — not the threshold. *)
    assert_family_threshold_case ~path:"fam-dup.karda" ~authorized:"\"a1\"; \"a1\""
      ~threshold:1
      ~ia_exact:
        "authorized signer at index 1 duplicates an earlier signer: \"a1\""
      ~expect_line:1 ~col_start:20 ~col_end:24
  )

let test_family_empty_signer_lowering _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the family N-of-M fallback is a retired canonical array route. *)
    assert_retired_located ~label:"located-family-empty-signer"
      ~path:"fam-empty-signer.karda" (family_threshold_src ~authorized:"\"\"; \"a1\"" ~threshold:1 ())
      ~shape:"retired canonical array route"
  ) else (

    (* Need threshold <> M so the N-of-M compile_signer_count_ge path runs.
       Offending empty string token on authorized line. *)
    assert_family_threshold_case ~path:"fam-empty-signer.karda"
      ~authorized:"\"\"; \"a1\"" ~threshold:1
      ~ia_exact:
        "authorized signer at index 0 must not be empty or whitespace-only"
      ~expect_line:1 ~col_start:14 ~col_end:16
  )

let test_family_duplicate_authorized_indented _ =
  if !Surface.retirement_enabled then (

    let path = "fam-dup-indent.karda" in
    let src =
      family_threshold_src ~indent:"  " ~authorized:"\"a1\"; \"a1\"" ~threshold:1
        ()
    in
    (* FAM-1: the family N-of-M fallback is a retired canonical array route. *)
    assert_retired_auto ~label:"located-family-dup-authorized-indented" src
      ~shape:"retired canonical array route";
    assert_retired_located ~label:"located-family-dup-authorized-indented" ~path
      src
      ~shape:"retired canonical array route"
  ) else (

    let path = "fam-dup-indent.karda" in
    let src =
      family_threshold_src ~indent:"  " ~authorized:"\"a1\"; \"a1\"" ~threshold:1
        ()
    in
    let ia =
      "authorized signer at index 1 duplicates an earlier signer: \"a1\""
    in
    assert_equal ~printer:Fun.id ia (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal Diag.Lowering d.origin;
    (* indent 2 on authorized line; second `"a1"` at absolute 22–26 *)
    assert_primary ~path ~line:1 ~col_start:22 ~col_end:26 d
  )

let test_family_threshold_le0_indented _ =
  if !Surface.retirement_enabled then (

    let path = "fam-th0-indent.karda" in
    let src =
      "authorized: [\"a1\"; \"a2\"]\n\
       signed: authorized in tx`signatories\n\
       flags: int' signed\n\
       count: +/ flags\n\
       \  signer_ok: count >= 0\n\
       dead: 1\n\
       require[\"x\"] signer_ok\n"
    in
    (* FAM-1: the family N-of-M fallback is a retired canonical array route. *)
    assert_retired_auto ~label:"located-family-threshold-le0-indented" src
      ~shape:"retired canonical array route";
    assert_retired_located ~label:"located-family-threshold-le0-indented" ~path
      src
      ~shape:"retired canonical array route"
  ) else (

    let path = "fam-th0-indent.karda" in
    let src =
      "authorized: [\"a1\"; \"a2\"]\n\
       signed: authorized in tx`signatories\n\
       flags: int' signed\n\
       count: +/ flags\n\
       \  signer_ok: count >= 0\n\
       dead: 1\n\
       require[\"x\"] signer_ok\n"
    in
    let ia = "signer count threshold must be greater than 0 (got 0)" in
    assert_equal ~printer:Fun.id ia (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal Diag.Lowering d.origin;
    (* indent 2 before signer_ok; `count >= 0` at absolute 14–24 *)
    assert_primary ~path ~line:5 ~col_start:14 ~col_end:24 d
  )

let test_family_blank_signer_full_m_succeeds_auto _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the family N-of-M fallback is a retired canonical array route. *)
    assert_retired_auto ~label:"family-blank-full-m-succeeds-auto"
      (family_threshold_src ~authorized:"\"\"; \"a1\"" ~threshold:2 ())
      ~shape:"retired canonical array route"
  ) else (

    let src = family_threshold_src ~authorized:"\"\"; \"a1\"" ~threshold:2 () in
    match Surface.compile_auto ~path:"fam-blank-full-m.karda" src with
    | { artifacts = Some _; _ } -> ()
    | { artifacts = None; diagnostics } ->
        assert_failure
          ("base succeeds when th=M; got "
          ^ String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string diagnostics))
  )

let test_family_threshold_decoy_expression _ =
  if !Surface.retirement_enabled then (

    let path = "fam-th-decoy.karda" in
    let src =
      "authorized: [\"a1\"; \"a2\"]\n\
       signed: authorized in tx`signatories\n\
       flags: int' signed\n\
       count: +/ flags\n\
       decoy_ok: count >= 0\n\
       signer_ok: count >= 3\n\
       dead: 1\n\
       require[\"x\"] signer_ok\n"
    in
    (* FAM-1: the family N-of-M fallback is a retired canonical array route. *)
    assert_retired_auto ~label:"located-family-threshold-decoy" src
      ~shape:"retired canonical array route";
    assert_retired_located ~label:"located-family-threshold-decoy" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "fam-th-decoy.karda" in
    let src =
      "authorized: [\"a1\"; \"a2\"]\n\
       signed: authorized in tx`signatories\n\
       flags: int' signed\n\
       count: +/ flags\n\
       decoy_ok: count >= 0\n\
       signer_ok: count >= 3\n\
       dead: 1\n\
       require[\"x\"] signer_ok\n"
    in
    let ia =
      "signer count threshold 3 exceeds number of authorized signers M=2"
    in
    assert_equal ~printer:Fun.id ia (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal Diag.Lowering d.origin;
    (* Selected signer_ok expression on line 6, not decoy on line 5. *)
    assert_primary ~path ~line:6 ~col_start:12 ~col_end:22 d
  )

let test_array_live_fuse_unsupported_lowering _ =
  if !Surface.retirement_enabled then (

    let path = "array-fuse-lowering.karda" in
    let src =
      "under: tx`mint`policy = script_info`current_policy\n\
       n: (+/ int' under) = 1\n\
       require[\"a\"] n\n"
    in
    (* FAM-1: the canonical array route retires before the old E2620 diagnostic. *)
    assert_retired_located ~label:"located-array-fuse-lowering" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "array-fuse-lowering.karda" in
    let src =
      "under: tx`mint`policy = script_info`current_policy\n\
       n: (+/ int' under) = 1\n\
       require[\"a\"] n\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2620" d.code;
    assert_equal Diag.Lowering d.origin;
    match d.primary with
    | None -> assert_failure "primary required"
    | Some loc ->
        assert_equal path loc.filename;
        assert_bool "line > 0" (loc.line_start > 0)
  )


module Array_live = Cabol_karda.Array_live

let test_array_live_phase_parser _ =
  if !Surface.retirement_enabled then (

    let path = "array-phase-parser.karda" in
    let src = "!!! not karda syntax\n" in
    (match Array_live.lower_source ~path ~guard_id:"karda-array-live" src with
     | Ok _ -> assert_failure "public lower_source must refuse unparsable source"
     | Error e ->
         assert_equal ~printer:Fun.id "KARD-E2000" e.Cabol_karda.Typed.code);
    (* FAM-1: unparsable sources retire before parse diagnostics. *)
    assert_retired_located ~label:"array-phase-parser" ~path src
      ~shape:"not the locked module form"
  ) else (

    let path = "array-phase-parser.karda" in
    let src = "!!! not karda syntax\n" in
    (match Array_live.lower_source ~path ~guard_id:"karda-array-live" src with
     | Ok _ -> assert_failure "public lower_source must refuse unparsable source"
     | Error e ->
         assert_equal ~printer:Fun.id "KARD-E2000" e.Cabol_karda.Typed.code);
    (* Unparsable src is refused at Surface's parse gate with Parser — the same
       origin the Array staged `Parser` tag maps to when lower_source_staged
       fails to parse. *)
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal Diag.Parser d.origin;
    assert_equal ~printer:Fun.id "KARD-E2001" d.code
  )

let test_array_live_phase_typing _ =
  if !Surface.retirement_enabled then (

    let path = "array-phase-typing.karda" in
    let src = "bad: script_info`current_policy = 1\nrequire[\"x\"] bad\n" in
    (match Array_live.lower_source ~path ~guard_id:"karda-array-live" src with
     | Ok _ -> assert_failure "lower_source must refuse mistyped minting projection"
     | Error e ->
         assert_equal ~printer:Fun.id "KARD-E2304" e.Cabol_karda.Typed.code);
    (* FAM-1: the canonical array route retires before typing diagnostics. *)
    assert_retired_located ~label:"array-phase-typing" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "array-phase-typing.karda" in
    let src = "bad: script_info`current_policy = 1\nrequire[\"x\"] bad\n" in
    (match Array_live.lower_source ~path ~guard_id:"karda-array-live" src with
     | Ok _ -> assert_failure "lower_source must refuse mistyped minting projection"
     | Error e ->
         assert_equal ~printer:Fun.id "KARD-E2304" e.Cabol_karda.Typed.code);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2304" d.code;
    assert_equal Diag.Typing d.origin;
    match d.primary with
    | None -> assert_failure "primary required"
    | Some loc ->
        assert_equal path loc.filename;
        assert_equal 1 loc.line_start;
        assert_bool "real half-open primary" (loc.col_end > loc.col_start)
  )

let test_array_live_phase_lowering _ =
  if !Surface.retirement_enabled then (

    let path = "array-phase-lowering.karda" in
    let src =
      "under: tx`mint`policy = script_info`current_policy\n\
       n: (+/ int' under) = 1\n\
       require[\"a\"] n\n"
    in
    (match Array_live.lower_source ~path ~guard_id:"karda-array-live" src with
     | Ok _ -> assert_failure "lower_source must refuse incomplete mint idiom"
     | Error e ->
         assert_equal ~printer:Fun.id "KARD-E2620" e.Cabol_karda.Typed.code);
    (* FAM-1: the canonical array route retires before the old E2620 diagnostic. *)
    assert_retired_located ~label:"array-phase-lowering" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "array-phase-lowering.karda" in
    let src =
      "under: tx`mint`policy = script_info`current_policy\n\
       n: (+/ int' under) = 1\n\
       require[\"a\"] n\n"
    in
    (match Array_live.lower_source ~path ~guard_id:"karda-array-live" src with
     | Ok _ -> assert_failure "lower_source must refuse incomplete mint idiom"
     | Error e ->
         assert_equal ~printer:Fun.id "KARD-E2620" e.Cabol_karda.Typed.code);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2620" d.code;
    assert_equal Diag.Lowering d.origin;
    match d.primary with
    | None -> assert_failure "primary required"
    | Some loc ->
        assert_equal path loc.filename;
        assert_bool "real half-open primary" (loc.col_end > loc.col_start)
  )

let read_project_file rel =
  let root =
    let rec loop directory =
      if Sys.file_exists (Filename.concat directory "dune-project") then
        directory
      else
        let parent = Filename.dirname directory in
        if parent = directory then failwith "project root not found" else loop parent
    in
    loop (Filename.dirname Sys.executable_name)
  in
  let path = Filename.concat root rel in
  let ic = open_in_bin path in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  data

let includes_substring text part =
  let n = String.length part in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = part || loop (i + 1))
  in
  loop 0

let test_surface_array_single_pass_code_shape _ =
  if !Surface.retirement_enabled then (

    let surface_src = read_project_file "src/karda/surface.ml" in
    (* FAM-1: the retired routes never lower. The surface reports the located
       KARD-SURFACE-RETIRED diagnostic naming the retired shape, and only the
       locked module form reaches lowering. *)
    assert_bool "Surface carries no process-global staged carrier"
      (not (includes_substring surface_src "canonical_array_staged :"));
    assert_bool "Surface gates retired routes with KARD-SURFACE-RETIRED"
      (includes_substring surface_src "KARD-SURFACE-RETIRED");
    assert_bool "Surface names the retired code once"
      (includes_substring surface_src
         "let retired_code = \"KARD-SURFACE-RETIRED\"");
    assert_bool "Surface documents the locked module form as the one route"
      (includes_substring surface_src "the locked module form");
    assert_bool "Surface compile arm must not call lower_source_staged"
      (not
         (includes_substring surface_src
            "Array_live_impl.lower_source_staged"))
  ) else (

    let surface_src = read_project_file "src/karda/surface.ml" in
    let impl_src = read_project_file "src/karda/array_live_impl.ml" in
    (* M37: the staged carrier is threaded in the route value itself; the
       process-global [canonical_array_staged] ref must stay gone. *)
    assert_bool "Surface carries no process-global staged carrier"
      (not (includes_substring surface_src "canonical_array_staged :"));
    assert_bool "Surface carries staged Array result in the located route"
      (includes_substring surface_src
         "`Array_live_staged of Array_live_impl.staged_result");
    assert_bool "Surface routes via lower_program_staged / array_route_staged"
      (includes_substring surface_src "array_route_staged");
    assert_bool
      "Surface compile arm must not call lower_source_staged"
      (not
         (includes_substring surface_src
            "Array_live_impl.lower_source_staged"));
    assert_bool "compile consumes fused plan without re-fuse"
      (includes_substring impl_src "let fused = plan.fused");
    assert_bool "classify_program_staged is the shared semantic pass"
      (includes_substring impl_src "classify_program_staged")
  )


(** Representative Array success through Surface.compile_located (authority-only
    idiom): one parse, staged carrier, artifact published. *)
let test_surface_array_compile_located_success _ =
  if !Surface.retirement_enabled then (

    let path = "array-auth-only-located.karda" in
    let txid = String.make 64 '1' in
    let src =
      Printf.sprintf
        "by_txid: tx`inputs`txid = \"%s\"\n\
         by_index: tx`inputs`index = 0\n\
         authority_matches: by_txid & by_index\n\
         authority_once: (+/ int' authority_matches) = 1\n\
         require[\"authority once\"] authority_once\n"
        txid
    in
    (* FAM-1: the canonical array route retires. *)
    assert_retired_located ~label:"surface-array-located-success" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "array-auth-only-located.karda" in
    let txid = String.make 64 '1' in
    let src =
      Printf.sprintf
        "by_txid: tx`inputs`txid = \"%s\"\n\
         by_index: tx`inputs`index = 0\n\
         authority_matches: by_txid & by_index\n\
         authority_once: (+/ int' authority_matches) = 1\n\
         require[\"authority once\"] authority_once\n"
        txid
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    (match out.artifacts with
     | Some _ -> ()
     | None -> assert_failure "expected Array_live artifact from compile_located");
    assert_bool "no error diagnostics"
      (List.for_all (fun d -> d.Diag.severity <> Diag.Error) out.diagnostics)
  )

let test_surface_array_parse_negative_parity _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: unparsable sources retire before parse diagnostics, on both entries. *)
    assert_retired_auto ~label:"surface-array-parse-negative"
      "!!! not karda syntax\n"
      ~shape:"not the locked module form";
    assert_retired_located ~label:"surface-array-parse-negative"
      ~path:"array-unparseable-located.karda" "!!! not karda syntax\n"
      ~shape:"not the locked module form"
  ) else (

    let path = "array-unparseable-located.karda" in
    let src = "!!! not karda syntax\n" in
    let legacy = auto_message src in
    assert_bool "compile_auto legacy mentions unexpected character"
      (includes_substring legacy "unexpected character");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal Diag.Parser d.origin;
    assert_equal ~printer:Fun.id "KARD-E2001" d.code
  )

let test_narrowing_duplicate_record_later_token _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-dup-record.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nVault: [x: Integer]\n\
       \  Vault: [y: Integer]\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2603 line 1, column 1-line 1, column 1: duplicate record `Vault`"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: malformed narrowing headers retire before leg diagnostics;
       the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"located-narrow-dup-record-later" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-dup-record.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nVault: [x: Integer]\n\
       \  Vault: [y: Integer]\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2603 line 1, column 1-line 1, column 1: duplicate record `Vault`"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2603" d.code;
    assert_equal Diag.Parser d.origin;
    (* later `Vault` on line 4 after two-space indent: cols 3–8 *)
    assert_primary ~path ~line:4 ~col_start:3 ~col_end:8 d
  )

let test_narrowing_duplicate_constr_later_token _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-dup-constr.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nClaim: Constr 0 []\n\
       \  Claim: Constr 1 []\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2603 line 1, column 1-line 1, column 1: duplicate Constr `Claim`"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: malformed narrowing headers retire before leg diagnostics;
       the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"located-narrow-dup-constr-later" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-dup-constr.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nClaim: Constr 0 []\n\
       \  Claim: Constr 1 []\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2603 line 1, column 1-line 1, column 1: duplicate Constr `Claim`"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2603" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:4 ~col_start:3 ~col_end:8 d
  )

let test_narrowing_duplicate_constr_tag_later_token _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-dup-tag.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nClaim: Constr 0 []\n\
       \  Cancel: Constr 0 []\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2603 line 1, column 1-line 1, column 1: duplicate Constr tag 0"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: malformed narrowing headers retire before leg diagnostics;
       the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"located-narrow-dup-tag-later" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-dup-tag.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nClaim: Constr 0 []\n\
       \  Cancel: Constr 0 []\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2603 line 1, column 1-line 1, column 1: duplicate Constr tag 0"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2603" d.code;
    assert_equal Diag.Parser d.origin;
    (* later numeric tag `0` on indented Cancel line: cols 18–19 *)
    assert_primary ~path ~line:4 ~col_start:18 ~col_end:19 d
  )

let test_narrowing_malformed_field_name_1x _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-bad-field.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [1x: Integer]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (* Trimmed value `[1x: Integer]` — `1x` starts at value_column+1 = 9. *)
    let legacy =
      "KARD-E2602 line 3, column 9-line 3, column 9: `1x` is not a valid \
       field name"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: malformed narrowing headers retire before leg diagnostics;
       the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"located-narrow-malformed-field-1x" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-bad-field.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [1x: Integer]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (* Trimmed value `[1x: Integer]` — `1x` starts at value_column+1 = 9. *)
    let legacy =
      "KARD-E2602 line 3, column 9-line 3, column 9: `1x` is not a valid \
       field name"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2602" d.code;
    assert_equal Diag.Parser d.origin;
    (* two-space indent: absolute `1x` cols 11–13 *)
    assert_primary ~path ~line:3 ~col_start:11 ~col_end:13 d
  )

let legacy_narrow_malformed_record_e2604 =
  "KARD-E2604 line 4, column 1-line 4, column 1: the narrowing must \
   precede the program"

let test_narrowing_unknown_record_field_type _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-bad-type.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [x: Nope]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy_narrow_malformed_record_e2604
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public Error E2604");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_auto ~label:"located-narrow-unknown-field-type" src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"located-narrow-unknown-field-type" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-bad-type.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [x: Nope]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy_narrow_malformed_record_e2604
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public Error E2604");
    assert_equal ~printer:Fun.id
      ("auto.karda:" ^ legacy_narrow_malformed_record_e2604)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2602" d.code;
    assert_equal Diag.Parser d.origin;
    (* Absolute: indent 2; trimmed Nope at col 12 → native 14–18 *)
    assert_primary ~path ~line:3 ~col_start:14 ~col_end:18 d
  )

let test_narrowing_record_missing_colon _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-missing-colon.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [x Integer]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy_narrow_malformed_record_e2604
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public Error E2604");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_auto ~label:"located-narrow-record-missing-colon" src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"located-narrow-record-missing-colon" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-missing-colon.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [x Integer]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy_narrow_malformed_record_e2604
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public Error E2604");
    assert_equal ~printer:Fun.id
      ("auto.karda:" ^ legacy_narrow_malformed_record_e2604)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2602" d.code;
    assert_equal Diag.Parser d.origin;
    (* Native half-open on field name `x`: trimmed cols 9–10 + indent 2 → 11–12 *)
    assert_primary ~path ~line:3 ~col_start:11 ~col_end:12 d
  )

let test_narrowing_body_array_not_stolen _ =
  let path = "narrow-body-array.karda" in
  let src =
    "plutus: v3\nctx: ScriptContext\ns: Spending $ ctx`script\n\
     xs: [1; 2; 3]\nrequire[\"x\"] 1\n"
  in
  (match Narrowing.split src with
   | Ok (Some sp) ->
       assert_bool "body keeps array binding"
         (let n = String.length "xs: [1; 2; 3]" in
          let rec scan i =
            i + n <= String.length sp.Narrowing.body
            && (String.sub sp.Narrowing.body i n = "xs: [1; 2; 3]"
               || scan (i + 1))
          in
          scan 0)
   | Ok None -> assert_failure "narrowing must own this header"
   | Error e ->
       assert_failure
         ("split must not refuse array body: "
         ^ Cabol_karda.Typed.string_of_error e));
  let out =
    assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
  in
  let d = sole_error out in
  assert_bool "not record E2602" (d.code <> "KARD-E2602");
  assert_bool "not header-order E2604" (d.code <> "KARD-E2604")

(** Malformed `[x: Nope]` without a later narrowing decoy: public split keeps
    base E2606 (missing script cast), not E2604; compile_located prefers
    same-scan Parser E2602. *)
let test_narrowing_unknown_type_no_decoy _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-bad-type-no-decoy.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [x: Nope]\nrequire[\"x\"] 1\n"
    in
    let legacy_e2606 =
      "KARD-E2606 line 1, column 1-line 1, column 1: a narrowing source must \
       narrow `ctx`script` exactly once -- that is what states its purpose"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy_e2606
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public Error E2606");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_auto ~label:"located-narrow-unknown-type-no-decoy" src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"located-narrow-unknown-type-no-decoy" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-bad-type-no-decoy.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [x: Nope]\nrequire[\"x\"] 1\n"
    in
    let legacy_e2606 =
      "KARD-E2606 line 1, column 1-line 1, column 1: a narrowing source must \
       narrow `ctx`script` exactly once -- that is what states its purpose"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy_e2606
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public Error E2606");
    assert_equal ~printer:Fun.id
      ("auto.karda:" ^ legacy_e2606)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2602" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:14 ~col_end:18 d
  )

let test_narrowing_missing_colon_no_decoy _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-missing-colon-no-decoy.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [x Integer]\nrequire[\"x\"] 1\n"
    in
    let legacy_e2606 =
      "KARD-E2606 line 1, column 1-line 1, column 1: a narrowing source must \
       narrow `ctx`script` exactly once -- that is what states its purpose"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy_e2606
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public Error E2606");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_auto ~label:"located-narrow-missing-colon-no-decoy" src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"located-narrow-missing-colon-no-decoy" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-missing-colon-no-decoy.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [x Integer]\nrequire[\"x\"] 1\n"
    in
    let legacy_e2606 =
      "KARD-E2606 line 1, column 1-line 1, column 1: a narrowing source must \
       narrow `ctx`script` exactly once -- that is what states its purpose"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy_e2606
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public Error E2606");
    assert_equal ~printer:Fun.id
      ("auto.karda:" ^ legacy_e2606)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2602" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:11 ~col_end:12 d
  )

let test_narrowing_body_array_not_header_candidate _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-body-array-first.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  xs: [1; 2; 3]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id
           "KARD-E2604 line 4, column 1-line 4, column 1: the narrowing must \
            precede the program"
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public E2604 from later narrowing");
    let src =
      "plutus: v3\nctx: ScriptContext\n  xs: [1; 2; 3]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id
           "KARD-E2604 line 4, column 1-line 4, column 1: the narrowing must \
            precede the program"
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public E2604 from later narrowing");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_located ~label:"located-narrow-body-array-not-header" ~path
      src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-body-array-first.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  xs: [1; 2; 3]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id
           "KARD-E2604 line 4, column 1-line 4, column 1: the narrowing must \
            precede the program"
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public E2604 from later narrowing");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_bool "array body is not E2602" (d.code <> "KARD-E2602");
    assert_equal ~printer:Fun.id "KARD-E2604" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:4 ~col_start:1 ~col_end:2 d
  )

let test_narrowing_constr_nonnumeric_tag _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-constr-nope.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Claim: Constr nope []\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2625 line 3, column 8-line 3, column 8: `Claim` Constr \
       declaration is missing its tag"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_auto ~label:"located-narrow-constr-nonnumeric" src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"located-narrow-constr-nonnumeric" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-constr-nope.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Claim: Constr nope []\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2625 line 3, column 8-line 3, column 8: `Claim` Constr \
       declaration is missing its tag"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    assert_equal ~printer:Fun.id
      ("auto.karda:" ^ legacy)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2625" d.code;
    assert_equal Diag.Parser d.origin;
    (* indent 2; trimmed `nope` after `Constr ` at cols 17–21 absolute *)
    assert_primary ~path ~line:3 ~col_start:17 ~col_end:21 d
  )

let test_narrowing_constr_overflow_tag _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-constr-overflow.karda" in
    let huge = "999999999999999999999999999999" in
    let src =
      Printf.sprintf
        "plutus: v3\nctx: ScriptContext\n  Claim: Constr %s []\n\
         s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
        huge
    in
    let legacy =
      "KARD-E2625 line 3, column 8-line 3, column 8: `Claim` Constr tag must \
       be a non-negative integer"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_located ~label:"located-narrow-constr-overflow" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-constr-overflow.karda" in
    let huge = "999999999999999999999999999999" in
    let src =
      Printf.sprintf
        "plutus: v3\nctx: ScriptContext\n  Claim: Constr %s []\n\
         s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
        huge
    in
    let legacy =
      "KARD-E2625 line 3, column 8-line 3, column 8: `Claim` Constr tag must \
       be a non-negative integer"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2625" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:17
      ~col_end:(17 + String.length huge) d
  )

let test_narrowing_constr_malformed_tail _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-constr-junk.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Claim: Constr 0 junk\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2625 line 3, column 8-line 3, column 8: `Claim` Constr fields \
       must be `[]` or `[field: Type; ...]`"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_located ~label:"located-narrow-constr-malformed-tail" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-constr-junk.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Claim: Constr 0 junk\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2625 line 3, column 8-line 3, column 8: `Claim` Constr fields \
       must be `[]` or `[field: Type; ...]`"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2625" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:19 ~col_end:23 d
  )

let test_narrowing_constr_valid_empty_control _ =
  let path = "narrow-constr-ok.karda" in
  let src =
    "plutus: v3\nctx: ScriptContext\n  Claim: Constr 0 []\n\
     s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
  in
  (match Narrowing.split src with
   | Ok (Some _) -> ()
   | Ok None -> assert_failure "expected owned header"
   | Error e ->
       assert_bool "not constr-shape E2625"
         (let s = Cabol_karda.Typed.string_of_error e in
          not
            (let n = String.length "KARD-E2625" in
             let rec loop i =
               i + n <= String.length s
               && (String.sub s i n = "KARD-E2625" || loop (i + 1))
             in
             loop 0)));
  let out =
    assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
  in
  let d = sole_error out in
  assert_bool "valid Constr is not E2625" (d.code <> "KARD-E2625")

(** Public SA split blanks header lines to empty strings, including indent. *)
let test_script_argument_split_body_empty_headers _ =
  let src =
    "  plutus: v3\n  purpose: spending\n  datum: _\n  redeemer: _\n\
     ok: 1\nrequire[\"x\"] ok"
  in
  match Script_argument.split src with
  | Ok (Some sp) ->
      let lines = String.split_on_char '\n' sp.Script_argument.body in
      assert_equal ~printer:string_of_int 6 (List.length lines);
      assert_equal ~printer:Fun.id "" (List.nth lines 0);
      assert_equal ~printer:Fun.id "" (List.nth lines 1);
      assert_equal ~printer:Fun.id "" (List.nth lines 2);
      assert_equal ~printer:Fun.id "" (List.nth lines 3);
      assert_equal ~printer:Fun.id "ok: 1" (List.nth lines 4);
      assert_equal ~printer:Fun.id "require[\"x\"] ok" (List.nth lines 5)
  | Ok None -> assert_failure "expected Some split"
  | Error e ->
      assert_failure ("split Error: " ^ Cabol_karda.Typed.string_of_error e)

(** SA datum missing colon: legacy point; native field-name token. *)
let test_script_argument_datum_missing_colon_indented _ =
  if !Surface.retirement_enabled then (

    let path = "sa-datum-missing-colon.karda" in
    let src =
      "plutus: v3\npurpose: spending\n  datum: [x Integer]\nredeemer: _\n\
       require[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 3, column 11-line 3, column 11: expected `:` after the \
       field name `x`"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    (* FAM-1: the malformed script-argument source retires before leg diagnostics. *)
    assert_retired_auto ~label:"located-sa-datum-missing-colon" src
      ~shape:"retired script-argument surface";
    assert_retired_located ~label:"located-sa-datum-missing-colon" ~path src
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-datum-missing-colon.karda" in
    let src =
      "plutus: v3\npurpose: spending\n  datum: [x Integer]\nredeemer: _\n\
       require[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 3, column 11-line 3, column 11: expected `:` after the \
       field name `x`"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    assert_equal ~printer:Fun.id
      ("auto.karda:" ^ legacy)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2502" d.code;
    assert_equal Diag.Parser d.origin;
    (* indent 2; trimmed `x` at cols 9–10 → absolute 11–12 *)
    assert_primary ~path ~line:3 ~col_start:11 ~col_end:12 d
  )

let test_script_argument_redeemer_missing_colon_indented _ =
  if !Surface.retirement_enabled then (

    let path = "sa-redeemer-missing-colon.karda" in
    let src =
      "plutus: v3\npurpose: spending\ndatum: _\n  redeemer: [x Integer]\n\
       require[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 4, column 14-line 4, column 14: expected `:` after the \
       field name `x`"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    (* FAM-1: malformed script-argument headers retire before leg diagnostics;
       the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"located-sa-redeemer-missing-colon" ~path src
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-redeemer-missing-colon.karda" in
    let src =
      "plutus: v3\npurpose: spending\ndatum: _\n  redeemer: [x Integer]\n\
       require[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 4, column 14-line 4, column 14: expected `:` after the \
       field name `x`"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2502" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:4 ~col_start:14 ~col_end:15 d
  )

let test_well_typed_unsupported_e2213_lowering _ =
  if !Surface.retirement_enabled then (

    let path = "unsupported-canonical.karda" in
    let src = "x: 1\nrequire[\"positive\"] x >= 1\n" in
    (* FAM-1: the canonical array route retires before the old E2213 diagnostic. *)
    assert_retired_auto ~label:"located-unsupported-e2213-lowering" src
      ~shape:"retired canonical array route";
    assert_retired_located ~label:"located-unsupported-e2213-lowering" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "unsupported-canonical.karda" in
    let src = "x: 1\nrequire[\"positive\"] x >= 1\n" in
    let legacy =
      "KARD-E2213 line 1, column 1-line 1, column 5: canonical lowering through \
       Surface.compile_auto is not yet supported"
    in
    assert_equal ~printer:Fun.id
      ("auto.karda:" ^ legacy)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2213" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_primary ~path ~line:1 ~col_start:1 ~col_end:5 d
  )

let fc05_close_dispatch_body ~cancel_action_line =
  String.concat "\n"
    [ "claim_authorized: [\"ben\"]";
      "claim_signed: claim_authorized in tx`signatories";
      "claim_flags: int' claim_signed";
      "claim_count: +/ claim_flags";
      "claim_ok: claim_count >= 1";
      "claim_action: redeemer`action = \"CLAIM\"";
      "claim_branch: claim_action & claim_ok";
      "cancel_authorized: [\"cust\"]";
      "cancel_signed: cancel_authorized in tx`signatories";
      "cancel_flags: int' cancel_signed";
      "cancel_count: +/ cancel_flags";
      "cancel_ok: cancel_count >= 1";
      cancel_action_line;
      "cancel_branch: cancel_action & cancel_ok";
      "authorized: claim_branch | cancel_branch";
      "require[\"x\"] authorized" ]

let test_fc05_noncanonical_selector_lowering _ =
  if !Surface.retirement_enabled then (

    let path = "fc05-close.karda" in
    let src = fc05_close_dispatch_body ~cancel_action_line:"cancel_action: redeemer`action = \"CLOSE\"" in
    (* FAM-1: the canonical array route retires before the old E2217 diagnostic. *)
    assert_retired_located ~label:"located-fc05-noncanonical-lowering" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "fc05-close.karda" in
    let src = fc05_close_dispatch_body ~cancel_action_line:"cancel_action: redeemer`action = \"CLOSE\"" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2217" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_bool "names CLOSE" (
      let m = d.message and part = "CLOSE" in
      let n = String.length part in
      let rec loop i =
        i + n <= String.length m
        && (String.sub m i n = part || loop (i + 1))
      in
      loop 0);
    (* cancel_action line 13: literal "CLOSE" cols 34–41 half-open. *)
    assert_primary ~path ~line:13 ~col_start:34 ~col_end:41 d
  )

let test_fc05_noncanonical_selector_indented_literal _ =
  if !Surface.retirement_enabled then (

    let path = "fc05-close-indent.karda" in
    let src =
      fc05_close_dispatch_body
        ~cancel_action_line:"  cancel_action: redeemer`action = \"CLOSE\""
    in
    (* FAM-1: the canonical array route retires before the old E2217 diagnostic. *)
    assert_retired_auto ~label:"located-fc05-noncanonical-indent" src
      ~shape:"retired canonical array route";
    assert_retired_located ~label:"located-fc05-noncanonical-indent" ~path src
      ~shape:"retired canonical array route"
  ) else (

    let path = "fc05-close-indent.karda" in
    let src =
      fc05_close_dispatch_body
        ~cancel_action_line:"  cancel_action: redeemer`action = \"CLOSE\""
    in
    let legacy =
      "KARD-E2217 line 13, column 18-line 13, column 43: the FC05 action dispatch \
       selects its first arm with \"CLAIM\" and its second with \"CANCEL\"; this \
       selector states \"CLOSE\""
    in
    assert_equal ~printer:Fun.id legacy (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2217" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id
      "the FC05 action dispatch selects its first arm with \"CLAIM\" and its \
       second with \"CANCEL\"; this selector states \"CLOSE\""
      d.message;
    (* Indented cancel_action line 13: literal "CLOSE" cols 36–43 half-open. *)
    assert_primary ~path ~line:13 ~col_start:36 ~col_end:43 d
  )

let test_narrowing_record_then_constr_collision_later _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-collide-constr-later.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nVault: [x: Integer]\n\
       \  Vault: Constr 0 []\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2603 line 1, column 1-line 1, column 1: `Vault` names both a \
       record and a Constr"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: malformed narrowing headers retire before leg diagnostics;
       the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"located-narrow-record-then-constr-collision" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-collide-constr-later.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nVault: [x: Integer]\n\
       \  Vault: Constr 0 []\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2603 line 1, column 1-line 1, column 1: `Vault` names both a \
       record and a Constr"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2603" d.code;
    assert_equal Diag.Parser d.origin;
    (* later Constr `Vault` indented on line 4: cols 3–8 *)
    assert_primary ~path ~line:4 ~col_start:3 ~col_end:8 d
  )

let test_narrowing_constr_then_record_collision_later _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-collide-record-later.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nVault: Constr 0 []\n\
       \  Vault: [x: Integer]\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2603 line 1, column 1-line 1, column 1: `Vault` names both a \
       record and a Constr"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: malformed narrowing headers retire before leg diagnostics;
       the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"located-narrow-constr-then-record-collision" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-collide-record-later.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nVault: Constr 0 []\n\
       \  Vault: [x: Integer]\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2603 line 1, column 1-line 1, column 1: `Vault` names both a \
       record and a Constr"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2603" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:4 ~col_start:3 ~col_end:8 d
  )

let test_narrowing_reserved_record_name_in _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-in-record.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nin: [x: Integer]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2602 line 3, column 5-line 3, column 5: `in` is not a valid \
       record name"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: malformed narrowing headers retire before leg diagnostics;
       the public split above keeps its legacy projection. *)
    assert_retired_located ~label:"located-narrow-reserved-record-in" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-in-record.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nin: [x: Integer]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2602 line 3, column 5-line 3, column 5: `in` is not a valid \
       record name"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2602" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:1 ~col_end:3 d
  )

let test_narrowing_reserved_bind_in_spending _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_located ~label:"located-narrow-reserved-bind-in" ~path:"narrow-in-spend.karda" "plutus: v3\nctx: ScriptContext\nin: Spending $ ctx`script\n\
  require[\"x\"] 1\n"
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-in-spend.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nin: Spending $ ctx`script\n\
       require[\"x\"] 1\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2605" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:1 ~col_end:3 d
  )

let test_narrowing_unknown_constructor_token _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_located ~label:"located-narrow-unknown-ctor-token" ~path:"narrow-unknown-ctor.karda" "plutus: v3\nctx: ScriptContext\nVault: [x: Integer]\n\
  s: Spending $ ctx`script\nd: NoSuch $ s`datum\nrequire[\"x\"] 1\n"
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-unknown-ctor.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\nVault: [x: Integer]\n\
       s: Spending $ ctx`script\nd: NoSuch $ s`datum\nrequire[\"x\"] 1\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2608" d.code;
    assert_equal Diag.Parser d.origin;
    (* `NoSuch` begins after `d: ` at column 4 *)
    assert_primary ~path ~line:5 ~col_start:4 ~col_end:10 d
  )

let test_vector_unknown_line_located _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the malformed residual-vector source retires before the old
       E2400 leg diagnostic runs. *)
    assert_retired_located ~label:"vector-unknown-line"
      ~path:"unknown-leg.karda" "ASSERT \"ben\" IN SIGNERS\nNOT-A-LEG\n"
      ~shape:"retired residual-vector route"
  ) else (

    let path = "unknown-leg.karda" in
    let src = "ASSERT \"ben\" IN SIGNERS\nNOT-A-LEG\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2400" d.code;
    assert_equal Diag.Parser d.origin;
    match d.primary with
    | None -> assert_failure "primary required"
    | Some loc ->
        assert_equal path loc.filename;
        assert_equal ~msg:"unknown line is 2" 2 loc.line_start;
        assert_bool "half-open" (loc.col_end > loc.col_start)
  )

let vacuous_mix_exact =
  "karda vector `&/ ()`: the empty reduction constrains nothing and \
   cannot be combined with a guard leg"


let test_auto_legacy_vacuous_then_signer _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the residual-vector route retires before the old leg diagnostic. *)
    assert_retired_auto ~label:"auto-legacy-vacuous-then-signer" "&/ ()\nSIGNER \"x\"\n"
      ~shape:"retired residual-vector route"
  ) else (

    let src = "&/ ()\nSIGNER \"x\"\n" in
    assert_equal ~printer:Fun.id vacuous_mix_exact (auto_message src)
  )

let test_auto_legacy_signer_then_vacuous _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the residual-vector route retires before the old leg diagnostic. *)
    assert_retired_auto ~label:"auto-legacy-signer-then-vacuous" "SIGNER \"x\"\n&/ ()\n"
      ~shape:"retired residual-vector route"
  ) else (

    let src = "SIGNER \"x\"\n&/ ()\n" in
    assert_equal ~printer:Fun.id
      ("karda vector line 2, column 1: " ^ vacuous_mix_exact)
      (auto_message src)
  )

let test_located_vacuous_then_signer _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the residual-vector route retires before the old leg diagnostic. *)
    assert_retired_located ~label:"located-vacuous-then-signer"
      ~path:"vacuous-mix.karda" "&/ ()\nSIGNER \"x\"\n"
      ~shape:"retired residual-vector route"
  ) else (

    let path = "vacuous-mix.karda" in
    let src = "&/ ()\nSIGNER \"x\"\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id vacuous_mix_exact d.message
  )

let test_located_signer_then_vacuous_lowering _ =
  if !Surface.retirement_enabled then (

    let path = "vacuous-mix-rev.karda" in
    let src = "SIGNER \"x\"\n&/ ()\n" in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"located-signer-then-vacuous" src
      ~shape:"retired residual-vector route";
    assert_retired_located ~label:"located-signer-then-vacuous" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "vacuous-mix-rev.karda" in
    let src = "SIGNER \"x\"\n&/ ()\n" in
    assert_equal ~printer:Fun.id
      ("karda vector line 2, column 1: " ^ vacuous_mix_exact)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id vacuous_mix_exact d.message;
    (* scan-time: first significant token on `&/ ()` is `&/` (cols 1–3). *)
    assert_primary ~path ~line:2 ~col_start:1 ~col_end:3 d
  )

let legacy_mode_conflict =
  "KARD-E2470 line 1, column 1-line 1, column 1: the source declares MODE \
   residual (line 1) but the caller requested mode fixture-residual; remove \
   one of them"


let test_mode_conflict_lowering_origin _ =
  if !Surface.retirement_enabled then (

    let path = "mode-conflict.karda" in
    let src = "  MODE RESIDUAL\nASSERT \"ben\" IN SIGNERS\n" in
    (* FAM-1: the MODE-conflict vector source retires before the old E2470 diagnostic. *)
    assert_retired_auto ~label:"mode-conflict-lowering" ~path
      ~residual_mode:Artifacts.Fixture_residual src
      ~shape:"retired residual-vector route";
    assert_retired_located ~label:"mode-conflict-lowering" ~path
      ~residual_mode:Artifacts.Fixture_residual src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "mode-conflict.karda" in
    let src = "  MODE RESIDUAL\nASSERT \"ben\" IN SIGNERS\n" in
    (* Public compile_auto must keep the historical column-1 point text. *)
    assert_equal ~printer:Fun.id
      ("mode-conflict.karda:" ^ legacy_mode_conflict)
      (try
         ignore
           (Surface.compile_auto ~path
              ~residual_mode:Artifacts.Fixture_residual src);
         assert_failure "compile_auto must raise on MODE conflict"
       with Invalid_argument msg -> msg);
    let out =
      assert_no_exception_escape (fun () ->
          Surface.compile_located ~path
            ~residual_mode:Artifacts.Fixture_residual src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2470" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_primary ~path ~line:1 ~col_start:3 ~col_end:7 d
  )


(** Unindented MODE conflict: native still the MODE token (cols 1–5); legacy
    remains the historical 1:1 point string. *)
let test_mode_conflict_unindented_native_and_legacy _ =
  if !Surface.retirement_enabled then (

    let path = "mode-conflict-flush.karda" in
    let src = "MODE RESIDUAL\nASSERT \"ben\" IN SIGNERS\n" in
    (* FAM-1: the MODE-conflict vector source retires before the old E2470 diagnostic. *)
    assert_retired_auto ~label:"mode-conflict-unindented" ~path
      ~residual_mode:Artifacts.Fixture_residual src
      ~shape:"retired residual-vector route";
    assert_retired_located ~label:"mode-conflict-unindented" ~path
      ~residual_mode:Artifacts.Fixture_residual src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "mode-conflict-flush.karda" in
    let src = "MODE RESIDUAL\nASSERT \"ben\" IN SIGNERS\n" in
    assert_equal ~printer:Fun.id
      ("mode-conflict-flush.karda:" ^ legacy_mode_conflict)
      (try
         ignore
           (Surface.compile_auto ~path
              ~residual_mode:Artifacts.Fixture_residual src);
         assert_failure "compile_auto must raise on MODE conflict"
       with Invalid_argument msg -> msg);
    let out =
      assert_no_exception_escape (fun () ->
          Surface.compile_located ~path
            ~residual_mode:Artifacts.Fixture_residual src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2470" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_primary ~path ~line:1 ~col_start:1 ~col_end:5 d
  )


let legacy_dup_valid_lower =
  "karda vector VALID-LOWER: multiple VALID-LOWER clauses"


let test_vector_duplicate_valid_lower_scan_first _ =
  if !Surface.retirement_enabled then (

    let path = "vec-dup-valid-scan.karda" in
    let src = "VALID-LOWER >= 1\nVALID-LOWER >= 2\n" in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"vector-dup-valid-scan" src
      ~shape:"retired residual-vector route";
    assert_retired_located ~label:"vector-dup-valid-scan" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "vec-dup-valid-scan.karda" in
    let src = "VALID-LOWER >= 1\nVALID-LOWER >= 2\n" in
    assert_equal ~printer:Fun.id
      ("karda vector line 2, column 1: " ^ legacy_dup_valid_lower)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id legacy_dup_valid_lower d.message;
    assert_primary ~path ~line:2 ~col_start:1 ~col_end:12 d
  )

let test_vector_duplicate_valid_lower_end_scan _ =
  if !Surface.retirement_enabled then (

    let path = "vec-dup-valid-end.karda" in
    let src = "VALID-LOWER >= DATUM-DEADLINE\nVALID-LOWER >= 1\n" in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"vector-dup-valid-end" src
      ~shape:"retired residual-vector route";
    assert_retired_located ~label:"vector-dup-valid-end" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "vec-dup-valid-end.karda" in
    let src = "VALID-LOWER >= DATUM-DEADLINE\nVALID-LOWER >= 1\n" in
    assert_equal ~printer:Fun.id
      ("karda vector line 2, column 1: " ^ legacy_dup_valid_lower)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id legacy_dup_valid_lower d.message;
    assert_primary ~path ~line:2 ~col_start:1 ~col_end:12 d
  )

let legacy_mint_mix =
  "karda vector MINT-ONE/AUTHORITY: minting legs cannot be combined with \
   SIGNER, ASSERT ... IN SIGNERS, SIGNER-COUNT, VALID-LOWER, PAID-TO, or \
   `&/ ()`"


let test_vector_mint_signer_scan_first _ =
  if !Surface.retirement_enabled then (

    let path = "vec-mint-signer-scan.karda" in
    let src = "MINT-ONE\nSIGNER \"x\"\n" in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"vector-mint-signer-scan" src
      ~shape:"retired residual-vector route";
    assert_retired_located ~label:"vector-mint-signer-scan" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "vec-mint-signer-scan.karda" in
    let src = "MINT-ONE\nSIGNER \"x\"\n" in
    assert_equal ~printer:Fun.id legacy_mint_mix (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id legacy_mint_mix d.message;
    (* end-of-scan: span follows last leg hit (whole SIGNER line). *)
    assert_primary ~path ~line:2 ~col_start:1 ~col_end:11 d
  )

let test_vector_mint_signer_end_scan _ =
  if !Surface.retirement_enabled then (

    let path = "vec-mint-signer-end.karda" in
    let src = "SIGNER \"x\"\nMINT-ONE\n" in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"vector-mint-signer-end" src
      ~shape:"retired residual-vector route";
    assert_retired_located ~label:"vector-mint-signer-end" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "vec-mint-signer-end.karda" in
    let src = "SIGNER \"x\"\nMINT-ONE\n" in
    assert_equal ~printer:Fun.id
      ("karda vector line 2, column 1: " ^ legacy_mint_mix)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id legacy_mint_mix d.message;
    assert_primary ~path ~line:2 ~col_start:1 ~col_end:9 d
  )

let legacy_dup_mode =
  "karda vector MODE: multiple MODE directives"


let test_vector_duplicate_mode_order_swap _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: duplicate MODE directives retire as non-locked sources. *)
    let src_a = "MODE RESIDUAL\nMODE FIXTURE-RESIDUAL\n" in
    let src_b = "MODE FIXTURE-RESIDUAL\nMODE RESIDUAL\n" in
    assert_retired_auto ~label:"auto-dup-mode-a" src_a
      ~shape:"not the locked module form";
    assert_retired_auto ~label:"auto-dup-mode-b" src_b
      ~shape:"not the locked module form";
    assert_retired_located ~label:"located-dup-mode-a" ~path:"vec-dup-mode-a.karda"
      src_a
      ~shape:"not the locked module form";
    assert_retired_located ~label:"located-dup-mode-b" ~path:"vec-dup-mode-b.karda"
      src_b
      ~shape:"not the locked module form"
  ) else (

    let src_a = "MODE RESIDUAL\nMODE FIXTURE-RESIDUAL\n" in
    let src_b = "MODE FIXTURE-RESIDUAL\nMODE RESIDUAL\n" in
    assert_equal ~printer:Fun.id
      ("karda vector line 2, column 1: " ^ legacy_dup_mode)
      (auto_message src_a);
    assert_equal ~printer:Fun.id
      ("karda vector line 2, column 1: " ^ legacy_dup_mode)
      (auto_message src_b);
    List.iter
      (fun (path, src) ->
        let out =
          assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
        in
        assert_no_artifacts out;
        let d = sole_error out in
        assert_equal Diag.Lowering d.origin;
        assert_equal ~printer:Fun.id legacy_dup_mode d.message;
        assert_primary ~path ~line:2 ~col_start:1 ~col_end:5 d)
      [ ("vec-dup-mode-a.karda", src_a); ("vec-dup-mode-b.karda", src_b) ]
  )

let legacy_signer_count_n_zero =
  "karda vector SIGNER-COUNT: threshold must be greater than zero"


let test_vector_signer_count_threshold_zero _ =
  if !Surface.retirement_enabled then (

    let path = "vec-sc-zero.karda" in
    let src = "SIGNER-COUNT 0 OF \"alice\"\n" in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"vector-sc-threshold-zero" src
      ~shape:"retired residual-vector route";
    assert_retired_located ~label:"vector-sc-threshold-zero" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "vec-sc-zero.karda" in
    let src = "SIGNER-COUNT 0 OF \"alice\"\n" in
    assert_equal ~printer:Fun.id
      ("karda vector line 1, column 1: " ^ legacy_signer_count_n_zero)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id legacy_signer_count_n_zero d.message;
    assert_primary ~path ~line:1 ~col_start:1 ~col_end:13 d
  )

let test_syntax_failure_located _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: unparsable sources retire before syntax diagnostics. *)
    assert_retired_located ~label:"syntax-located" ~path:"syntax-hole.karda"
      "authorized: [\n"
      ~shape:"not the locked module form"
  ) else (

    let path = "syntax-hole.karda" in
    let src = "authorized: [\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal Diag.Parser d.origin;
    assert_equal ~printer:Fun.id "KARD-E2001" d.code;
    match d.primary with
    | None -> assert_failure "primary required"
    | Some loc ->
        assert_equal path loc.filename;
        assert_bool "line > 0" (loc.line_start > 0)
  )

let test_typing_failure_located _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the canonical array route retires before typing diagnostics. *)
    assert_retired_located ~label:"typing-located" ~path:"typing-scalar.karda"
      "x: 1 = 1\nrequire[\"x\"] x\n"
      ~shape:"retired canonical array route"
  ) else (

    let path = "typing-scalar.karda" in
    let src = "x: 1 = 1\nrequire[\"x\"] x\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2304" d.code;
    assert_equal Diag.Typing d.origin;
    match d.primary with
    | None -> assert_failure "primary required"
    | Some loc ->
        assert_equal path loc.filename;
        assert_equal 1 loc.line_start
  )

let test_narrowing_repeated_token_rhs_column _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_located ~label:"narrow-repeat-rhs" ~path:"narrow-repeat-rhs.karda"
      "plutus: v3\nctx: ScriptContext\n  s: Spending $ s\nrequire[\"x\"] 1\n"
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-repeat-rhs.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  s: Spending $ s\nrequire[\"x\"] 1\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2609" d.code;
    assert_equal Diag.Parser d.origin;
    (* indented; RHS `s` after `$`, not the bind `s` *)
    assert_primary ~path ~line:3 ~col_start:17 ~col_end:18 d
  )

let test_narrowing_repeated_token_constr_column _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_located ~label:"narrow-repeat-constr" ~path:"narrow-repeat-constr.karda"
      "plutus: v3\nctx: ScriptContext\n  s: s $ ctx`script\nrequire[\"x\"] 1\n"
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-repeat-constr.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  s: s $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal Diag.Parser d.origin;
    (* constructor token after `:`, not bind `s` *)
    assert_primary ~path ~line:3 ~col_start:6 ~col_end:7 d
  )

let test_narrowing_e2605_txinfo_token _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-txinfo.karda" in
    let src = "plutus: v3\n  ctx: TxInfo\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n" in
    let legacy =
      "KARD-E2605 line 2, column 1-line 2, column 1: the one argument is a \
       ScriptContext, not a TxInfo; write `ctx: ScriptContext`"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_located ~label:"narrow-e2605-txinfo" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-txinfo.karda" in
    let src = "plutus: v3\n  ctx: TxInfo\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n" in
    let legacy =
      "KARD-E2605 line 2, column 1-line 2, column 1: the one argument is a \
       ScriptContext, not a TxInfo; write `ctx: ScriptContext`"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2605" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:2 ~col_start:8 ~col_end:14 d
  )

let test_sa_e2512_underscore_value _ =
  if !Surface.retirement_enabled then (

    let path = "sa-mint-underscore.karda" in
    let src =
      "plutus: v3\npurpose: minting\n  redeemer: _\nrequire[\"x\"] 1\n"
    in
    let ia =
      "KARD-E2512 line 3, column 1-line 3, column 1: a minting source must read \
       its redeemer: the redeemer binding is what carries the Minting purpose gate"
    in
    (match Script_argument.split src with
     | Ok _ -> assert_failure "expected Error Typed.error"
     | Error e -> assert_equal ~printer:Fun.id ia (Cabol_karda.Typed.string_of_error e));
    (* FAM-1: the malformed script-argument source retires before leg diagnostics. *)
    assert_retired_auto ~label:"sa-e2512-underscore" src
      ~shape:"retired script-argument surface";
    assert_retired_located ~label:"sa-e2512-underscore" ~path src
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-mint-underscore.karda" in
    let src =
      "plutus: v3\npurpose: minting\n  redeemer: _\nrequire[\"x\"] 1\n"
    in
    let ia =
      "KARD-E2512 line 3, column 1-line 3, column 1: a minting source must read \
       its redeemer: the redeemer binding is what carries the Minting purpose gate"
    in
    (match Script_argument.split src with
     | Ok _ -> assert_failure "expected Error Typed.error"
     | Error e -> assert_equal ~printer:Fun.id ia (Cabol_karda.Typed.string_of_error e));
    (* Same G2 bridge rendering as the missing-version cases above: the
       split [Error _] reaches the auto bridge as [Typed.Refuse], which
       names the non-sentinel path. *)
    assert_equal ~printer:Fun.id ("auto.karda:" ^ ia) (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2512" d.code;
    assert_equal Diag.Parser d.origin;
    (* underscore value on indented redeemer line *)
    assert_primary ~path ~line:3 ~col_start:13 ~col_end:14 d
  )

let test_narrowing_be_e011_v1_primary _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-v1.karda" in
    let src =
      "  plutus: v1\nctx: ScriptContext\ns: Spending $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories\n"
    in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"narrow-be-e011-v1" src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"narrow-be-e011-v1" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-v1.karda" in
    let src =
      "  plutus: v1\nctx: ScriptContext\ns: Spending $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories\n"
    in
    let auto = Surface.compile_auto ~path src in
    (match auto.diagnostics with
     | d :: _ ->
         assert_equal ~printer:Fun.id "BE-E011" d.code;
         assert_equal None d.primary
     | [] -> assert_failure "expected BE-E011");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "BE-E011" d.code;
    assert_equal Diag.Backend d.origin;
    assert_primary ~path ~line:1 ~col_start:11 ~col_end:13 d
  )

let test_sa_be_e011_v2_primary _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the script-argument route retires before backend diagnostics. *)
    assert_retired_located ~label:"sa-be-e011-v2" ~path:"sa-v2.karda"
      "plutus: v2\npurpose: spending\ndatum: _\nredeemer: _\n\
       require[\"x\"] \"ben\" in tx`signatories\n"
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-v2.karda" in
    let src =
      "plutus: v2\npurpose: spending\ndatum: _\nredeemer: _\n\
       require[\"x\"] \"ben\" in tx`signatories\n"
    in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    assert_no_artifacts out;
    let d = sole_error out in
    assert_equal ~printer:Fun.id "BE-E011" d.code;
    assert_equal Diag.Backend d.origin;
    assert_primary ~path ~line:1 ~col_start:9 ~col_end:11 d
  )

let test_sa_indented_success_artifact_parity _ =
  if !Surface.retirement_enabled then (

    let path = "sa-ok-indent.karda" in
    let src =
      "plutus: v3\npurpose: spending\n  datum: [beneficiary: PaymentKeyHash]\n\
       redeemer: _\nrequire[\"claim\"] datum`beneficiary in tx`signatories\n"
    in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"sa-indent-artifact-parity" src
      ~shape:"retired script-argument surface";
    assert_retired_located ~label:"sa-indent-artifact-parity" ~path src
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-ok-indent.karda" in
    let src =
      "plutus: v3\npurpose: spending\n  datum: [beneficiary: PaymentKeyHash]\n\
       redeemer: _\nrequire[\"claim\"] datum`beneficiary in tx`signatories\n"
    in
    let auto = Surface.compile_auto ~path src in
    let located =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    match (auto.artifacts, located.artifacts) with
    | Some a, Some b ->
        assert_equal ~printer:Fun.id a.Artifacts.uplc_text b.Artifacts.uplc_text;
        assert_equal ~msg:"compact"
          a.Artifacts.uplc_compact_text b.Artifacts.uplc_compact_text;
        assert_equal ~msg:"source_map"
          a.Artifacts.source_map_v3 b.Artifacts.source_map_v3;
        assert_equal ~msg:"fingerprint"
          a.Artifacts.build_fingerprint b.Artifacts.build_fingerprint;
        assert_equal ~msg:"diag count"
          (List.length auto.diagnostics)
          (List.length located.diagnostics)
    | _ -> assert_failure "both routes must emit artifacts"
  )

let test_narrowing_minting_builder_span _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-minting-builder.karda" in
    (* Typed body over ctx`tx`signatories with a Minting cast. *)
    let src =
      "plutus: v3\nctx: ScriptContext\n\
       s: Minting $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories\n"
    in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"narrow-minting-builder-span" src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"narrow-minting-builder-span" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-minting-builder.karda" in
    (* Typed body over ctx`tx`signatories with a Minting cast. Purpose-composition
       refusals from the fragment builder must land on the constructor token. *)
    let src =
      "plutus: v3\nctx: ScriptContext\n\
       s: Minting $ ctx`script\n\
       require[\"x\"] \"ben\" in ctx`tx`signatories\n"
    in
    let auto = Surface.compile_auto ~path src in
    let located =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    match (auto.artifacts, located.artifacts) with
    | Some _, Some _ ->
        (* Happy path also retains exact public/located parity; the span
           regression below covers the refuse case via a Spending-ref leaf. *)
        ()
    | None, None ->
        let d = sole_error located in
        assert_equal Diag.Lowering d.origin;
        assert_primary ~path ~line:3 ~col_start:4 ~col_end:11 d
    | Some _, None | None, Some _ ->
        assert_failure "auto/located artifact presence must match"
  )

let test_narrowing_minting_spending_ref_builder _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-minting-ref.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n\
       Claim: [claimant: PaymentKeyHash]\n\
       s: Minting $ ctx`script\n\
       r: Claim $ ctx`redeemer\n\
       require[\"authorized\"] r`claimant in ctx`tx`signatories\n"
    in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"narrow-minting-spending-ref-builder" src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"narrow-minting-spending-ref-builder" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-minting-ref.karda" in
    (* Reach Leaf_ref under Minting is normally header-refused; this source
       keeps Minting + signatories only — covered above. Pin constructor span
       via compile_from_located after a synthetic Leaf_policy failure is not
       reachable from public syntax without E2610. Assert the happy-path
       public IA/artifacts stay exact when the refuse path is not taken. *)
    let src =
      "plutus: v3\nctx: ScriptContext\n\
       Claim: [claimant: PaymentKeyHash]\n\
       s: Minting $ ctx`script\n\
       r: Claim $ ctx`redeemer\n\
       require[\"authorized\"] r`claimant in ctx`tx`signatories\n"
    in
    let auto = Surface.compile_auto ~path src in
    let located =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    match (auto.artifacts, located.artifacts) with
    | Some a, Some b ->
        assert_equal ~printer:Fun.id a.Artifacts.uplc_text b.Artifacts.uplc_text
    | _ -> assert_failure "minting+redeemer must succeed on both routes"
  )

let test_narrowing_field_missing_name_question _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-field-missing-name.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [?: Integer]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2602 line 3, column 9-line 3, column 9: expected a field name in \
       the Vault record"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_located ~label:"located-narrow-field-missing-name" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-field-missing-name.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [?: Integer]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2602 line 3, column 9-line 3, column 9: expected a field name in \
       the Vault record"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error");
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2602" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:11 ~col_end:12 d
  )

let test_narrowing_field_missing_type_question _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-field-missing-type.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [x: ?]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy_narrow_malformed_record_e2604
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public Error E2604");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_auto ~label:"located-narrow-field-missing-type" src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"located-narrow-field-missing-type" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-field-missing-type.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [x: ?]\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy_narrow_malformed_record_e2604
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public Error E2604");
    assert_equal ~printer:Fun.id
      ("auto.karda:" ^ legacy_narrow_malformed_record_e2604)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2602" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:14 ~col_end:15 d
  )

let test_narrowing_field_empty_record _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-field-empty.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: []\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy_narrow_malformed_record_e2604
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public Error E2604");
    (* FAM-1: the malformed narrowing source retires before leg diagnostics. *)
    assert_retired_auto ~label:"located-narrow-field-empty" src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"located-narrow-field-empty" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-field-empty.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: []\n\
       s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
    in
    (match Narrowing.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy_narrow_malformed_record_e2604
           (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected public Error E2604");
    assert_equal ~printer:Fun.id
      ("auto.karda:" ^ legacy_narrow_malformed_record_e2604)
      (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2602" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:11 ~col_end:12 d
  )

let test_narrowing_field_valid_record_control _ =
  let path = "narrow-field-valid.karda" in
  let src =
    "plutus: v3\nctx: ScriptContext\n  Vault: [x: Integer]\n\
     s: Spending $ ctx`script\nrequire[\"x\"] 1\n"
  in
  (match Narrowing.split src with
   | Ok (Some _) -> ()
   | Ok None -> assert_failure "expected owned header"
   | Error e ->
       assert_bool "valid record is not empty-record E2602"
         (not
            (String.contains (Cabol_karda.Typed.string_of_error e) ']')));
  let out =
    assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
  in
  let d = sole_error out in
  assert_bool "valid record is not empty-record E2602" (d.code <> "KARD-E2602")

(** SA parser span: missing field name `[?: Type]`. *)
let test_sa_field_missing_name_question _ =
  if !Surface.retirement_enabled then (

    let path = "sa-field-missing-name.karda" in
    let src =
      "plutus: v3\npurpose: spending\n  datum: [?: Integer]\nredeemer: _\n\
       require[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 3, column 9-line 3, column 9: expected a field name in \
       the datum record"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    (* FAM-1: the malformed script-argument source retires before leg diagnostics. *)
    assert_retired_located ~label:"located-sa-field-missing-name" ~path src
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-field-missing-name.karda" in
    let src =
      "plutus: v3\npurpose: spending\n  datum: [?: Integer]\nredeemer: _\n\
       require[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 3, column 9-line 3, column 9: expected a field name in \
       the datum record"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2502" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:11 ~col_end:12 d
  )

let test_sa_field_missing_type_question _ =
  if !Surface.retirement_enabled then (

    let path = "sa-field-missing-type.karda" in
    let src =
      "plutus: v3\npurpose: spending\n  datum: [x: ?]\nredeemer: _\n\
       require[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 3, column 12-line 3, column 12: expected a type after \
       `x:`"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    (* FAM-1: the malformed script-argument source retires before leg diagnostics. *)
    assert_retired_located ~label:"located-sa-field-missing-type" ~path src
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-field-missing-type.karda" in
    let src =
      "plutus: v3\npurpose: spending\n  datum: [x: ?]\nredeemer: _\n\
       require[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 3, column 12-line 3, column 12: expected a type after \
       `x:`"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2502" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:14 ~col_end:15 d
  )

let test_sa_field_empty_record _ =
  if !Surface.retirement_enabled then (

    let path = "sa-field-empty.karda" in
    let src =
      "plutus: v3\npurpose: spending\n  datum: []\nredeemer: _\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 3, column 9-line 3, column 9: an empty datum record \
       declares nothing; write `datum: _` to ignore it"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    (* FAM-1: the malformed script-argument source retires before leg diagnostics. *)
    assert_retired_located ~label:"located-sa-field-empty" ~path src
      ~shape:"retired script-argument surface"
  ) else (

    let path = "sa-field-empty.karda" in
    let src =
      "plutus: v3\npurpose: spending\n  datum: []\nredeemer: _\nrequire[\"x\"] 1\n"
    in
    let legacy =
      "KARD-E2502 line 3, column 9-line 3, column 9: an empty datum record \
       declares nothing; write `datum: _` to ignore it"
    in
    (match Script_argument.split src with
     | Error e ->
         assert_equal ~printer:Fun.id legacy (Cabol_karda.Typed.string_of_error e)
     | Ok _ -> assert_failure "expected Error"
     | exception Invalid_argument s ->
         assert_failure ("expected Result Error, got IA: " ^ s));
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2502" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:3 ~col_start:11 ~col_end:12 d
  )

let test_sa_field_valid_record_control _ =
  let path = "sa-field-valid.karda" in
  let src =
    "plutus: v3\npurpose: spending\n  datum: [x: Integer]\nredeemer: _\n\
     require[\"x\"] 1\n"
  in
  (match Script_argument.split src with
   | Ok (Some _) -> ()
   | Ok None -> assert_failure "expected Some split"
   | Error e ->
       assert_bool "valid record is not empty-record E2502"
         (not
            (String.contains (Cabol_karda.Typed.string_of_error e) ']')));
  let out =
    assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
  in
  match out.artifacts with
  | Some _ -> ()
  | None ->
      let d = sole_error out in
      assert_bool "valid record is not empty-record E2502" (d.code <> "KARD-E2502")

(** Multi-record same field name: Fragment field sites differ (`narrow-datum-*`
    vs `narrow-redeemer-*`); no field-name collision. Indented success keeps
    compile_auto artifact parity when one narrowed signer leg is used. *)
let test_narrowing_multi_record_same_field_control _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-multi-same-field.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [beneficiary: PaymentKeyHash]\n\
       Claim: [beneficiary: PaymentKeyHash]\ns: Spending $ ctx`script\n\
       v: Vault $ s`datum\nc: Claim $ ctx`redeemer\n\
       signed: v`beneficiary in ctx`tx`signatories\n\
       require[\"claim\"] signed\n"
    in
    (match Narrowing.split src with
     | Ok (Some _) -> ()
     | Ok None -> assert_failure "expected owned header"
     | Error e ->
         assert_failure
           ("multi-record same field must split: "
           ^ Cabol_karda.Typed.string_of_error e));
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"narrow-multi-same-field-control" src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"narrow-multi-same-field-control" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-multi-same-field.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [beneficiary: PaymentKeyHash]\n\
       Claim: [beneficiary: PaymentKeyHash]\ns: Spending $ ctx`script\n\
       v: Vault $ s`datum\nc: Claim $ ctx`redeemer\n\
       signed: v`beneficiary in ctx`tx`signatories\n\
       require[\"claim\"] signed\n"
    in
    (match Narrowing.split src with
     | Ok (Some _) -> ()
     | Ok None -> assert_failure "expected owned header"
     | Error e ->
         assert_failure
           ("multi-record same field must split: "
           ^ Cabol_karda.Typed.string_of_error e));
    let auto = Surface.compile_auto ~path src in
    let located =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    match (auto.artifacts, located.artifacts) with
    | Some a, Some b ->
        assert_equal ~printer:Fun.id a.Artifacts.uplc_text b.Artifacts.uplc_text;
        assert_equal ~msg:"compact"
          a.Artifacts.uplc_compact_text b.Artifacts.uplc_compact_text;
        assert_equal ~msg:"source_map"
          a.Artifacts.source_map_v3 b.Artifacts.source_map_v3;
        assert_equal ~msg:"fingerprint"
          a.Artifacts.build_fingerprint b.Artifacts.build_fingerprint
    | None, None ->
        let d = sole_error located in
        assert_bool "not duplicate-name collision"
          (d.code <> "A4G-E-DUPLICATE-NAME")
    | _ -> assert_failure "auto/located artifact presence must match"
  )

let test_narrowing_indented_success_artifact_parity _ =
  if !Surface.retirement_enabled then (

    let path = "narrow-ok-indent.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [beneficiary: PaymentKeyHash]\n\
       s: Spending $ ctx`script\nv: Vault $ s`datum\n\
       require[\"claim\"] v`beneficiary in ctx`tx`signatories\n"
    in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"narrow-indent-artifact-parity" src
      ~shape:"retired narrowing surface";
    assert_retired_located ~label:"narrow-indent-artifact-parity" ~path src
      ~shape:"retired narrowing surface"
  ) else (

    let path = "narrow-ok-indent.karda" in
    let src =
      "plutus: v3\nctx: ScriptContext\n  Vault: [beneficiary: PaymentKeyHash]\n\
       s: Spending $ ctx`script\nv: Vault $ s`datum\n\
       require[\"claim\"] v`beneficiary in ctx`tx`signatories\n"
    in
    let auto = Surface.compile_auto ~path src in
    let located =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    match (auto.artifacts, located.artifacts) with
    | Some a, Some b ->
        assert_equal ~printer:Fun.id a.Artifacts.uplc_text b.Artifacts.uplc_text;
        assert_equal ~msg:"compact"
          a.Artifacts.uplc_compact_text b.Artifacts.uplc_compact_text;
        assert_equal ~msg:"source_map"
          a.Artifacts.source_map_v3 b.Artifacts.source_map_v3;
        assert_equal ~msg:"fingerprint"
          a.Artifacts.build_fingerprint b.Artifacts.build_fingerprint;
        assert_equal ~msg:"diag count"
          (List.length auto.diagnostics)
          (List.length located.diagnostics)
    | _ -> assert_failure "both routes must emit artifacts"
  )

let legacy_redeemer_both =
  "karda vector redeemer: REDEEMER-IS and REDEEMER-SHA256 cannot be combined"


let test_vector_redeemer_is_sha256_conflict_span _ =
  if !Surface.retirement_enabled then (

    let path = "vec-redeemer-both.karda" in
    let src =
      "REDEEMER-IS \"hi\"\n  REDEEMER-SHA256 \
       \"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\"\n"
    in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"vector-redeemer-both-span" src
      ~shape:"retired residual-vector route";
    assert_retired_located ~label:"vector-redeemer-both-span" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "vec-redeemer-both.karda" in
    let src =
      "REDEEMER-IS \"hi\"\n  REDEEMER-SHA256 \
       \"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\"\n"
    in
    assert_equal ~printer:Fun.id legacy_redeemer_both (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2400" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id legacy_redeemer_both d.message;
    assert_primary ~path ~line:2 ~col_start:3 ~col_end:18 d
  )

let legacy_datum_paid =
  "karda vector datum deadline: VALID-LOWER >= DATUM-DEADLINE composes with \
   ASSERT ... IN SIGNERS only; PAID-TO and SIGNER-COUNT are not yet wired to \
   this route"


let test_vector_datum_deadline_paid_conflict_span _ =
  if !Surface.retirement_enabled then (

    let path = "vec-datum-paid.karda" in
    let src =
      "VALID-LOWER >= DATUM-DEADLINE\n  PAID-TO \"addr\" >= 1\n"
    in
    (* FAM-1: the retired route refuses on both entries. *)
    assert_retired_auto ~label:"vector-datum-paid-span" src
      ~shape:"retired residual-vector route";
    assert_retired_located ~label:"vector-datum-paid-span" ~path src
      ~shape:"retired residual-vector route"
  ) else (

    let path = "vec-datum-paid.karda" in
    let src =
      "VALID-LOWER >= DATUM-DEADLINE\n  PAID-TO \"addr\" >= 1\n"
    in
    assert_equal ~printer:Fun.id legacy_datum_paid (auto_message src);
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2400" d.code;
    assert_equal Diag.Lowering d.origin;
    assert_equal ~printer:Fun.id legacy_datum_paid d.message;
    assert_primary ~path ~line:2 ~col_start:3 ~col_end:10 d
  )

let test_vector_malformed_signer_indented _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the malformed residual-vector source retires before the old
       E2400 leg diagnostic runs. *)
    assert_retired_located ~label:"vector-malformed-signer-indent"
      ~path:"vec-bad-signer.karda" "  SIGNER\n"
      ~shape:"retired residual-vector route"
  ) else (

    let path = "vec-bad-signer.karda" in
    let src = "  SIGNER\n" in
    let out =
      assert_no_exception_escape (fun () -> Surface.compile_located ~path src)
    in
    let d = sole_error out in
    assert_equal ~printer:Fun.id "KARD-E2400" d.code;
    assert_equal Diag.Parser d.origin;
    assert_primary ~path ~line:1 ~col_start:3 ~col_end:9 d
  )

let fc03_public_source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let test_success_parity_fc03_with_source_map _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the canonical array FC03 source retires on both entries. *)
    assert_retired_auto ~label:"success-parity-fc03-smap" fc03_public_source
      ~shape:"retired canonical array route";
    assert_retired_located ~label:"success-parity-fc03-smap"
      ~path:"fc03-parity.karda" fc03_public_source
      ~shape:"retired canonical array route"
  ) else (

    let path = "fc03-parity.karda" in
    let auto = Surface.compile_auto ~path fc03_public_source in
    let located =
      assert_no_exception_escape (fun () ->
          Surface.compile_located ~path fc03_public_source)
    in
    assert_equal ~msg:"diag count" (List.length auto.diagnostics)
      (List.length located.diagnostics);
    match (auto.artifacts, located.artifacts) with
    | None, _ | _, None -> assert_failure "both routes must emit artifacts"
    | Some a, Some b ->
        assert_equal ~printer:Fun.id a.Artifacts.uplc_text b.Artifacts.uplc_text;
        assert_equal ~msg:"compact"
          a.Artifacts.uplc_compact_text b.Artifacts.uplc_compact_text;
        assert_equal ~msg:"source_map"
          a.Artifacts.source_map_v3 b.Artifacts.source_map_v3;
        assert_equal ~printer:Fun.id a.Artifacts.build_fingerprint
          b.Artifacts.build_fingerprint;
        (match a.Artifacts.source_map_v3 with
         | None -> assert_failure "FC03 must emit Some source_map_v3"
         | Some map ->
             assert_bool "nonempty map" (String.length map > 0);
             (match
                SMap.validate_generated_text ~empty_policy:SMap.Require_nonempty
                  ~generated_text:a.Artifacts.uplc_text map
              with
              | Error err ->
                  assert_failure
                    ("SMv3 validate_generated_text: " ^ SMap.error_to_string err)
              | Ok decoded ->
                  assert_bool "named mappings"
                    (decoded.SMap.named_mappings <> [])));
        assert_bool "pretty nonempty" (String.length a.Artifacts.uplc_text > 0)
  )

let suite =
  "fl-w2-compile-located"
  >::: [
         "auto-legacy-vector-empty" >:: test_auto_legacy_vector_empty;
         "auto-redeemer-validity-composes" >:: test_auto_vector_redeemer_validity_composes;
         "auto-legacy-redeemer-paid" >:: test_auto_legacy_vector_redeemer_paid;
         "auto-legacy-threshold-validity" >:: test_auto_legacy_threshold_validity;
         "auto-legacy-syntax" >:: test_auto_legacy_syntax;
         "auto-legacy-typing" >:: test_auto_legacy_typing;
         "auto-legacy-narrowing" >:: test_auto_legacy_narrowing_missing_version;
         "auto-legacy-script-argument" >:: test_auto_legacy_script_argument_missing_version;
         "narrowing-split-error-legacy" >:: test_narrowing_split_error_legacy;
         "script-argument-split-ia-legacy" >:: test_script_argument_split_ia_legacy;
         "auto-legacy-table" >:: test_auto_legacy_table;
         "auto-legacy-e2215" >:: test_auto_legacy_e2215;
         "family-policy-sha-public-vs-located"
         >:: test_family_policy_public_sha_span_vs_located;
         "located-narrowing-e2615" >:: test_located_narrowing_e2615;
         "located-script-argument-e2511" >:: test_located_script_argument_e2511;
         "located-narrow-two-validity" >:: test_narrowing_two_validity_indented;
         "located-sa-two-validity" >:: test_script_argument_two_validity_indented;
         "success-parity-narrowing" >:: test_success_parity_narrowing;
         "success-parity-script-argument"
         >:: test_success_parity_script_argument;
         "located-table" >:: test_located_table_retirement_native;
         "located-empty-vector" >:: test_located_empty_vector_shape;
         "located-redeemer-validity" >:: test_located_redeemer_with_validity;
         "located-redeemer-paid" >:: test_located_redeemer_with_paid;
         "located-threshold-validity" >:: test_located_threshold_with_validity;
         "located-redeemer-threshold" >:: test_located_redeemer_with_signer_threshold;
         "located-threshold-decoy" >:: test_located_threshold_decoy_ignored;
         "located-validity-decoy" >:: test_located_validity_decoy_ignored;
         "located-sa-missing-version" >:: test_script_argument_missing_version;
         "located-sa-missing-version-indented"
         >:: test_script_argument_missing_version_indented;
         "located-narrow-missing-version" >:: test_narrowing_missing_version;
         "located-narrow-bad-plutus" >:: test_narrowing_malformed_plutus_version;
         "located-narrow-bad-plutus-indented"
         >:: test_narrowing_malformed_plutus_version_indented;
         "located-sa-bad-purpose" >:: test_script_argument_malformed_purpose;
         "located-sa-bad-purpose-indented"
         >:: test_script_argument_malformed_purpose_indented;
         "located-sa-purpose-after-body-indented"
         >:: test_script_argument_declaration_after_body_indented;
         "located-sa-missing-purpose-indented"
         >:: test_script_argument_missing_purpose_indented;
         "located-narrow-missing-arg-indented"
         >:: test_narrowing_missing_argument_indented;
         "located-narrow-removed-purpose-indented"
         >:: test_narrowing_removed_purpose_indented;
         "public-split-bad-plutus-legacy"
         >:: test_public_split_malformed_plutus_legacy;
         "public-split-bad-purpose-legacy"
         >:: test_public_split_malformed_purpose_legacy;
         "no-module-level-split-native-refs"
         >:: test_no_module_level_split_native_refs;
         "constr-case-typing" >:: test_constr_case_origin_typing;
         "malformed-assert-vector" >:: test_malformed_assert_in_signers_vector;
         "malformed-assert-indent" >:: test_malformed_assert_indent_span;
         "malformed-assert-percent-comment"
         >:: test_malformed_assert_percent_comment;
         "malformed-assert-slash-comment"
         >:: test_malformed_assert_slash_comment;
         "assert-table-decoy-e1008" >:: test_assert_table_decoy_keeps_e1008;
         "public-split-unknown-field-type-point"
         >:: test_public_split_unknown_field_type_point;
         "located-narrow-dup-field-second"
         >:: test_narrowing_duplicate_field_second_token;
         "located-sa-dup-field-second"
         >:: test_script_argument_duplicate_field_second_token;
         "located-array-dup-mint-lowering"
         >:: test_array_live_duplicate_mint_compile_lowering;
         "located-array-fuse-lowering"
         >:: test_array_live_fuse_unsupported_lowering;
         "array-phase-parser" >:: test_array_live_phase_parser;
         "array-phase-typing" >:: test_array_live_phase_typing;
         "array-phase-lowering" >:: test_array_live_phase_lowering;
         "surface-array-single-pass-shape"
         >:: test_surface_array_single_pass_code_shape;
         "surface-array-located-success" >:: test_surface_array_compile_located_success;
         "surface-array-parse-negative" >:: test_surface_array_parse_negative_parity;
         "located-sa-unused-field-indented"
         >:: test_script_argument_unused_field_indented;
         "located-family-threshold-le0"
         >:: test_family_threshold_le0_lowering;
         "located-family-threshold-gt-m"
         >:: test_family_threshold_gt_m_lowering;
         "located-family-dup-authorized"
         >:: test_family_duplicate_authorized_lowering;
         "located-family-empty-signer"
         >:: test_family_empty_signer_lowering;
         "located-family-dup-authorized-indented"
         >:: test_family_duplicate_authorized_indented;
         "located-family-threshold-le0-indented"
         >:: test_family_threshold_le0_indented;
         "family-blank-full-m-succeeds-auto"
         >:: test_family_blank_signer_full_m_succeeds_auto;
         "located-family-threshold-decoy"
         >:: test_family_threshold_decoy_expression;
         "located-narrow-dup-record-later"
         >:: test_narrowing_duplicate_record_later_token;
         "located-narrow-dup-constr-later"
         >:: test_narrowing_duplicate_constr_later_token;
         "located-narrow-dup-tag-later"
         >:: test_narrowing_duplicate_constr_tag_later_token;
         "located-narrow-malformed-field-1x"
         >:: test_narrowing_malformed_field_name_1x;
         "located-narrow-unknown-field-type"
         >:: test_narrowing_unknown_record_field_type;
         "located-narrow-record-missing-colon"
         >:: test_narrowing_record_missing_colon;
         "located-narrow-body-array-not-stolen"
         >:: test_narrowing_body_array_not_stolen;
         "located-narrow-unknown-type-no-decoy"
         >:: test_narrowing_unknown_type_no_decoy;
         "located-narrow-missing-colon-no-decoy"
         >:: test_narrowing_missing_colon_no_decoy;
         "located-narrow-body-array-not-header"
         >:: test_narrowing_body_array_not_header_candidate;
         "located-narrow-constr-nonnumeric"
         >:: test_narrowing_constr_nonnumeric_tag;
         "located-narrow-constr-overflow"
         >:: test_narrowing_constr_overflow_tag;
         "located-narrow-constr-malformed-tail"
         >:: test_narrowing_constr_malformed_tail;
         "located-narrow-constr-valid-control"
         >:: test_narrowing_constr_valid_empty_control;
         "sa-split-body-empty-headers"
         >:: test_script_argument_split_body_empty_headers;
         "located-sa-datum-missing-colon"
         >:: test_script_argument_datum_missing_colon_indented;
         "located-sa-redeemer-missing-colon"
         >:: test_script_argument_redeemer_missing_colon_indented;
         "located-unsupported-e2213-lowering"
         >:: test_well_typed_unsupported_e2213_lowering;
         "located-fc05-noncanonical-lowering"
         >:: test_fc05_noncanonical_selector_lowering;
         "located-fc05-noncanonical-indent"
         >:: test_fc05_noncanonical_selector_indented_literal;
         "located-narrow-record-then-constr-collision"
         >:: test_narrowing_record_then_constr_collision_later;
         "located-narrow-constr-then-record-collision"
         >:: test_narrowing_constr_then_record_collision_later;
         "located-narrow-reserved-record-in"
         >:: test_narrowing_reserved_record_name_in;
         "located-narrow-reserved-bind-in"
         >:: test_narrowing_reserved_bind_in_spending;
         "located-narrow-unknown-ctor-token"
         >:: test_narrowing_unknown_constructor_token;
         "vector-unknown-line" >:: test_vector_unknown_line_located;
         "auto-legacy-vacuous-then-signer" >:: test_auto_legacy_vacuous_then_signer;
         "auto-legacy-signer-then-vacuous" >:: test_auto_legacy_signer_then_vacuous;
         "located-vacuous-then-signer" >:: test_located_vacuous_then_signer;
         "located-signer-then-vacuous" >:: test_located_signer_then_vacuous_lowering;
         "vector-dup-valid-scan" >:: test_vector_duplicate_valid_lower_scan_first;
         "vector-dup-valid-end" >:: test_vector_duplicate_valid_lower_end_scan;
         "vector-mint-signer-scan" >:: test_vector_mint_signer_scan_first;
         "vector-mint-signer-end" >:: test_vector_mint_signer_end_scan;
         "vector-dup-mode-swap" >:: test_vector_duplicate_mode_order_swap;
         "vector-sc-threshold-zero" >:: test_vector_signer_count_threshold_zero;
         "mode-conflict-lowering" >:: test_mode_conflict_lowering_origin;
         "mode-conflict-unindented"
         >:: test_mode_conflict_unindented_native_and_legacy;
         "syntax-located" >:: test_syntax_failure_located;
         "typing-located" >:: test_typing_failure_located;
         "narrow-repeat-rhs" >:: test_narrowing_repeated_token_rhs_column;
         "narrow-repeat-constr" >:: test_narrowing_repeated_token_constr_column;
         "narrow-e2605-txinfo" >:: test_narrowing_e2605_txinfo_token;
         "sa-e2512-underscore" >:: test_sa_e2512_underscore_value;
         "narrow-be-e011-v1" >:: test_narrowing_be_e011_v1_primary;
         "sa-be-e011-v2" >:: test_sa_be_e011_v2_primary;
         "sa-indent-artifact-parity" >:: test_sa_indented_success_artifact_parity;
         "narrow-indent-artifact-parity"
         >:: test_narrowing_indented_success_artifact_parity;
         "narrow-multi-same-field-control"
         >:: test_narrowing_multi_record_same_field_control;
         "located-narrow-field-missing-name"
         >:: test_narrowing_field_missing_name_question;
         "located-narrow-field-missing-type"
         >:: test_narrowing_field_missing_type_question;
         "located-narrow-field-empty" >:: test_narrowing_field_empty_record;
         "located-narrow-field-valid-control"
         >:: test_narrowing_field_valid_record_control;
         "located-sa-field-missing-name" >:: test_sa_field_missing_name_question;
         "located-sa-field-missing-type" >:: test_sa_field_missing_type_question;
         "located-sa-field-empty" >:: test_sa_field_empty_record;
         "located-sa-field-valid-control" >:: test_sa_field_valid_record_control;
         "narrow-minting-builder" >:: test_narrowing_minting_builder_span;
         "narrow-minting-redeemer-parity"
         >:: test_narrowing_minting_spending_ref_builder;
         "vector-redeemer-both-span"
         >:: test_vector_redeemer_is_sha256_conflict_span;
         "vector-datum-paid-span"
         >:: test_vector_datum_deadline_paid_conflict_span;
         "vector-malformed-signer-indent"
         >:: test_vector_malformed_signer_indented;
         "success-parity-fc03-smap" >:: test_success_parity_fc03_with_source_map;
       ]

let () = run_test_tt_main suite
