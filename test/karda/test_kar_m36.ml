(* M36 — parsed-but-unlowerable surface must refuse early with precise,
   named diagnostics.

   Scan, alignment, and generic-each are refused at the type layer (existing
   KARD-E2213 pins keep their code and span; the message now says "parsed but
   not lowerable" and names the enrolled replacement). Boolean reductions
   (&/, |/) and lookup type-check but the canonical array route cannot lower
   them: Array_ir.audit_lowerable refuses them BEFORE the lowerer runs with
   the dedicated KARD-E2219 diagnostic, so a late KARD-E2213 from
   Array_ir.lower can never surface through the array pipeline.

   Test law trio for the item:
   + positive: every currently-lowering form still lowers (sum +/, & , |,
     and sha256' through the family route).
   - negative: each unlowerable form refuses with its named diagnostic.
   R: reg_M36_* carrying the original repros (the language-idiomaticity
      review's karda_anti_scan seed, the K14 boolean-reduction repro, and
      the canonical lookup repro). *)

open OUnit2
open Cabol_karda

module S = Karda.Syntax
module T = Karda.Typed
module I = Array_ir
module AL = Array_live_impl
module Diag = Cabol_backend.Diagnostic

let contains_sub ~sub value =
  let length = String.length sub in
  let limit = String.length value - length in
  let rec loop index =
    index <= limit && (String.sub value index length = sub || loop (index + 1))
  in
  length = 0 || loop 0

let parse source =
  if !Surface.retirement_enabled then (

    match S.parse source with
    | Ok program -> program
    | Error error -> assert_failure (S.string_of_parse_error error)

  (* FAM-1: the canonical array route is retired — Surface.compile_located
     now reports KARD-SURFACE-RETIRED with no artifacts instead of compiling.
     The type-layer/audit assertions above stay; only the end-to-end public
     compile segment is retired. *)
  ) else (

    match S.parse source with
    | Ok program -> program
    | Error error -> assert_failure (S.string_of_parse_error error)
  )

let assert_retired_located ~label ~path ~shape src =
  if !Surface.retirement_enabled then (

    let outcome = Surface.compile_located ~path src in
    assert_bool (label ^ ": retired route produces no artifacts")
      (match outcome.artifacts with None -> true | Some _ -> false);
    (match outcome.diagnostics with
    | [ error ] when error.severity = Diag.Error ->
        assert_equal ~msg:(label ^ ": diagnostic code") "KARD-SURFACE-RETIRED"
          error.code;
        assert_bool
          (label ^ ": expected " ^ shape ^ ", got: " ^ error.message)
          (contains_sub ~sub:shape error.message)
    | diagnostics ->
        assert_failure
          (label ^ ": expected exactly one Error diagnostic: "
          ^ String.concat "; " (List.map Diag.to_string diagnostics)))
  ) else (

    (* Retirement OFF: the older route runs as on main — it never reports
       KARD-SURFACE-RETIRED. Callers with main counterparts pin the exact
       legacy behaviour in their own OFF branches; this generic pin covers
       the lane-new callers. *)
    let outcome = Surface.compile_located ~path src in
    List.iter
      (fun error ->
        assert_bool
          (label ^ ": older route must not retire with retirement OFF, got: "
         ^ Diag.to_string error)
          (error.code <> "KARD-SURFACE-RETIRED"))
      outcome.diagnostics
  )

let fc03_schema () =
  match
    T.fc03_schema ~guard_id:"kar-m36" ~source:"tx.signatories length"
      ~maximum:(Z.of_int 3) ()
  with
  | Ok schema -> schema
  | Error error -> assert_failure (T.string_of_schema_error error)

let fc03_checked source =
  if !Surface.retirement_enabled then (

    match T.check_program ~schema:(fc03_schema ()) (parse source) with
    | Ok checked -> checked
    | Error error -> assert_failure (T.string_of_error error)
  ) else (

    match T.check_program ~schema:(fc03_schema ()) (parse source) with
    | Ok checked -> checked
    | Error error -> assert_failure (T.string_of_error error)
  )


(** + M36: every currently-lowering form still lowers. Sum (+/), Boolean
    and/or (& , |) lower through the canonical Array IR with no new refusal;
    sha256' still lowers through the enrolled family redeemer route. *)
let test_M36_lowering_forms_still_lower _ =
  if !Surface.retirement_enabled then (

    let source =
      "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
       signed: authorized in tx`signatories\n\
       votes: int' signed\n\
       count: +/ votes\n\
       enough: count >= 2\n\
       both: enough & enough\n\
       either: enough | both\n\
       require[\"at least two authorized signers\"] either"
    in
    let checked = fc03_checked source in
    match I.audit_lowerable checked with
    | Error error ->
        assert_failure ("lowering forms must pass the audit: " ^ T.string_of_error error)
    | Ok () -> (
        match I.lower_program checked with
        | Ok _plan -> ()
        | Error error ->
            assert_failure ("sum/&/| must still lower: " ^ T.string_of_error error));
    (* sha256' still lowers through the enrolled family redeemer route. *)
    let digest = String.make 64 'a' in
    let hashlock_source =
      String.concat "\n"
        [ "authorized: [\"ben\"]";
          "signed: authorized in tx`signatories";
          "flags: int' signed";
          "count: +/ flags";
          "signer_ok: count >= 1";
          "hash_ok: sha256' redeemer`message = \"" ^ digest ^ "\"";
          "ok: signer_ok & hash_ok";
          "require[\"claim\"] ok" ]
    in
    (* FAM-1: the family redeemer route is retired — the same source now
       refuses through the public compile. *)
    assert_retired_located ~label:"sha256'" ~path:"m36-sha256.karda"
      ~shape:"retired canonical array route" hashlock_source
  ) else (

    let source =
      "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
       signed: authorized in tx`signatories\n\
       votes: int' signed\n\
       count: +/ votes\n\
       enough: count >= 2\n\
       both: enough & enough\n\
       either: enough | both\n\
       require[\"at least two authorized signers\"] either"
    in
    let checked = fc03_checked source in
    match I.audit_lowerable checked with
    | Error error ->
        assert_failure ("lowering forms must pass the audit: " ^ T.string_of_error error)
    | Ok () -> (
        match I.lower_program checked with
        | Ok _plan -> ()
        | Error error ->
            assert_failure ("sum/&/| must still lower: " ^ T.string_of_error error));
    (* sha256' still lowers through the enrolled family redeemer route. *)
    let digest = String.make 64 'a' in
    let hashlock_source =
      String.concat "\n"
        [ "authorized: [\"ben\"]";
          "signed: authorized in tx`signatories";
          "flags: int' signed";
          "count: +/ flags";
          "signer_ok: count >= 1";
          "hash_ok: sha256' redeemer`message = \"" ^ digest ^ "\"";
          "ok: signer_ok & hash_ok";
          "require[\"claim\"] ok" ]
    in
    let outcome = Surface.compile_located ~path:"m36-sha256.karda" hashlock_source in
    (match outcome.artifacts with
     | Some _ -> ()
     | None ->
         assert_failure
           ("sha256' must still lower through the family route: "
           ^ String.concat "; "
               (List.map Diag.to_string outcome.diagnostics)));
    Diag.has_error outcome.diagnostics
    |> assert_equal ~msg:"sha256' route has no error diagnostics" false
  )


(** - M36: scan refuses at the type layer with the precise not-lowerable
    message (code and span stay KARD-E2213 + expression span). *)
let test_M36_scan_refuses_named _ =
  if !Surface.retirement_enabled then (

    match T.check_program (parse "xs: [1; 2]\nresult: +\\ xs") with
    | Ok _ -> assert_failure "scan must not type-check"
    | Error error ->
        assert_equal "KARD-E2213" error.T.code;
        assert_equal "line 2, column 9-line 2, column 14"
          (S.string_of_span error.T.span);
        assert_bool "scan names the replacement"
          (contains_sub
             ~sub:"scan `+\\` is parsed but not lowerable"
             error.T.message);
        assert_bool "scan says use the sum reduction"
          (contains_sub ~sub:"`+/`" error.T.message)
  ) else (

    match T.check_program (parse "xs: [1; 2]\nresult: +\\ xs") with
    | Ok _ -> assert_failure "scan must not type-check"
    | Error error ->
        assert_equal "KARD-E2213" error.T.code;
        assert_equal "line 2, column 9-line 2, column 14"
          (S.string_of_span error.T.span);
        assert_bool "scan names the replacement"
          (contains_sub
             ~sub:"scan `+\\` is parsed but not lowerable"
             error.T.message);
        assert_bool "scan says use the sum reduction"
          (contains_sub ~sub:"`+/`" error.T.message)
  )


(** - M36: alignment refuses with the precise not-lowerable message. *)
let test_M36_alignment_refuses_named _ =
  if !Surface.retirement_enabled then (

    let source =
      "xs: [1; 2]\ny: [3; 4]\nasset: 0\nresult: align[xs; y; on:asset; missing:0]"
    in
    match T.check_program (parse source) with
    | Ok _ -> assert_failure "alignment must not type-check"
    | Error error ->
        assert_equal "KARD-E2213" error.T.code;
        assert_equal "line 4, column 9-line 4, column 42"
          (S.string_of_span error.T.span);
        assert_bool "alignment names the replacement"
          (contains_sub
             ~sub:"align[...] is parsed but not lowerable"
             error.T.message)
  ) else (

    let source =
      "xs: [1; 2]\ny: [3; 4]\nasset: 0\nresult: align[xs; y; on:asset; missing:0]"
    in
    match T.check_program (parse source) with
    | Ok _ -> assert_failure "alignment must not type-check"
    | Error error ->
        assert_equal "KARD-E2213" error.T.code;
        assert_equal "line 4, column 9-line 4, column 42"
          (S.string_of_span error.T.span);
        assert_bool "alignment names the replacement"
          (contains_sub
             ~sub:"align[...] is parsed but not lowerable"
             error.T.message)
  )


(** - M36: generic each refuses with the precise not-lowerable message
    naming the enrolled each forms. *)
let test_M36_generic_each_refuses_named _ =
  if !Surface.retirement_enabled then (

    match T.check_program (parse "xs: [1; 2]\nresult: f' xs") with
    | Ok _ -> assert_failure "generic each must not type-check"
    | Error error ->
        assert_equal "KARD-E2213" error.T.code;
        assert_bool "generic each names the replacement"
          (contains_sub
             ~sub:"generic each function `f` is parsed but not lowerable"
             error.T.message);
        assert_bool "generic each points at the enrolled each forms"
          (contains_sub ~sub:"int', credential', lovelace'" error.T.message)
  ) else (

    match T.check_program (parse "xs: [1; 2]\nresult: f' xs") with
    | Ok _ -> assert_failure "generic each must not type-check"
    | Error error ->
        assert_equal "KARD-E2213" error.T.code;
        assert_bool "generic each names the replacement"
          (contains_sub
             ~sub:"generic each function `f` is parsed but not lowerable"
             error.T.message);
        assert_bool "generic each points at the enrolled each forms"
          (contains_sub ~sub:"int', credential', lovelace'" error.T.message)
  )


(** The canonical one-shot minting program, with the mask reduced by `&/`. *)
let minting_boolean_reduction_source =
  "by_txid: tx`inputs`txid = \"1111111111111111111111111111111111111111111111111111111111111111\"\n\
   by_index: tx`inputs`index = 0\n\
   authority_matches: by_txid & by_index\n\
   authority_once: (+/ int' authority_matches) = 1\n\
   under_current: tx`mint`policy = script_info`current_policy\n\
   all_minted: &/ under_current\n\
   require[\"one-shot mint\"] (authority_once & all_minted)"

let minting_checked source =
  if !Surface.retirement_enabled then (

    match T.minting_array_schema ~guard_id:"kar-m36" () with
    | Error schema_error -> assert_failure (T.string_of_schema_error schema_error)
    | Ok schema -> (
        match T.check_program ~schema (parse source) with
        | Ok checked -> checked
        | Error error -> assert_failure (T.string_of_error error))
  ) else (

    match T.minting_array_schema ~guard_id:"kar-m36" () with
    | Error schema_error -> assert_failure (T.string_of_schema_error schema_error)
    | Ok schema -> (
        match T.check_program ~schema (parse source) with
        | Ok checked -> checked
        | Error error -> assert_failure (T.string_of_error error))
  )


(** - M36: a Boolean reduction is refused by the pre-lowering audit with the
    dedicated named diagnostic — never a late KARD-E2213 from the lowerer.
    Driven end to end through the public compile (the array route consumes
    the staged classification). *)
let test_M36_boolean_reduction_refuses_named _ =
  if !Surface.retirement_enabled then (

    let checked = minting_checked minting_boolean_reduction_source in
    (match I.audit_lowerable checked with
     | Error error ->
         assert_equal "KARD-E2219" error.T.code;
         assert_bool "boolean reduction names the route refusal"
           (contains_sub
              ~sub:"boolean reduction `&/` is parsed but not lowerable"
              error.T.message)
     | Ok () -> assert_failure "audit must refuse the boolean reduction");
    (* FAM-1: the array route is retired — the public compile now reports the
       retirement instead of the audit diagnostic. *)
    assert_retired_located ~label:"boolean reduction" ~path:"m36-boolred.karda"
      ~shape:"retired canonical array route" minting_boolean_reduction_source
  ) else (

    let checked = minting_checked minting_boolean_reduction_source in
    (match I.audit_lowerable checked with
     | Error error ->
         assert_equal "KARD-E2219" error.T.code;
         assert_bool "boolean reduction names the route refusal"
           (contains_sub
              ~sub:"boolean reduction `&/` is parsed but not lowerable"
              error.T.message)
     | Ok () -> assert_failure "audit must refuse the boolean reduction");
    let outcome =
      Surface.compile_located ~path:"m36-boolred.karda"
        minting_boolean_reduction_source
    in
    assert_bool "boolean reduction compile produces no artifacts"
      (match outcome.artifacts with None -> true | Some _ -> false);
    (match outcome.diagnostics with
     | [ error ] when error.severity = Diag.Error ->
         assert_equal "KARD-E2219" error.code;
         assert_bool "public refusal names the not-lowerable diagnostic"
           (contains_sub
              ~sub:"boolean reduction `&/` is parsed but not lowerable"
              error.message);
         assert_bool "public refusal is the audit, not the generic route miss"
           (not (contains_sub ~sub:"canonical lowering through" error.message))
     | diagnostics ->
         assert_failure
           (Printf.sprintf "expected exactly one Error diagnostic, got %d (%s)"
              (List.length diagnostics)
              (String.concat "; " (List.map Diag.to_string diagnostics))))
  )


(** - M36: lookup is refused by the pre-lowering audit with the dedicated
    named diagnostic and a use-X replacement. *)
let test_M36_lookup_refuses_named _ =
  if !Surface.retirement_enabled then (

    let schema =
      match
        T.add_keyed_projection T.default_schema ~path:[ "rows"; "values" ]
          ~key:T.Integer ~value:T.Integer ~axis:(T.Declared_row "rows")
          ~bound:(T.Static (Z.of_int 3))
      with
      | Error error -> assert_failure (T.string_of_schema_error error)
      | Ok schema -> (
          match
            T.add_projection schema ~path:[ "rows"; "keys" ] ~element:T.Integer
              ~axis:(T.Declared_row "rows") ~bound:(T.Static (Z.of_int 3))
          with
          | Ok schema -> schema
          | Error error -> assert_failure (T.string_of_schema_error error))
    in
    let checked =
      match T.check_program ~schema (parse "found: lookup[rows`values; rows`keys]") with
      | Ok checked -> checked
      | Error error -> assert_failure (T.string_of_error error)
    in
    match I.audit_lowerable checked with
    | Ok () -> assert_failure "audit must refuse lookup"
    | Error error ->
        assert_equal "KARD-E2219" error.T.code;
        assert_bool "lookup names the route refusal"
          (contains_sub
             ~sub:"lookup[...] is parsed but not lowerable"
             error.T.message);
        assert_bool "lookup names the replacement"
          (contains_sub ~sub:"membership `in`" error.T.message)
  ) else (

    let schema =
      match
        T.add_keyed_projection T.default_schema ~path:[ "rows"; "values" ]
          ~key:T.Integer ~value:T.Integer ~axis:(T.Declared_row "rows")
          ~bound:(T.Static (Z.of_int 3))
      with
      | Error error -> assert_failure (T.string_of_schema_error error)
      | Ok schema -> (
          match
            T.add_projection schema ~path:[ "rows"; "keys" ] ~element:T.Integer
              ~axis:(T.Declared_row "rows") ~bound:(T.Static (Z.of_int 3))
          with
          | Ok schema -> schema
          | Error error -> assert_failure (T.string_of_schema_error error))
    in
    let checked =
      match T.check_program ~schema (parse "found: lookup[rows`values; rows`keys]") with
      | Ok checked -> checked
      | Error error -> assert_failure (T.string_of_error error)
    in
    match I.audit_lowerable checked with
    | Ok () -> assert_failure "audit must refuse lookup"
    | Error error ->
        assert_equal "KARD-E2219" error.T.code;
        assert_bool "lookup names the route refusal"
          (contains_sub
             ~sub:"lookup[...] is parsed but not lowerable"
             error.T.message);
        assert_bool "lookup names the replacement"
          (contains_sub ~sub:"membership `in`" error.T.message)
  )


(** R reg_M36_scan — the language-idiomaticity review's canonical scan seed
    (karda_anti_scan.karda, runtime evidence K13): refused, never lowered. *)
let reg_M36_scan _ =
  if !Surface.retirement_enabled then (

    let source =
      "amounts: [5; 4; 3]\n\
       running: +\\ amounts\n\
       ok: (+/ running) >= 10\n\
       require[\"scan refused\"] ok"
    in
    match T.check_program (parse source) with
    | Ok _ -> assert_failure "scan seed must be refused"
    | Error error ->
        assert_equal "KARD-E2213" error.T.code;
        assert_bool "scan seed names the not-lowerable refusal"
          (contains_sub ~sub:"not lowerable" error.T.message)
  ) else (

    let source =
      "amounts: [5; 4; 3]\n\
       running: +\\ amounts\n\
       ok: (+/ running) >= 10\n\
       require[\"scan refused\"] ok"
    in
    match T.check_program (parse source) with
    | Ok _ -> assert_failure "scan seed must be refused"
    | Error error ->
        assert_equal "KARD-E2213" error.T.code;
        assert_bool "scan seed names the not-lowerable refusal"
          (contains_sub ~sub:"not lowerable" error.T.message)
  )


(** R reg_M36_boolean_reduction — the K14 repro
    (karda_anti_boolred.karda): the program type-checks but the canonical
    array route refuses it with the named KARD-E2219 diagnostic instead of
    the previous generic/late refusal. *)
let reg_M36_boolean_reduction _ =
  if !Surface.retirement_enabled then (

    let source =
      "credentials: credential' tx`outputs`address\n\
       matches: credentials = \"ben\"\n\
       ok: &/ matches\n\
       require[\"boolred refused\"] ok"
    in
    let checked = minting_checked source in
    match I.audit_lowerable checked with
    | Ok () -> assert_failure "boolean-reduction seed must be refused by the audit"
    | Error error ->
        assert_equal "KARD-E2219" error.T.code;
        assert_bool "seed refusal names the not-lowerable diagnostic"
          (contains_sub ~sub:"not lowerable" error.T.message)
  ) else (

    let source =
      "credentials: credential' tx`outputs`address\n\
       matches: credentials = \"ben\"\n\
       ok: &/ matches\n\
       require[\"boolred refused\"] ok"
    in
    let checked = minting_checked source in
    match I.audit_lowerable checked with
    | Ok () -> assert_failure "boolean-reduction seed must be refused by the audit"
    | Error error ->
        assert_equal "KARD-E2219" error.T.code;
        assert_bool "seed refusal names the not-lowerable diagnostic"
          (contains_sub ~sub:"not lowerable" error.T.message)
  )


(** R reg_M36_lookup — the canonical lookup repro: still refused (never
    accepted), now by the pre-lowering audit with the named diagnostic. *)
let reg_M36_lookup _ =
  if !Surface.retirement_enabled then (

    let schema =
      match
        T.add_keyed_projection T.default_schema ~path:[ "rows"; "values" ]
          ~key:T.Integer ~value:T.Integer ~axis:(T.Declared_row "rows")
          ~bound:(T.Static (Z.of_int 3))
      with
      | Error error -> assert_failure (T.string_of_schema_error error)
      | Ok schema -> (
          match
            T.add_projection schema ~path:[ "rows"; "keys" ] ~element:T.Integer
              ~axis:(T.Declared_row "rows") ~bound:(T.Static (Z.of_int 3))
          with
          | Ok schema -> schema
          | Error error -> assert_failure (T.string_of_schema_error error))
    in
    let checked =
      match
        T.check_program ~schema
          (parse "found: lookup[rows`values; rows`keys; default:7]")
      with
      | Ok checked -> checked
      | Error error -> assert_failure (T.string_of_error error)
    in
    match I.audit_lowerable checked with
    | Ok () -> assert_failure "lookup seed must be refused by the audit"
    | Error error -> assert_equal "KARD-E2219" error.T.code
  ) else (

    let schema =
      match
        T.add_keyed_projection T.default_schema ~path:[ "rows"; "values" ]
          ~key:T.Integer ~value:T.Integer ~axis:(T.Declared_row "rows")
          ~bound:(T.Static (Z.of_int 3))
      with
      | Error error -> assert_failure (T.string_of_schema_error error)
      | Ok schema -> (
          match
            T.add_projection schema ~path:[ "rows"; "keys" ] ~element:T.Integer
              ~axis:(T.Declared_row "rows") ~bound:(T.Static (Z.of_int 3))
          with
          | Ok schema -> schema
          | Error error -> assert_failure (T.string_of_schema_error error))
    in
    let checked =
      match
        T.check_program ~schema
          (parse "found: lookup[rows`values; rows`keys; default:7]")
      with
      | Ok checked -> checked
      | Error error -> assert_failure (T.string_of_error error)
    in
    match I.audit_lowerable checked with
    | Ok () -> assert_failure "lookup seed must be refused by the audit"
    | Error error -> assert_equal "KARD-E2219" error.T.code
  )


let suite =
  "karda M36 unlowerable-surface refusals" >::: [
    "M36 lowering forms still lower" >:: test_M36_lowering_forms_still_lower;
    "M36 scan refuses named" >:: test_M36_scan_refuses_named;
    "M36 alignment refuses named" >:: test_M36_alignment_refuses_named;
    "M36 generic each refuses named" >:: test_M36_generic_each_refuses_named;
    "M36 boolean reduction refuses named"
      >:: test_M36_boolean_reduction_refuses_named;
    "M36 lookup refuses named" >:: test_M36_lookup_refuses_named;
    "reg_M36_scan" >:: reg_M36_scan;
    "reg_M36_boolean_reduction" >:: reg_M36_boolean_reduction;
    "reg_M36_lookup" >:: reg_M36_lookup;
]

let () = run_test_tt_main suite
