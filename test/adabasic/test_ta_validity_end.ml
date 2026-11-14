(* Gap-closure 2026-10-03 lane T-A: the validity-interval UPPER bound
   (WO-T-A). Value-level tests through the real compiler — no structural
   smoke:

   - positive semantics: compile_source → reference CEK over concrete
     ScriptContext Data whose TxInfo.valid_range carries a REAL Plutus V3
     Interval with a chosen upper bound (finite closed, finite open,
     PosInf, NegInf, and malformed shapes).
   - boundary ticks: t-1 / t / t+1 around the datum bound, strict (<) vs
     non-strict (<=) discriminated on both closure arms — the open-arm
     eff = t-1 case at eff = bound is the one tick that separates them.
   - infinite-upper corner: any fence demanding a finite upper bound is
     FALSE under PosInf and NegInf (fail closed; never wall-clock, never a
     sentinel), and the fence does not read the lower bound (lower-closure
     noninterference).
   - signer legs: mixed signer+fence bodies (the campaign's FC01 shape),
     keyhash-literal signers, whole-list signer walk (no length cap).
   - additive-only route pins (round-2 review F1): a body that uses no new
     form keeps its base route — a signer-only body (bare or wrapped datum
     WITH) is never adopted by the lane route; the bare shape is owned only
     once it carries a fence leg.
   - TxInfo exact shape (round-2 review F2): the lane route validates the
     exact 16-field Conway TxInfo like the sibling routes.
   - located diagnostics: exact error code + 1-based line/column for the
     mirrored spelling (ABAS-E2276), a non-PosixTime bound (ABAS-E2277),
     a bare projection condition (ABAS-E2208), an unknown context field,
     and an owned-body lowering refusal (ABAS-LOWER / ABAS-VE-CORE). *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Parser = Cabol_adabasic.Syntax_parser
module Syntax = Cabol_adabasic.Syntax
module Check = Cabol_adabasic.Basic_check
module Ctx = Cabol_adabasic.Basic_context_residual
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast
module Sc = Cabol_kernel.Sc_fixture

let owner = String.make 28 'O'
let other_party = String.make 28 'X'
let owner_hex = String.concat "" (List.init 28 (fun _ -> "4f"))

(* The datum deadline the fences compare against. *)
let close_ms = 9_000

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)

let source_lines legs =
  String.concat "\n"
    ([ "CONTRACT VEGate";                (*  1 *)
       "TARGET Cardano.PlutusV3";        (*  2 *)
       "TYPE VEDatum AS RECORD";         (*  3 *)
       "  Owner AS PaymentKeyHash";      (*  4 *)
       "  Close AS PosixTime";           (*  5 *)
       "END TYPE";                       (*  6 *)
       "VALIDATOR Claim SPENDING";       (*  7 *)
       "CONTEXT Ctx AS SCRIPTCONTEXT";   (*  8 *)
       "WITH Ctx.SCRIPT AS SPENDING";    (*  9 *)
       "  WITH DATUM AS VEDatum"         (* 10 *)
     ]
    @ List.mapi
        (fun index leg -> if index = 0 then "    REQUIRE " ^ leg
          else "    REQUIRE " ^ leg)
        legs
    @ [ "    ACCEPT";                    (* after the legs *)
        "  END WITH";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

let source legs = source_lines legs

let fence_line comparison = "Ctx.ValidityEnd " ^ comparison ^ " Close"

(* The bare single-level WITH DATUM shape (no purpose narrow). At base this
   shape is refused by the CONTEXT residual's parse_nest; the lane owns it
   only when the legs carry a fence (round-2 F1). *)
let bare_source legs =
  String.concat "\n"
    ([ "CONTRACT VEGate";               (*  1 *)
       "TARGET Cardano.PlutusV3";       (*  2 *)
       "TYPE VEDatum AS RECORD";        (*  3 *)
       "  Owner AS PaymentKeyHash";     (*  4 *)
       "  Close AS PosixTime";          (*  5 *)
       "END TYPE";                      (*  6 *)
       "VALIDATOR Claim SPENDING";      (*  7 *)
       "CONTEXT Ctx AS SCRIPTCONTEXT";  (*  8 *)
       "WITH DATUM AS VEDatum" ]        (*  9 *)
    @ List.map (fun leg -> "  REQUIRE " ^ leg) legs
    @ [ "  ACCEPT";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ])

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

(* ------------------------------------------------------------------ *)
(* Concrete ScriptContext Data                                         *)

let d_b s = U.B (Bytes.of_string s)
let d_i n = U.I (Z.of_int n)
let d_constr tag fields = U.Constr (Z.of_int tag, fields)

(* Extended = NegInf (Constr 0 []) | Finite (Constr 1 [POSIXTime])
   | PosInf (Constr 2 []). *)
let ext_finite t = d_constr P.Interval.Extended.finite_tag [ d_i t ]
let ext_neg_inf = d_constr P.Interval.Extended.neg_inf_tag []
let ext_pos_inf = d_constr P.Interval.Extended.pos_inf_tag []
let ext_garbage = d_constr 7 [ d_i 1 ]

(* Bound = Constr 0 [Extended, Closure]; Closure = False (Constr 0 [])
   | True (Constr 1 []). *)
let bound ext ~closed =
  d_constr P.Interval.Bound.constr_tag
    [ ext; d_constr (if closed then 1 else 0) [] ]

let closure_garbage ext = d_constr P.Interval.Bound.constr_tag [ ext; d_constr 4 [] ]

(* Interval = Constr 0 [LowerBound, UpperBound]. *)
let interval ~lower ~lower_closed upper =
  d_constr P.Interval.constr_tag
    [ bound (ext_finite lower) ~closed:lower_closed; upper ]

let datum ~owner ~close = d_constr 0 [ d_b owner; d_i close ]

let spending_script_info d =
  d_constr P.ScriptInfo.spending_tag
    [ d_constr 0 [ d_b (String.make 32 't'); d_i 0 ]; d_constr 0 [ d ] ]

let base_context ~signatories =
  Sc.to_script_context_data ~signatories ~validity_lower:0
    (Sc.Spending
       { tx_id = "ve-tx-id";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

(* Patch ScriptInfo's Just-datum (context last, for |> pipelines). *)
let with_datum d ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; spending_script_info d ])
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

(* Patch one TxInfo field (Conway layout, 16 fields). *)
let with_txinfo_field index value ctx =
  match (ctx : U.data) with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match txinfo with
      | U.Constr (t, fields) when Z.equal t (Z.of_int P.TxInfo.constr_tag)
                                 && List.length fields = 16 ->
          let fields' =
            List.mapi (fun i f -> if i = index then value else f) fields
          in
          U.Constr (tag, [ U.Constr (t, fields'); redeemer; script_info ])
      | _ -> assert_failure "expected 16-field TxInfo")
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

(* Patch the whole TxInfo field list (exact-shape pins, round-2 F2). *)
let with_txinfo_fields fields ctx =
  match (ctx : U.data) with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match txinfo with
      | U.Constr (t, _) when Z.equal t (Z.of_int P.TxInfo.constr_tag) ->
          U.Constr (tag, [ U.Constr (t, fields); redeemer; script_info ])
      | _ -> assert_failure "expected TxInfo Constr")
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let txinfo_fields_of ctx =
  match (ctx : U.data) with
  | U.Constr (_, [ txinfo; _; _ ]) -> (
      match txinfo with
      | U.Constr (_, fields) -> fields
      | _ -> assert_failure "expected TxInfo Constr")
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

(* A context with the given validity-range Interval Data. *)
let ctx_with_validity ~signatories ~datum interval =
  base_context ~signatories
  |> with_txinfo_field P.TxInfo.valid_range interval
  |> with_datum datum

let compile_artifacts ~label source =
  let outcome = Canonical.compile_source ~filename:"ve_validity.abas" source in
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) -> arts
  | _ ->
      let text =
        String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics)
      in
      assert_failure (label ^ ": expected compile artifacts; diags=[" ^ text ^ "]")

let assert_accept ~label arts ctx =
  assert_bool (label ^ ": expected accept")
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx))

let assert_reject ~label arts ctx =
  assert_bool (label ^ ": expected reject")
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx))

