(* R4-P0 value-level tests — compile-time script-parameter application
   (design review option i-a).

   Everything asserted here runs through the REAL pipeline:
   Compile.compile_from_cps (CPS optimize → WF → codegen → apply-params
   pre-optimize → structural → UPLC optimize → print → artifacts), with
   value-level outcomes through the in-tree reference evaluator
   (Eval_reference) and byte-exact determinism goldens committed under
   test/golden/params/.

   Regenerate the goldens mechanically:
     make update-r4p0-params-golden          (writes the pinned bytes)
     make test-r4p0-params-golden            (diffs against the pinned bytes)
*)

open OUnit2
open Cabol_backend
module C = Cabol_cps.Cps_ast
module U = Cabol_uplc.Uplc_ast

let sp = Cps_builder.synthetic_span ~filename:"params-test" ()

(* A tiny non-Regexp helper so this test does not depend on str. *)
module Str_helper = struct
  let contains (haystack : string) (needle : string) : bool =
    let n = String.length haystack and m = String.length needle in
    let rec go i =
      if i + m > n then false
      else if String.sub haystack i m = needle then true
      else go (i + 1)
    in
    m = 0 || go 0
end

(* λfee. λctx. if UnIData(fee) == 42 then halt unit else error *)
let guard_program () =
  Cps_builder.program ~name:"FEE-GUARD" ~params:[ "fee"; "ctx" ]
    ~body:
      (Cps_builder.letcont sp "eq" [ "b" ]
         (Cps_builder.if_ sp (Cps_builder.var sp "b")
            (Cps_builder.halt sp (Cps_builder.unit sp))
            (Cps_builder.error sp "fee mismatch"))
         (Cps_builder.letcont sp "cmp" [ "u" ]
            (Cps_builder.prim sp C.PEq
               [
                 Cps_builder.var sp "u";
                 Cps_builder.value sp (C.VInteger (Z.of_int 42));
               ]
               "eq")
            (Cps_builder.prim sp C.PUnIData [ Cps_builder.var sp "fee" ] "cmp")))
    ()

(* λfee. λowner. λctx. halt owner — proves BOTH positions apply in
   declaration order (owner must evaluate to 7, not 42). *)
let two_param_program () =
  Cps_builder.program ~name:"TWO-PARAM" ~params:[ "fee"; "owner"; "ctx" ]
    ~body:(Cps_builder.halt sp (Cps_builder.var sp "owner"))
    ()

let input_of (program : C.program) : Backend_input.t =
  {
    program;
    source_files = [];
    field_strategy = Backend_input.No_fields;
    language_id = "test";
    language_version = "1";
    purpose = None;
    source_map_locs = None;
  }

let param name data : Backend_config.script_param = { sp_name = name; sp_data = data }

let compile ~(config : Backend_config.t) (program : C.program) :
    Compile.compile_outcome =
  Compile.compile_from_cps config (input_of program)

(* Pinned sidecar files live in test/golden/params/ (declared as dune
   deps). The update mode writes the pinned bytes back into the source
   tree when invoked via `make update-r4p0-params-golden`. *)
let golden_dir =
  match Sys.getenv_opt "CABOL_R4P0_GOLDEN_DIR" with
  | Some dir -> dir
  | None -> "../golden/params"

let read_golden name =
  let path = Filename.concat golden_dir name in
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic;
  s

let write_golden name content =
  let path = Filename.concat golden_dir name in
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc;
  Printf.printf "wrote %s (%d bytes)\n%!" path (String.length content)

let update_mode =
  match Sys.getenv_opt "CABOL_R4P0_GOLDEN_UPDATE" with
  | Some v -> v <> "0" && v <> ""
  | None -> false

let golden_path = "fee_guard_applied.uplc"

(* Pinned sha256 over the canonical renderings (asserted exactly). *)
let digest_fee_42 = "4bca4ed0e35df50c89eecd7771469d6e3c3e1f7f0593a6e17e7ce8883c2fea0c"
let digest_two = "86b95a6a27cec324d2d837d7628b28e0b255968b3365d8e2144189dcf7947a37"
let digest_unvalued = "566dc5c9368ff60f3bb1c94453e5224ee156e72452e485a64ca4af6298e24caa"

let diags_with_code code (outcome : Compile.compile_outcome) =
  List.filter (fun d -> d.Diagnostic.code = code) outcome.diagnostics

