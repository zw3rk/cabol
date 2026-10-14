(** Tier-12 X6 — recursive list sum residual (Z combinator, not N≤8 unroll).

    Builds a CPS program that lowers through the product backend to UPLC using
    the existing [VBuiltin "fix"] Z combinator (see codegen_textual) plus
    BE-009 list primops. The list length is {e not} unrolled into a fixed
    continuation chain — the same compiled residual walks any length up to
    the CEK step budget. *)

open Cabol_cps

let language_id = "cabol"
let language_version = "0.0.0"
let default_reject = "CABOL-RESIDUAL-LIST-REC: sum below threshold"

let policy_note =
  "X6 recursive list walk: Z-combinator residual + nullList/headList/tailList \
   (not N≤8 unroll). CEK bound = Eval_reference max_steps; UPLC size O(1) in \
   N, steps O(N)."

(** Build a residual List Data of IData ints via mkNilData / iData / mkCons.

    Right-fold over [items] so the emitted CPS is a fixed-size constructor
    chain (O(N) compile size for the {e constant} list), while the {e walk}
    itself remains a recursive Z-combinator loop (O(1) UPLC for the fold
    body independent of any max_n unroll). *)
let build_list_term (sp : Cps_builder.span) (items : int list)
    (k_list : string) : Cps_ast.term =
  (* CPS list constructor: empty → MkNilData k; cons → build tail into
     k_tl then MkCons head tail → k. Outer [k_list] receives the finished
     list. *)
  let rec build (k : string) (i : int) = function
    | [] ->
        Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k
    | n :: rest ->
        let k_tail = Printf.sprintf "k_tl_%d" i in
        let k_idata = Printf.sprintf "k_hd_%d" i in
        let k_cons = Printf.sprintf "k_cs_%d" i in
        Cps_builder.letcont sp k_tail [ "tail" ]
          (Cps_builder.letcont sp k_idata [ "hd_data" ]
             (Cps_builder.letcont sp k_cons [ "cell" ]
                (Cps_builder.cont_app sp k [ Cps_builder.var sp "cell" ])
                (Cps_builder.prim sp Cps_ast.PMkCons
                   [ Cps_builder.var sp "hd_data"; Cps_builder.var sp "tail" ]
                   k_cons))
             (Cps_builder.prim sp Cps_ast.PIData
                [ Cps_builder.int sp n ] k_idata))
          (build k_tail (i + 1) rest)
  in
  build k_list 0 items

(* Recursive sum residual: Z combinator + nullList/head/tail walk.
   Accept iff sum(items) >= threshold. Primops: PNullList, PHeadList,
   PTailList, PUnIData, PAdd, PLte. *)
let recursive_sum_program ?(name = "CABOL-residual-list-rec")
    ?(reject_message = default_reject) ~(threshold : int) ~(items : int list) ()
    : Cps_ast.program =
  let sp = Cps_builder.synthetic_span ~filename:name () in
  (* Body of (self, xs, acc) → if null xs then (acc >= thr ? halt : error)
     else self (tail xs) (acc + unI (head xs)) *)
  let walk_body : Cps_ast.term =
    Cps_builder.letcont sp "k_null" [ "is_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "is_nil")
         (* nil: accept iff threshold ≤ acc *)
         (Cps_builder.letcont sp "k_ge" [ "ok" ]
            (Cps_builder.if_ sp (Cps_builder.var sp "ok")
               (Cps_builder.halt sp (Cps_builder.unit sp))
               (Cps_builder.error sp reject_message))
            (Cps_builder.prim sp Cps_ast.PLte
               [ Cps_builder.int sp threshold; Cps_builder.var sp "acc" ]
               "k_ge"))
         (* cons: acc' = acc + unI(head); self tail acc' *)
         (Cps_builder.letcont sp "k_hd" [ "hd" ]
            (Cps_builder.letcont sp "k_uni" [ "n" ]
               (Cps_builder.letcont sp "k_tl" [ "tl" ]
                  (Cps_builder.letcont sp "k_add" [ "acc2" ]
                     (Cps_ast.TApp
                        ( Cps_ast.TVar "self",
                          [
                            Cps_builder.var sp "tl";
                            Cps_builder.var sp "acc2";
                          ] ))
                     (Cps_builder.prim sp Cps_ast.PAdd
                        [
                          Cps_builder.var sp "acc";
                          Cps_builder.var sp "n";
                        ]
                        "k_add"))
                  (Cps_builder.prim sp Cps_ast.PTailList
                     [ Cps_builder.var sp "xs" ] "k_tl"))
               (Cps_builder.prim sp Cps_ast.PUnIData
                  [ Cps_builder.var sp "hd" ] "k_uni"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "xs" ] "k_hd")))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "xs" ] "k_null")
  in
  (* fix (λself. λxs. λacc. walk_body) list 0 *)
  let fix_term : Cps_ast.term =
    Cps_ast.TApp
      ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
        [
          Cps_ast.TApp
            ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
              [
                Cps_ast.TVar "self";
                Cps_ast.TApp
                  ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                    [
                      Cps_ast.TVar "xs";
                      Cps_ast.TApp
                        ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                          [ Cps_ast.TVar "acc"; walk_body ] );
                    ] );
              ] );
        ] )
  in
  let body =
    Cps_builder.letcont sp "k_list" [ "lst" ]
      (Cps_ast.TLet
         ( "loop",
           fix_term,
           Cps_ast.TApp
             ( Cps_ast.TVar "loop",
               [ Cps_builder.var sp "lst"; Cps_builder.int sp 0 ] ) ))
      (build_list_term sp items "k_list")
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let config () : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    language_id;
    language_version;
    pretty = true;
    (* DEF-012: no empty source-map skeleton — locs are None for hand residual. *)
    emit_source_map = false;
    residual_mode = Some Backend_artifacts.Residual;
  }

let input_of (program : Cps_ast.program) : Backend_input.t =
  {
    program;
    source_files = [];
    field_strategy = No_fields;
    language_id;
    language_version;
    purpose = None;
    source_map_locs = None;
  }

let compile_sum_with ?requested_optimization ?(name = "CABOL-residual-list-rec")
    ?(reject_message = default_reject) ~threshold ~items () :
    Compile.compile_outcome =
  let program =
    recursive_sum_program ~name ~reject_message ~threshold ~items ()
  in
  Compile.compile_from_cps ?requested_optimization (config ()) (input_of program)

let compile_sum ?name ?reject_message ~threshold ~items __p1 =
  compile_sum_with ?name ?reject_message ~threshold ~items __p1

let eval_sum ?(reject_message = default_reject) ~threshold ~items () :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_sum ~reject_message ~threshold ~items () in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "X6 residual list-rec compile failed"
    | Some arts -> Eval_reference.evaluate_validator arts
  in
  (out, ev)

let cek_step_bound = Eval_reference.max_steps

let compile_recursive_fold = compile_sum
let compile_recursive_fold_with = compile_sum_with
let eval_recursive_fold = eval_sum
