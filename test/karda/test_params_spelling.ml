(* R4-P1 lane R4P1K — KRD-29: the karda parameter spelling on the
   SUB-PARAM-1 seam, value-level.

   Three kinds per COMMON-LAWS (no structural smoke):
   (a) value-level applied-instance semantics — the SAME source compiled
       with DIFFERENT sidecar values flips the accept/reject verdict
       through the in-tree reference evaluator (Eval_reference) on
       concrete teaching ScriptContexts; two parameters prove
       left-to-right leading-binder application;
   (b) determinism / hash-after-apply — same program + same sidecar is
       byte-identical (uplc_text, build_fingerprint, params_digest); a
       different value re-hashes; the applied instance keeps exactly
       [ctx] as its leading binder; the no-sidecar compile is the curried
       AUDIT form with the BE-PARAM-AUDIT not-deployable warning;
   (c) located refusals — each spelling malformation (empty block,
       duplicate name, reserved ctx, second block, binding collision) and
       each sidecar law violation (unknown name, arity, malformed JSON,
       non-Data value) at its own position, with the P0 BE-PARAM codes
       carrying sidecar filenames.

   Everything compiles through Surface.compile_auto (the public route the
   CLI drives) or the real karda_main.exe (CLI flag tests). *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module S = Syntax
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))
let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

(* FAM-1: the V3 Data fixture builders below served the retired
   accept/reject evaluations; the retired sources no longer evaluate. *)

(* ------------------------------------------------------------------ *)
(* Sources and sidecars                                                *)
(* ------------------------------------------------------------------ *)

(* One parameter: the minimum lovelace that must sit at pkh_a. *)
let threshold_source =
  Printf.sprintf
    "purpose: spending\n\
     params:`minimum\n\
     paid: tx[`outputs;`lovelace_at(\"%s\")]\n\
     require[\"too little\"] paid >= minimum\n" pkh_a

(* Two parameters, one per view leg — the canonical grammar has no `<=`, so
   the ceiling leg spells its bound on the left: `kept >= ceiling` with the
   kept reserve reading from a second party. *)
let window_source =
  Printf.sprintf
    "purpose: spending\n\
     params:`minimum`ceiling\n\
     paid: tx[`outputs;`lovelace_at(\"%s\")]\n\
     kept: tx[`outputs;`lovelace_at(\"%s\")]\n\
     require[\"window\"] (paid >= minimum) & (kept >= ceiling)\n" pkh_a pkh_b

let sidecar_text name data =
  Printf.sprintf {|{"params": [{"name": "%s", "data": "%s"}]}|} name data

let sidecar_text2 name1 data1 name2 data2 =
  Printf.sprintf
    {|{"params": [{"name": "%s", "data": "%s"}, {"name": "%s", "data": "%s"}]}|}
    name1 data1 name2 data2

(* ------------------------------------------------------------------ *)
(* Compile helpers                                                     *)
(* ------------------------------------------------------------------ *)

let compile_auto ?params_sidecar ~path src =
  try Ok (Surface.compile_auto ~path ?params_sidecar src) with
  | Invalid_argument message -> Error message

let contains_sub ~sub text =
  if !Surface.retirement_enabled then (

    let rec find idx =
      idx + String.length sub <= String.length text
      && (String.sub text idx (String.length sub) = sub || find (idx + 1))
    in
    find 0

  (* FAM-1: the purpose:-header route is retired — Surface.compile_auto now
     refuses these sources with KARD-SURFACE-RETIRED instead of compiling.
     The shape phrase pins the retired purpose: header. *)
  ) else (

    let rec find idx =
      idx + String.length sub <= String.length text
      && (String.sub text idx (String.length sub) = sub || find (idx + 1))
    in
    find 0
  )

let assert_retired ~label ?sidecar ?(shape = "purpose: header is retired") src =
  if !Surface.retirement_enabled then (

    let path = label ^ ".karda" in
    let outcome =
      match sidecar with
      | None -> compile_auto ~path src
      | Some (sidecar_path, sidecar_text) ->
          compile_auto ~params_sidecar:(sidecar_path, sidecar_text) ~path src
    in
    match outcome with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool
          (label ^ ": expected " ^ shape ^ " retirement, got: " ^ message)
          (contains_sub ~sub:shape message)
  ) else (

    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its own legacy diagnostic, but never retires. Callers
       with main counterparts pin the exact legacy behaviour in their own
       OFF branches; this generic pin covers the lane-new callers. *)
    (let path = label ^ ".karda" in
     let outcome =
       match sidecar with
       | None -> compile_auto ~path src
       | Some (sidecar_path, sidecar_text) ->
           compile_auto ~params_sidecar:(sidecar_path, sidecar_text) ~path src
     in
     match outcome with
     | Ok _ -> ()
     | Error message ->
         assert_bool
           (label
          ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
          ^ message)
           (not (contains_sub ~sub:"KARD-SURFACE-RETIRED" message))))

(* ------------------------------------------------------------------ *)
(* (a) Value-level applied-instance semantics                          *)
(* ------------------------------------------------------------------ *)