(* ------------------------------------------------------------------ *)
(* Applied instance — the only deployable artifact                     *)
(* ------------------------------------------------------------------ *)

let test_applied_instance_golden _ =
  let config =
    let c = Backend_config.default () in
    { c with script_params = [ param "fee" (Some (U.I (Z.of_int 42))) ] }
  in
  let outcome = compile ~config (guard_program ()) in
  match outcome.artifacts with
  | None ->
      assert_failure
        (Printf.sprintf "applied instance did not compile: %s"
           (String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics)))
  | Some artifacts -> (
      assert_equal [] (diags_with_code "BE-PARAM-AUDIT" outcome)
        ~printer:(fun ds -> Printf.sprintf "%d audit warnings" (List.length ds));
      (* Envelope: applied mode, declared names, pinned digest. *)
      (match artifacts.script_params_info with
       | None -> assert_failure "script_params_info missing on applied instance"
       | Some info ->
           assert_equal Backend_artifacts.Params_applied info.params_mode
             ~printer:Backend_artifacts.string_of_params_mode;
           assert_equal [ "fee" ] info.params_names
             ~printer:(String.concat ",");
           assert_equal digest_fee_42 info.params_digest);
      (* Hash-after-apply byte golden (committed; regenerate via make). *)
      if update_mode then write_golden golden_path artifacts.uplc_text
      else
        assert_equal (read_golden golden_path) artifacts.uplc_text
          ~msg:"applied instance UPLC text must equal the committed golden"
          ~printer:(fun s -> s);
      (* The applied instance has no fee binder left. *)
      assert_bool
        "applied instance must not contain the fee binder"
        (not (Str_helper.contains artifacts.uplc_text "fee_"));
      assert_bool
        "applied instance must not contain the ctx binder applied away \
         (only ctx may remain)"
        (Str_helper.contains artifacts.uplc_text "ctx_"))

(* ------------------------------------------------------------------ *)
(* Value-level semantics through the reference evaluator               *)
(* ------------------------------------------------------------------ *)

let test_instance_accepts_when_param_matches _ =
  let config =
    let c = Backend_config.default () in
    { c with script_params = [ param "fee" (Some (U.I (Z.of_int 42))) ] }
  in
  match (compile ~config (guard_program ())).artifacts with
  | None -> assert_failure "instance (fee=42) did not compile"
  | Some artifacts -> (
      match Eval_reference.evaluate_validator artifacts with
      | success -> assert_bool "instance (fee=42) must accept"
                    (Eval_reference.is_unit_success success)
      | exception exn ->
          assert_failure
            (Printf.sprintf "evaluator raised: %s" (Printexc.to_string exn)))

let test_instance_rejects_when_param_differs _ =
  let config =
    let c = Backend_config.default () in
    { c with script_params = [ param "fee" (Some (U.I (Z.of_int 43))) ] }
  in
  match (compile ~config (guard_program ())).artifacts with
  | None -> assert_failure "instance (fee=43) did not compile"
  | Some artifacts -> (
      match Eval_reference.evaluate_validator artifacts with
      | outcome ->
          assert_bool "instance (fee=43) must reject the guard"
            (Eval_reference.is_failure outcome)
      | exception exn ->
          assert_failure
            (Printf.sprintf "evaluator raised: %s" (Printexc.to_string exn)))

let test_parameter_value_flows_to_evaluation _ =
  (* λfee. λctx. halt fee with fee = Data (I 7): the evaluated instance IS
     the sidecar value. *)
  let program =
    Cps_builder.program ~name:"VALUE-FLOW" ~params:[ "fee"; "ctx" ]
      ~body:(Cps_builder.halt sp (Cps_builder.var sp "fee"))
      ()
  in
  let config =
    let c = Backend_config.default () in
    { c with script_params = [ param "fee" (Some (U.I (Z.of_int 7))) ] }
  in
  match (compile ~config program).artifacts with
  | None -> assert_failure "value-flow instance did not compile"
  | Some artifacts -> (
      match Eval_reference.evaluate_validator artifacts with
      | Eval_reference.Success (Eval_reference.VConst (U.Data (U.I v))) ->
          assert_equal (Z.of_int 7) v ~printer:Z.to_string
      | outcome ->
          assert_failure
            (Printf.sprintf "expected the sidecar Data value, got: %s"
               (Eval_reference.string_of_outcome outcome))
      | exception exn ->
          assert_failure
            (Printf.sprintf "evaluator raised: %s" (Printexc.to_string exn)))