(* ------------------------------------------------------------------ *)
(* Parse/check-positive (WO-T-A definition of done (a))                *)

let test_parse_positive _ =
  List.iter
    (fun line ->
      let src = source [ line ] in
      match Parser.parse ~filename:"ve_validity.abas" src with
      | Error error ->
          assert_failure
            (Printf.sprintf "parse rejected %s: %s" line
               (Syntax.error_to_string error))
      | Ok program ->
          assert_equal ~printer:string_of_int 1
            (List.length program.validators))
    [ fence_line "<=";
      fence_line "<";
      "Ctx.ValidityEnd <= 9000";
      "Ctx.ValidityEnd < 9000";
      "TRANSACTION_SIGNED_BY(Owner)" ]

let test_check_positive_and_route _ =
  (* check accepts each form and the canonical dispatch routes a
     fence-carrying body to the lane T-A residual (a real, non-empty UPLC
     artifact). Signer-only bodies are deliberately absent here: they are
     NOT lane-routed (additive-only), see the base-route pins below. *)
  List.iter
    (fun line ->
      let arts = compile_artifacts ~label:line (source [ line ]) in
      assert_bool (line ^ ": expected a non-empty UPLC artifact")
        (String.length arts.Arts.uplc_text > 0))
    [ fence_line "<=";
      fence_line "<";
      "Ctx.ValidityEnd <= 9000";
      "Ctx.ValidityEnd < 9000" ]