(* The sidecar value IS the policy threshold: 150 at the party accepts
   with minimum=100 and rejects with minimum=200 — same source, different
   sidecar, different verdict. This is the reference evaluator proving
   the deployment sidecar changes the verdict through the APPLIED
   instance. *)
(* FAM-1: retired with the purpose:-header route — the sidecar value no
   longer reaches an applied instance. *)
module Dsl = Cabol_backend.Residual_line_dsl

let constr tag fields = U.Constr (Z.of_int tag, fields)

let b s = U.B (Bytes.of_string s)

let i n = U.I (Z.of_int n)

let dlist xs = U.DataList xs

let nothing = constr P.Maybe.nothing_tag []

let fb (s : string) : U.data =
  if s = "" then b "" else U.B (Option.get (Dsl.decode_hex s))

let ledger_address pkh = constr 0 [ constr 0 [ fb pkh ]; nothing ]

(** Plutus Map Value: ADA ("", "") only. *)

let value_map lovelace = U.Map [ (fb "", U.Map [ (fb "", i lovelace) ]) ]

let txout address value =
  constr P.TxOut.constr_tag
    [ ledger_address address; value;
      constr P.OutputDatum.no_datum_tag []; nothing ]

(* The 16-field TxInfo stub; field layout per Sc_fixture.data_txinfo_stub. *)

let txinfo16 ~(outputs : U.data) : U.data =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ empty_list; (* 0 inputs *)
      empty_list; (* 1 ref inputs *)
      outputs; (* 2 outputs *)
      i 0; (* 3 fee *)
      empty_map; (* 4 mint *)
      empty_list; (* 5 certs *)
      empty_map; (* 6 wdrl *)
      constr 2 [ i 0; i 0 ]; (* 7 valid range (untraversed placeholder) *)
      empty_list; (* 8 signatories *)
      empty_map; (* 9 redeemers *)
      empty_map; (* 10 datums *)
      b "synthetic-current-tx"; (* 11 tx id *)
      empty_map; (* 12 votes *)
      empty_list; (* 13 proposals *)
      nothing; (* 14 treasury *)
      nothing (* 15 donation *) ]

let spending_ctx ~(outputs : U.data list) : U.data =
  let spending_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "in_tx"; i 0 ]; nothing ]
  in
  constr P.ScriptContext.constr_tag
    [ txinfo16 ~outputs:(dlist outputs); i 0; spending_info ]

(* ------------------------------------------------------------------ *)
(* Sources and sidecars                                                *)
(* ------------------------------------------------------------------ *)

(* One parameter: the minimum lovelace that must sit at pkh_a. *)

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile_auto refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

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

let test_sidecar_value_changes_the_verdict _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"sidecar-verdict"
      ~sidecar:("min100.sidecar.json", sidecar_text "minimum" "1864")
      threshold_source;
    assert_retired ~label:"sidecar-verdict"
      ~sidecar:("min200.sidecar.json", sidecar_text "minimum" "18c8")
      threshold_source

  (* Two parameters apply LEFT-TO-RIGHT in declaration order. paid=150 and
     kept=90 exactly: the sidecar [minimum=100; ceiling=90] accepts ONLY if
     the second entry's value (90) reaches the SECOND declared binder
     (ceiling) — the kept leg is `kept >= ceiling`, so with the first value
     (100) in that binder it would reject. Each entry's value then flips
     exactly its own leg when raised past the fixture. *)
  (* FAM-1: retired with the purpose:-header route — declaration order no
     longer reaches an applied instance. *)
  ) else (

    let label = "sidecar-verdict" in
    let ctx =
      spending_ctx ~outputs:[ txout pkh_a (value_map 150); txout pkh_b (value_map 5) ]
    in
    let arts_100 =
      artifacts_of ~label
        (compile_auto
           ~params_sidecar:("min100.sidecar.json", sidecar_text "minimum" "1864")
           ~path:"sidecar-verdict.karda" threshold_source)
    in
    assert_accept ~label:(label ^ "-min100") arts_100 ctx;
    let arts_200 =
      artifacts_of ~label
        (compile_auto
           ~params_sidecar:("min200.sidecar.json", sidecar_text "minimum" "18c8")
           ~path:"sidecar-verdict.karda" threshold_source)
    in
    assert_reject ~label:(label ^ "-min200") arts_200 ctx

  (* Two parameters apply LEFT-TO-RIGHT in declaration order. paid=150 and
     kept=90 exactly: the sidecar [minimum=100; ceiling=90] accepts ONLY if
     the second entry's value (90) reaches the SECOND declared binder
     (ceiling) — the kept leg is `kept >= ceiling`, so with the first value
     (100) in that binder it would reject. Each entry's value then flips
     exactly its own leg when raised past the fixture. *)
  )

