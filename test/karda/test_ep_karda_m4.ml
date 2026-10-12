(* EP-KARDA M4 — the PlutusV3 adapter in Karda.

   Step 1: the design's strictness (AUTH:932-936) — [cast[ScriptContext]]
   checks context tag 0 with exactly three fields and TxInfo tag 0 with
   arity 16; the spending script info has exactly 2 fields; Just has
   exactly one field. Each probe is a verdict on a concrete context
   through [Surface.compile_auto] plus [Eval_reference]. Later steps
   append the library, view and adapter sections to this suite. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3
module M = Ep_karda_purpose
module Purpose = Cabol_kernel.Script_context

let karda_project_root =
  let rec search dir =
    let candidate = Filename.concat dir "dune-project" in
    if Sys.file_exists candidate then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then failwith "karda test: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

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

(* ------------------------------------------------------------------ *)
(* Strictness contexts (AUTH:932-936)                                  *)
(* ------------------------------------------------------------------ *)

let fields_of = function
  | U.Constr (_, fields) -> fields
  | _ -> assert_failure "not a Constr"

let good_datum = M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000

let good_spending_ctx =
  M.context_of_purpose ~datum:(Some good_datum)
    ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000) Purpose.Spending

let txinfo_of_ctx ctx =
  match fields_of ctx with [ tx; _; _ ] -> tx | _ -> assert_failure "ctx arity"

let redeemer_of_ctx ctx =
  match fields_of ctx with [ _; r; _ ] -> r | _ -> assert_failure "ctx arity"

let si_of_ctx ctx =
  match fields_of ctx with [ _; _; si ] -> si | _ -> assert_failure "ctx arity"

let txfields_of_ctx ctx = fields_of (txinfo_of_ctx ctx)

let with_txinfo ctx txinfo =
  U.Constr (Z.of_int P.ScriptContext.constr_tag,
    [ txinfo; redeemer_of_ctx ctx; si_of_ctx ctx ])

let with_script_info ctx si =
  U.Constr (Z.of_int P.ScriptContext.constr_tag,
    [ txinfo_of_ctx ctx; redeemer_of_ctx ctx; si ])

let spending_ref = U.Constr (Z.zero, [ M.b "in_tx"; M.i 0 ])

let test_fixture_accepts_wellformed _ =
  let label = "strict-good" in
  let path = "test/family/locked_fc01/family_vesting_claim.karda" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path (read_file (Filename.concat karda_project_root path)))
  in
  assert_accept ~label arts good_spending_ctx

let fixture_arts =
  lazy
    (let path = "test/family/locked_fc01/family_vesting_claim.karda" in
     artifacts_of ~label:"strict-fixture"
       (compile_auto ~path (read_file (Filename.concat karda_project_root path))))

let test_context_arity_4_rejects _ =
  let ctx =
    U.Constr (Z.of_int P.ScriptContext.constr_tag,
      [ txinfo_of_ctx good_spending_ctx; redeemer_of_ctx good_spending_ctx;
        si_of_ctx good_spending_ctx; M.i 0 ])
  in
  assert_reject ~label:"ctx-4" (Lazy.force fixture_arts) ctx

let test_context_arity_2_rejects _ =
  let ctx =
    U.Constr (Z.of_int P.ScriptContext.constr_tag,
      [ txinfo_of_ctx good_spending_ctx; redeemer_of_ctx good_spending_ctx ])
  in
  assert_reject ~label:"ctx-2" (Lazy.force fixture_arts) ctx

let test_txinfo_tag_rejects _ =
  let ctx =
    with_txinfo good_spending_ctx
      (U.Constr (Z.of_int 5, txfields_of_ctx good_spending_ctx))
  in
  assert_reject ~label:"tx-tag" (Lazy.force fixture_arts) ctx

let test_txinfo_arity_15_rejects _ =
  let fields = txfields_of_ctx good_spending_ctx in
  let rec take n acc = function
    | [] -> List.rev acc
    | x :: rest -> if n = 0 then List.rev acc else take (n - 1) (x :: acc) rest
  in
  let ctx =
    with_txinfo good_spending_ctx
      (U.Constr (Z.of_int P.TxInfo.constr_tag, take 15 [] fields))
  in
  assert_reject ~label:"tx-15" (Lazy.force fixture_arts) ctx

let test_txinfo_arity_17_rejects _ =
  let ctx =
    with_txinfo good_spending_ctx
      (U.Constr (Z.of_int P.TxInfo.constr_tag,
        txfields_of_ctx good_spending_ctx @ [ M.i 0 ]))
  in
  assert_reject ~label:"tx-17" (Lazy.force fixture_arts) ctx

let test_spending_arity_3_rejects _ =
  let ctx =
    with_script_info good_spending_ctx
      (U.Constr (Z.of_int P.ScriptInfo.spending_tag,
        [ spending_ref; M.just good_datum; M.i 0 ]))
  in
  assert_reject ~label:"si-3" (Lazy.force fixture_arts) ctx

let test_spending_arity_1_rejects _ =
  let ctx =
    with_script_info good_spending_ctx
      (U.Constr (Z.of_int P.ScriptInfo.spending_tag, [ spending_ref ]))
  in
  assert_reject ~label:"si-1" (Lazy.force fixture_arts) ctx

let test_just_arity_2_rejects _ =
  let ctx =
    with_script_info good_spending_ctx
      (U.Constr (Z.of_int P.ScriptInfo.spending_tag,
        [ spending_ref; U.Constr (Z.of_int P.Maybe.just_tag, [ good_datum; M.i 0 ]) ]))
  in
  assert_reject ~label:"just-2" (Lazy.force fixture_arts) ctx

let test_just_arity_0_rejects _ =
  let ctx =
    with_script_info good_spending_ctx
      (U.Constr (Z.of_int P.ScriptInfo.spending_tag,
        [ spending_ref; U.Constr (Z.of_int P.Maybe.just_tag, []) ]))
  in
  assert_reject ~label:"just-0" (Lazy.force fixture_arts) ctx

(* R1 decodes nothing: strictness must not touch it. *)

let r1_accept_source =
  "imports:`PlutusV3;\n\
   alwaysAccept:{[] 1b};\n\
   compiledValidator:PlutusV3.validator[alwaysAccept];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_r1_ignores_4field_context _ =
  let label = "strict-r1" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") r1_accept_source)
  in
  let ctx =
    U.Constr (Z.of_int P.ScriptContext.constr_tag,
      [ txinfo_of_ctx good_spending_ctx; redeemer_of_ctx good_spending_ctx;
        si_of_ctx good_spending_ctx; M.i 0 ])
  in
  assert_accept ~label arts ctx

(* R2 shares the context decode: the 4-field context rejects there too. *)

let r2_timelock_source =
  "imports:`PlutusV3;\n" ^ "timeLock:{[ctx]\n"
  ^ "  require[\"too early\";ctx[`tx;`validity;`from]>=1790000000];\n" ^ "  1b\n"
  ^ " };\n" ^ "compiledValidator:PlutusV3.anyValidator[timeLock];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_r2_rejects_4field_context _ =
  let label = "strict-r2" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") r2_timelock_source)
  in
  let unlocked =
    M.context_of_purpose ~lower:(M.Finite 1790000000) Purpose.Minting
  in
  assert_accept ~label:(label ^ "/wellformed") arts unlocked;
  let ctx =
    U.Constr (Z.of_int P.ScriptContext.constr_tag,
      [ txinfo_of_ctx unlocked; redeemer_of_ctx unlocked; si_of_ctx unlocked;
        M.i 0 ])
  in
  assert_reject ~label:(label ^ "/4field") arts ctx