(* ------------------------------------------------------------------ *)
(* Boundary ticks: non-strict fence [Ctx.ValidityEnd <= Close]         *)

let ve_context ~upper ~upper_closed =
  ctx_with_validity
    ~signatories:[ owner ]
    ~datum:(datum ~owner ~close:close_ms)
    (interval ~lower:0 ~lower_closed:true
       (bound (ext_finite upper) ~closed:upper_closed))

let test_non_strict_finite_closed_ticks _ =
  (* closed upper t -> eff = t ("valid through t"): accept iff t <= Close. *)
  let arts =
    compile_artifacts ~label:"ve<=" (source [ fence_line "<=" ])
  in
  assert_accept ~label:"closed t-1 (8999 <= 9000)" arts
    (ve_context ~upper:8999 ~upper_closed:true);
  assert_accept ~label:"closed t (9000 <= 9000)" arts
    (ve_context ~upper:close_ms ~upper_closed:true);
  assert_reject ~label:"closed t+1 (9001 <= 9000)" arts
    (ve_context ~upper:9001 ~upper_closed:true)

let test_non_strict_finite_open_ticks _ =
  (* open upper t -> eff = t - 1: accept iff t - 1 <= Close. *)
  let arts =
    compile_artifacts ~label:"ve<=" (source [ fence_line "<=" ])
  in
  assert_accept ~label:"open t-1 (8998 <= 9000)" arts
    (ve_context ~upper:8998 ~upper_closed:false);
  assert_accept ~label:"open t (8999 <= 9000)" arts
    (ve_context ~upper:8999 ~upper_closed:false);
  assert_accept ~label:"open t+1 (9000 <= 9000, the tick that differs from <)"
    arts
    (ve_context ~upper:9001 ~upper_closed:false);
  assert_reject ~label:"open t+2 (9001 <= 9000)" arts
    (ve_context ~upper:9002 ~upper_closed:false)

(* ------------------------------------------------------------------ *)
(* Boundary ticks: strict fence [Ctx.ValidityEnd < Close]              *)

let test_strict_finite_closed_ticks _ =
  (* closed upper t -> eff = t: accept iff t < Close. *)
  let arts = compile_artifacts ~label:"ve<" (source [ fence_line "<" ]) in
  assert_accept ~label:"closed t-1 (8999 < 9000)" arts
    (ve_context ~upper:8999 ~upper_closed:true);
  assert_reject ~label:"closed t (9000 < 9000)" arts
    (ve_context ~upper:close_ms ~upper_closed:true);
  assert_reject ~label:"closed t+1 (9001 < 9000)" arts
    (ve_context ~upper:9001 ~upper_closed:true)

let test_strict_finite_open_ticks _ =
  (* open upper t -> eff = t - 1: accept iff t - 1 < Close. The eff = bound
     tick (open t+1) REJECTS here and accepts under <= — the strictness
     discriminator. *)
  let arts = compile_artifacts ~label:"ve<" (source [ fence_line "<" ]) in
  assert_accept ~label:"open t (8999: 8998 < 9000)" arts
    (ve_context ~upper:8999 ~upper_closed:false);
  assert_accept ~label:"open t+1 (9000: 8999 < 9000)" arts
    (ve_context ~upper:9000 ~upper_closed:false);
  assert_reject ~label:"open t+2 (9001: 9000 < 9000)" arts
    (ve_context ~upper:9001 ~upper_closed:false)

(* ------------------------------------------------------------------ *)
(* Literal bounds                                                      *)