let test_two_params_apply_in_declaration_order _ =
  let config =
    let c = Backend_config.default () in
    {
      c with
      script_params =
        [ param "fee" (Some (U.I (Z.of_int 42)));
          param "owner" (Some (U.I (Z.of_int 7))) ];
    }
  in
  match (compile ~config (two_param_program ())).artifacts with
  | None -> assert_failure "two-param instance did not compile"
  | Some artifacts -> (
      (match artifacts.script_params_info with
       | None -> assert_failure "two-param instance must record params info"
       | Some info ->
           assert_bool "two-param digest pin" (digest_two = info.params_digest));
      match Eval_reference.evaluate_validator artifacts with
      | Eval_reference.Success (Eval_reference.VConst (U.Data (U.I v))) ->
          (* owner is the SECOND declared param — it must have received
             the second value (7), proving left-to-right application. *)
          assert_equal (Z.of_int 7) v ~printer:Z.to_string
      | outcome ->
          assert_failure
            (Printf.sprintf "expected owner's value, got: %s"
               (Eval_reference.string_of_outcome outcome)))

(* ------------------------------------------------------------------ *)
(* Determinism — same program + same sidecar = byte-identical          *)
(* ------------------------------------------------------------------ *)

let test_determinism_same_sidecar_byte_identical _ =
  let config () =
    let c = Backend_config.default () in
    { c with script_params = [ param "fee" (Some (U.I (Z.of_int 42))) ] }
  in
  let artifacts_of name (o : Compile.compile_outcome) =
    match o.artifacts with
    | Some a -> a
    | None -> failwith (name ^ ": " ^ String.concat ";" (List.map Diagnostic.to_string o.diagnostics))
  in
  let art_a = artifacts_of "a" (compile ~config:(config ()) (guard_program ()))
  and art_b = artifacts_of "b" (compile ~config:(config ()) (guard_program ())) in
  assert_equal art_a.uplc_text art_b.uplc_text ~printer:(fun s -> s)
    ~msg:"uplc_text must be byte-identical across runs";
  assert_equal art_a.build_fingerprint art_b.build_fingerprint
    ~printer:(fun s -> s) ~msg:"build_fingerprint must be identical";
  let info name = function
    | Some x -> x
    | None -> failwith name
  in
  let info_a = info "a" art_a.script_params_info
  and info_b = info "b" art_b.script_params_info in
  assert_equal info_a.params_digest info_b.params_digest ~printer:(fun s -> s);

  (* A different sidecar value MUST change the deployment hash. *)
  let config43 =
    let c = Backend_config.default () in
    { c with script_params = [ param "fee" (Some (U.I (Z.of_int 43))) ] }
  in
  match (compile ~config:config43 (guard_program ())).artifacts with
  | None -> assert_failure "instance (fee=43) did not compile"
  | Some c43 -> (
      assert_bool
        "different sidecar values must produce different instance hashes \
         (hash-after-apply)"
        (art_a.build_fingerprint <> c43.build_fingerprint);
      match c43.script_params_info with
      | None -> assert_failure "instance (fee=43) must record params info"
      | Some info43 ->
          assert_bool "different values must produce different params digests"
            (info_a.params_digest <> info43.params_digest))

(* ------------------------------------------------------------------ *)
(* Audit mode — declared-unvalued keeps the curried form, warns        *)
(* ------------------------------------------------------------------ *)

let test_audit_mode_curried_form_with_warning _ =
  let config =
    let c = Backend_config.default () in
    { c with script_params = [ param "fee" None ] }
  in
  let outcome = compile ~config (guard_program ()) in
  match outcome.artifacts with
  | None -> assert_failure "audit form did not compile"
  | Some artifacts -> (
      let audits = diags_with_code "BE-PARAM-AUDIT" outcome in
      assert_equal 1 (List.length audits) ~printer:string_of_int
        ~msg:"exactly one BE-PARAM-AUDIT warning expected";
      assert_bool "warning names the unvalued parameter"
        (Str_helper.contains (List.hd audits).Diagnostic.message "fee");
      (match artifacts.script_params_info with
       | None -> assert_failure "audit artifacts must still record params_info"
       | Some info ->
           assert_equal Backend_artifacts.Params_audit info.params_mode
             ~printer:Backend_artifacts.string_of_params_mode;
           assert_equal digest_unvalued info.params_digest);
      (* The curried audit form retains the fee binder (not deployable). *)
      assert_bool "audit form must retain the declared binder"
        (Str_helper.contains artifacts.uplc_text "fee_"))