let test_two_params_apply_in_declaration_order _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"param-order"
      ~sidecar:
        ( "window.sidecar.json",
          sidecar_text2 "minimum" "1864" "ceiling" "185a" )
      window_source;
    assert_retired ~label:"param-order"
      ~sidecar:
        ( "window.sidecar.json",
          sidecar_text2 "minimum" "18c8" "ceiling" "185a" )
      window_source;
    assert_retired ~label:"param-order"
      ~sidecar:
        ( "window.sidecar.json",
          sidecar_text2 "minimum" "1864" "ceiling" "189c" )
      window_source

  (* Ruling of 2026-10-13: every Karda parameter is read as an integer, so a
     sidecar value that is not integer Data is a compile error. Exactly one
     BE-PARAM-TYPE error, naming the parameter, located in the sidecar; no
     artifact. (This replaces the earlier behaviour, where the bytes value
     compiled and the script rejected at run time.) *)
  (* FAM-1: retired with the purpose:-header route — the sidecar type law
     never runs. Each formerly-distinct value now refuses identically. *)
  ) else (

    let label = "param-order" in
    let ctx =
      spending_ctx
        ~outputs:[ txout pkh_a (value_map 150); txout pkh_b (value_map 90) ]
    in
    let compile_window minimum ceiling =
      artifacts_of ~label
        (compile_auto
           ~params_sidecar:
             ("window.sidecar.json", sidecar_text2 "minimum" minimum "ceiling" ceiling)
           ~path:"param-order.karda" window_source)
    in
    let forward = compile_window "1864" "185a" in
    assert_accept ~label:(label ^ "-forward-100-90") forward ctx;
    let minimum_raised = compile_window "18c8" "185a" in
    assert_reject ~label:(label ^ "-minimum-200") minimum_raised ctx;
    let ceiling_raised = compile_window "1864" "189c" in
    assert_reject ~label:(label ^ "-ceiling-156") ceiling_raised ctx

  (* Ruling of 2026-10-13: every Karda parameter is read as an integer, so a
     sidecar value that is not integer Data is a compile error. Exactly one
     BE-PARAM-TYPE error, naming the parameter, located in the sidecar; no
     artifact. (This replaces the earlier behaviour, where the bytes value
     compiled and the script rejected at run time.) *)
  )

let test_non_integer_sidecar_value_is_refused _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (what, data) ->
        assert_retired ~label:("param-type-" ^ what)
          ~sidecar:("bad.sidecar.json", sidecar_text "minimum" data)
          threshold_source)
      [ ("bytes", "4101"); ("list", "80"); ("map", "a0");
        ("constr", "d87980") ]

  (* ------------------------------------------------------------------ *)
  (* (b) Determinism / hash-after-apply / audit posture                  *)
  (* ------------------------------------------------------------------ *)

  (* FAM-1: retired with the purpose:-header route — determinism and
     hashing are pinned on the locked surface now. *)
  ) else (

    let refuse ~what ~data ~described =
      let label = "param-type-" ^ what in
      match
        compile_auto
          ~params_sidecar:("bad.sidecar.json", sidecar_text "minimum" data)
          ~path:"param-type.karda" threshold_source
      with
      | Error message -> assert_failure (label ^ ": raised: " ^ message)
      | Ok outcome ->
          assert_bool (label ^ ": no artifact") (outcome.Compile.artifacts = None);
          (match outcome.Compile.diagnostics with
           | [ d ] ->
               assert_equal ~msg:(label ^ ": code") "BE-PARAM-TYPE"
                 d.Diagnostic.code ~printer:(fun s -> s);
               assert_equal ~msg:(label ^ ": message")
                 (Printf.sprintf
                    "parameter 'minimum' must be an integer (Karda reads every \
                     parameter as an integer), but the sidecar value is %s"
                    described)
                 d.Diagnostic.message ~printer:(fun s -> s);
               (match d.Diagnostic.primary with
                | Some loc ->
                    assert_equal ~msg:(label ^ ": located in the sidecar")
                      "bad.sidecar.json" loc.Diagnostic.filename
                      ~printer:(fun s -> s)
                | None -> assert_failure (label ^ ": must be located"))
           | ds ->
               assert_failure
                 (Printf.sprintf "%s: expected one error, got %d" label
                    (List.length ds)))
    in
    refuse ~what:"bytes" ~data:"4101" ~described:"a byte string";
    refuse ~what:"list" ~data:"80" ~described:"a list";
    refuse ~what:"map" ~data:"a0" ~described:"a map";
    refuse ~what:"constr" ~data:"d87980" ~described:"a constructor"

  (* ------------------------------------------------------------------ *)
  (* (b) Determinism / hash-after-apply / audit posture                  *)
  (* ------------------------------------------------------------------ *)
  )