(* ------------------------------------------------------------------ *)
(* Step 2: the PlutusV3 library in source                          *)
(* ------------------------------------------------------------------ *)

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let with_temp_dir f =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "karda-ep-m4-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  Fun.protect
    ~finally:(fun () ->
      (try
         Array.iter
           (fun entry ->
             if entry <> "." && entry <> ".." then
               Sys.remove (Filename.concat dir entry))
           (Sys.readdir dir)
       with Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () -> f dir)

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let test_embedded_pin_plutus _ =
  let lib_path =
    Filename.concat karda_project_root "src/karda/lib/PlutusV3.karda"
  in
  assert_equal ~msg:"embedded PlutusV3 pins src/karda/lib bytes"
    (read_file lib_path) Locked_lib_text.plutus_v3

let plutus_lib () =
  match Locked_lib.load_full ~dir:"/nonexistent-dir" "PlutusV3" with
  | Some lib -> lib
  | None -> assert_failure "embedded PlutusV3 library did not load"

let test_lib_parse_counts _ =
  let lib = plutus_lib () in
  assert_equal ~msg:"16 library lambdas" 16
    (List.length lib.Locked_lib.llambdas);
  assert_equal ~msg:"9 library types" 9 (List.length lib.Locked_lib.ltypes);
  assert_equal ~msg:"5 library views" 5 (List.length lib.Locked_lib.lviews);
  assert_equal ~msg:"8 combinator decls" 8
    (List.length lib.Locked_lib.lcombinators);
  let params name =
    match
      List.find_opt
        (fun (l : Locked_ast.lambda) -> l.lname = name)
        lib.Locked_lib.llambdas
    with
    | Some lam -> List.length lam.lparams
    | None -> assert_failure ("missing library lambda " ^ name)
  in
  assert_equal ~msg:"unwrapJust arity" 2 (params "unwrapJust");
  assert_equal ~msg:"spendingValidatorApply arity" 3
    (params "spendingValidatorApply");
  assert_equal ~msg:"validator arity" 1 (params "validator");
  assert_equal ~msg:"anyValidator arity" 1 (params "anyValidator");
  let txinfo =
    match
      List.find_opt
        (fun (t : Locked_lib.typedef) -> t.tname = "TxInfo")
        lib.Locked_lib.ltypes
    with
    | Some td -> td
    | None -> assert_failure "missing TxInfo type"
  in
  assert_equal ~msg:"TxInfo tag" (Some 0) txinfo.ttag;
  assert_equal ~msg:"TxInfo arity-only" (Some 16) txinfo.tarity_only;
  let script_ctx =
    match
      List.find_opt
        (fun (t : Locked_lib.typedef) -> t.tname = "ScriptContext")
        lib.Locked_lib.ltypes
    with
    | Some td -> td
    | None -> assert_failure "missing ScriptContext type"
  in
  assert_equal ~msg:"ScriptContext fields"
    [ "tx"; "redeemer"; "scriptInfo" ]
    (List.map fst script_ctx.tfields);
  (match List.assoc_opt "scriptInfo" script_ctx.tfields with
   | Some (Locked_lib.FOpaque "ScriptInfo") -> ()
   | _ -> assert_failure "scriptInfo is not the opaque ScriptInfo");
  let mint_alias =
    List.find_opt
      (fun (v : Locked_lib.view_decl) ->
        v.vtype = "ScriptContext" && v.vpath = [ "mint"; "asset" ])
      lib.Locked_lib.lviews
  in
  (match mint_alias with
   | Some v ->
       assert_equal ~msg:"mint alias prim" "TxInfo.mint.asset" v.vprim
   | None -> assert_failure "missing ScriptContext.mint.asset view alias");
  let comb name =
    match
      List.find_opt
        (fun (d : Locked_lib.combinator_decl) -> d.cname = name)
        lib.Locked_lib.lcombinators
    with
    | Some d -> (d.cpurpose, d.cnoun, d.carity)
    | None -> assert_failure ("missing combinator decl " ^ name)
  in
  assert_equal ~msg:"spending decl" ("spending", "datum", 2)
    (comb "spendingValidator");
  assert_equal ~msg:"validator decl" ("none", "datum", 0) (comb "validator");
  assert_equal ~msg:"anyValidator decl" ("none", "context", 1)
    (comb "anyValidator")

let test_auth_verbatim _ =
  (* AUTH:909-928 sits in the embedded text verbatim. *)
  let text = Locked_lib_text.plutus_v3 in
  List.iter
    (fun line ->
      assert_bool ("AUTH verbatim: " ^ line) (contains_sub ~sub:line text))
    [ "unwrapJust:{[maybeData;expectedType]";
      "require[\"Expected Just\";0=constrTag maybeData];";
      "fields:constrFields maybeData;";
      "require[\"Expected exactly one Just field\";1=count fields];";
      "cast[expectedType;first fields]";
      "spendingValidatorApply:{[datumType;userFunc;rawCtx]";
      "ctx:cast[ScriptContext;rawCtx];";
      "scriptInfo:ctx`scriptInfo;";
      "require[\"Not a spending script\";1=constrTag scriptInfo];";
      "spending:cast[SpendingScript;scriptInfo];";
      "typedDatum:unwrapJust[spending`maybeDatum;datumType];";
      "result:userFunc[ctx`tx;typedDatum];";
      "spendingValidatorApply[datumType;userFunc;]" ]

let assert_lib_full_refusal ~label ~code ~contains lib_text =
  with_temp_dir (fun dir ->
      write_file (Filename.concat dir "PlutusV3.karda") lib_text;
      (match
         (try Ok (Locked_lib.load_full ~dir "PlutusV3")
          with
          | Invalid_argument message -> Error message
          | Typed_schema.Structured_refuse.Controlled r ->
              Error (Typed_schema.Structured_refuse.string_of_error r))
       with
       | Ok _ -> assert_failure (label ^ ": expected refusal, loaded cleanly")
       | Error message ->
           assert_bool
             (label ^ ": expected code " ^ code ^ " in: " ^ message)
             (contains_sub ~sub:code message);
           assert_bool
             (label ^ ": expected " ^ contains ^ " in: " ^ message)
             (contains_sub ~sub:contains message)))

let test_lib_bad_purpose _ =
  assert_lib_full_refusal ~label:"lib-purpose" ~code:"KARD-E2906"
    ~contains:"unknown purpose"
    "module PlutusV3;\ncombinator f[bogus; datum; 2];\n"

let test_lib_view_unknown_type _ =
  assert_lib_full_refusal ~label:"lib-view-type" ~code:"KARD-E2906"
    ~contains:"unknown type `Nope`"
    "module PlutusV3;\nview Nope.x;\n"

let test_lib_dup_view _ =
  assert_lib_full_refusal ~label:"lib-dup-view" ~code:"KARD-E2906"
    ~contains:"duplicate view"
    ("module PlutusV3;\n" ^ "TxInfo:PlutusV3.constrType[0; 16];\n"
   ^ "view TxInfo.x;\n" ^ "view TxInfo.x;\n")

let test_lib_combinator_without_lambda _ =
  assert_lib_full_refusal ~label:"lib-comb-lambda" ~code:"KARD-E2906"
    ~contains:"declares no lambda"
    ("module PlutusV3;\n"
   ^ "S:PlutusV3.constrType[1; `a!(PlutusV3.Data)];\n"
   ^ "combinator f[spending; datum; 2; S.a];\n")

let test_lib_lambda_shadows_prim _ =
  assert_lib_full_refusal ~label:"lib-prim-shadow" ~code:"KARD-E2906"
    ~contains:"reuses the primitive name"
    "module PlutusV3;\ncount:{[x] x};\n"

let test_lib_unknown_field_type _ =
  assert_lib_full_refusal ~label:"lib-field-type" ~code:"KARD-E2906"
    ~contains:"unknown scalar type"
    ("module PlutusV3;\n" ^ "T:PlutusV3.constrType[\n" ^ " 0;\n"
   ^ " `a!(\n" ^ " PlutusV3.Nope\n" ^ " )\n" ^ "];\n")

let test_lib_opaque_brackets _ =
  assert_lib_full_refusal ~label:"lib-opaque" ~code:"KARD-E2906"
    ~contains:"expected `;`"
    "module PlutusV3;\nS:PlutusV3.opaqueType[0];\n"

let test_sibling_shadows_embedded_plutus _ =
  with_temp_dir (fun dir ->
      let lines =
        String.split_on_char '\n' Locked_lib_text.plutus_v3
      in
      let stripped =
        List.filter
          (fun line -> line <> "view TxInfo.signatories;")
          lines
      in
      assert_equal ~msg:"one view line stripped"
        (List.length lines - 1)
        (List.length stripped);
      write_file
        (Filename.concat dir "PlutusV3.karda")
        (String.concat "\n" stripped);
      let lib =
        match Locked_lib.load_full ~dir "PlutusV3" with
        | Some lib -> lib
        | None -> assert_failure "sibling PlutusV3 did not load"
      in
      assert_bool "sibling lacks the signatories view"
        (not
           (List.exists
              (fun (v : Locked_lib.view_decl) ->
                v.vtype = "TxInfo" && v.vpath = [ "signatories" ])
              lib.Locked_lib.lviews));
      assert_equal ~msg:"sibling keeps 4 views" 4
        (List.length lib.Locked_lib.lviews))

(* ------------------------------------------------------------------ *)
(* Step 3a: expression prims in policy bodies                     *)
(* ------------------------------------------------------------------ *)

let r2_policy ~label body =
  artifacts_of ~label
    (compile_auto ~path:(label ^ ".karda")
       ("imports:`PlutusV3;\n" ^ "f:{[ctx]\n" ^ "  " ^ body ^ "\n" ^ "  1b\n"
      ^ " };\n" ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
      ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"))

let six_contexts ?(redeemer = None) ?(signatories = []) ?(mint = None) () =
  List.map
    (fun p ->
      ( M.purpose_name p,
        M.context_of_purpose ~redeemer ~signatories ~mint p ))
    M.known_purposes

let assert_accept_matrix ~label arts contexts =
  List.iter
    (fun (name, ctx) -> assert_accept ~label:(label ^ "/" ^ name) arts ctx)
    contexts

let assert_reject_matrix ~label arts contexts =
  List.iter
    (fun (name, ctx) -> assert_reject ~label:(label ^ "/" ^ name) arts ctx)
    contexts

let assert_prim_refusal ~label ~code ~contains body =
  let src =
    "imports:`PlutusV3;\n" ^ "f:{[ctx]\n" ^ "  " ^ body ^ "\n" ^ "  1b\n"
    ^ " };\n" ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
    ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
  in
  (match compile_auto ~path:(label ^ ".karda") src with
   | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
   | Error message ->
       assert_bool
         (label ^ ": expected code " ^ code ^ " in: " ^ message)
         (contains_sub ~sub:code message);
       assert_bool
         (label ^ ": expected " ^ contains ^ " in: " ^ message)
         (contains_sub ~sub:contains message))

let test_prim_constr_tag _ =
  let label = "prim-tag" in
  let arts =
    r2_policy ~label "require[\"t\";0=constrTag[ctx`redeemer]];"
  in
  assert_accept_matrix ~label arts
    (six_contexts ~redeemer:(Some (M.constr 0 [ M.b "hi" ])) ());
  assert_reject_matrix ~label:(label ^ "-tag1") arts
    (six_contexts ~redeemer:(Some (M.constr 1 [ M.b "hi" ])) ());
  assert_reject_matrix ~label:(label ^ "-bytes") arts
    (six_contexts ~redeemer:(Some (M.b "hi")) ())

let test_prim_count_signatories _ =
  let label = "prim-count" in
  let arts =
    r2_policy ~label "require[\"n\";2=count[ctx[`tx;`signatories]]];"
  in
  assert_accept_matrix ~label arts
    (six_contexts ~signatories:[ M.fb M.pkh_a; M.fb M.pkh_b ] ());
  assert_reject_matrix ~label:(label ^ "-one") arts
    (six_contexts ~signatories:[ M.fb M.pkh_a ] ());
  assert_reject_matrix ~label:(label ^ "-zero") arts (six_contexts ())

let test_prim_first_signatory _ =
  (* Prefix application: [first x] applies the prim to one argument. *)
  let label = "prim-first" in
  let arts =
    r2_policy ~label
      "require[\"f\";first ctx[`tx;`signatories]=ctx`redeemer];"
  in
  assert_accept_matrix ~label arts
    (six_contexts
       ~redeemer:(Some (M.fb M.pkh_a))
       ~signatories:[ M.fb M.pkh_a; M.fb M.pkh_b ] ());
  assert_reject_matrix ~label:(label ^ "-other") arts
    (six_contexts
       ~redeemer:(Some (M.fb M.pkh_b))
       ~signatories:[ M.fb M.pkh_a; M.fb M.pkh_b ] ())

let test_prim_constr_fields_count _ =
  let label = "prim-fields" in
  let arts =
    r2_policy ~label "require[\"c\";1=count constrFields ctx`redeemer];"
  in
  assert_accept_matrix ~label arts
    (six_contexts ~redeemer:(Some (M.constr 0 [ M.b "hi" ])) ());
  assert_reject_matrix ~label:(label ^ "-two") arts
    (six_contexts ~redeemer:(Some (M.constr 0 [ M.b "hi"; M.b "yo" ])) ())

let test_prim_first_field _ =
  let label = "prim-first-field" in
  let arts =
    r2_policy ~label
      "require[\"f\";first constrFields ctx`redeemer=\"hi\"];"
  in
  assert_accept_matrix ~label arts
    (six_contexts ~redeemer:(Some (M.constr 0 [ M.b "hi" ])) ());
  assert_reject_matrix ~label:(label ^ "-bye") arts
    (six_contexts ~redeemer:(Some (M.constr 0 [ M.b "bye" ])) ())

let test_prim_nested_first_count _ =
  (* A first-of-fields is unknown data; count reads its length when it is
     a list, and fails closed otherwise. *)
  let label = "prim-nested" in
  let arts =
    r2_policy ~label
      "require[\"n\";2=count[first[constrFields[ctx`redeemer]]]];"
  in
  assert_accept_matrix ~label arts
    (six_contexts
       ~redeemer:(Some (M.constr 0 [ M.dlist [ M.i 1; M.i 2 ] ])) ());
  assert_reject_matrix ~label:(label ^ "-bytes") arts
    (six_contexts ~redeemer:(Some (M.constr 0 [ M.b "hi" ])) ())

let test_prim_arity_refusals _ =
  assert_prim_refusal ~label:"prim-arity-0" ~code:"KARD-E2905"
    ~contains:"takes 1 argument"
    "require[\"t\";0=constrTag[]];";
  assert_prim_refusal ~label:"prim-arity-2" ~code:"KARD-E2905"
    ~contains:"takes 1 argument"
    "require[\"t\";0=constrTag[ctx`redeemer;ctx`redeemer]];"

let test_prim_type_refusals _ =
  assert_prim_refusal ~label:"prim-tag-int" ~code:"KARD-E2905"
    ~contains:"reads a Constr data cell" "require[\"t\";0=constrTag[3]];";
  assert_prim_refusal ~label:"prim-count-int" ~code:"KARD-E2905"
    ~contains:"counts a data list" "require[\"n\";1=count[3]];";
  assert_prim_refusal ~label:"prim-first-int" ~code:"KARD-E2905"
    ~contains:"reads the head of a data list" "require[\"f\";first[3]=3];"

let test_prim_not_a_value _ =
  assert_prim_refusal ~label:"prim-bare" ~code:"KARD-E2821"
    ~contains:"is not a value" "x:count; require[\"n\";1=x];";
  assert_prim_refusal ~label:"prim-proj" ~code:"KARD-E2905"
    ~contains:"projections project a lambda"
    "require[\"n\";1=count[ctx[`tx;`signatories];]];"

let test_prim_lambda_shadows _ =
  (* A program lambda of the same name wins over the prim (local
     resolution first, KRD-06): this policy inlines its own count. *)
  let label = "prim-shadow" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda")
         ("imports:`PlutusV3;\n" ^ "count:{[x] 1};\n" ^ "f:{[ctx]\n"
        ^ "  require[\"n\";1=count[ctx`redeemer]];\n" ^ "  1b\n" ^ " };\n"
        ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
        ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"))
  in
  assert_accept_matrix ~label arts (six_contexts ())

(* ------------------------------------------------------------------ *)
(* Step 3b: nominal casts and ScriptContext-driven R2 keys         *)
(* ------------------------------------------------------------------ *)

let r2_cast_policy ~label body =
  artifacts_of ~label
    (compile_auto ~path:(label ^ ".karda")
       ("imports:`PlutusV3`VestingDatumV1;\n" ^ "f:{[ctx]\n" ^ "  " ^ body
      ^ "\n" ^ "  1b\n" ^ " };\n"
      ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
      ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"))

let test_cast_deadline_fence _ =
  let label = "cast-fence" in
  let arts =
    r2_cast_policy ~label
      "d:cast[VestingDatumV1.VestingDatum;ctx`redeemer];\n\
      \  require[\"too early\";d`deadline>=1500];"
  in
  assert_accept_matrix ~label arts
    (six_contexts
       ~redeemer:
         (Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
       ());
  assert_reject_matrix ~label:(label ^ "-early") arts
    (six_contexts
       ~redeemer:
         (Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:1000))
       ());
  assert_reject_matrix ~label:(label ^ "-tag") arts
    (six_contexts ~redeemer:(Some (M.constr 1 [ M.fb M.pkh_a; M.i 2000 ])) ());
  assert_reject_matrix ~label:(label ^ "-arity") arts
    (six_contexts ~redeemer:(Some (M.constr 0 [ M.fb M.pkh_a ])) ());
  assert_reject_matrix ~label:(label ^ "-bytes") arts
    (six_contexts ~redeemer:(Some (M.b "hi")) ())

let test_cast_beneficiary_membership _ =
  let label = "cast-member" in
  let arts =
    r2_cast_policy ~label
      "d:cast[VestingDatumV1.VestingDatum;ctx`redeemer];\n\
      \  require[\"unauthorized\";d`beneficiary in ctx[`tx;`signatories]];"
  in
  assert_accept_matrix ~label arts
    (six_contexts
       ~redeemer:
         (Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
       ~signatories:[ M.fb M.pkh_a ] ());
  assert_reject_matrix ~label:(label ^ "-absent") arts
    (six_contexts
       ~redeemer:
         (Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
       ~signatories:[ M.fb M.pkh_b ] ())

let test_cast_through_helper _ =
  (* A nominal value passes into a helper, typed where applied. *)
  let label = "cast-helper" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda")
         ("imports:`PlutusV3`VestingDatumV1;\n"
        ^ "late:{[d] d`deadline>=1500};\n" ^ "f:{[ctx]\n"
        ^ "  d:cast[VestingDatumV1.VestingDatum;ctx`redeemer];\n"
        ^ "  require[\"too early\";late[d]];\n" ^ "  1b\n" ^ " };\n"
        ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
        ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"))
  in
  assert_accept_matrix ~label arts
    (six_contexts
       ~redeemer:
         (Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
       ());
  assert_reject_matrix ~label:(label ^ "-early") arts
    (six_contexts
       ~redeemer:
         (Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:1000))
       ())

let assert_cast_refusal ~label ~code ~contains body =
  let src =
    "imports:`PlutusV3`VestingDatumV1;\n" ^ "f:{[ctx]\n" ^ "  " ^ body ^ "\n"
    ^ "  1b\n" ^ " };\n" ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
    ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
  in
  (match compile_auto ~path:(label ^ ".karda") src with
   | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
   | Error message ->
       assert_bool
         (label ^ ": expected code " ^ code ^ " in: " ^ message)
         (contains_sub ~sub:code message);
       assert_bool
         (label ^ ": expected " ^ contains ^ " in: " ^ message)
         (contains_sub ~sub:contains message))

let test_cast_refusals _ =
  assert_cast_refusal ~label:"cast-arity-1" ~code:"KARD-E2905"
    ~contains:"takes the declared type and the cell"
    "d:cast[VestingDatumV1.VestingDatum]; require[\"x\";d`deadline>=1];";
  assert_cast_refusal ~label:"cast-first-arg" ~code:"KARD-E2905"
    ~contains:"first argument is the declared type"
    "d:cast[ctx`redeemer;ctx`redeemer]; require[\"x\";d`deadline>=1];";
  assert_cast_refusal ~label:"cast-data-arg" ~code:"KARD-E2905"
    ~contains:"checks a Constr data cell"
    "d:cast[VestingDatumV1.VestingDatum;3]; require[\"x\";d`deadline>=1];";
  assert_cast_refusal ~label:"cast-arity-only" ~code:"KARD-E2905"
    ~contains:"reads through declared views"
    "t:cast[PlutusV3.TxInfo;ctx`redeemer]; require[\"x\";3>=1];";
  assert_cast_refusal ~label:"cast-opaque" ~code:"KARD-E2905"
    ~contains:"has no checkable shape"
    "s:cast[PlutusV3.ScriptInfo;ctx`redeemer]; require[\"x\";3>=1];";
  assert_cast_refusal ~label:"cast-unknown-lib-type" ~code:"KARD-E2830"
    ~contains:"not declared by the PlutusV3 adapter library"
    "s:cast[PlutusV3.Nope;ctx`redeemer]; require[\"x\";3>=1];";
  assert_cast_refusal ~label:"cast-unknown-key" ~code:"KARD-E2826"
    ~contains:"unknown VestingDatumV1.VestingDatum key `nosuch"
    "d:cast[VestingDatumV1.VestingDatum;ctx`redeemer];\n\
    \  require[\"x\";d`nosuch>=1];";
  assert_cast_refusal ~label:"cast-no-compare" ~code:"KARD-E2823"
    ~contains:"read its fields first"
    "d:cast[VestingDatumV1.VestingDatum;ctx`redeemer];\n\
    \  e:cast[VestingDatumV1.VestingDatum;ctx`redeemer];\n\
    \  require[\"x\";d=e];";
  assert_cast_refusal ~label:"cast-no-count" ~code:"KARD-E2905"
    ~contains:"counts a data list"
    "d:cast[VestingDatumV1.VestingDatum;ctx`redeemer];\n\
    \  require[\"n\";2=count[d]];"

let test_ctx_keys_follow_lib _ =
  (* A sibling PlutusV3 renaming the ScriptContext's scriptInfo field
     moves the R2 keys: the checker reads them from the declaration. *)
  with_temp_dir (fun dir ->
      let needle = "`tx`redeemer`scriptInfo!(" in
      let text = Locked_lib_text.plutus_v3 in
      let nlen = String.length needle and slen = String.length text in
      let rec find i =
        if i + nlen > slen then None
        else if String.sub text i nlen = needle then Some i
        else find (i + 1)
      in
      let renamed =
        match find 0 with
        | None -> assert_failure "renamed lib: field keys not found"
        | Some i ->
            String.sub text 0 i ^ "`tx`redeemer`info!("
            ^ String.sub text (i + nlen) (slen - i - nlen)
      in
      write_file (Filename.concat dir "PlutusV3.karda") renamed;
      let path = Filename.concat dir "ctxkeys.karda" in
      let src =
        "imports:`PlutusV3;\n" ^ "f:{[ctx]\n"
        ^ "  require[\"y\";(ctx`scriptInfo)=1];\n" ^ "  1b\n" ^ " };\n"
        ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
        ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
      in
      (match compile_auto ~path src with
       | Ok _ -> assert_failure "renamed lib: expected refusal, compiled cleanly"
       | Error message ->
           assert_bool
             ("renamed lib: expected KARD-E2902 in: " ^ message)
             (contains_sub ~sub:"KARD-E2902" message);
           assert_bool
             ("renamed lib: expected the renamed field list in: " ^ message)
             (contains_sub ~sub:"tx, redeemer, info" message));
      (* The renamed key itself resolves (to the opaque script info, so a
         sub-read still refuses unnarrowed). *)
      let src_info =
        "imports:`PlutusV3;\n" ^ "f:{[ctx]\n"
        ^ "  require[\"x\";(ctx`info)`datum=1];\n" ^ "  1b\n" ^ " };\n"
        ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
        ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
      in
      (match compile_auto ~path src_info with
       | Ok _ -> assert_failure "renamed lib: expected refusal, compiled cleanly"
       | Error message ->
           assert_bool
             ("renamed lib: expected KARD-E2903 in: " ^ message)
             (contains_sub ~sub:"KARD-E2903" message)))

let test_ctx_missing_script_context _ =
  (* A minimal sibling PlutusV3 without ScriptContext breaks R2 checks
     (the library is missing the context shape) but not named ones. *)
  with_temp_dir (fun dir ->
      write_file
        (Filename.concat dir "PlutusV3.karda")
        ("module PlutusV3;\n"
       ^ "combinator spendingValidator[spending; datum; 2; self];\n"
       ^ "combinator anyValidator[none; context; 1];\n"
       ^ "spendingValidator:{[datumType;userFunc]\n" ^ "  userFunc[]\n"
       ^ " };\n" ^ "anyValidator:{[f]\n" ^ "  f[]\n" ^ " };\n");
      let path = Filename.concat dir "nosctx.karda" in
      let r2 =
        "imports:`PlutusV3;\n" ^ "f:{[ctx]\n"
        ^ "  require[\"x\";ctx[`tx;`validity;`from]>=1];\n" ^ "  1b\n" ^ " };\n"
        ^ "compiledValidator:PlutusV3.anyValidator[f];\n"
        ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
      in
      (match compile_auto ~path r2 with
       | Ok _ -> assert_failure "missing ctx: expected refusal, compiled cleanly"
       | Error message ->
           assert_bool
             ("missing ctx: expected KARD-E2906 in: " ^ message)
             (contains_sub ~sub:"KARD-E2906" message));
      (* A named program in the same directory still compiles: it never
         consults the context shape. *)
      let named =
        "imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;datum]\n"
        ^ "  require[\"x\";datum`deadline>=1];\n" ^ "  1b\n" ^ " };\n"
        ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
        ^ "PlutusV3.exportValidator[`c;c];\n"
      in
      (match compile_auto ~path named with
       | Error message ->
           assert_failure ("missing ctx: named refused: " ^ message)
       | Ok outcome ->
           assert_bool "missing ctx: named has artifacts"
             (outcome.artifacts <> None)))

(* ------------------------------------------------------------------ *)
(* Step 3c: views resolve through library declarations            *)
(* ------------------------------------------------------------------ *)

let named_policy_in ~dir ~label body =
  artifacts_of ~label
    (compile_auto ~path:(Filename.concat dir (label ^ ".karda"))
       ("imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;datum]\n" ^ "  "
      ^ body ^ "\n" ^ "  1b\n" ^ " };\n"
      ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
      ^ "PlutusV3.exportValidator[`c;c];\n"))

let spend_ctx ~signatories ~lower =
  M.context_of_purpose
    ~datum:(Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
    ~signatories ~lower Cabol_kernel.Script_context.Spending

let test_view_alias_signatories _ =
  (* A sibling alias view resolves through its vprim: tx`sigs reads the
     signatories. *)
  with_temp_dir (fun dir ->
      write_file
        (Filename.concat dir "PlutusV3.karda")
        (Locked_lib_text.plutus_v3 ^ "view TxInfo.sigs = TxInfo.signatories;\n");
      let label = "view-alias" in
      let arts =
        named_policy_in ~dir ~label
          "require[\"unauthorized\";datum`beneficiary in tx`sigs];"
      in
      assert_accept ~label arts
        (spend_ctx ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000));
      assert_reject ~label:(label ^ "-absent") arts
        (spend_ctx ~signatories:[ M.fb M.pkh_b ] ~lower:(M.Finite 2000)))

let test_view_alias_validity _ =
  (* A single-key alias for a validity endpoint lowers as a fence. *)
  with_temp_dir (fun dir ->
      write_file
        (Filename.concat dir "PlutusV3.karda")
        (Locked_lib_text.plutus_v3 ^ "view TxInfo.vfrom = TxInfo.validity.from;\n");
      let label = "view-alias-from" in
      let arts =
        named_policy_in ~dir ~label "require[\"too early\";tx`vfrom>=1500];"
      in
      assert_accept ~label arts
        (spend_ctx ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000));
      assert_reject ~label:(label ^ "-early") arts
        (spend_ctx ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 1000)))

let test_view_missing_signatories _ =
  (* A minimal sibling without views: tx`signatories refuses, listing no
     views. *)
  with_temp_dir (fun dir ->
      write_file
        (Filename.concat dir "PlutusV3.karda")
        ("module PlutusV3;\n"
       ^ "combinator spendingValidator[spending; datum; 2; self];\n"
       ^ "spendingValidator:{[datumType;userFunc]\n" ^ "  userFunc[]\n"
       ^ " };\n");
      let path = Filename.concat dir "noview.karda" in
      let src =
        "imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;datum]\n"
        ^ "  require[\"x\";datum`beneficiary in tx`signatories];\n" ^ "  1b\n"
        ^ " };\n"
        ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
        ^ "PlutusV3.exportValidator[`c;c];\n"
      in
      (match compile_auto ~path src with
       | Ok _ -> assert_failure "no views: expected refusal, compiled cleanly"
       | Error message ->
           assert_bool
             ("no views: expected KARD-E2827 in: " ^ message)
             (contains_sub ~sub:"KARD-E2827" message);
           assert_bool
             ("no views: expected the empty view list in: " ^ message)
             (contains_sub ~sub:"declares no TxInfo views" message)))

let test_view_unimplemented _ =
  (* A declared view the primitive table does not implement refuses. *)
  with_temp_dir (fun dir ->
      write_file
        (Filename.concat dir "PlutusV3.karda")
        (Locked_lib_text.plutus_v3 ^ "view TxInfo.qux;\n");
      let path = Filename.concat dir "qux.karda" in
      let src =
        "imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;datum]\n"
        ^ "  require[\"x\";datum`beneficiary in tx`qux];\n" ^ "  1b\n" ^ " };\n"
        ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
        ^ "PlutusV3.exportValidator[`c;c];\n"
      in
      (match compile_auto ~path src with
       | Ok _ ->
           assert_failure "unimplemented view: expected refusal, compiled cleanly"
       | Error message ->
           assert_bool
             ("unimplemented view: expected KARD-E2827 in: " ^ message)
             (contains_sub ~sub:"KARD-E2827" message);
           assert_bool
             ("unimplemented view: expected the registry wording in: "
             ^ message)
             (contains_sub ~sub:"the primitive table implements no such view"
                message)))

let test_view_mint_needs_argument _ =
  (* The [mint;asset] path without the asset argument refuses (it needs
     the token name), even though the view is declared. *)
  let src =
    "imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;datum]\n"
    ^ "  require[\"x\";tx[`mint;`asset]>=1];\n" ^ "  1b\n" ^ " };\n"
    ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
    ^ "PlutusV3.exportValidator[`c;c];\n"
  in
  (match compile_auto ~path:"mint-noarg.karda" src with
   | Ok _ -> assert_failure "mint-noarg: expected refusal, compiled cleanly"
   | Error message ->
       assert_bool
         ("mint-noarg: expected KARD-E2827 in: " ^ message)
         (contains_sub ~sub:"KARD-E2827" message);
       assert_bool
         ("mint-noarg: expected the argument wording in: " ^ message)
         (contains_sub ~sub:"takes the token name argument" message))

let test_view_mint_undeclared _ =
  (* A sibling without either mint view: the mint view refuses E2906. *)
  with_temp_dir (fun dir ->
      let lines = String.split_on_char '\n' Locked_lib_text.plutus_v3 in
      let stripped =
        List.filter
          (fun line ->
            line <> "view TxInfo.mint.asset;"
            && line <> "view ScriptContext.mint.asset = TxInfo.mint.asset;")
          lines
      in
      assert_equal ~msg:"two mint lines stripped"
        (List.length lines - 2)
        (List.length stripped);
      write_file
        (Filename.concat dir "PlutusV3.karda")
        (String.concat "\n" stripped);
      let path = Filename.concat dir "nomint.karda" in
      let src =
        "imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;datum]\n"
        ^ "  require[\"x\";tx[`mint;`asset(`script;\"6e6674\")]>=1];\n" ^ "  1b\n"
        ^ " };\n"
        ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
        ^ "PlutusV3.exportValidator[`c;c];\n"
      in
      (match compile_auto ~path src with
       | Ok _ -> assert_failure "no mint: expected refusal, compiled cleanly"
       | Error message ->
           assert_bool
             ("no mint: expected KARD-E2906 in: " ^ message)
             (contains_sub ~sub:"KARD-E2906" message)))

(* ------------------------------------------------------------------ *)
(* Step 3d: combinators resolve through library declarations      *)
(* ------------------------------------------------------------------ *)

let test_lib_subjects _ =
  let lib = plutus_lib () in
  let subject name =
    match
      List.find_opt
        (fun (d : Locked_lib.combinator_decl) -> d.cname = name)
        lib.Locked_lib.lcombinators
    with
    | Some d -> d.csubject
    | None -> assert_failure ("missing combinator decl " ^ name)
  in
  let open Locked_lib in
  assert_equal ~msg:"spending subject"
    (Some (SField { sitype = "SpendingScript"; sifield = "maybeDatum";
                    just = true }))
    (subject "spendingValidator");
  assert_equal ~msg:"rewarding subject"
    (Some (SField { sitype = "RewardingScript"; sifield = "credential";
                    just = false }))
    (subject "rewardingValidator");
  assert_equal ~msg:"minting subject" (Some SSelf)
    (subject "mintingValidator");
  assert_equal ~msg:"validator subject" None (subject "validator");
  assert_equal ~msg:"anyValidator subject" None (subject "anyValidator")

let test_lib_subject_refusals _ =
  assert_lib_full_refusal ~label:"lib-no-subject" ~code:"KARD-E2906"
    ~contains:"take a subject clause"
    ("module PlutusV3;\n"
   ^ "SpendingScript:PlutusV3.constrType[1; `a!(PlutusV3.Data)];\n"
   ^ "spendingValidator:{[datumType;userFunc] userFunc[]};\n"
   ^ "combinator spendingValidator[spending; datum; 2];\n");
  assert_lib_full_refusal ~label:"lib-subject-on-none" ~code:"KARD-E2906"
    ~contains:"take no subject clause"
    ("module PlutusV3;\n" ^ "validator:{[f] f[]};\n"
   ^ "combinator validator[none; datum; 0; self];\n");
  assert_lib_full_refusal ~label:"lib-subject-type" ~code:"KARD-E2906"
    ~contains:"unknown subject type `Nope`"
    ("module PlutusV3;\n" ^ "spendingValidator:{[datumType;userFunc] userFunc[]};\n"
   ^ "combinator spendingValidator[spending; datum; 2; Nope.f];\n");
  assert_lib_full_refusal ~label:"lib-subject-field" ~code:"KARD-E2906"
    ~contains:"unknown subject field `nope`"
    ("module PlutusV3;\n"
   ^ "SpendingScript:PlutusV3.constrType[1; `a!(PlutusV3.Data)];\n"
   ^ "spendingValidator:{[datumType;userFunc] userFunc[]};\n"
   ^ "combinator spendingValidator[spending; datum; 2; SpendingScript.nope];\n");
  assert_lib_full_refusal ~label:"lib-subject-just" ~code:"KARD-E2906"
    ~contains:"unknown subject suffix `bogus`"
    ("module PlutusV3;\n"
   ^ "SpendingScript:PlutusV3.constrType[1; `a!(PlutusV3.Data)];\n"
   ^ "spendingValidator:{[datumType;userFunc] userFunc[]};\n"
   ^ "combinator spendingValidator[spending; datum; 2; SpendingScript.a.bogus];\n");
  assert_lib_full_refusal ~label:"lib-arity-3" ~code:"KARD-E2906"
    ~contains:"policy arity is 2"
    ("module PlutusV3;\n" ^ "spendingValidator:{[datumType;userFunc] userFunc[]};\n"
   ^ "combinator spendingValidator[spending; datum; 3; self];\n");
  assert_lib_full_refusal ~label:"lib-none-arity-5" ~code:"KARD-E2906"
    ~contains:"policy arity is 0 or 1"
    ("module PlutusV3;\n" ^ "validator:{[f] f[]};\n"
   ^ "combinator validator[none; datum; 5];\n")

let test_unknown_combinator _ =
  let src =
    "imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;datum]\n" ^ "  1b\n"
    ^ " };\n" ^ "c:PlutusV3.magicValidator[VestingDatumV1.VestingDatum;logic];\n"
    ^ "PlutusV3.exportValidator[`c;c];\n"
  in
  (match compile_auto ~path:"magic.karda" src with
   | Ok _ -> assert_failure "magic: expected refusal, compiled cleanly"
   | Error message ->
       assert_bool
         ("magic: expected KARD-E2830 in: " ^ message)
         (contains_sub ~sub:"KARD-E2830" message);
       assert_bool
         ("magic: expected the decl wording in: " ^ message)
         (contains_sub ~sub:"not declared by the PlutusV3 adapter library"
            message))

let test_custom_combinator_end_to_end _ =
  (* A sibling declaring one more spending combinator: programs using it
     compile and take spending verdicts. *)
  with_temp_dir (fun dir ->
      write_file
        (Filename.concat dir "PlutusV3.karda")
        (Locked_lib_text.plutus_v3
       ^ "combinator myValidator[spending; datum; 2; SpendingScript.maybeDatum.just];\n"
       ^ "myValidator:{[datumType;userFunc]\n" ^ "  userFunc[]\n" ^ " };\n");
      let path = Filename.concat dir "mine.karda" in
      let src =
        "imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;datum]\n"
        ^ "  require[\"too early\";datum`deadline>=1500];\n" ^ "  1b\n" ^ " };\n"
        ^ "c:PlutusV3.myValidator[VestingDatumV1.VestingDatum;logic];\n"
        ^ "PlutusV3.exportValidator[`c;c];\n"
      in
      let arts = artifacts_of ~label:"custom" (compile_auto ~path src) in
      assert_accept ~label:"custom/spending" arts
        (M.context_of_purpose
           ~datum:(Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
           ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000)
           Cabol_kernel.Script_context.Spending);
      assert_reject ~label:"custom/minting" arts
        (M.context_of_purpose
           ~datum:(Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
           ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000)
           Cabol_kernel.Script_context.Minting))

let test_dropped_combinator_refuses _ =
  (* A sibling dropping the spendingValidator decl: spending programs
     refuse as undeclared. *)
  with_temp_dir (fun dir ->
      let lines = String.split_on_char '\n' Locked_lib_text.plutus_v3 in
      let stripped =
        List.filter
          (fun line ->
            not (contains_sub ~sub:"combinator spendingValidator" line))
          lines
      in
      assert_equal ~msg:"one decl line stripped"
        (List.length lines - 1)
        (List.length stripped);
      write_file
        (Filename.concat dir "PlutusV3.karda")
        (String.concat "\n" stripped);
      let path = Filename.concat dir "dropped.karda" in
      let src =
        "imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;datum]\n" ^ "  1b\n"
        ^ " };\n" ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
        ^ "PlutusV3.exportValidator[`c;c];\n"
      in
      (match compile_auto ~path src with
       | Ok _ -> assert_failure "dropped: expected refusal, compiled cleanly"
       | Error message ->
           assert_bool
             ("dropped: expected KARD-E2830 in: " ^ message)
             (contains_sub ~sub:"KARD-E2830" message);
           assert_bool
             ("dropped: expected the decl wording in: " ^ message)
             (contains_sub ~sub:"not declared by the PlutusV3 adapter library"
                message)))

let test_combinator_shape_refusals _ =
  let check ~label ~code ~contains comb_line =
    let src =
      "imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;datum]\n" ^ "  1b\n"
      ^ " };\n" ^ comb_line ^ "\n"
      ^ "PlutusV3.exportValidator[`c;c];\n"
    in
    (match compile_auto ~path:(label ^ ".karda") src with
     | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
     | Error message ->
         assert_bool
           (label ^ ": expected code " ^ code ^ " in: " ^ message)
           (contains_sub ~sub:code message);
         assert_bool
           (label ^ ": expected " ^ contains ^ " in: " ^ message)
           (contains_sub ~sub:contains message))
  in
  check ~label:"comb-no-type" ~code:"KARD-E2830"
    ~contains:"takes the declared datum type and the policy"
    "c:PlutusV3.spendingValidator[logic];";
  check ~label:"comb-type-on-r1" ~code:"KARD-E2830"
    ~contains:"takes the policy alone"
    "c:PlutusV3.validator[VestingDatumV1.VestingDatum;logic];"

(* ------------------------------------------------------------------ *)
(* Step 3e: the decoder follows the combinator declaration        *)
(* ------------------------------------------------------------------ *)

let rewarding_policy ~label body =
  artifacts_of ~label
    (compile_auto ~path:(label ^ ".karda")
       ("imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;cred]\n" ^ "  "
      ^ body ^ "\n" ^ "  1b\n" ^ " };\n"
      ^ "c:PlutusV3.rewardingValidator[VestingDatumV1.VestingDatum;logic];\n"
      ^ "PlutusV3.exportValidator[`c;c];\n"))

let test_rewarding_si_arity_unified _ =
  (* The generic decoder checks the rewarding SI arity (1) like every
     other purpose: a 2-field Constr-2 SI rejects even with a matching
     credential. Intended verdict change (no suite covered it). *)
  let label = "reward-arity" in
  let arts = rewarding_policy ~label "require[\"x\";cred`deadline>=1500];" in
  let cred =
    M.constr 0 [ M.fb M.pkh_a; M.i 2000 ]
  in
  let base = M.context_of_purpose Cabol_kernel.Script_context.Rewarding in
  let txinfo =
    match base with
    | U.Constr (_, [ tx; _; _ ]) -> tx
    | _ -> assert_failure "not a context"
  in
  let ctx_of_si si =
    U.Constr (Z.of_int P.ScriptContext.constr_tag, [ txinfo; M.i 0; si ])
  in
  assert_accept ~label arts
    (ctx_of_si (M.constr P.ScriptInfo.rewarding_tag [ cred ]));
  assert_reject ~label:(label ^ "-arity-2") arts
    (ctx_of_si (M.constr P.ScriptInfo.rewarding_tag [ cred; M.i 0 ]))

let test_subject_drives_decode _ =
  (* A sibling spending combinator reading field 0 (the TxOutRef) as its
     subject: the same context yields different datum fields than the
     shipped spendingValidator, proving the subject clause drives. *)
  with_temp_dir (fun dir ->
      write_file
        (Filename.concat dir "PlutusV3.karda")
        (Locked_lib_text.plutus_v3
       ^ "combinator refSpend[spending; datum; 2; SpendingScript.txOutRef];\n"
       ^ "refSpend:{[datumType;userFunc]\n" ^ "  userFunc[]\n" ^ " };\n");
      let path = Filename.concat dir "refspend.karda" in
      let src bound =
        "imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;datum]\n"
        ^ "  require[\"x\";datum`deadline>=" ^ bound ^ "];\n" ^ "  1b\n"
        ^ " };\n" ^ "c:PlutusV3.refSpend[VestingDatumV1.VestingDatum;logic];\n"
        ^ "PlutusV3.exportValidator[`c;c];\n"
      in
      (* The TxOutRef is Constr 0 ["in_tx"; 0]: field 1 (the output
         index 0) reads as `deadline`. *)
      let ctx =
        M.context_of_purpose
          ~datum:(Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
          ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000)
          Cabol_kernel.Script_context.Spending
      in
      let arts0 = artifacts_of ~label:"refspend-0" (compile_auto ~path (src "0")) in
      assert_accept ~label:"refspend-0" arts0 ctx;
      let arts1 = artifacts_of ~label:"refspend-1" (compile_auto ~path (src "1")) in
      assert_reject ~label:"refspend-1" arts1 ctx)

let test_si_tag_drives_decode _ =
  (* A sibling retagging SpendingScript to 9: spending programs reject
     the tag-1 spending shape, proving the SI tag comes from the decl. *)
  with_temp_dir (fun dir ->
      let lines = String.split_on_char '\n' Locked_lib_text.plutus_v3 in
      let buf = Buffer.create (String.length Locked_lib_text.plutus_v3) in
      let rec emit = function
        | [] -> ()
        | line :: rest when line = "SpendingScript:PlutusV3.constrType[" -> (
            Buffer.add_string buf line;
            Buffer.add_char buf '\n';
            (match rest with
             | tag_line :: rest2 ->
                 assert_equal ~msg:"retag: tag line" "  1;" tag_line;
                 Buffer.add_string buf "  9;\n";
                 emit rest2
             | [] -> assert_failure "retag: truncated"))
        | line :: rest ->
            Buffer.add_string buf line;
            Buffer.add_char buf '\n';
            emit rest
      in
      emit lines;
      write_file (Filename.concat dir "PlutusV3.karda") (Buffer.contents buf);
      let path = Filename.concat dir "retag.karda" in
      let src =
        "imports:`PlutusV3`VestingDatumV1;\n" ^ "logic:{[tx;datum]\n"
        ^ "  require[\"x\";datum`deadline>=1500];\n" ^ "  1b\n" ^ " };\n"
        ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
        ^ "PlutusV3.exportValidator[`c;c];\n"
      in
      let arts = artifacts_of ~label:"retag" (compile_auto ~path src) in
      assert_reject ~label:"retag" arts
        (M.context_of_purpose
           ~datum:(Some (M.vesting_datum ~beneficiary:M.pkh_a ~deadline:2000))
           ~signatories:[ M.fb M.pkh_a ] ~lower:(M.Finite 2000)
           Cabol_kernel.Script_context.Spending))

let suite =
  "ep-karda-m4"
  >::: [ "fixture-accepts-wellformed" >:: test_fixture_accepts_wellformed;
         "context-arity-4-rejects" >:: test_context_arity_4_rejects;
         "context-arity-2-rejects" >:: test_context_arity_2_rejects;
         "txinfo-tag-rejects" >:: test_txinfo_tag_rejects;
         "txinfo-arity-15-rejects" >:: test_txinfo_arity_15_rejects;
         "txinfo-arity-17-rejects" >:: test_txinfo_arity_17_rejects;
         "spending-arity-3-rejects" >:: test_spending_arity_3_rejects;
         "spending-arity-1-rejects" >:: test_spending_arity_1_rejects;
         "just-arity-2-rejects" >:: test_just_arity_2_rejects;
         "just-arity-0-rejects" >:: test_just_arity_0_rejects;
         "r1-ignores-4field-context" >:: test_r1_ignores_4field_context;
         "r2-rejects-4field-context" >:: test_r2_rejects_4field_context;
         "embedded-pin-plutus" >:: test_embedded_pin_plutus;
         "lib-parse-counts" >:: test_lib_parse_counts;
         "auth-verbatim" >:: test_auth_verbatim;
         "lib-bad-purpose" >:: test_lib_bad_purpose;
         "lib-view-unknown-type" >:: test_lib_view_unknown_type;
         "lib-dup-view" >:: test_lib_dup_view;
         "lib-combinator-without-lambda" >:: test_lib_combinator_without_lambda;
         "lib-lambda-shadows-prim" >:: test_lib_lambda_shadows_prim;
         "lib-unknown-field-type" >:: test_lib_unknown_field_type;
         "lib-opaque-brackets" >:: test_lib_opaque_brackets;
         "sibling-shadows-embedded-plutus"
         >:: test_sibling_shadows_embedded_plutus;
         "prim-constr-tag" >:: test_prim_constr_tag;
         "prim-count-signatories" >:: test_prim_count_signatories;
         "prim-first-signatory" >:: test_prim_first_signatory;
         "prim-constr-fields-count" >:: test_prim_constr_fields_count;
         "prim-first-field" >:: test_prim_first_field;
         "prim-nested-first-count" >:: test_prim_nested_first_count;
         "prim-arity-refusals" >:: test_prim_arity_refusals;
         "prim-type-refusals" >:: test_prim_type_refusals;
         "prim-not-a-value" >:: test_prim_not_a_value;
         "prim-lambda-shadows" >:: test_prim_lambda_shadows;
         "cast-deadline-fence" >:: test_cast_deadline_fence;
         "cast-beneficiary-membership" >:: test_cast_beneficiary_membership;
         "cast-through-helper" >:: test_cast_through_helper;
         "cast-refusals" >:: test_cast_refusals;
         "ctx-keys-follow-lib" >:: test_ctx_keys_follow_lib;
         "ctx-missing-script-context" >:: test_ctx_missing_script_context;
         "view-alias-signatories" >:: test_view_alias_signatories;
         "view-alias-validity" >:: test_view_alias_validity;
         "view-missing-signatories" >:: test_view_missing_signatories;
         "view-unimplemented" >:: test_view_unimplemented;
         "view-mint-needs-argument" >:: test_view_mint_needs_argument;
         "view-mint-undeclared" >:: test_view_mint_undeclared;
         "lib-subjects" >:: test_lib_subjects;
         "lib-subject-refusals" >:: test_lib_subject_refusals;
         "unknown-combinator" >:: test_unknown_combinator;
         "custom-combinator-end-to-end" >:: test_custom_combinator_end_to_end;
         "dropped-combinator-refuses" >:: test_dropped_combinator_refuses;
         "combinator-shape-refusals" >:: test_combinator_shape_refusals;
         "rewarding-si-arity-unified" >:: test_rewarding_si_arity_unified;
         "subject-drives-decode" >:: test_subject_drives_decode;
         "si-tag-drives-decode" >:: test_si_tag_drives_decode ]

let _ = run_test_tt_main suite