(* ------------------------------------------------------------------ *)
(* Located refusals                                                    *)
(* ------------------------------------------------------------------ *)

let test_binder_order_law_mismatch_refused _ =
  let config =
    let c = Backend_config.default () in
    {
      c with
      script_params = [ param "wrong" (Some (U.I (Z.of_int 42))) ];
    }
  in
  let outcome = compile ~config (guard_program ()) in
  assert_equal None outcome.artifacts
    ~printer:(fun a -> if a = None then "None" else "Some _");
  let binders = diags_with_code "BE-PARAM-BINDER" outcome in
  assert_equal 1 (List.length binders) ~printer:string_of_int;
  let message = (List.hd binders).Diagnostic.message in
  assert_bool "names the declared parameter" (Str_helper.contains message "wrong");
  assert_bool "names the actual leading binder" (Str_helper.contains message "fee")

let test_more_declared_than_binders_refused _ =
  let config =
    let c = Backend_config.default () in
    {
      c with
      script_params =
        [ param "fee" (Some (U.I (Z.of_int 42)));
          param "owner" (Some (U.I (Z.of_int 7)));
          param "extra" (Some (U.I (Z.of_int 1))) ];
    }
  in
  (* The guard program has only [fee; ctx] — "extra" has no binder. *)
  let outcome = compile ~config (guard_program ()) in
  assert_equal None outcome.artifacts;
  let binders = diags_with_code "BE-PARAM-BINDER" outcome in
  assert_bool
    "a declared parameter with no matching entry binder is refused"
    (List.exists
       (fun d -> Str_helper.contains d.Diagnostic.message "no matching entry binder")
       binders)

let test_apply_leading_arity_defence _ =
  (* A term with no leading lambda cannot absorb a value. *)
  let program = U.mk_program (U.Var (U.Name ("x", 0))) in
  match Apply_params.apply_leading program ~values:[ U.I Z.one ] with
  | Ok _ -> assert_failure "application over a binder-less term must fail"
  | Error message ->
      assert_bool "arity error names the mismatch"
        (Str_helper.contains message "arity mismatch")

let test_sidecar_unknown_name_located _ =
  let text = {|{"params": [
    {"name": "freight", "data": "182a"}
  ]}|} in
  match Apply_params.parse_and_bind ~declared:[ "fee" ] ~path:"d.sidecar.json" ~text with
  | Ok _ -> assert_failure "unknown sidecar name must be refused"
  | Error diags -> (
      assert_equal 1 (List.length diags) ~printer:string_of_int;
      let d = List.hd diags in
      assert_equal "BE-PARAM-NAME" d.Diagnostic.code;
      assert_bool "names the unknown parameter"
        (Str_helper.contains d.Diagnostic.message "freight");
      (match d.primary with
       | None -> assert_failure "unknown-name refusal must be located"
       | Some loc ->
           assert_equal "d.sidecar.json" loc.filename;
           (* "freight" sits on sidecar line 2 (1-based). *)
           assert_equal 2 loc.line_start ~printer:string_of_int))

let test_sidecar_out_of_order_refused _ =
  let text =
    {|{"params": [
    {"name": "owner", "data": "07"},
    {"name": "fee", "data": "182a"}
  ]}|}
  in
  match
    Apply_params.parse_and_bind ~declared:[ "fee"; "owner" ]
      ~path:"o.sidecar.json" ~text
  with
  | Ok _ -> assert_failure "out-of-order sidecar must be refused"
  | Error diags -> (
      assert_equal 1 (List.length diags) ~printer:string_of_int;
      let d = List.hd diags in
      assert_equal "BE-PARAM-NAME" d.Diagnostic.code;
      assert_bool "explains the declaration order"
        (Str_helper.contains d.Diagnostic.message "out of order"))