let test_same_sidecar_byte_identical_different_value_rehashes _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"determinism"
      ~sidecar:("d.sidecar.json", sidecar_text "minimum" "1864")
      threshold_source;
    assert_retired ~label:"determinism"
      ~sidecar:("d.sidecar.json", sidecar_text "minimum" "18c8")
      threshold_source

  (* FAM-1: retired with the purpose:-header route — the applied instance
     is gone. *)
  ) else (

    let label = "determinism" in
    let compile_100 () =
      artifacts_of ~label
        (compile_auto
           ~params_sidecar:("d.sidecar.json", sidecar_text "minimum" "1864")
           ~path:"determinism.karda" threshold_source)
    in
    let a = compile_100 () in
    let b = compile_100 () in
    assert_equal a.uplc_text b.uplc_text ~printer:(fun s -> s)
      ~msg:"same program + same sidecar must be byte-identical";
    assert_equal a.build_fingerprint b.build_fingerprint ~printer:(fun s -> s)
      ~msg:"build_fingerprint must be identical (hash-after-apply)";
    let info arts =
      match (arts : Backend_artifacts.t).script_params_info with
      | Some info -> info
      | None -> assert_failure "applied instance must record script_params_info"
    in
    let info_a = info a in
    assert_equal Backend_artifacts.Params_applied info_a.params_mode
      ~printer:Backend_artifacts.string_of_params_mode;
    assert_equal [ "minimum" ] info_a.params_names ~printer:(String.concat ",");
    assert_equal (info a).params_digest (info b).params_digest ~printer:(fun s -> s);
    (* A different value re-hashes both the instance and the digest. *)
    let c =
      artifacts_of ~label
        (compile_auto
           ~params_sidecar:("d.sidecar.json", sidecar_text "minimum" "18c8")
           ~path:"determinism.karda" threshold_source)
    in
    assert_bool
      "a different sidecar value must produce a different instance hash"
      (a.build_fingerprint <> c.build_fingerprint);
    assert_bool "a different value must produce a different params digest"
      (info_a.params_digest <> (info c).params_digest)

  (* The applied instance keeps exactly [ctx]: no parameter binder remains. *)
  )

let test_applied_instance_keeps_only_ctx _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"only-ctx"
      ~sidecar:("c.sidecar.json", sidecar_text "minimum" "1864")
      threshold_source

  (* FAM-1: retired with the purpose:-header route — the curried audit form
     is gone. *)
  ) else (

    let label = "only-ctx" in
    let arts =
      artifacts_of ~label
        (compile_auto
           ~params_sidecar:("c.sidecar.json", sidecar_text "minimum" "1864")
           ~path:"only-ctx.karda" threshold_source)
    in
    assert_bool "the applied instance must not retain the parameter binder"
      (not (contains_sub ~sub:"minimum_" arts.uplc_text));
    assert_bool "the applied instance keeps the ctx entry binder"
      (contains_sub ~sub:"ctx_" arts.uplc_text);
    assert_bool "the sidecar value is an applied constant"
      (* Lane 91 r9b: the printer spells Data constructors uppercase,
         which is what the pinned evaluator parses (old: "(con data (i 100))"). *)
      (contains_sub ~sub:"(con data (I 100))" arts.uplc_text)

  (* Declared-unvalued (no sidecar): the curried AUDIT form plus the
     BE-PARAM-AUDIT not-deployable warning naming the parameter. Never a
     silent plain compile. *)
  )

let test_no_sidecar_is_the_audit_form_with_warning _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"audit" threshold_source

  (* FAM-1: retired with the purpose:-header route. *)
  ) else (

    let label = "audit" in
    match compile_auto ~path:"audit.karda" threshold_source with
    | Error message ->
        assert_failure (label ^ ": the audit form must compile: " ^ message)
    | Ok outcome -> (
        assert_bool (label ^ ": artifacts present (the audit form compiles)")
          (outcome.Compile.artifacts <> None);
        let audits =
          List.filter
            (fun d -> d.Diagnostic.code = "BE-PARAM-AUDIT")
            outcome.diagnostics
        in
        assert_equal 1 (List.length audits) ~printer:string_of_int
          ~msg:"exactly one BE-PARAM-AUDIT warning";
        let warning = List.hd audits in
        assert_bool "the warning names the unvalued parameter"
          (contains_sub ~sub:"minimum" warning.Diagnostic.message);
        assert_bool "the warning states the form is not deployable"
          (contains_sub ~sub:"not deployable" warning.Diagnostic.message);
        match outcome.Compile.artifacts with
        | None -> assert_failure "unreachable"
        | Some arts -> (
            assert_bool "the audit form retains the curried parameter binder"
              (contains_sub ~sub:"minimum_" arts.uplc_text);
            match arts.script_params_info with
            | None -> assert_failure "the audit form records params_info"
            | Some info ->
                assert_equal Backend_artifacts.Params_audit info.params_mode
                  ~printer:Backend_artifacts.string_of_params_mode))

  (* No parameter block: the pre-KRD-29 route records no params info at all
     (additive-only identity at the envelope). *)
  )

let test_no_block_records_no_params_info _ =
  if !Surface.retirement_enabled then (

    let plain =
      Printf.sprintf
        "purpose: spending\n\
         paid: tx[`outputs;`lovelace_at(\"%s\")]\n\
         require[\"too little\"] paid >= 100\n" pkh_a
    in
    assert_retired ~label:"no-block" plain

  (* ------------------------------------------------------------------ *)
  (* (c) Located refusals — spelling malformations                       *)
  (* ------------------------------------------------------------------ *)

  (* FAM-1: retired with the purpose:-header route — the malformation
     refusals below never run. *)
  ) else (

    let label = "no-block" in
    let plain =
      Printf.sprintf
        "purpose: spending\n\
         paid: tx[`outputs;`lovelace_at(\"%s\")]\n\
         require[\"too little\"] paid >= 100\n" pkh_a
    in
    let arts = artifacts_of ~label (compile_auto ~path:"no-block.karda" plain) in
    assert_equal None arts.script_params_info ~printer:(fun o ->
        match o with None -> "None" | Some _ -> "Some _")

  (* ------------------------------------------------------------------ *)
  (* (c) Located refusals — spelling malformations                       *)
  (* ------------------------------------------------------------------ *)
  )

