(* Calls written in the shipped PlutusV3 library resolve in that
   library's scope. An unused program helper named like a primitive
   does not capture them. A program lambda still shadows a primitive
   for a call the program itself writes (KRD-06, the same law as
   test_prim_lambda_shadows). *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))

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

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let fb (s : string) = U.B (Option.get (Residual_line_dsl.decode_hex s))
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]
let closure_data closed = constr (if closed then 1 else 0) []

type extended = Finite of int | Pos_inf

let bound_data ~closed (extended : extended) =
  let ext =
    match extended with
    | Finite t -> constr P.Interval.Extended.finite_tag [ i t ]
    | Pos_inf -> constr P.Interval.Extended.pos_inf_tag []
  in
  constr P.Interval.Bound.constr_tag [ ext; closure_data closed ]

let interval_data (lower : extended) =
  constr P.Interval.constr_tag
    [ bound_data ~closed:true lower; bound_data ~closed:true Pos_inf ]

let txinfo ~(signatories : U.data list) () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ empty_list;
      empty_list;
      empty_list;
      i 0;
      empty_map;
      empty_list;
      empty_map;
      interval_data (Finite 2000);
      dlist signatories;
      empty_map;
      empty_map;
      b "tx";
      empty_map;
      empty_list;
      nothing;
      nothing ]

let vesting_datum = constr 0 [ fb pkh_a; i 1500 ]

let spending_ctx out_ref =
  let script_info =
    constr P.ScriptInfo.spending_tag [ out_ref; just vesting_datum ]
  in
  constr P.ScriptContext.constr_tag
    [ txinfo ~signatories:[ fb pkh_a ] (); i 0; script_info ]

let good_ref = constr 0 [ b "in_tx"; i 0 ]

let goods =
  [ ("well-formed", good_ref);
    ("empty-id", constr 0 [ b ""; i 0 ]);
    ("index-minus-one", constr 0 [ b "in_tx"; i (-1) ]) ]

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let compile_auto_o1 ~path src =
  try
    Ok
      (Surface.compile_auto_with
         ~requested_optimization:Cabol_common.Optimization_level.O1 ~path src)
  with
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

let assert_accept ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let assert_explicit ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  assert_equal ~msg:label ~printer:(fun s -> s)
    "Failure(\"error term\")"
    (Eval.string_of_outcome outcome)

let outcome_string arts ctx =
  Eval.string_of_outcome (Eval.evaluate_validator_with_data arts ctx)

(** D2 reject-kind rule (2026-11-05): a non-constructor reference drops
    the kind probe at the default level, so the guarded unConstrData
    faults; every other shape keeps the named check at both levels, and
    -O1 keeps every named check. *)
let check_reference ~label arts arts_o1 =
  List.iter
    (fun (name, out_ref) ->
      assert_accept ~label:(label ^ "/" ^ name) arts (spending_ctx out_ref);
      assert_accept ~label:(label ^ "-o1/" ^ name) arts_o1
        (spending_ctx out_ref))
    goods;
  let named = "Failure(\"error term\")" in
  let fault = "Failure(\"unConstrData: expected Constr Data\")" in
  List.iter
    (fun (name, out_ref, default_expected) ->
      let ctx = spending_ctx out_ref in
      assert_equal ~msg:(label ^ "/" ^ name) ~printer:(fun s -> s)
        default_expected
        (outcome_string arts ctx);
      assert_explicit ~label:(label ^ "-o1/" ^ name) arts_o1 ctx)
    [ ("tag-1", constr 1 [ b "in_tx"; i 0 ], named);
      ("extra-field", constr 0 [ b "in_tx"; i 0; i 1 ], named);
      ("integer", i 0, fault);
      ("id-integer", constr 0 [ i 0; i 0 ], named);
      ("index-bytes", constr 0 [ b "in_tx"; b "" ], named) ]

let compile_src ~label src =
  let path =
    Filename.concat karda_project_root
      ("test/family/locked_fc01/" ^ label ^ ".karda")
  in
  artifacts_of ~label (compile_auto ~path src)

