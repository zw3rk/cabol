(* S-C gap01 — value-level tests for the additive substrate combinators.

   Every new Residual_sc_fragment entry point is exercised the way the
   COMMON-LAWS demand: concrete programs compiled through the real backend and
   evaluated against concrete ScriptContext Data — accept AND reject vectors —
   plus the constructor-time error codes and the source-map evidence each
   combinator must retain. No structural smoke.

   Combinators under test (and the W1 follow-up each unblocks):
   - leaf_term               (V-P / V-A mixing wall)
   - bound_int_at_least      (R-K payload >=; R-P two-read compare)
   - bound_int_greater_than  (R-K payload >)
   - bounded_authorized_signer_count_at_least_bound{,_in_context}
                             (R-P CountUnique threshold from the redeemer) *)

open OUnit2

open Cabol_backend
open Cabol_cps

module F = Residual_sc_fragment
module C = Cps_ast
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3
module B = Cps_builder

let source_file = "test/backend/test_sc_gap_combinators.ml"

let loc line col : Cabol_common.Ast.loc =
  { filename = source_file; line_start = line; line_end = line;
    col_start = col; col_end = col + 4 }

let site name line = { F.stable_name = name; loc = loc line 2 }

let bspan (s : F.site) : Diagnostic.loc =
  { filename = s.loc.filename; line_start = s.loc.line_start;
    line_end = s.loc.line_end; col_start = s.loc.col_start;
    col_end = s.loc.col_end }

let scope () =
  match F.make_scope "sc-gap01-combinators" with
  | Ok s -> s
  | Error e -> assert_failure (F.error_code e ^ ": " ^ F.error_message e)

let get = function
  | Ok x -> x
  | Error e -> assert_failure (F.error_code e ^ ": " ^ F.error_message e)

let expect code = function
  | Ok _ -> assert_failure (Printf.sprintf "expected error %S, got success" code)
  | Error e ->
      assert_equal ~msg:("error code " ^ code) ~printer:(fun x -> x) code
        (F.error_code e)

let program fragment =
  Cps_builder.program ~name:"SC-GAP01" ~params:[ "ctx" ]
    ~body:(F.term fragment) ()

let make_input fragment locs : Backend_input.t =
  { program = program fragment;
    source_files = [ { path = source_file; content = Some "SC-GAP01" } ];
    field_strategy = Backend_input.No_fields;
    language_id = "sc-gap01";
    language_version = "0.0.1";
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = Some locs }

let config () =
  let c = Backend_config.default () in
  { c with emit_source_map = true; pretty = true; validate_semantics = false }

let compile fragment locs = Compile.compile_from_cps (config ()) (make_input fragment locs)

let assert_artifacts fragment output_file =
  let locs = get (F.to_source_map_locs ~output_file fragment) in
  let out = compile fragment locs in
  let arts =
    match out.artifacts with
    | Some x -> x
    | None ->
        assert_failure
          (String.concat "\n" (List.map Diagnostic.to_string out.diagnostics))
  in
  (arts, locs)

let assert_failure_eval arts ctx =
  let outcome = Eval_reference.evaluate_validator_with_data arts ctx in
  assert_bool (Eval_reference.string_of_outcome outcome)
    (Eval_reference.is_failure outcome)

let assert_success_eval arts ctx =
  let outcome = Eval_reference.evaluate_validator_with_data arts ctx in
  assert_bool (Eval_reference.string_of_outcome outcome)
    (Eval_reference.is_unit_success outcome)

let data_i n = U.I (Z.of_int n)
let data_b s = U.B (Bytes.of_string s)
let data_list xs = U.DataList xs
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

(* A canonical V3 Spending ScriptContext over the teaching TxInfo shape the
   sibling fragment suite uses (16 TxInfo fields, signatories at 8). [datum]
   fills the Spending Maybe; [None] is Nothing. *)