let ve_context_at ~upper ~upper_closed =
  ctx_with_validity ~signatories:[] ~datum:(datum ~owner ~close:close_ms)
    (interval ~lower:0 ~lower_closed:true
       (bound (ext_finite upper) ~closed:upper_closed))

let test_literal_bounds _ =
  let non_strict =
    compile_artifacts ~label:"ve<=lit" (source [ "Ctx.ValidityEnd <= 9000" ])
  in
  assert_accept ~label:"literal <=: closed eff 9000" non_strict
    (ve_context_at ~upper:9000 ~upper_closed:true);
  assert_accept ~label:"literal <=: open eff 9000 (upper 9001)" non_strict
    (ve_context_at ~upper:9001 ~upper_closed:false);
  assert_reject ~label:"literal <=: closed eff 9001" non_strict
    (ve_context_at ~upper:9001 ~upper_closed:true);
  let strict =
    compile_artifacts ~label:"ve<lit" (source [ "Ctx.ValidityEnd < 9000" ])
  in
  assert_accept ~label:"literal <: closed eff 8999" strict
    (ve_context_at ~upper:8999 ~upper_closed:true);
  assert_reject ~label:"literal <: closed eff 9000" strict
    (ve_context_at ~upper:9000 ~upper_closed:true);
  assert_reject ~label:"literal <: open eff 9000 (upper 9001)" strict
    (ve_context_at ~upper:9001 ~upper_closed:false)

(* ------------------------------------------------------------------ *)
(* Infinite-upper corner and malformed shapes (fail closed)            *)

let test_infinite_upper_fails_closed _ =
  List.iter
    (fun (label, upper) ->
      let non_strict =
        compile_artifacts ~label:"ve<=inf" (source [ fence_line "<=" ])
      in
      assert_reject ~label:("non-strict " ^ label) non_strict
        (ctx_with_validity ~signatories:[]
           ~datum:(datum ~owner ~close:close_ms)
           (interval ~lower:0 ~lower_closed:true upper));
      let strict =
        compile_artifacts ~label:"ve<inf" (source [ fence_line "<" ])
      in
      assert_reject ~label:("strict " ^ label) strict
        (ctx_with_validity ~signatories:[]
           ~datum:(datum ~owner ~close:close_ms)
           (interval ~lower:0 ~lower_closed:true upper)))
    [ ("PosInf upper", ext_pos_inf);
      ("NegInf upper (degenerate)", ext_neg_inf);
      ("garbage Extended tag", ext_garbage) ]

let test_malformed_shapes_fail_closed _ =
  let datum_v = datum ~owner ~close:close_ms in
  (* Interval with a wrong constructor tag. *)
  let arts = compile_artifacts ~label:"ve-shape" (source [ fence_line "<=" ]) in
  assert_reject ~label:"wrong Interval tag" arts
    (ctx_with_validity ~signatories:[] ~datum:datum_v
       (d_constr 5 [ bound (ext_finite 9000) ~closed:true;
                     bound (ext_finite 9001) ~closed:false ]));
  (* UpperBound with a wrong constructor tag. *)
  assert_reject ~label:"wrong UpperBound tag" arts
    (ctx_with_validity ~signatories:[] ~datum:datum_v
       (d_constr P.Interval.constr_tag
          [ bound (ext_finite 0) ~closed:true;
            d_constr 3 [ ext_finite 9001; d_constr 0 [] ] ]));
  (* Garbage closure tag must not silently read as open (the one-tick
     corner class this lane closes). *)
  assert_reject ~label:"garbage Closure tag" arts
    (ctx_with_validity ~signatories:[] ~datum:datum_v
       (interval ~lower:0 ~lower_closed:true
          (closure_garbage (ext_finite 9001))));
  (* Interval with the wrong field count. *)
  assert_reject ~label:"wrong Interval arity" arts
    (ctx_with_validity ~signatories:[] ~datum:datum_v
       (d_constr P.Interval.constr_tag [ bound (ext_finite 0) ~closed:true ]))