let compile_src_o1 ~label src =
  let path =
    Filename.concat karda_project_root
      ("test/family/locked_fc01/" ^ label ^ ".karda")
  in
  artifacts_of ~label:(label ^ "-o1") (compile_auto_o1 ~path src)

(* Helpers that are wrong if a library call resolves to them. The
   policy does not call them. Each name is one primitive the shipped
   library text applies; [library_primitives] derives that set. *)
let helpers =
  [ ("cast", "cast:{[type;cell] cell};");
    ("constrTag", "constrTag:{[x] 0};");
    ("constrFields", "constrFields:{[x] x};");
    ("count", "count:{[x] 0};");
    ("first", "first:{[x] x};") ]

let always_src helper =
  "imports:`PlutusV3`VestingDatumV1;\n" ^ helper ^ "\n"
  ^ "logic:{[tx;datum] 1b };\n"
  ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
  ^ "PlutusV3.exportValidator[`c;c];\n"

open Locked_ast

let rec calls_of (e : expr) acc =
  match e with
  | EBool _ | EInt _ | EStr _ | EHash _ | EName _ | EMintAsset _
  | EMintCountAt _
  | EMintCount _ | ETypeRef _ ->
      acc
  | EKey (s, _, _) | EIndex (s, _, _) | EReduce (_, s, _) -> calls_of s acc
  | EIn (a, b, _) | ECmp (_, a, b, _) | EAnd (a, b, _) | EOr (a, b, _)
  | EAdd (a, b, _) | EMul (a, b, _) ->
      calls_of b (calls_of a acc)
  | EByteView (_, args, _) ->
      List.fold_left (fun acc e -> calls_of e acc) acc args
  | ECall (name, args, _) | EProj (name, args, _) ->
      List.fold_left (fun acc e -> calls_of e acc) (name :: acc) args
  | EPaidTo (key, _) | ECast (_, key, _) ->
      calls_of key acc
  | EList (elems, _) ->
      List.fold_left (fun acc e -> calls_of e acc) acc elems
  | EWhere (list, mask, _) ->
      calls_of mask (calls_of list acc)

let rec calls_of_stmt (stmt : Locked_ast.stmt) acc =
  match stmt with
  | Locked_ast.SRequire (_, e, _) | Locked_ast.SExpr (e, _)
  | Locked_ast.SBind (_, e, _) ->
      calls_of e acc
  | Locked_ast.SConstrDecl _ -> acc
  | Locked_ast.SOn { on_scrut = (scrut, _); on_arms; _ } ->
      List.fold_left
        (fun acc (_, stmts, _) ->
          List.fold_left
            (fun acc (stmt, _) -> calls_of_stmt stmt acc)
            acc stmts)
        (calls_of scrut acc) on_arms

let calls_of_lambda (lam : Locked_ast.lambda) =
  let from_body =
    List.fold_left
      (fun acc (stmt, _) -> calls_of_stmt stmt acc)
      [] lam.lbody
  in
  match lam.lfinal with
  | None -> from_body
  | Some (e, _) -> calls_of e from_body

let library_primitives () =
  let dir = Filename.concat karda_project_root "src/karda/lib" in
  let lib =
    match Locked_lib.load_full ~dir "PlutusV3" with
    | Some lib -> lib
    | None -> assert_failure "shipped PlutusV3.karda did not load"
  in
  let siblings =
    List.map (fun (l : Locked_ast.lambda) -> l.lname) lib.Locked_lib.llambdas
  in
  let names =
    List.fold_left
      (fun acc (lam : Locked_ast.lambda) ->
        let bound =
          lam.lparams
          @ List.filter_map
              (fun (stmt, _) ->
                match stmt with
                | Locked_ast.SBind (name, _, _) -> Some name
                | Locked_ast.SRequire _ | Locked_ast.SExpr _
                | Locked_ast.SConstrDecl _ | Locked_ast.SOn _ ->
                    None)
              lam.lbody
        in
        List.fold_left
          (fun acc name ->
            if List.mem name bound || List.mem name siblings then acc
            else name :: acc)
          acc (calls_of_lambda lam))
      [] lib.Locked_lib.llambdas
  in
  List.sort_uniq String.compare names