let sc_context ~redeemer ~signatories ~datum =
  let empty = data_list [] in
  let valid = Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:1000 () in
  let txinfo =
    data_constr P.TxInfo.constr_tag
      [ empty; empty; empty; data_i 0; empty; empty; empty; valid;
        data_list (List.map data_b signatories); empty; empty; empty; empty;
        empty; empty; empty ]
  in
  let maybe =
    match datum with
    | None -> data_constr P.Maybe.nothing_tag []
    | Some d -> data_constr P.Maybe.just_tag [ d ]
  in
  data_constr P.ScriptContext.constr_tag
    [ txinfo; redeemer;
      data_constr P.ScriptInfo.spending_tag
        [ data_constr 0 [ data_b "sc-gap-tx-id"; data_i 0 ]; maybe ] ]

(* A Minting-shaped context: same ScriptContext prefix, Minting ScriptInfo. *)
let minting_context ~redeemer ~policy =
  let empty = data_list [] in
  let valid = Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:1000 () in
  let txinfo =
    data_constr P.TxInfo.constr_tag
      [ empty; empty; empty; data_i 0; empty; empty; empty; valid; empty;
        empty; empty; empty; empty; empty; empty; empty ]
  in
  data_constr P.ScriptContext.constr_tag
    [ txinfo; redeemer; data_constr P.ScriptInfo.minting_tag [ policy ] ]

let encoded_name text =
  let b = Buffer.create (String.length text * 3) in
  String.iter
    (fun c -> Buffer.add_string b (Printf.sprintf "x%02x" (Char.code c)))
    text;
  Buffer.contents b

let generated_name site_name role index =
  Printf.sprintf "a4g_%s_%s_%s_%d" (encoded_name "sc-gap01-combinators")
    (encoded_name site_name) (encoded_name role) index

let maps_site locs name =
  List.exists (fun (n, _) -> String.equal n name) locs.Backend_input.loc_map

let line_of locs name =
  match List.assoc_opt name locs.Backend_input.loc_map with
  | Some { Cabol_common.Ast.line_start; _ } -> line_start
  | None -> assert_failure ("no source-map entry for " ^ name)

(* ------------------------------------------------------------------ *)
(* leaf_term: the frontend-lowered leg seam (V-P / V-A follow-up).     *)
(*                                                                     *)
(* The "frontend" below builds its predicate leg with Cps_builder      *)
(* directly — exactly how the V-P/V-A lanes lowered their value        *)
(* predicates — and hands the term to the module as a leaf fragment.   *)
(* ------------------------------------------------------------------ *)

(* A frontend-style leg: UnConstrData the context, project the redeemer
   (field 1 of the field list), UnIData it, and continue into [on_success]
   iff equalsInteger [n]; error otherwise. The [suffix] keeps two leaf legs
   in one program collision-free. *)
let leaf_redeemer_int_is ~suffix ~n ~on_success (s : F.site) : C.term =
  let sp = bspan s in
  let open B in
  let name role = "leaf_" ^ suffix ^ "_" ^ role in
  letcont sp (name "uc_k") [ name "pair" ]
    (letcont sp (name "snd_k") [ name "fields" ]
       (letcont sp (name "tl_k") [ name "tail" ]
          (letcont sp (name "hd_k") [ name "raw" ]
             (letcont sp (name "ni_k") [ name "value" ]
                (letcont sp (name "eq_k") [ name "eq" ]
                   (if_ sp (var sp (name "eq")) on_success
                      (error sp "leaf: redeemer mismatch"))
                   (prim sp C.PEq
                      [ var sp (name "value"); int sp n ] (name "eq_k")))
                (prim sp C.PUnIData [ var sp (name "raw") ] (name "ni_k")))
             (prim sp C.PHeadList [ var sp (name "tail") ] (name "hd_k")))
          (prim sp C.PTailList [ var sp (name "fields") ] (name "tl_k")))
       (prim sp C.PSndPair [ var sp (name "pair") ] (name "snd_k")))
    (prim sp C.PUnConstrData [ var sp "ctx" ] (name "uc_k"))