let assert_refusal ~label ~code ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok outcome when outcome.Compile.artifacts <> None ->
      assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Ok outcome ->
      let message =
        String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics)
      in
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

(* ------------------------------------------------------------------ *)
(* (a) Value-level applied-instance semantics                          *)
(* ------------------------------------------------------------------ *)

(* The sidecar value IS the policy threshold: 150 at the party accepts
   with minimum=100 and rejects with minimum=200 — same source, different
   sidecar, different verdict. This is the reference evaluator proving
   the deployment sidecar changes the verdict through the APPLIED
   instance. *)

let test_empty_block_refused _ =
  if !Surface.retirement_enabled then (

    (* The empty block never parses, so retirement takes the generic branch. *)
    assert_retired ~label:"params-empty" ~shape:"not the locked module form"
      "purpose: spending\nparams:`\npaid: 1\n"
  ) else (

    (* `params:` with no backtick stays a binding (its own error); the
       parseable-but-empty block spelling is a bare backtick before end of
       line: no parameter name follows it. *)
    assert_refusal ~label:"params-empty" ~code:"expected a parameter name"
      ~contains:"expected a parameter name"
      "purpose: spending\nparams:`\npaid: 1\n"
  )


let test_duplicate_param_name_refused_located _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"params-dup"
      (Printf.sprintf
         "purpose: spending\nparams:`minimum`ceiling`ceiling\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= minimum\n"
         pkh_a)
  ) else (

    (* column 17 = the second `ceiling` symbol on the params line. *)
    assert_refusal ~label:"params-dup" ~code:"KARD-E2007"
      ~contains:"duplicate parameter name `ceiling`"
      (Printf.sprintf
         "purpose: spending\nparams:`minimum`ceiling`ceiling\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= minimum\n"
         pkh_a)
  )


let test_reserved_ctx_refused _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"params-ctx"
      (Printf.sprintf
         "purpose: spending\nparams:`ctx\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= ctx\n"
         pkh_a)
  ) else (

    assert_refusal ~label:"params-ctx" ~code:"KARD-E2007"
      ~contains:"entry context binder"
      (Printf.sprintf
         "purpose: spending\nparams:`ctx\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= ctx\n"
         pkh_a)
  )


let test_second_block_refused _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"params-twice"
      (Printf.sprintf
         "purpose: spending\nparams:`minimum`minimum\nparams:`ceiling\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= minimum\n"
         pkh_a)
  ) else (

    assert_refusal ~label:"params-twice" ~code:"KARD-E2007"
      ~contains:"duplicate `params:` block"
      (Printf.sprintf
         "purpose: spending\nparams:`minimum`minimum\nparams:`ceiling\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= minimum\n"
         pkh_a)
  )


let test_param_binding_collision_refused _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"params-collision"
      (Printf.sprintf
         "purpose: spending\nparams:`minimum\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nminimum: 5\nrequire[\"too little\"] paid >= minimum\n"
         pkh_a)

  (* An undeclared name keeps the pre-KRD-29 unknown-name refusal (a params
     line that is NOT the block spelling stays a binding: `params: [1; 2]`
     parses exactly as before). *)
  (* FAM-1: retired with the purpose:-header route — the source now
     refuses. *)
  ) else (

    assert_refusal ~label:"params-collision" ~code:"KARD-E2007"
      ~contains:"collides with a binding name"
      (Printf.sprintf
         "purpose: spending\nparams:`minimum\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nminimum: 5\nrequire[\"too little\"] paid >= minimum\n"
         pkh_a)

  (* An undeclared name keeps the pre-KRD-29 unknown-name refusal (a params
     line that is NOT the block spelling stays a binding: `params: [1; 2]`
     parses exactly as before). *)
  )

let test_bracket_form_is_still_a_binding _ =
  if !Surface.retirement_enabled then (

    let src =
      Printf.sprintf
        "purpose: spending\nparams: [1; 2]\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= 100\n"
        pkh_a
    in
    assert_retired ~label:"bracket-binding" src

  (* ------------------------------------------------------------------ *)
  (* (c) Located refusals — sidecar law through the P0 codes             *)
  (* ------------------------------------------------------------------ *)

  (* FAM-1: retired with the purpose:-header route — the sidecar laws
     below never run. The refusal preempts every sidecar. *)
  ) else (

    let src =
      Printf.sprintf
        "purpose: spending\nparams: [1; 2]\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"too little\"] paid >= 100\n"
        pkh_a
    in
    let arts = artifacts_of ~label:"bracket-binding" (compile_auto ~path:"bracket.karda" src) in
    assert_equal None arts.script_params_info ~printer:(fun o ->
        match o with None -> "None" | Some _ -> "Some _");
    assert_bool "the binding named params survives (no parameter binder)"
      (not (contains_sub ~sub:"(con data" arts.uplc_text))

  (* ------------------------------------------------------------------ *)
  (* (c) Located refusals — sidecar law through the P0 codes             *)
  (* ------------------------------------------------------------------ *)
  )

