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
    "module PlutusV3;\ncombinator f[spending; datum; 2];\n"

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
         "prim-lambda-shadows" >:: test_prim_lambda_shadows ]

let _ = run_test_tt_main suite