let halt_unit s = Cps_builder.halt (bspan s) (Cps_builder.unit (bspan s))

let test_leaf_composes_with_legacy_leg _ =
  (* The mixing wall the V-P/V-A reports recorded: a legacy fragment leg
     (signer_present) and a frontend-lowered leg in ONE program body. *)
  let sc = scope () in
  let leaf =
    get
      (F.leaf_term ~scope:sc ~context_var:"ctx" ~site:(site "leaf-redeemer" 130)
         ~term:(leaf_redeemer_int_is ~suffix:"mix" ~n:7 ~on_success:(halt_unit (site "leaf-halt" 133))
                   (site "leaf-redeemer" 130)))
  in
  let signer =
    get
      (F.signer_present ~scope:sc ~context_var:"ctx"
         ~pkh:(Bytes.of_string "ben") ~site:(site "leaf-signer" 131)
         ~reject:"missing signer" ~success:leaf)
  in
  let arts, locs = assert_artifacts signer "sc_leaf_mixed.uplc" in
  (* Accept: ben signed and the lowered leg's redeemer constant matches. *)
  assert_success_eval arts
    (sc_context ~redeemer:(data_i 7) ~signatories:[ "ben" ] ~datum:None);
  (* Reject: the frontend leg rejects on its own comparison. *)
  assert_failure_eval arts
    (sc_context ~redeemer:(data_i 8) ~signatories:[ "ben" ] ~datum:None);
  (* Reject: the legacy leg rejects first. *)
  assert_failure_eval arts
    (sc_context ~redeemer:(data_i 7) ~signatories:[ "evil" ] ~datum:None);
  (* The leaf's source-map evidence: its site is retained with its exact
     source position (file:line:col). *)
  assert_bool "the leaf site is retained in the source map"
    (maps_site locs "leaf-redeemer");
  assert_equal ~msg:"leaf site line" ~printer:string_of_int 130
    (line_of locs "leaf-redeemer")

let test_leaf_alone_is_fail_closed _ =
  let sc = scope () in
  let leaf =
    get
      (F.leaf_term ~scope:sc ~context_var:"ctx" ~site:(site "leaf-alone" 140)
         ~term:(leaf_redeemer_int_is ~suffix:"alone" ~n:7
                   ~on_success:(halt_unit (site "leaf-alone-halt" 141))
                   (site "leaf-alone" 140)))
  in
  (* S-02: the leaf reads the context, so finalizing it with no gating leg
     must refuse instead of emitting a purpose-unguarded validator. *)
  assert_raises (Invalid_argument "A4G-E-UNGATED-CONTEXT")
    (fun () -> ignore (F.term leaf));
  (* The escape hatch is an explicit gate: the same leaf under
     declare_purpose finalizes and enforces the purpose. *)
  let gated =
    get
      (F.declare_purpose ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
         ~site:(site "leaf-gate" 142) ~reject:"wrong script purpose"
         ~success:leaf)
  in
  let arts, _ = assert_artifacts gated "sc_leaf_gated.uplc" in
  assert_success_eval arts
    (sc_context ~redeemer:(data_i 7) ~signatories:[] ~datum:None);
  assert_failure_eval arts
    (sc_context ~redeemer:(data_i 8) ~signatories:[] ~datum:None);
  (* A Spending-gated leaf program refuses a Minting context. *)
  assert_failure_eval arts
    (minting_context ~redeemer:(data_i 7) ~policy:(data_b "policy"))

let test_leaf_without_context_finalizes_bare _ =
  let sc = scope () in
  let leaf =
    get
      (F.leaf_term ~scope:sc ~context_var:"ctx" ~site:(site "leaf-free" 150)
         ~term:(halt_unit (site "leaf-free-halt" 151)))
  in
  (* A term that reads no context carries no gate obligation: it finalizes
     like unit_success. *)
  let arts, _ = assert_artifacts leaf "sc_leaf_free.uplc" in
  assert_success_eval arts
    (sc_context ~redeemer:(data_i 0) ~signatories:[] ~datum:None)

let test_leaf_composes_leaf_under_leaf _ =
  (* Two frontend legs, one program: the second composes as the first's
     success continuation. Distinct suffixes keep their binders
     collision-free. *)
  let sc = scope () in
  let inner_term =
    leaf_redeemer_int_is ~suffix:"inner" ~n:7
      ~on_success:(halt_unit (site "leaf-inner-halt" 161))
      (site "leaf-inner" 160)
  in
  let outer =
    get
      (F.leaf_term ~scope:sc ~context_var:"ctx" ~site:(site "leaf-outer" 162)
         ~term:(leaf_redeemer_int_is ~suffix:"outer" ~n:7
                   ~on_success:inner_term (site "leaf-outer" 162)))
  in
  let gated =
    get
      (F.declare_purpose ~purpose:F.Guard_spending ~scope:sc ~context_var:"ctx"
         ~site:(site "leaf-both-gate" 163) ~reject:"wrong script purpose"
         ~success:outer)
  in
  let arts, _ = assert_artifacts gated "sc_leaf_two_legs.uplc" in
  assert_success_eval arts
    (sc_context ~redeemer:(data_i 7) ~signatories:[] ~datum:None);
  assert_failure_eval arts
    (sc_context ~redeemer:(data_i 8) ~signatories:[] ~datum:None)

let test_leaf_validates_its_inputs _ =
  let sc = scope () in
  (* The No_fields invariant is enforced on the supplied term. *)
  expect "A4G-E-FIELD-SELECT"
    (F.leaf_term ~scope:sc ~context_var:"ctx" ~site:(site "leaf-bad" 170)
       ~term:(C.TSelect (C.TVar "ctx", "field")));
  expect "A4G-E-CONTEXT"
    (F.leaf_term ~scope:sc ~context_var:"" ~site:(site "leaf-bad" 171)
       ~term:(leaf_redeemer_int_is ~suffix:"bad" ~n:0
                ~on_success:(halt_unit (site "leaf-bad-halt" 172))
                (site "leaf-bad" 171)));
  expect "A4G-E-SITE"
    (F.leaf_term ~scope:sc ~context_var:"ctx"
       ~site:{ F.stable_name = ""; loc = loc 170 2 }
       ~term:(leaf_redeemer_int_is ~suffix:"bad" ~n:0
                ~on_success:(halt_unit (site "leaf-bad-halt" 172))
                (site "leaf-bad" 171)))

(* ------------------------------------------------------------------ *)
(* bound_int_at_least / bound_int_greater_than (R-K follow-up).        *)
(*                                                                     *)
(* The R-K payload shape: the redeemer carries the amount, the datum    *)
(* carries the minimum, and the comparison is bound-vs-bound.          *)
(* ------------------------------------------------------------------ *)

let rk_context ~amount ~minimum =
  sc_context ~redeemer:(data_i amount) ~signatories:[]
    ~datum:(Some (data_constr 0 [ data_i minimum ]))

let test_bound_int_at_least_ge_semantics _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "ge-done" 200)) in
  let fragment =
    get
      (F.with_redeemer_value ~purpose:F.Guard_spending ~scope:sc
         ~context_var:"ctx" ~element:F.Datum_int
         ~site:(site "ge-redeemer" 201) ~reject:"redeemer amount unreadable"
         ~body:(fun amt_var ->
           F.with_datum_field ~scope:sc ~context_var:"ctx" ~index:0
             ~element:F.Datum_int ~site:(site "ge-datum" 202)
             ~reject:"datum minimum unreadable"
             ~body:(fun min_var ->
               Ok
                 (get
                    (F.bound_int_at_least ~scope:sc ~context_var:"ctx"
                       ~left_var:amt_var ~right:(`Bound min_var)
                       ~site:(site "ge-compare" 203)
                       ~reject:"amount below the minimum" ~success:done_f)))))
  in
  let arts, locs = assert_artifacts fragment "sc_int_at_least.uplc" in
  (* amount > minimum accepts. *)
  assert_success_eval arts (rk_context ~amount:7 ~minimum:5);
  (* equality accepts (>=). *)
  assert_success_eval arts (rk_context ~amount:5 ~minimum:5);
  (* below rejects. *)
  assert_failure_eval arts (rk_context ~amount:4 ~minimum:5);
  (* Same artifact, different datum minimum: the comparison is live on both
     sides (the R-K ask — no operand is baked in). *)
  assert_failure_eval arts (rk_context ~amount:7 ~minimum:9);
  (* Located evidence: the compare binder maps to the compare site. *)
  assert_bool "compare binder is source-mapped"
    (maps_site locs (generated_name "ge-compare" "bound_int_at_least" 0));
  assert_equal ~msg:"compare site line" ~printer:string_of_int 203
    (line_of locs (generated_name "ge-compare" "bound_int_at_least" 0))

let test_bound_int_at_least_literal_operand _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "gel-done" 210)) in
  let fragment =
    get
      (F.with_redeemer_value ~purpose:F.Guard_spending ~scope:sc
         ~context_var:"ctx" ~element:F.Datum_int
         ~site:(site "gel-redeemer" 211) ~reject:"redeemer amount unreadable"
         ~body:(fun amt_var ->
           Ok
             (get
                (F.bound_int_at_least ~scope:sc ~context_var:"ctx"
                   ~left_var:amt_var ~right:(`Literal 5)
                   ~site:(site "gel-compare" 212)
                   ~reject:"amount below the literal minimum" ~success:done_f))))
  in
  let arts, _ = assert_artifacts fragment "sc_int_at_least_literal.uplc" in
  assert_success_eval arts (rk_context ~amount:5 ~minimum:0);
  assert_failure_eval arts (rk_context ~amount:4 ~minimum:0)

let test_bound_int_greater_than_strict_semantics _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "gt-done" 220)) in
  let fragment =
    get
      (F.with_redeemer_value ~purpose:F.Guard_spending ~scope:sc
         ~context_var:"ctx" ~element:F.Datum_int
         ~site:(site "gt-redeemer" 221) ~reject:"redeemer amount unreadable"
         ~body:(fun amt_var ->
           F.with_datum_field ~scope:sc ~context_var:"ctx" ~index:0
             ~element:F.Datum_int ~site:(site "gt-datum" 222)
             ~reject:"datum minimum unreadable"
             ~body:(fun min_var ->
               Ok
                 (get
                    (F.bound_int_greater_than ~scope:sc ~context_var:"ctx"
                       ~left_var:amt_var ~right:(`Bound min_var)
                       ~site:(site "gt-compare" 223)
                       ~reject:"amount not above the minimum"
                       ~success:done_f)))))
  in
  let arts, _ = assert_artifacts fragment "sc_int_greater_than.uplc" in
  assert_success_eval arts (rk_context ~amount:6 ~minimum:5);
  (* equality REJECTS on the strict variant. *)
  assert_failure_eval arts (rk_context ~amount:5 ~minimum:5);
  assert_failure_eval arts (rk_context ~amount:4 ~minimum:5)

let test_bound_int_compare_validates_its_inputs _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "gval-done" 230)) in
  expect "A4G-E-CONTEXT"
    (F.bound_int_at_least ~scope:sc ~context_var:"ctx" ~left_var:""
       ~right:(`Literal 1) ~site:(site "gval-compare" 231) ~reject:"no"
       ~success:done_f);
  expect "A4G-E-MESSAGE"
    (F.bound_int_at_least ~scope:sc ~context_var:"ctx" ~left_var:"amt"
       ~right:(`Literal 1) ~site:(site "gval-compare" 231) ~reject:""
       ~success:done_f);
  expect "A4G-E-CONTEXT"
    (F.bound_int_greater_than ~scope:sc ~context_var:"ctx" ~left_var:""
       ~right:(`Bound "min") ~site:(site "gval-compare" 231) ~reject:"no"
       ~success:done_f);
  expect "A4G-E-MESSAGE"
    (F.bound_int_greater_than ~scope:sc ~context_var:"ctx" ~left_var:"amt"
       ~right:(`Bound "min") ~site:(site "gval-compare" 231) ~reject:""
       ~success:done_f)

(* ------------------------------------------------------------------ *)
(* CountUnique threshold from a bound variable (R-P follow-up).        *)
(*                                                                     *)
(* The threshold rides the redeemer; the authorized axis stays a       *)
(* compile-time constant. One artifact, many thresholds.               *)
(* ------------------------------------------------------------------ *)

let count_bound_fragment ~max_signatories ~authorized =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "rp-done" 300)) in
  get
    (F.with_redeemer_value ~purpose:F.Guard_spending ~scope:sc
       ~context_var:"ctx" ~element:F.Datum_int
       ~site:(site "rp-threshold-read" 301) ~reject:"threshold unreadable"
       ~body:(fun thr_var ->
         F.bounded_authorized_signer_count_at_least_bound ~scope:sc
           ~context_var:"ctx" ~authorized ~threshold_var:thr_var
           ?max_signatories
           ~loop_site:(site "rp-count-loop" 302)
           ~membership_site:(site "rp-count-membership" 303)
           ~sum_site:(site "rp-count-sum" 304)
           ~threshold_site:(site "rp-count-threshold" 305)
           ~overflow_site:(site "rp-count-overflow" 306)
           ~reject:"unique signer threshold not met"
           ~overflow_reject:"too many signatories" ~success:done_f))

let rp_context ~threshold ~signers =
  sc_context ~redeemer:(data_i threshold) ~signatories:signers ~datum:None

let authorized3 =
  [ Bytes.of_string "alice"; Bytes.of_string "bob"; Bytes.of_string "carol" ]

let test_count_bound_threshold_semantics _ =
  let fragment =
    count_bound_fragment ~max_signatories:None ~authorized:authorized3
  in
  let arts, locs = assert_artifacts fragment "sc_count_bound.uplc" in
  (* threshold 2, both authorized keys signed: count 2 >= 2 accepts. *)
  assert_success_eval arts (rp_context ~threshold:2 ~signers:[ "alice"; "bob" ]);
  (* threshold 3 with two distinct signers rejects. *)
  assert_failure_eval arts (rp_context ~threshold:3 ~signers:[ "alice"; "bob" ]);
  (* duplicates count once: threshold 1 over [bob; bob] accepts. *)
  assert_success_eval arts (rp_context ~threshold:1 ~signers:[ "bob"; "bob" ]);
  (* zero signers satisfy threshold 0. *)
  assert_success_eval arts (rp_context ~threshold:0 ~signers:[]);
  (* The threshold is live: same artifact, different redeemer, different
     verdict (the R-P ask — no compile-time threshold). *)
  assert_success_eval arts (rp_context ~threshold:1 ~signers:[ "carol" ]);
  assert_failure_eval arts (rp_context ~threshold:2 ~signers:[ "carol" ]);
  (* The threshold compare is source-mapped at its exact site. *)
  assert_bool "threshold compare binder is source-mapped"
    (maps_site locs
       (generated_name "rp-count-threshold" "authorized_threshold_k" 0));
  assert_equal ~msg:"threshold site line" ~printer:string_of_int 305
    (line_of locs (generated_name "rp-count-threshold" "authorized_threshold_k" 0))

let test_count_bound_negative_threshold_rejects _ =
  (* Fail-closed: a negative live threshold must reject, not trivially
     accept ([threshold <= count] would always hold). *)
  let fragment =
    count_bound_fragment ~max_signatories:None ~authorized:authorized3
  in
  let arts, _ = assert_artifacts fragment "sc_count_bound_negative.uplc" in
  assert_failure_eval arts (rp_context ~threshold:(-1) ~signers:[ "alice" ]);
  assert_failure_eval arts (rp_context ~threshold:(-1) ~signers:[]);
  (* The guard sits before the walk: even a fully-matching signer list
     cannot rescue a negative threshold. *)
  assert_failure_eval arts
    (rp_context ~threshold:(-1) ~signers:[ "alice"; "bob"; "carol" ])

let test_count_bound_author_overflow_still_rejects _ =
  let fragment =
    count_bound_fragment ~max_signatories:(Some 2) ~authorized:authorized3
  in
  let arts, _ = assert_artifacts fragment "sc_count_bound_max.uplc" in
  (* Two signers is inside the author bound; threshold 2 accepts. *)
  assert_success_eval arts (rp_context ~threshold:2 ~signers:[ "alice"; "bob" ]);
  (* A third signer overflows the author-declared bound: reject before any
     counting, whatever the threshold. *)
  assert_failure_eval arts
    (rp_context ~threshold:1 ~signers:[ "alice"; "bob"; "carol" ]);
  assert_failure_eval arts
    (rp_context ~threshold:0 ~signers:[ "alice"; "bob"; "carol" ])

let test_count_bound_in_context_uses_the_decoded_datum _ =
  (* The in-context twin, end to end: decode the context once, open the
     Spending datum, bind the threshold from datum field 0, and count the
     context's own validated signer list against it. *)
  let sc = scope () in
  let fragment =
    get
      (F.with_decoded_context ~purpose:F.Guard_spending ~scope:sc
         ~context_var:"ctx" ~decoder_use_site:(site "rpi-decoder" 310)
         ~stable_projection_site:None ~reject:"not a spending context"
         ~body:(fun context ->
           F.with_spending_datum_in_context ~context ~constr_tag:0
             ~constr_arity:1 ~site:(site "rpi-datum" 311)
             ~reject:"datum shape not recognised"
             ~body:(fun datum ->
               F.with_datum_field_in_decoded ~datum ~index:0
                 ~element:F.Datum_int ~site:(site "rpi-field" 312)
                 ~reject:"datum threshold unreadable"
                 ~body:(fun thr_var ->
                   let done_f =
                     get (F.unit_success ~scope:sc ~site:(site "rpi-done" 313))
                   in
                   F.bounded_authorized_signer_count_at_least_bound_in_context
                     ~context ~authorized:authorized3 ~threshold_var:thr_var
                     ~loop_site:(site "rpi-loop" 314)
                     ~membership_site:(site "rpi-membership" 315)
                     ~sum_site:(site "rpi-sum" 316)
                     ~threshold_site:(site "rpi-threshold" 317)
                     ~overflow_site:(site "rpi-overflow" 318)
                     ~reject:"unique signer threshold not met"
                     ~overflow_reject:"too many signatories"
                     ~success:done_f ()))))
  in
  let ctx ~threshold ~signers =
    sc_context ~redeemer:(data_i 0) ~signatories:signers
      ~datum:(Some (data_constr 0 [ data_i threshold ]))
  in
  let arts, _ = assert_artifacts fragment "sc_count_bound_in_context.uplc" in
  assert_success_eval arts (ctx ~threshold:2 ~signers:[ "alice"; "bob" ]);
  assert_failure_eval arts (ctx ~threshold:3 ~signers:[ "alice"; "bob" ]);
  (* A negative live threshold rejects here too (same runtime guard). *)
  assert_failure_eval arts (ctx ~threshold:(-1) ~signers:[ "alice"; "bob" ]);
  (* And the decoded context's purpose gate refuses a Minting shape. *)
  assert_failure_eval arts
    (minting_context ~redeemer:(data_i 0) ~policy:(data_b "policy"))

let test_count_bound_validates_its_inputs _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "rpv-done" 330)) in
  let call ~max_signatories ~authorized ~threshold_var ~reject =
    F.bounded_authorized_signer_count_at_least_bound ~scope:sc
      ~context_var:"ctx" ~authorized ~threshold_var ?max_signatories
      ~loop_site:(site "rpv-loop" 331) ~membership_site:(site "rpv-membership" 332)
      ~sum_site:(site "rpv-sum" 333) ~threshold_site:(site "rpv-threshold" 334)
      ~overflow_site:(site "rpv-overflow" 335)
      ~reject ~overflow_reject:"overflow" ~success:done_f
  in
  expect "A4G-E-CONTEXT"
    (call ~max_signatories:None ~authorized:authorized3 ~threshold_var:""
       ~reject:"no");
  expect "A4G-E-AUTHORIZED"
    (call ~max_signatories:None ~authorized:[] ~threshold_var:"thr" ~reject:"no");
  expect "A4G-E-MESSAGE"
    (call ~max_signatories:None ~authorized:authorized3 ~threshold_var:"thr"
       ~reject:"");
  expect "A4G-E-MAX-SIGNATORIES"
    (call ~max_signatories:(Some (-1)) ~authorized:authorized3
       ~threshold_var:"thr" ~reject:"no")

(* ------------------------------------------------------------------ *)
(* Additivity spot check: the int-threshold sibling is unchanged.      *)
(* ------------------------------------------------------------------ *)

let test_count_int_threshold_sibling_unchanged _ =
  let sc = scope () in
  let done_f = get (F.unit_success ~scope:sc ~site:(site "sib-done" 340)) in
  let fragment =
    get
      (F.bounded_authorized_signer_count_at_least ~scope:sc ~context_var:"ctx"
         ~authorized:authorized3 ~threshold:2 ~max_signatories:8
         ~loop_site:(site "sib-loop" 341) ~membership_site:(site "sib-membership" 342)
         ~sum_site:(site "sib-sum" 343) ~threshold_site:(site "sib-threshold" 344)
         ~overflow_site:(site "sib-overflow" 345)
         ~reject:"threshold not met" ~overflow_reject:"too many signatories"
         ~success:done_f)
  in
  let arts, _ = assert_artifacts fragment "sc_count_int_sibling.uplc" in
  assert_success_eval arts (rp_context ~threshold:99 ~signers:[ "alice"; "bob" ]);
  assert_failure_eval arts (rp_context ~threshold:99 ~signers:[ "alice" ])

let suite =
  "test_sc_gap_combinators"
  >::: [ "leaf term composes a frontend leg with a legacy fragment leg"
    >:: test_leaf_composes_with_legacy_leg;
    "context-reading leaf finalized alone is fail-closed (S-02)"
    >:: test_leaf_alone_is_fail_closed;
    "context-free leaf finalizes bare"
    >:: test_leaf_without_context_finalizes_bare;
    "leaf term composes leaf under leaf"
    >:: test_leaf_composes_leaf_under_leaf;
    "leaf term validates its inputs"
    >:: test_leaf_validates_its_inputs;
    "bound_int_at_least: bound-vs-bound >= semantics"
    >:: test_bound_int_at_least_ge_semantics;
    "bound_int_at_least: literal operand"
    >:: test_bound_int_at_least_literal_operand;
    "bound_int_greater_than: strict > semantics"
    >:: test_bound_int_greater_than_strict_semantics;
    "bound int comparisons validate their inputs"
    >:: test_bound_int_compare_validates_its_inputs;
    "count bound threshold: one artifact, live redeemer threshold"
    >:: test_count_bound_threshold_semantics;
    "count bound threshold: negative live threshold rejects"
    >:: test_count_bound_negative_threshold_rejects;
    "count bound threshold: author overflow still rejects"
    >:: test_count_bound_author_overflow_still_rejects;
    "count bound in context: threshold from the decoded datum"
    >:: test_count_bound_in_context_uses_the_decoded_datum;
    "count bound validates its inputs"
    >:: test_count_bound_validates_its_inputs;
    "int-threshold sibling unchanged"
    >:: test_count_int_threshold_sibling_unchanged ]

let () = run_test_tt_main suite