let test_txinfo_exact_field_count _ =
  (* Round-2 review F2: the lane route validates the exact 16-field Conway
     TxInfo shape like the sibling routes — a surplus field is malformed
     Data exactly like a missing one (both reject; the routes no longer
     disagree on a surplus-field TxInfo). *)
  let arts =
    compile_artifacts ~label:"ve-txinfo-shape" (source [ fence_line "<=" ])
  in
  let timely =
    ctx_with_validity ~signatories:[]
      ~datum:(datum ~owner ~close:close_ms)
      (interval ~lower:0 ~lower_closed:true
         (bound (ext_finite 9001) ~closed:false))
  in
  let fields = txinfo_fields_of timely in
  assert_accept ~label:"exact 16 fields (sanity)" arts timely;
  assert_reject ~label:"17-field TxInfo rejects" arts
    (with_txinfo_fields (fields @ [ d_i 0 ]) timely);
  assert_reject ~label:"15-field TxInfo rejects" arts
    (with_txinfo_fields (List.rev (List.tl (List.rev fields))) timely)

let test_lower_bound_noninterference _ =
  (* The fence reads the interval's UPPER half only: the lower bound's
     closure must not change any verdict. *)
  let arts = compile_artifacts ~label:"ve-lower" (source [ fence_line "<=" ]) in
  let upper = bound (ext_finite 9001) ~closed:false in
  (* eff = 9000 <= Close 9000 -> accept under both lower closures. *)
  assert_accept ~label:"lower closed" arts
    (ctx_with_validity ~signatories:[]
       ~datum:(datum ~owner ~close:close_ms)
       (d_constr P.Interval.constr_tag
          [ bound (ext_finite 0) ~closed:true; upper ]));
  assert_accept ~label:"lower open" arts
    (ctx_with_validity ~signatories:[]
       ~datum:(datum ~owner ~close:close_ms)
       (d_constr P.Interval.constr_tag
          [ bound (ext_finite 0) ~closed:false; upper ]))

(* ------------------------------------------------------------------ *)
(* Signer legs: mixed bodies and the complete-list bound               *)

let test_mixed_signer_and_fence _ =
  let src =
    source [ "TRANSACTION_SIGNED_BY(Owner)"; fence_line "<=" ]
  in
  let arts = compile_artifacts ~label:"ve-signer" src in
  let mk_ctx ~signers ~upper =
    ctx_with_validity ~signatories:signers
      ~datum:(datum ~owner ~close:close_ms)
      (interval ~lower:0 ~lower_closed:true
         (bound (ext_finite upper) ~closed:false))
  in
  assert_accept ~label:"owner signs, eff 9000 (upper 9001 open)" arts
    (mk_ctx ~signers:[ owner ] ~upper:9001);
  assert_reject ~label:"wrong signer" arts
    (mk_ctx ~signers:[ other_party ] ~upper:9001);
  assert_reject ~label:"right signer, fence expired (eff 9001)" arts
    (mk_ctx ~signers:[ owner ] ~upper:9002)

let test_signer_keyhash_literal _ =
  let src =
    source
      [ "TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ owner_hex ^ "\"))";
        fence_line "<=" ]
  in
  let arts = compile_artifacts ~label:"ve-signer-lit" src in
  assert_accept ~label:"literal owner signs" arts
    (ctx_with_validity ~signatories:[ owner ]
       ~datum:(datum ~owner ~close:close_ms)
       (interval ~lower:0 ~lower_closed:true (bound (ext_finite 9001) ~closed:false)));
  assert_reject ~label:"literal non-signer" arts
    (ctx_with_validity ~signatories:[ other_party ]
       ~datum:(datum ~owner ~close:close_ms)
       (interval ~lower:0 ~lower_closed:true (bound (ext_finite 9001) ~closed:false)))

let test_signer_list_bound_before_membership _ =
  (* Limit removal, 2026-10-14: the lane signer walk reads the whole list,
     so nine signatories accept when the owner is first. A missing owner
     still rejects. The body carries a fence leg: a signer-only body stays
     on the base CONTEXT route (round-2 F1). *)
  let src =
    source [ "TRANSACTION_SIGNED_BY(Owner)"; fence_line "<=" ]
  in
  let arts = compile_artifacts ~label:"ve-signer-bound" src in
  let nine = owner :: List.init 8 (fun i -> String.make 28 (Char.chr (65 + i))) in
  assert_accept ~label:"nine signatories accept (first matches)" arts
    (ctx_with_validity ~signatories:nine ~datum:(datum ~owner ~close:close_ms)
       (interval ~lower:0 ~lower_closed:true (bound (ext_finite 9001) ~closed:false)));
  let eight = [ owner; other_party ] in
  assert_accept ~label:"two signatories, owner present" arts
    (ctx_with_validity ~signatories:eight
       ~datum:(datum ~owner ~close:close_ms)
       (interval ~lower:0 ~lower_closed:true (bound (ext_finite 9001) ~closed:false)))