let test_sidecar_arity_refused _ =
  let text = {|{"params": [{"name": "fee", "data": "182a"}]}|} in
  match
    Apply_params.parse_and_bind ~declared:[ "fee"; "owner" ]
      ~path:"a.sidecar.json" ~text
  with
  | Ok _ -> assert_failure "arity-mismatched sidecar must be refused"
  | Error diags -> (
      assert_equal 1 (List.length diags) ~printer:string_of_int;
      assert_equal "BE-PARAM-ARITY" (List.hd diags).Diagnostic.code)

let test_sidecar_non_data_located _ =
  let text = {|{"params": [
    {"name": "fee", "data": "zz-not-hex"}
  ]}|} in
  match
    Apply_params.parse_and_bind ~declared:[ "fee" ] ~path:"n.sidecar.json" ~text
  with
  | Ok _ -> assert_failure "non-Data sidecar value must be refused"
  | Error diags -> (
      assert_equal 1 (List.length diags) ~printer:string_of_int;
      let d = List.hd diags in
      assert_equal "BE-PARAM-DATA" d.Diagnostic.code;
      assert_bool "names the parameter"
        (Str_helper.contains d.Diagnostic.message "fee");
      (match d.primary with
       | None -> assert_failure "non-Data refusal must be located"
       | Some loc -> assert_equal 2 loc.line_start ~printer:string_of_int))

let test_sidecar_bad_json_located _ =
  let text = "{\n  \"params\": [\n" in
  match
    Apply_params.parse_sidecar ~path:"j.sidecar.json" ~text
  with
  | Ok _ -> assert_failure "malformed JSON must be refused"
  | Error diags -> (
      assert_equal 1 (List.length diags) ~printer:string_of_int;
      let d = List.hd diags in
      assert_equal "BE-PARAM-SIDECAR" d.Diagnostic.code;
      assert_bool "says the sidecar is not valid JSON"
        (Str_helper.contains d.Diagnostic.message "not valid JSON");
      (match d.primary with
       | None -> assert_failure "JSON refusal must be located"
       | Some loc ->
           assert_equal "j.sidecar.json" loc.filename;
           assert_bool "line within the sidecar" (loc.line_start >= 1)))

let test_sidecar_unknown_keys_fail_closed _ =
  let text = {|{"params": [{"name": "fee", "data": "182a", "extra": 1}]}|} in
  match
    Apply_params.parse_sidecar ~path:"x.sidecar.json" ~text
  with
  | Ok _ -> assert_failure "unknown entry keys must be refused"
  | Error diags ->
      assert_equal "BE-PARAM-SIDECAR" (List.hd diags).Diagnostic.code

let test_parse_and_bind_happy_path _ =
  let text =
    {|{"params": [
    {"name": "fee", "data": "182a"},
    {"name": "owner", "data": "0x07"}
  ]}|}
  in
  match
    Apply_params.parse_and_bind ~declared:[ "fee"; "owner" ]
      ~path:"ok.sidecar.json" ~text
  with
  | Error diags ->
      assert_failure
        (String.concat "; " (List.map Diagnostic.to_string diags))
  | Ok params ->
      assert_equal [ "fee"; "owner" ] (Apply_params.declared_names params)
        ~printer:(String.concat ",");
      assert_bool "both bound" (Apply_params.all_valued params);
      (* 0x18 2a = CBOR 0x18 (next byte) 0x2a → I 42; 0x07 → I 7. *)
      (match params with
       | [ { sp_data = Some (U.I a); _ }; { sp_data = Some (U.I b); _ } ] ->
           assert_equal (Z.of_int 42) a ~printer:Z.to_string;
           assert_equal (Z.of_int 7) b ~printer:Z.to_string
       | _ -> assert_failure "expected two integer-data params")

(* ------------------------------------------------------------------ *)
(* Digest canonicalization                                             *)
(* ------------------------------------------------------------------ *)

let test_digest_canonicalization _ =
  let render = Apply_params.canonical_rendering in
  (* Exact canonical bytes (pinned): names in order, canonical literals. *)
  assert_equal
    {|{"params":[{"name":"fee","data":"i(42)"}]}|}
    (render [ param "fee" (Some (U.I (Z.of_int 42))) ])
    ~printer:(fun s -> s);
  (* Equivalent CBOR spellings of one value digest identically. *)
  let text_a = {|{"params": [{"name": "fee", "data": "182A"}]}|} in
  let text_b =
    {|{"params": [ {"name": "fee",   "data": "0x18 2a"} ]}|}
  in
  let bound text =
    match
      Apply_params.parse_and_bind ~declared:[ "fee" ] ~path:"d.json" ~text
    with
    | Ok params -> Apply_params.digest params
    | Error diags -> failwith (String.concat ";" (List.map Diagnostic.to_string diags))
  in
  assert_equal (bound text_a) (bound text_b) ~printer:(fun s -> s)
    ~msg:"hex case, 0x prefix and whitespace must not change the digest";
  assert_equal digest_fee_42 (bound text_a) ~printer:(fun s -> s)