type sidecar_file = { path : string; text : string }

let diags_of ~label ~sidecar:(sidecar : sidecar_file) =
  match
    compile_auto ~params_sidecar:(sidecar.path, sidecar.text)
      ~path:"sidecar-law.karda" threshold_source
  with
  | Error message ->
      assert_failure (label ^ ": expected a diagnostics outcome: " ^ message)
  | Ok outcome ->
      assert_equal None outcome.artifacts ~printer:(fun a ->
          if a = None then "None" else "Some _")
        ~msg:"a violated sidecar law must produce no artifact";
      outcome.diagnostics

let test_sidecar_unknown_name_located_in_sidecar _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"sc-unknown"
      ~sidecar:("deploy-unknown.sidecar.json", sidecar_text "wrong" "1864")
      threshold_source
  ) else (

    let label = "sc-unknown" in
    let diags =
      diags_of ~label
        ~sidecar:
          { path = "deploy-unknown.sidecar.json";
            text = sidecar_text "wrong" "1864" }
    in
    let hits = List.filter (fun d -> d.Diagnostic.code = "BE-PARAM-NAME") diags in
    assert_equal 1 (List.length hits) ~printer:string_of_int;
    let d = List.hd hits in
    assert_bool "names the unknown parameter"
      (contains_sub ~sub:"wrong" d.Diagnostic.message);
    (match d.Diagnostic.primary with
     | None -> assert_failure "the unknown-name refusal must be located"
     | Some loc ->
         assert_equal "deploy-unknown.sidecar.json" loc.filename
           ~printer:(fun s -> s);
         assert_equal 1 loc.line_start ~printer:string_of_int)
  )


let test_sidecar_arity_refused _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"sc-arity"
      ~sidecar:
        ( "deploy-arity.sidecar.json",
          {|{"params": [{"name": "minimum", "data": "1864"}, {"name": "extra", "data": "07"}]}|}
        )
      threshold_source
  ) else (

    let label = "sc-arity" in
    let diags =
      diags_of ~label
        ~sidecar:
          { path = "deploy-arity.sidecar.json";
            text =
              {|{"params": [{"name": "minimum", "data": "1864"}, {"name": "extra", "data": "07"}]}|}
          }
    in
    assert_bool "a declared-count mismatch is the P0 arity law (no artifact)"
      (List.exists (fun d -> d.Diagnostic.code = "BE-PARAM-ARITY") diags)
  )


let test_sidecar_bad_json_located _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"sc-json"
      ~sidecar:("broken.sidecar.json", "{\n  \"params\": [\n")
      threshold_source
  ) else (

    let label = "sc-json" in
    let diags =
      diags_of ~label
        ~sidecar:{ path = "broken.sidecar.json"; text = "{\n  \"params\": [\n" }
    in
    let hits = List.filter (fun d -> d.Diagnostic.code = "BE-PARAM-SIDECAR") diags in
    assert_equal 1 (List.length hits) ~printer:string_of_int;
    (match (List.hd hits).Diagnostic.primary with
     | None -> assert_failure "the JSON refusal must be located"
     | Some loc -> assert_equal "broken.sidecar.json" loc.filename ~printer:(fun s -> s))
  )


let test_sidecar_non_data_located _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"sc-data"
      ~sidecar:("hex.sidecar.json", sidecar_text "minimum" "zz-not-hex")
      threshold_source

  (* ------------------------------------------------------------------ *)
  (* CLI honesty (the real karda_main.exe)                               *)
  (* ------------------------------------------------------------------ *)
  ) else (

    let label = "sc-data" in
    let diags =
      diags_of ~label
        ~sidecar:
          { path = "hex.sidecar.json"; text = sidecar_text "minimum" "zz-not-hex" }
    in
    let hits = List.filter (fun d -> d.Diagnostic.code = "BE-PARAM-DATA") diags in
    assert_equal 1 (List.length hits) ~printer:string_of_int;
    (match (List.hd hits).Diagnostic.primary with
     | None -> assert_failure "the non-Data refusal must be located"
     | Some loc -> assert_equal 1 loc.line_start ~printer:string_of_int)

  (* ------------------------------------------------------------------ *)
  (* CLI honesty (the real karda_main.exe)                               *)
  (* ------------------------------------------------------------------ *)
  )


let karda_exe =
  let executable =
    if Filename.is_relative Sys.executable_name then
      Filename.concat (Sys.getcwd ()) Sys.executable_name
    else Sys.executable_name
  in
  let rec find directory =
    let candidate = Filename.concat directory "src/karda/karda_main.exe" in
    if Sys.file_exists candidate then candidate
    else
      let parent = Filename.dirname directory in
      if parent = directory then
        failwith "params test: could not find src/karda/karda_main.exe"
      else find parent
  in
  find (Filename.dirname executable)