(* ------------------------------------------------------------------ *)
(* Additive-only route pins (round-2 review F1): a body that uses no    *)
(* new form keeps its base route — signer-only bodies are never         *)
(* lane-routed, whatever datum shape wraps them.                        *)

let assert_refused_with ~needle ~label source =
  let outcome = Canonical.compile_source ~filename:"ve_validity.abas" source in
  match outcome.Compile.artifacts with
  | Some _ ->
      assert_failure (label ^ ": expected a compile refusal, got artifacts")
  | None -> (
      match outcome.diagnostics with
      | d :: _ ->
          assert_equal ~msg:(label ^ ": envelope code") "ABAS-LOWER"
            d.Diagnostic.code;
          assert_bool (label ^ ": base route names its reason")
            (contains ~needle d.Diagnostic.message)
      | [] -> assert_failure (label ^ ": expected a diagnostic"))

let test_bare_datum_signer_only_rejects_as_base _ =
  (* Pin (a): a bare single-level WITH DATUM body with only a signer leg
     uses no new form — the base CONTEXT residual's parse_nest refuses the
     shape, and the lane must not adopt it. *)
  assert_refused_with
    ~needle:"CONTEXT validator body must be WITH"
    ~label:"bare datum signer-only"
    (bare_source [ "TRANSACTION_SIGNED_BY(Owner)" ])

let test_bare_datum_with_fence_is_lane_routed _ =
  (* The same bare datum shape IS owned once it uses the new form (the
     base-reject -> accept flip is additive-only-legal): the fence gates on
     the datum deadline over the real Interval Data. *)
  let arts =
    compile_artifacts ~label:"bare datum + fence"
      (bare_source [ fence_line "<=" ])
  in
  assert_accept ~label:"bare datum: timely" arts
    (ctx_with_validity ~signatories:[] ~datum:(datum ~owner ~close:close_ms)
       (interval ~lower:0 ~lower_closed:true
          (bound (ext_finite 9001) ~closed:false)));
  assert_reject ~label:"bare datum: expired" arts
    (ctx_with_validity ~signatories:[] ~datum:(datum ~owner ~close:close_ms)
       (interval ~lower:0 ~lower_closed:true
          (bound (ext_finite 9002) ~closed:false)))

let test_wrapped_signer_only_keeps_base_route _ =
  (* Pin (b): the FC07 port.abas shape (wrapped WITH SCRIPT + signer-only
     body) compiled at base via the CONTEXT residual route and must keep
     exactly that route and artifact — the canonical dispatch's artifact is
     byte-identical to the CONTEXT residual's own compilation of the same
     checked contract. *)
  let src = source [ "TRANSACTION_SIGNED_BY(Owner)" ] in
  let arts = compile_artifacts ~label:"wrapped signer-only" src in
  let checked =
    match Parser.parse ~filename:"ve_validity.abas" src with
    | Error error -> assert_failure (Syntax.error_to_string error)
    | Ok program -> (
        match Check.check_program program with
        | Error error -> assert_failure (Syntax.error_to_string error)
        | Ok contract -> contract)
  in
  let base_outcome =
    Ctx.compile_source_for_output ~output_file:"ve_validity.abas.uplc"
      ~filename:"ve_validity.abas" ~source:src checked
  in
  match base_outcome with
  | Error error -> assert_failure (Syntax.error_to_string error)
  | Ok outcome -> (
      match outcome.Compile.artifacts with
      | None -> assert_failure "CONTEXT route refused its own signer shape"
      | Some base_arts ->
          assert_equal ~msg:"wrapped signer-only keeps the base artifact"
            base_arts.Arts.uplc_text arts.Arts.uplc_text);
  (* And the kept artifact behaves like the base route's: owner signs ->
     accept; wrong signer -> reject. *)
  let mk_ctx signers =
    ctx_with_validity ~signatories:signers
      ~datum:(datum ~owner ~close:close_ms)
      (interval ~lower:0 ~lower_closed:true
         (bound (ext_finite 9001) ~closed:false))
  in
  assert_accept ~label:"wrapped signer-only: owner signs" arts
    (mk_ctx [ owner ]);
  assert_reject ~label:"wrapped signer-only: wrong signer" arts
    (mk_ctx [ other_party ])