(* ------------------------------------------------------------------ *)
(* No-declaration byte-identity (additive-only)                        *)
(* ------------------------------------------------------------------ *)

let test_no_declaration_is_the_plain_route _ =
  let plain = compile ~config:(Backend_config.default ()) (guard_program ()) in
  let explicit =
    let c = Backend_config.default () in
    compile ~config:{ c with script_params = [] } (guard_program ())
  in
  let text (o : Compile.compile_outcome) =
    match o.artifacts with
    | Some a -> a.uplc_text
    | None -> failwith (String.concat ";" (List.map Diagnostic.to_string o.diagnostics))
  in
  assert_equal (text plain) (text explicit) ~printer:(fun s -> s);
  match (plain.artifacts, explicit.artifacts) with
  | Some a, Some b ->
      assert_bool "no declaration records no params info"
        (a.script_params_info = None && b.script_params_info = None)
  | _ -> assert_failure "both routes must compile"


(* Ruling of 2026-10-13: check_types gives one BE-PARAM-TYPE error per
   valued parameter whose Data does not fit its declared shape. *)
let test_check_types _ =
  let valued name d = { Backend_config.sp_name = name; sp_data = Some d } in
  let b n = U.B (Bytes.make n 'x') and i n = U.I (Z.of_int n) in
  let expect name shape label =
    { Apply_params.pe_name = name; pe_shape = shape; pe_label = label }
  in
  let expects =
    [ expect "key" (Apply_params.Bytes_data (Some 28))
        "is declared Key (28 bytes)";
      expect "amount" Apply_params.Integer_data "must be an integer";
      expect "blob" (Apply_params.Bytes_data None) "is declared Blob";
      expect "any" Apply_params.Any_data "is declared Data" ]
  in
  let message_of params =
    List.map
      (fun (d : Diagnostic.t) -> (d.Diagnostic.code, d.Diagnostic.message))
      (Apply_params.check_types ~expect:expects params)
  in
  (* Every value fits: no error. *)
  assert_equal ~msg:"all fit" []
    (message_of
       [ valued "key" (b 28); valued "amount" (i 7); valued "blob" (b 3);
         valued "any" (U.Map []) ]);
  (* Every value misfits except the Any one: one error each, in
     declaration order, with the length shown only for exact-length
     byte strings. *)
  assert_equal ~msg:"misfits" ~printer:(String.concat "|")
    (List.map (fun (c, m) -> c ^ " " ^ m)
       [ ("BE-PARAM-TYPE",
          "parameter 'key' is declared Key (28 bytes), but the sidecar \
           value is a byte string of 3 bytes");
         ("BE-PARAM-TYPE",
          "parameter 'amount' must be an integer, but the sidecar value \
           is a byte string");
         ("BE-PARAM-TYPE",
          "parameter 'blob' is declared Blob, but the sidecar value is an \
           integer") ])
    (List.map (fun (c, m) -> c ^ " " ^ m)
       (message_of
          [ valued "key" (b 3); valued "amount" (b 1); valued "blob" (i 1);
            valued "any" (i 1) ]));
  (* A byte string of the wrong length for an exact shape misfits. *)
  assert_equal ~msg:"28 bytes exactly" 1
    (List.length (message_of [ valued "key" (b 29); valued "amount" (i 1);
                               valued "blob" (b 0); valued "any" (i 1) ]));
  (* Unvalued parameters pass. *)
  assert_equal ~msg:"unvalued" []
    (message_of
       [ { Backend_config.sp_name = "key"; sp_data = None };
         valued "amount" (i 1); valued "blob" (b 1); valued "any" (i 1) ]);
  (* With the sidecar text the error is located at the first occurrence
     of the quoted name (line from 1, column from 0). *)
  let text = "{\n  \"params\": [\n    {\"name\": \"key\", \"data\": \"4103\"}\n  ]\n}" in
  match
    Apply_params.check_types ~sidecar:("p.json", text)
      ~expect:[ List.hd expects ] [ valued "key" (b 3) ]
  with
  | [ { Diagnostic.primary = Some loc; _ } ] ->
      assert_equal ~msg:"file" "p.json" loc.Diagnostic.filename;
      assert_equal ~msg:"line" 3 loc.Diagnostic.line_start;
      assert_equal ~msg:"column" 13 loc.Diagnostic.col_start
  | _ -> assert_failure "expected one located error"