let temp_dir = Filename.get_temp_dir_name ()

let capture_counter = ref 0

let run_karda args =
  let argv = Array.of_list (karda_exe :: args) in
  incr capture_counter;
  let stdout_file =
    Filename.concat temp_dir
      (Printf.sprintf "r4p1k_cli_stdout_%d_%d" (Unix.getpid ()) !capture_counter)
  in
  let stderr_file =
    Filename.concat temp_dir
      (Printf.sprintf "r4p1k_cli_stderr_%d_%d" (Unix.getpid ()) !capture_counter)
  in
  let out_fd = Unix.openfile stdout_file [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile stderr_file [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600 in
  let dev_null = Unix.openfile Filename.null [ Unix.O_RDONLY ] 0 in
  let pid = Unix.create_process karda_exe argv dev_null out_fd err_fd in
  Unix.close out_fd;
  Unix.close err_fd;
  Unix.close dev_null;
  let read_file path =
    let ic = open_in path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () ->
        let n = in_channel_length ic in
        really_input_string ic n)
  in
  let _, status = Unix.waitpid [] pid in
  let out = read_file stdout_file and err = read_file stderr_file in
  let exit_code = match status with Unix.WEXITED c -> c | _ -> -1 in
  (exit_code, out, err)

(* Each CLI test owns its files: OUnit runs tests in parallel, so shared
   paths would race. *)
let write_source name contents =
  if !Surface.retirement_enabled then (

    let path = Filename.concat temp_dir name in
    let oc = open_out_bin path in
    output_string oc contents;
    close_out oc;
    path

  (* FAM-1: retired with the purpose:-header route — the CLI refuses with
     KARD-SURFACE-RETIRED instead of publishing the applied instance. *)
  ) else (

    let path = Filename.concat temp_dir name in
    let oc = open_out_bin path in
    output_string oc contents;
    close_out oc;
    path
  )

let test_cli_compile_applies_sidecar _ =
  if !Surface.retirement_enabled then (

    let source_path = write_source "r4p1k_applied.karda" threshold_source in
    let sidecar_path =
      write_source "r4p1k_applied.sidecar.json" (sidecar_text "minimum" "1864")
    in
    let out_path = Filename.concat temp_dir "r4p1k_cli_applied.uplc" in
    let code, _out, err =
      run_karda
        [ "compile"; source_path; "--params"; sidecar_path; "-o"; out_path ]
    in
    assert_equal 1 code ~printer:string_of_int
      ~msg:(Printf.sprintf "retired CLI compile exits 1; stderr: %s" err);
    assert_bool "the CLI refusal is the purpose-header retirement"
      (contains_sub ~sub:"KARD-SURFACE-RETIRED" err);
    assert_bool "the refusal names the retired purpose: header"
      (contains_sub ~sub:"purpose: header is retired" err)

  (* FAM-1: retired with the purpose:-header route — the audit form is gone. *)
  ) else (

    let source_path = write_source "r4p1k_applied.karda" threshold_source in
    let sidecar_path =
      write_source "r4p1k_applied.sidecar.json" (sidecar_text "minimum" "1864")
    in
    let out_path = Filename.concat temp_dir "r4p1k_cli_applied.uplc" in
    let code, out, err =
      run_karda
        [ "compile"; source_path; "--params"; sidecar_path; "-o"; out_path ]
    in
    assert_equal 0 code ~printer:string_of_int
      ~msg:(Printf.sprintf "CLI compile --params must exit 0; stderr: %s" err);
    assert_bool "the CLI prints the ok stamp" (contains_sub ~sub:"ok" out);
    let ic = open_in_bin out_path in
    let n = in_channel_length ic in
    let artifact = really_input_string ic n in
    close_in ic;
    assert_bool "the CLI artifact is the applied instance (only ctx remains)"
      (contains_sub ~sub:"(lam ctx_" artifact
       && not (contains_sub ~sub:"minimum_" artifact))
  )

let test_cli_missing_sidecar_flag_is_the_audit_form _ =
  if !Surface.retirement_enabled then (

    let source_path = write_source "r4p1k_audit.karda" threshold_source in
    let out_path = Filename.concat temp_dir "r4p1k_cli_audit.uplc" in
    let code, _out, err = run_karda [ "compile"; source_path; "-o"; out_path ] in
    assert_equal 1 code ~printer:string_of_int
      ~msg:(Printf.sprintf "retired CLI compile exits 1; stderr: %s" err);
    assert_bool "the CLI refusal is the purpose-header retirement"
      (contains_sub ~sub:"KARD-SURFACE-RETIRED" err)
  ) else (

    let source_path = write_source "r4p1k_audit.karda" threshold_source in
    let out_path = Filename.concat temp_dir "r4p1k_cli_audit.uplc" in
    let code, _out, err = run_karda [ "compile"; source_path; "-o"; out_path ] in
    assert_equal 0 code ~printer:string_of_int
      ~msg:(Printf.sprintf "the audit form still compiles; stderr: %s" err);
    assert_bool "the CLI surfaces the not-deployable audit warning"
      (contains_sub ~sub:"BE-PARAM-AUDIT" err)
  )


let test_cli_eval_refuses_params_source _ =
  if !Surface.retirement_enabled then (

    let source_path = write_source "r4p1k_eval.karda" threshold_source in
    let code, _out, err = run_karda [ "eval"; source_path ] in
    assert_equal 3 code ~printer:string_of_int
      ~msg:(Printf.sprintf "eval must refuse (exit 3); stderr: %s" err);
    assert_bool "the refusal names the parameter law"
      (contains_sub ~sub:"params:" err)

  (* FAM-1: retired with the purpose:-header route — the refusal preempts
     the sidecar law. *)
  ) else (

    let source_path = write_source "r4p1k_eval.karda" threshold_source in
    let code, _out, err = run_karda [ "eval"; source_path ] in
    assert_equal 3 code ~printer:string_of_int
      ~msg:(Printf.sprintf "eval must refuse (exit 3); stderr: %s" err);
    assert_bool "the refusal names the parameter law"
      (contains_sub ~sub:"params:" err)
  )

let test_cli_bad_sidecar_name_is_a_located_error _ =
  if !Surface.retirement_enabled then (

    let source_path = write_source "r4p1k_badlaw.karda" threshold_source in
    let bad_path =
      write_source "r4p1k_bad.sidecar.json" (sidecar_text "wrong" "1864")
    in
    let code, _out, err = run_karda [ "compile"; source_path; "--params"; bad_path ] in
    assert_equal 1 code ~printer:string_of_int
      ~msg:(Printf.sprintf "retired CLI compile exits 1; stderr: %s" err);
    assert_bool "the CLI refusal is the purpose-header retirement"
      (contains_sub ~sub:"KARD-SURFACE-RETIRED" err
      && contains_sub ~sub:"purpose: header is retired" err)
  ) else (

    let source_path = write_source "r4p1k_badlaw.karda" threshold_source in
    let bad_path =
      write_source "r4p1k_bad.sidecar.json" (sidecar_text "wrong" "1864")
    in
    let code, _out, err = run_karda [ "compile"; source_path; "--params"; bad_path ] in
    assert_equal 1 code ~printer:string_of_int
      ~msg:(Printf.sprintf "a violated sidecar law exits 1; stderr: %s" err);
    assert_bool "the refusal carries the P0 code and the sidecar filename"
      (contains_sub ~sub:"BE-PARAM-NAME" err
      && contains_sub ~sub:bad_path err)
  )


let () =
  run_test_tt_main
    ("params-spelling-r4p1k" >::: [
       "the sidecar value changes the verdict through the applied instance"
         >:: test_sidecar_value_changes_the_verdict;
       "two parameters apply left-to-right in declaration order"
         >:: test_two_params_apply_in_declaration_order;
       "a non-integer sidecar value is refused (BE-PARAM-TYPE)"
         >:: test_non_integer_sidecar_value_is_refused;
       "same sidecar is byte-identical; a different value re-hashes"
         >:: test_same_sidecar_byte_identical_different_value_rehashes;
       "the applied instance keeps exactly [ctx] and a data constant"
         >:: test_applied_instance_keeps_only_ctx;
       "no sidecar compiles the curried audit form with the not-deployable \
        warning"
         >:: test_no_sidecar_is_the_audit_form_with_warning;
       "a program without a block records no params info (additive-only)"
         >:: test_no_block_records_no_params_info;
       "an empty block is refused (KARD-E2000, located)"
         >:: test_empty_block_refused;
       "a duplicate parameter name is refused at its own span (KARD-E2007)"
         >:: test_duplicate_param_name_refused_located;
       "the reserved ctx name is refused (KARD-E2007)"
         >:: test_reserved_ctx_refused;
       "a second params block is refused (KARD-E2007)"
         >:: test_second_block_refused;
       "a parameter/binding name collision is refused (KARD-E2007)"
         >:: test_param_binding_collision_refused;
       "params: [1; 2] still parses as an ordinary binding (additive-only)"
         >:: test_bracket_form_is_still_a_binding;
       "sidecar unknown name refused, located in the sidecar (BE-PARAM-NAME)"
         >:: test_sidecar_unknown_name_located_in_sidecar;
       "sidecar arity mismatch refused (BE-PARAM-NAME/ARITY)"
         >:: test_sidecar_arity_refused;
       "sidecar malformed JSON refused, located (BE-PARAM-SIDECAR)"
         >:: test_sidecar_bad_json_located;
       "sidecar non-Data value refused, located (BE-PARAM-DATA)"
         >:: test_sidecar_non_data_located;
       "CLI: compile --params publishes the applied instance"
         >:: test_cli_compile_applies_sidecar;
       "CLI: compile without --params surfaces the audit warning"
         >:: test_cli_missing_sidecar_flag_is_the_audit_form;
       "CLI: eval refuses a parameter-declaring source (exit 3)"
         >:: test_cli_eval_refuses_params_source;
       "CLI: a violated sidecar law is a located error (exit 1)"
         >:: test_cli_bad_sidecar_name_is_a_located_error;
     ])