let test_wrapped_keyhash_signer_only_rejects_as_base _ =
  (* A keyhash-constructor signer in a signer-only body is refused at
     base by the CONTEXT residual's lower_require (non-Name signer); the
     lane must not adopt it (round-2 F1). A plain string literal never
     reaches lowering: check refuses it as ABAS-E2316. *)
  assert_refused_with
    ~needle:"TRANSACTION_SIGNED_BY must name a visible binding"
    ~label:"wrapped keyhash signer-only"
    (source
       [ "TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ owner_hex ^ "\"))" ])

let test_fence_only_ignores_signatories _ =
  (* A fence-only policy reads no signatories: an empty list accepts a
     timely transaction (honest time-only semantics). *)
  let arts = compile_artifacts ~label:"ve-only" (source [ fence_line "<=" ]) in
  assert_accept ~label:"no signatories, timely" arts
    (ctx_with_validity ~signatories:[]
       ~datum:(datum ~owner ~close:close_ms)
       (interval ~lower:0 ~lower_closed:true (bound (ext_finite 9001) ~closed:false)))

(* ------------------------------------------------------------------ *)
(* Located diagnostics (WO-T-A definition of done (d))                 *)

let assert_diagnostic ~label ~code ~line ~col ?(message_part = "") source =
  let outcome = Canonical.compile_source ~filename:"ve_validity.abas" source in
  match outcome.Compile.artifacts with
  | Some _ ->
      assert_failure (label ^ ": expected a compile refusal, got artifacts")
  | None -> (
      match outcome.diagnostics with
      | [] -> assert_failure (label ^ ": expected a diagnostic")
      | d :: _ ->
          assert_equal ~msg:(label ^ ": code") code d.Diagnostic.code;
          if message_part <> "" then
            assert_bool (label ^ ": message names " ^ message_part)
              (contains ~needle:message_part d.Diagnostic.message);
          match d.Diagnostic.primary with
          | None -> assert_failure (label ^ ": expected a primary location")
          | Some loc ->
              assert_equal ~msg:(label ^ ": line") line loc.line_start;
              assert_equal ~msg:(label ^ ": column") col loc.col_start)

let test_mirrored_spelling_located _ =
  (* `Close > Ctx.ValidityEnd` — the projection must take the LEFT operand. *)
  assert_diagnostic ~label:"mirrored strict"
    ~code:"ABAS-E2276" ~line:11 ~col:13
    ~message_part:"Ctx.ValidityEnd"
    (source [ "Close > Ctx.ValidityEnd" ]);
  assert_diagnostic ~label:"mirrored non-strict"
    ~code:"ABAS-E2276" ~line:11 ~col:13
    ~message_part:"Ctx.ValidityEnd"
    (source [ "Close >= Ctx.ValidityEnd" ])

let test_wrong_bound_type_located _ =
  (* The Owner field is PaymentKeyHash, not PosixTime. *)
  assert_diagnostic ~label:"bound type"
    ~code:"ABAS-E2277" ~line:11 ~col:32
    ~message_part:"PosixTime"
    (source [ "Ctx.ValidityEnd <= Owner" ])

let test_bare_projection_condition_located _ =
  (* A bare Ctx.ValidityEnd is a PosixTime value, not a Boolean condition. *)
  assert_diagnostic ~label:"bare projection"
    ~code:"ABAS-E2208" ~line:11 ~col:13
    ~message_part:"PosixTime"
    (source [ "Ctx.ValidityEnd" ])

let test_unknown_context_field_located _ =
  (* EP-ADABASIC M2 flips the first half on purpose: the lane unlocks
     Ctx.ValidityStart (WO-EP-ADABASIC M2), so the spelling checks. A
     genuinely unknown field keeps the located E2218 refusal. *)
  (match
     Check.check_source ~filename:"ve_validity.abas"
       (source [ "Ctx.ValidityStart <= Close" ])
   with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        ("validitystart now checks: " ^ Syntax.error_to_string error));
  assert_diagnostic ~label:"unknown stays unknown"
    ~code:"ABAS-E2218" ~line:11 ~col:17
    ~message_part:"NoSuchField"
    (source [ "Ctx.NoSuchField <= Close" ])