let test_library_primitives_are_the_helpers _ =
  let derived = library_primitives () in
  let tested = List.sort String.compare (List.map fst helpers) in
  assert_equal ~printer:(String.concat ",") tested derived;
  List.iter
    (fun name ->
      assert_bool (name ^ " is an expression primitive")
        (Locked_prim.is_expression_prim name))
    derived

let test_unused_helper name helper _ =
  let arts = compile_src ~label:("unused-" ^ name) (always_src helper) in
  let arts_o1 =
    compile_src_o1 ~label:("unused-" ^ name) (always_src helper)
  in
  check_reference ~label:("unused-" ^ name) arts arts_o1

(* The program's own call of [count] inlines the helper (it returns 7).
   The real primitive would refuse a nominal datum at compile time, and
   would not satisfy 1=count on the Just field list if the library call
   were captured (the helper returns 7, the library requires 1). *)
let test_program_shadows_its_own_call _ =
  let src =
    "imports:`PlutusV3`VestingDatumV1;\n" ^ "count:{[x] 7};\n"
    ^ "logic:{[tx;datum]\n" ^ "  require[\"own\";7=count[datum]];\n"
    ^ "  1b\n" ^ " };\n"
    ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
    ^ "PlutusV3.exportValidator[`c;c];\n"
  in
  let arts = compile_src ~label:"own-shadow-count" src in
  let arts_o1 = compile_src_o1 ~label:"own-shadow-count" src in
  check_reference ~label:"own-shadow-count" arts arts_o1

let collision_module =
  "module Collision;\n" ^ "imports:`PlutusV3;\n"
  ^ "TxOutRef:PlutusV3.constrType[0;`cast`outRef!(PlutusV3.PubKeyHash;PlutusV3.POSIXTime)];\n"
  ^ "ScriptContext:PlutusV3.constrType[0;`x!(PlutusV3.POSIXTime)];\n"

let collision_src imports =
  imports ^ "logic:{[tx;datum]\n" ^ " require[\"read\";datum`outRef>=0];\n"
  ^ " 1b };\n" ^ "c:PlutusV3.spendingValidator[Collision.TxOutRef;logic];\n"
  ^ "PlutusV3.exportValidator[`c;c];\n"

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let with_temp_dir f =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "karda-lib-scope-%d-%d" (Unix.getpid ())
         (Random.int 1_000_000))
  in
  Unix.mkdir dir 0o700;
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

let test_imported_txoutref imports_line label _ =
  with_temp_dir (fun dir ->
      write_file (Filename.concat dir "Collision.karda") collision_module;
      let path = Filename.concat dir (label ^ ".karda") in
      let arts =
        artifacts_of ~label
          (compile_auto ~path (collision_src imports_line))
      in
      let arts_o1 =
        artifacts_of ~label:(label ^ "-o1")
          (compile_auto_o1 ~path (collision_src imports_line))
      in
      check_reference ~label arts arts_o1)

let suite =
  "karda-lib-scope"
  >::: (("library-primitives" >:: test_library_primitives_are_the_helpers)
        :: ("own-shadow-count" >:: test_program_shadows_its_own_call)
        :: ( "imported-txoutref"
           >:: test_imported_txoutref "imports:`Collision`PlutusV3`VestingDatumV1;\n"
                 "imported-txoutref" )
        :: ( "imported-txoutref-reverse"
           >:: test_imported_txoutref
                 "imports:`VestingDatumV1`PlutusV3`Collision;\n"
                 "imported-txoutref-reverse" )
        :: List.map
             (fun (name, helper) ->
               ("unused-" ^ name) >:: test_unused_helper name helper)
             helpers)

let () =
  Random.self_init ();
  run_test_tt_main suite