(* check_types pairs by name: no dependence on length or order. *)
let test_check_types_pairs_by_name _ =
  let valued name d = { Backend_config.sp_name = name; sp_data = Some d } in
  let int_expect name =
    { Apply_params.pe_name = name; pe_shape = Apply_params.Integer_data;
      pe_label = "must be an integer" }
  in
  let bad = U.B (Bytes.make 1 'x') and ok = U.I (Z.of_int 1) in
  let names expect params =
    List.map
      (fun (d : Diagnostic.t) -> d.Diagnostic.message)
      (Apply_params.check_types ~expect params)
  in
  let one_for_b = [
    "parameter 'b' must be an integer, but the sidecar value is a byte string" ]
  in
  assert_equal ~msg:"expect [a; b], only b bound" ~printer:(String.concat "|")
    one_for_b
    (names [ int_expect "a"; int_expect "b" ] [ valued "b" bad ]);
  assert_equal ~msg:"expect [b], a and bad b bound" ~printer:(String.concat "|")
    one_for_b
    (names [ int_expect "b" ] [ valued "a" bad; valued "b" bad ]);
  assert_equal ~msg:"errors follow bound order" ~printer:(String.concat "|")
    [ "parameter 'b' must be an integer, but the sidecar value is a byte string";
      "parameter 'a' must be an integer, but the sidecar value is a byte string" ]
    (names [ int_expect "a"; int_expect "b" ]
       [ valued "b" bad; valued "a" bad ]);
  assert_equal ~msg:"no entry, no check" []
    (names [] [ valued "a" bad; valued "c" ok ])

let () =
  run_test_tt_main
    ("apply-params-r4p0" >::: [
       "applied instance equals the committed byte golden"
         >:: test_applied_instance_golden;
       "instance (fee=42) accepts through the reference evaluator"
         >:: test_instance_accepts_when_param_matches;
       "instance (fee=43) rejects through the reference evaluator"
         >:: test_instance_rejects_when_param_differs;
       "sidecar value flows to evaluation unchanged"
         >:: test_parameter_value_flows_to_evaluation;
       "two parameters apply left-to-right in declaration order"
         >:: test_two_params_apply_in_declaration_order;
       "same program + same sidecar is byte-identical; different value \
        re-hashes"
         >:: test_determinism_same_sidecar_byte_identical;
       "declared-unvalued keeps the curried audit form with a warning"
         >:: test_audit_mode_curried_form_with_warning;
       "binder-order law: wrong declared name is refused, located"
         >:: test_binder_order_law_mismatch_refused;
       "binder-order law: more declared params than binders is refused"
         >:: test_more_declared_than_binders_refused;
       "apply_leading arity defence"
         >:: test_apply_leading_arity_defence;
       "sidecar unknown name refused, located at the entry"
         >:: test_sidecar_unknown_name_located;
       "sidecar out-of-order names refused"
         >:: test_sidecar_out_of_order_refused;
       "sidecar arity mismatch refused"
         >:: test_sidecar_arity_refused;
       "sidecar non-Data value refused, located at the entry"
         >:: test_sidecar_non_data_located;
       "sidecar malformed JSON refused, located"
         >:: test_sidecar_bad_json_located;
       "sidecar unknown keys fail closed"
         >:: test_sidecar_unknown_keys_fail_closed;
       "parse_and_bind happy path decodes CBOR-hex values"
         >:: test_parse_and_bind_happy_path;
       "digest canonicalization is spelling-independent and pinned"
         >:: test_digest_canonicalization;
       "check_types: one BE-PARAM-TYPE per misfit, in declaration order"
         >:: test_check_types;
       "check_types pairs expected types with bound values by name"
         >:: test_check_types_pairs_by_name;
       "no declaration compiles byte-identically to the plain route"
         >:: test_no_declaration_is_the_plain_route;
     ])