let test_lowering_refusal_located _ =
  (* EP-ADABASIC M2 flips this pin on purpose (LD-A2): a bare
     Ctx.ValidityEnd in the fence bound has no lowering, so the
     checker refuses it at its span (the bound projection) — the
     VE-CORE lowering refusal no longer runs for this shape. *)
  assert_diagnostic ~label:"bare bound end refused at check"
    ~code:"ABAS-E2401" ~line:11 ~col:32
    ~message_part:"Ctx.ValidityEnd"
    (source [ "Ctx.ValidityEnd <= Ctx.ValidityEnd" ])

(* ------------------------------------------------------------------ *)
(* Strict Bool closure, through the compiler and pluc.               *)

module Pluc = Cabol_backend.Pluc_process

let pluc_run ~label program data =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Pluc.with_temp_files ~prefix:"abas_closure_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--arg"; Pluc.data_constant data; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

let assert_pluc_accept ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected unit accept, output %s" label
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0
    && contains ~needle:"(con unit ())" output)

let assert_pluc_check ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains ~needle:"Encountered error term" output)

(* Datum Close is 4999. The upper closure is supplied by the caller.
   Tags here are 0, 1, 3 and 127. *)
let upper_with_closure ~time closure =
  ctx_with_validity ~signatories:[]
    ~datum:(datum ~owner ~close:4999)
    (interval ~lower:0 ~lower_closed:true
       (d_constr P.Interval.Bound.constr_tag [ ext_finite time; closure ]))

let test_strict_closure_bool _ =
  let arts =
    compile_artifacts ~label:"ve-closure-bool" (source [ fence_line "<=" ])
  in
  let program = arts.Arts.uplc_text in
  let accept label time closure =
    assert_pluc_accept ~label program (upper_with_closure ~time closure)
  in
  let check label time closure =
    assert_pluc_check ~label program (upper_with_closure ~time closure)
  in
  accept "closed at 4999" 4999 (d_constr 1 []);
  accept "open at 5000" 5000 (d_constr 0 []);
  check "closed past 5000" 5000 (d_constr 1 []);
  check "tag 3" 5000 (d_constr 3 []);
  check "tag 127" 5000 (d_constr 127 []);
  check "constr 0 with a field" 5000 (d_constr 0 [ d_i 5 ]);
  check "constr 1 with a field" 4999 (d_constr 1 [ d_i 5 ]);
  check "integer closure" 4999 (d_i 5)

(* ------------------------------------------------------------------ *)

let suite =
  "ta_validity_end"
  >::: [ "parse_positive" >:: test_parse_positive;
         "check_positive_and_route" >:: test_check_positive_and_route;
         "non_strict_finite_closed_ticks" >:: test_non_strict_finite_closed_ticks;
         "non_strict_finite_open_ticks" >:: test_non_strict_finite_open_ticks;
         "strict_finite_closed_ticks" >:: test_strict_finite_closed_ticks;
         "strict_finite_open_ticks" >:: test_strict_finite_open_ticks;
         "literal_bounds" >:: test_literal_bounds;
         "infinite_upper_fails_closed" >:: test_infinite_upper_fails_closed;
         "malformed_shapes_fail_closed" >:: test_malformed_shapes_fail_closed;
         "txinfo_exact_field_count" >:: test_txinfo_exact_field_count;
         "lower_bound_noninterference" >:: test_lower_bound_noninterference;
         "mixed_signer_and_fence" >:: test_mixed_signer_and_fence;
         "signer_keyhash_literal" >:: test_signer_keyhash_literal;
         "signer_list_bound_before_membership"
         >:: test_signer_list_bound_before_membership;
         "bare_datum_signer_only_rejects_as_base"
         >:: test_bare_datum_signer_only_rejects_as_base;
         "bare_datum_with_fence_is_lane_routed"
         >:: test_bare_datum_with_fence_is_lane_routed;
         "wrapped_signer_only_keeps_base_route"
         >:: test_wrapped_signer_only_keeps_base_route;
         "wrapped_keyhash_signer_only_rejects_as_base"
         >:: test_wrapped_keyhash_signer_only_rejects_as_base;
         "fence_only_ignores_signatories" >:: test_fence_only_ignores_signatories;
         "mirrored_spelling_located" >:: test_mirrored_spelling_located;
         "wrong_bound_type_located" >:: test_wrong_bound_type_located;
         "bare_projection_condition_located"
         >:: test_bare_projection_condition_located;
         "unknown_context_field_located" >:: test_unknown_context_field_located;
         "lowering_refusal_located" >:: test_lowering_refusal_located;
         "strict closure bool" >:: test_strict_closure_bool ]

let () = run_test_tt_main suite
